// [IMPL-CLN_ZIP_GITIGNORE_ENGINE_TS]
import { readFileSync, statSync } from "node:fs";
import path from "node:path";
import { type RuleSet, newRuleSet } from "./ruleset.js";

export type Loader = {
  warning(zip: string, message: string): void;
};

export function loadRules(
  gitMode: boolean,
  files: string[],
  readStdin: boolean,
  stdin: string | null,
  cwd: string,
  warn: Loader | null,
): RuleSet {
  const rs = newRuleSet();
  if (gitMode) {
    const dotPath = path.join(cwd, ".gitignore");
    try {
      const st = statSync(dotPath);
      if (!st.isDirectory()) {
        appendFileSync(rs, dotPath);
      }
    } catch {
      warn?.warning("", `.gitignore not found in ${cwd}`);
    }
  }
  for (const file of files) {
    appendFileSync(rs, file);
  }
  if (readStdin && stdin !== null) {
    rs.appendReader(stdin);
  }
  return rs;
}

function appendFileSync(rs: RuleSet, filePath: string): void {
  try {
    const st = statSync(filePath);
    if (st.isDirectory()) {
      throw new Error(`gitignore file not found: ${filePath}`);
    }
  } catch {
    throw new Error(`gitignore file not found: ${filePath}`);
  }
  const content = readFileSync(filePath, "utf8");
  rs.appendReader(content);
}