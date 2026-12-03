// [IMPL-CLN_ZIP_GITIGNORE_ENGINE_TS] [ARCH-CLN_ZIP_GITIGNORE_ENGINE_TS]
import { createReadStream } from "node:fs";
import { createInterface } from "node:readline";
import { stat } from "node:fs/promises";
import { matchPattern } from "./wildmatch.js";

export type Rule = {
  pattern: string;
  negated: boolean;
  directoryOnly: boolean;
  anchored: boolean;
  hasSlash: boolean;
};

export class RuleSet {
  private rules: Rule[] = [];

  empty(): boolean {
    return this.rules.length === 0;
  }

  appendLine(rawLine: string): void {
    const rule = parseLine(rawLine);
    if (rule === null) {
      return;
    }
    this.rules.push(rule);
  }

  async appendFile(path: string): Promise<void> {
    try {
      const info = await stat(path);
      if (info.isDirectory()) {
        throw new Error(`gitignore file not found: ${path}`);
      }
    } catch {
      throw new Error(`gitignore file not found: ${path}`);
    }
    const rl = createInterface({ input: createReadStream(path) });
    for await (const line of rl) {
      this.appendLine(line);
    }
  }

  appendReader(lines: string): void {
    for (const line of lines.split(/\r?\n/)) {
      this.appendLine(line);
    }
  }

  ignored(entryName: string, directory: boolean): boolean {
    const path = normalizeEntryPath(entryName);
    if (path === "") {
      return false;
    }
    const checks = pathsToCheck(path, directory);
    let ignored = false;
    for (let index = 0; index < checks.length; index++) {
      const check = checks[index]!;
      for (const rule of this.rules) {
        if (!ruleMatches(rule, check.path, check.directory)) {
          continue;
        }
        ignored = !rule.negated;
      }
      if (ignored && index < checks.length - 1) {
        return true;
      }
    }
    return ignored;
  }
}

export function newRuleSet(): RuleSet {
  return new RuleSet();
}

function parseLine(rawLine: string): Rule | null {
  let line = stripTrailingSpaces(rawLine);
  line = stripComment(line);
  line = line.trim();
  if (line === "") {
    return null;
  }
  let negated = false;
  if (line.startsWith("!")) {
    negated = true;
    line = line.slice(1).trim();
    if (line === "") {
      return null;
    }
  }
  let directoryOnly = line.endsWith("/");
  if (directoryOnly) {
    line = line.slice(0, -1);
  }
  let anchored = line.startsWith("/");
  if (anchored) {
    line = line.slice(1);
  }
  if (line === "") {
    return null;
  }
  const hasSlash = line.includes("/");
  return {
    pattern: unescapePattern(line),
    negated,
    directoryOnly,
    anchored,
    hasSlash,
  };
}

function stripTrailingSpaces(line: string): string {
  const runes = [...line];
  while (runes.length > 0) {
    const last = runes[runes.length - 1]!;
    if (last !== " " && last !== "\t") {
      break;
    }
    if (runes.length >= 2 && runes[runes.length - 2] === "\\") {
      break;
    }
    runes.pop();
  }
  return runes.join("");
}

function stripComment(line: string): string {
  let result = "";
  let escaped = false;
  for (const char of line) {
    if (escaped) {
      result += char;
      escaped = false;
      continue;
    }
    if (char === "\\") {
      escaped = true;
      result += char;
      continue;
    }
    if (char === "#") {
      break;
    }
    result += char;
  }
  return result;
}

function unescapePattern(pattern: string): string {
  let result = "";
  let escaped = false;
  for (const char of pattern) {
    if (escaped) {
      result += char;
      escaped = false;
      continue;
    }
    if (char === "\\") {
      escaped = true;
      continue;
    }
    result += char;
  }
  return result;
}

function normalizeEntryPath(entryName: string): string {
  let p = entryName.replaceAll("\\", "/");
  if (p.endsWith("/")) {
    p = p.slice(0, -1);
  }
  return p;
}

type PathCheck = { path: string; directory: boolean };

function pathsToCheck(path: string, directory: boolean): PathCheck[] {
  const parts = path.split("/");
  const checks: PathCheck[] = [];
  for (let i = 0; i < parts.length; i++) {
    const prefix = parts.slice(0, i + 1).join("/");
    const prefixDirectory = i < parts.length - 1 || directory;
    checks.push({ path: prefix, directory: prefixDirectory });
  }
  return checks;
}

function ruleMatches(rule: Rule, path: string, directory: boolean): boolean {
  if (rule.directoryOnly && !directory) {
    return false;
  }
  return matchPattern(
    rule.pattern,
    path,
    rule.directoryOnly,
    rule.anchored,
    rule.hasSlash,
  );
}