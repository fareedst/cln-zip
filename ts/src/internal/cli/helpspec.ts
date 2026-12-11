// [IMPL-CLN_ZIP_CLI_HELP_TS] [REQ-CLN_ZIP_ARCHIVE_QUERY]

import { readFileSync } from "node:fs";
import path from "node:path";
import { fileURLToPath } from "node:url";

export type HelpExample = {
  id: string;
  category: string;
  summary: string;
  argv: string[];
  ci: boolean;
};

export type HelpSpec = {
  sections: { title: string; body: string }[];
  examples: HelpExample[];
};

const specPath = path.join(
  path.dirname(fileURLToPath(import.meta.url)),
  "help-spec.yaml",
);

export function embeddedHelpSpecBytes(): Buffer {
  return readFileSync(specPath);
}

export function loadHelpSpec(): HelpSpec {
  const raw = embeddedHelpSpecBytes().toString("utf8");
  return parseHelpSpecYaml(raw);
}

/** Minimal YAML subset parser for help-spec fixture shape. */
export function parseHelpSpecYaml(raw: string): HelpSpec {
  const sections: HelpSpec["sections"] = [];
  const examples: HelpExample[] = [];
  let inExamples = false;
  let current: Partial<HelpExample> | null = null;
  let inArgv = false;

  for (const line of raw.split("\n")) {
    if (line.startsWith("examples:")) {
      inExamples = true;
      continue;
    }
    if (!inExamples && line.match(/^\s+-\s+id:/)) {
      continue;
    }
    if (inExamples && line.startsWith("  - id:")) {
      if (current?.id) {
        examples.push(current as HelpExample);
      }
      current = {
        id: line.split("id:")[1]!.trim().replace(/^["']|["']$/g, ""),
        category: "",
        summary: "",
        argv: [],
        ci: false,
      };
      inArgv = false;
      continue;
    }
    if (!inExamples) {
      const secTitle = line.match(/^\s+title:\s+"([^"]+)"/);
      if (secTitle) {
        sections.push({ title: secTitle[1]!, body: "" });
      }
      if (sections.length > 0 && line.match(/^\s+body:\s+\|/)) {
        continue;
      }
      if (sections.length > 0 && line.match(/^\s{6}\S/)) {
        sections[sections.length - 1]!.body +=
          line.slice(6) + "\n";
      }
    }
    if (current) {
      const cat = line.match(/^\s+category:\s+"([^"]+)"/);
      if (cat) current.category = cat[1]!;
      const sum = line.match(/^\s+summary:\s+"([^"]+)"/);
      if (sum) current.summary = sum[1]!;
      if (line.match(/^\s+argv:/)) {
        inArgv = true;
        continue;
      }
      if (inArgv && line.match(/^\s+-\s+/)) {
        current.argv!.push(
          line.replace(/^\s+-\s+/, "").replace(/^["']|["']$/g, ""),
        );
        continue;
      }
      if (line.match(/^\s+ci:\s+true/)) {
        current.ci = true;
      }
      if (inArgv && line.match(/^\s+\w+:/)) {
        inArgv = false;
      }
    }
  }
  if (current?.id) {
    examples.push(current as HelpExample);
  }
  for (const s of sections) {
    s.body = s.body.trimEnd();
  }
  return { sections, examples };
}

export function writeShortHelp(write: (s: string) => void, spec: HelpSpec): void {
  for (const sec of spec.sections) {
    write(`${sec.title}\n${sec.body}\n\n`);
  }
  write(
    "Common options include --dry-run, --jsonl, --no-color, --find, and --list.\n",
  );
  write("Run --examples for the full categorized example catalog.\n");
}

export function writeExamplesCatalog(
  write: (s: string) => void,
  spec: HelpSpec,
): void {
  let last = "";
  for (const ex of spec.examples) {
    if (ex.category !== last) {
      if (last) write("\n");
      write(`${ex.category}\n`);
      last = ex.category;
    }
    write(`  ${ex.id}: ${ex.summary}\n`);
    write(`    ${ex.argv.join(" ")}\n`);
  }
}