// [IMPL-CLN_ZIP_ARGV_PRESCAN_TS] [ARCH-CLN_ZIP_ARGV_PRESCAN_TS] [REQ-CLN_ZIP_MULTI_TARGET_OPTIONS]
import { MissingArgError, UsageError, fmtInvalidEquals } from "./errors.js";

const multiTargetOptions = new Set([
  "--exclude-dirs",
  "--exclude-files",
  "--gitignore-files",
  "--zips",
]);

export type PluralGroups = {
  excludeDirs: string[];
  excludeFiles: string[];
  gitignoreFiles: string[];
  zips: string[];
};

export function extractMultiTargetOptions(argv: string[]): {
  remaining: string[];
  groups: PluralGroups;
} {
  const groups: PluralGroups = {
    excludeDirs: [],
    excludeFiles: [],
    gitignoreFiles: [],
    zips: [],
  };
  const remaining: string[] = [];
  let i = 0;
  while (i < argv.length) {
    const token = argv[i]!;
    if (token.includes("=") && token.startsWith("--")) {
      throw new UsageError(fmtInvalidEquals(token));
    }
    if (multiTargetOptions.has(token)) {
      i++;
      const targets: string[] = [];
      while (i < argv.length && !hasOptionPrefix(argv[i]!)) {
        targets.push(argv[i]!);
        i++;
      }
      if (targets.length === 0) {
        throw new MissingArgError(token);
      }
      switch (token) {
        case "--exclude-dirs":
          groups.excludeDirs.push(...targets);
          break;
        case "--exclude-files":
          groups.excludeFiles.push(...targets);
          break;
        case "--gitignore-files":
          groups.gitignoreFiles.push(...targets);
          break;
        case "--zips":
          groups.zips.push(...targets);
          break;
      }
      continue;
    }
    if (token === "--") {
      remaining.push(...argv.slice(i));
      break;
    }
    remaining.push(token);
    i++;
  }
  return { remaining, groups };
}

function hasOptionPrefix(s: string): boolean {
  return s.length > 0 && s[0] === "-";
}