// [IMPL-CLN_ZIP_CLI_TS] [REQ-CLN_ZIP_MULTI_TARGET_OPTIONS]
import type { Writable } from "node:stream";
import { loadRules } from "../gitignore/load.js";
import type { RuleSet } from "../gitignore/ruleset.js";
import { newReporter } from "../report/reporter.js";
import { MissingArgError, UsageError, fmtInvalidEquals } from "./errors.js";
import { extractMultiTargetOptions } from "./prescan.js";

const multiTargetKeys = [
  "--exclude-dirs",
  "--exclude-files",
  "--gitignore-files",
  "--zips",
];

export type CliConfig = {
  excludeDirs: string[];
  excludeFiles: string[];
  zipPaths: string[];
  gitignore: RuleSet | null;
  gitMode: boolean;
  gitignoreFiles: string[];
  gitignoreStdin: boolean;
  dryRun: boolean;
  jsonl: boolean;
  noColor: boolean;
  showUnchanged: boolean;
  stdout: Writable;
  stderr: Writable;
  stdin: string | null;
  help: boolean;
  examples: boolean;
  list: boolean;
  find: boolean;
  explain: boolean;
  excludePaths: string[];
  keepPaths: string[];
  invertMatch: boolean;
};

export function parseArgv(
  argv: string[],
  stdin: string | null,
  stdout: Writable,
  stderr: Writable,
): CliConfig {
  for (const arg of argv) {
    if (arg.includes("=") && arg.startsWith("--")) {
      for (const key of multiTargetKeys) {
        if (arg.startsWith(`${key}=`)) {
          throw new UsageError(fmtInvalidEquals(arg));
        }
      }
    }
  }

  const { remaining, groups } = extractMultiTargetOptions(argv);

  const cfg: CliConfig = {
    excludeDirs: [...groups.excludeDirs],
    excludeFiles: [...groups.excludeFiles],
    zipPaths: [],
    gitignore: null,
    gitMode: false,
    gitignoreFiles: [...groups.gitignoreFiles],
    gitignoreStdin: false,
    dryRun: false,
    jsonl: false,
    noColor: false,
    showUnchanged: false,
    stdout,
    stderr,
    stdin,
    help: false,
    examples: false,
    list: false,
    find: false,
    explain: false,
    excludePaths: [],
    keepPaths: [],
    invertMatch: false,
  };

  const zipPositional = parseSingularFlags(remaining, cfg);
  cfg.zipPaths.push(...zipPositional, ...groups.zips);

  if (cfg.help || cfg.examples) {
    return cfg;
  }

  const rep = newReporter(cfg.stdout, cfg.stderr, cfg.jsonl, false, cfg.dryRun);
  const cwd = process.cwd();
  const rules = loadRules(
    cfg.gitMode,
    cfg.gitignoreFiles,
    cfg.gitignoreStdin,
    cfg.stdin,
    cwd,
    rep,
  );
  if (rules !== null && !rules.empty()) {
    cfg.gitignore = rules;
  }

  const hasManual =
    cfg.excludeDirs.length > 0 ||
    cfg.excludeFiles.length > 0 ||
    cfg.excludePaths.length > 0;
  const hasGit = cfg.gitignore !== null && !cfg.gitignore.empty();
  if (!cfg.list && !hasManual && !hasGit) {
    throw new UsageError("at least one exclude rule is required");
  }
  if (cfg.zipPaths.length === 0) {
    throw new UsageError("at least one ZIP file is required");
  }
  return cfg;
}

function parseSingularFlags(argv: string[], cfg: CliConfig): string[] {
  const zips: string[] = [];
  const needValue = (i: number, opt: string): string => {
    if (i + 1 >= argv.length) {
      throw new MissingArgError(opt);
    }
    return argv[i + 1]!;
  };
  for (let i = 0; i < argv.length; i++) {
    const tok = argv[i]!;
    if (tok === "--") {
      zips.push(...argv.slice(i + 1));
      break;
    }
    if (!tok.startsWith("-")) {
      zips.push(tok);
      continue;
    }
    switch (tok) {
      case "--git-mode":
        cfg.gitMode = true;
        break;
      case "--gitignore-stdin":
        cfg.gitignoreStdin = true;
        break;
      case "--gitignore": {
        const v = needValue(i, tok);
        cfg.gitignoreFiles.push(v);
        i++;
        break;
      }
      case "--exclude-dir": {
        const v = needValue(i, tok);
        cfg.excludeDirs.push(v);
        i++;
        break;
      }
      case "--exclude-file": {
        const v = needValue(i, tok);
        cfg.excludeFiles.push(v);
        i++;
        break;
      }
      case "--list":
        cfg.list = true;
        break;
      case "--find":
        cfg.find = true;
        break;
      case "--explain":
        cfg.explain = true;
        break;
      case "--exclude-path": {
        const v = needValue(i, tok);
        cfg.excludePaths.push(v);
        i++;
        break;
      }
      case "--keep-path": {
        const v = needValue(i, tok);
        cfg.keepPaths.push(v);
        i++;
        break;
      }
      case "--invert-match":
        cfg.invertMatch = true;
        break;
      case "--examples":
        cfg.examples = true;
        break;
      case "--dry-run":
        cfg.dryRun = true;
        break;
      case "--jsonl":
        cfg.jsonl = true;
        break;
      case "--no-color":
        cfg.noColor = true;
        break;
      case "--show-unchanged":
        cfg.showUnchanged = true;
        break;
      case "-h":
      case "--help":
        cfg.help = true;
        break;
      default:
        throw new UsageError(`invalid option ${tok}`);
    }
  }
  return zips;
}