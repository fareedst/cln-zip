// [IMPL-CLN_ZIP_SELECTION_ENGINE_TS] [REQ-CLN_ZIP_ARCHIVE_QUERY]

export type SelectionOptions = {
  list?: boolean;
  find?: boolean;
  dryRun?: boolean;
  explain?: boolean;
  excludeDirs?: string[];
  excludeFiles?: string[];
  excludePaths?: string[];
  keepDirs?: string[];
  keepFiles?: string[];
  keepPaths?: string[];
  invertMatch?: boolean;
  matchAll?: boolean;
  regex?: boolean;
  ignoreCase?: boolean;
  minSize?: number;
  maxSize?: number;
};

export class UnsupportedFlagError extends Error {
  constructor(flag: string) {
    super(`unsupported in engine vector argv: ${flag}`);
    this.name = "UnsupportedFlagError";
  }
}

export function parseArgv(argv: string[]): SelectionOptions {
  const o: SelectionOptions = {
    excludeDirs: [],
    excludeFiles: [],
    excludePaths: [],
    keepDirs: [],
    keepFiles: [],
    keepPaths: [],
  };
  for (let i = 0; i < argv.length; i++) {
    const tok = argv[i]!;
    switch (tok) {
      case "--list":
        o.list = true;
        break;
      case "--find":
        o.find = true;
        break;
      case "--dry-run":
        o.dryRun = true;
        break;
      case "--explain":
        o.explain = true;
        break;
      case "--invert-match":
        o.invertMatch = true;
        break;
      case "--match-all":
        o.matchAll = true;
        break;
      case "--regex":
        o.regex = true;
        break;
      case "--ignore-case":
        o.ignoreCase = true;
        break;
      case "--exclude-dir":
        o.excludeDirs!.push(argv[++i]!);
        break;
      case "--exclude-file":
        o.excludeFiles!.push(argv[++i]!);
        break;
      case "--exclude-path":
        o.excludePaths!.push(argv[++i]!);
        break;
      case "--keep-dir":
        o.keepDirs!.push(argv[++i]!);
        break;
      case "--keep-file":
        o.keepFiles!.push(argv[++i]!);
        break;
      case "--keep-path":
        o.keepPaths!.push(argv[++i]!);
        break;
      case "--min-size":
        o.minSize = parseByteSize(argv[++i]!);
        break;
      case "--max-size":
        o.maxSize = parseByteSize(argv[++i]!);
        break;
      default:
        if (tok.startsWith("-")) {
          throw new UnsupportedFlagError(tok);
        }
    }
  }
  return o;
}

function parseByteSize(raw: string): number {
  const s = raw.trim().toLowerCase();
  const m = /^(\d+)([kmg])?$/.exec(s);
  if (!m) {
    throw new Error(`invalid size: ${raw}`);
  }
  let n = Number(m[1]);
  const suf = m[2];
  if (suf === "k") n *= 1_000;
  if (suf === "m") n *= 1_000_000;
  if (suf === "g") n *= 1_000_000_000;
  return n;
}