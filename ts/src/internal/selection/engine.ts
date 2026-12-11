// [IMPL-CLN_ZIP_SELECTION_ENGINE_TS] [ARCH-CLN_ZIP_SELECTION_ENGINE] [REQ-CLN_ZIP_ARCHIVE_QUERY]

import { minimatch } from "minimatch";
import { open as openZip } from "yauzl";
import type { Entry } from "yauzl";
import {
  parsePattern,
  subsequenceMatch,
  suffixMatch,
} from "../classify/exclude.ts";
import type { GitignoreRuleSet } from "../gitignore/ruleset.ts";
import type { SelectionOptions } from "./options.ts";

type EntryMeta = { name: string; size: number; directory: boolean };

type CompiledRule = {
  source: string;
  kind: string;
  pattern: string;
  id: string;
};

export type EvaluationResult = {
  pruneSet: string[];
  winnerMap: Record<string, string>;
  allEntries: string[];
};

function normalizeEntry(name: string): string {
  return name.replaceAll("\\", "/").replace(/\/$/, "");
}

function directoryEntry(name: string): boolean {
  return name.replaceAll("\\", "/").endsWith("/");
}

function pathDoublestarMatch(entryName: string, pattern: string): boolean {
  const path = entryName.replaceAll("\\", "/");
  return minimatch(path, pattern, { dot: true, nocase: false });
}

function pathComponents(entryName: string): string[] {
  return entryName
    .replaceAll("\\", "/")
    .split("/")
    .filter((p) => p.length > 0);
}

export class SelectionEngine {
  private rules: CompiledRule[];

  constructor(
    private opts: SelectionOptions,
    private git: GitignoreRuleSet | null,
  ) {
    this.rules = this.compileRules();
  }

  static async evaluateArchive(
    zipPath: string,
    opts: SelectionOptions,
    git: GitignoreRuleSet | null = null,
  ): Promise<EvaluationResult> {
    const engine = new SelectionEngine(opts, git);
    return engine.evaluateArchive(zipPath);
  }

  async evaluateArchive(zipPath: string): Promise<EvaluationResult> {
    const entries = await loadEntries(zipPath);
    if (this.opts.list) {
      const names = entries.map((e) => normalizeEntry(e.name)).sort();
      return { pruneSet: [], winnerMap: {}, allEntries: names };
    }
    const { pruneSet, winnerMap } = this.evaluateEntries(entries);
    return {
      pruneSet,
      winnerMap,
      allEntries: entries.map((e) => normalizeEntry(e.name)).sort(),
    };
  }

  private compileRules(): CompiledRule[] {
    const rules: CompiledRule[] = [];
    const ordinal: Record<string, number> = {};
    const add = (source: string, kind: string, pattern: string) => {
      ordinal[source] = (ordinal[source] ?? 0) + 1;
      rules.push({
        source,
        kind,
        pattern,
        id: `${source}:${ordinal[source]}`,
      });
    };
    for (const p of this.opts.excludeDirs ?? []) add("exclude_dir", "exclude_dir", p);
    for (const p of this.opts.excludeFiles ?? []) add("exclude_file", "exclude_file", p);
    for (const p of this.opts.excludePaths ?? []) add("exclude_path", "exclude_path", p);
    for (const p of this.opts.keepDirs ?? []) add("keep_dir", "keep_dir", p);
    for (const p of this.opts.keepFiles ?? []) add("keep_file", "keep_file", p);
    for (const p of this.opts.keepPaths ?? []) add("keep_path", "keep_path", p);
    return rules;
  }

  private evaluateEntries(entries: EntryMeta[]): {
    pruneSet: string[];
    winnerMap: Record<string, string>;
  } {
    const pruneSet: string[] = [];
    const winnerMap: Record<string, string> = {};
    for (const meta of entries) {
      const name = normalizeEntry(meta.name);
      if (this.keepMatch(meta)) continue;
      let candidate = this.composeCandidate(meta);
      if (this.opts.invertMatch) candidate = !candidate;
      if (!candidate) continue;
      pruneSet.push(name);
      winnerMap[name] = this.winningExcludeId(meta);
    }
    pruneSet.sort();
    return { pruneSet, winnerMap };
  }

  private composeCandidate(meta: EntryMeta): boolean {
    const manual = this.manualPatternHit(meta);
    const git = this.gitignoreMatch(meta);
    let patternHit: boolean;
    if (this.opts.matchAll) {
      patternHit = manual && (!this.git || this.git.empty() || git);
    } else {
      patternHit = manual || git;
    }
    if (!patternHit) return false;
    if (this.opts.minSize != null || this.opts.maxSize != null) {
      if (meta.directory) return false;
      if (!manual && !git) return false;
      if (this.opts.minSize != null && meta.size < this.opts.minSize) return false;
      if (this.opts.maxSize != null && meta.size > this.opts.maxSize) return false;
    }
    return true;
  }

  private manualPatternHit(meta: EntryMeta): boolean {
    const hits: boolean[] = [];
    for (const rule of this.rules) {
      if (!isExcludeKind(rule.kind)) continue;
      hits.push(this.ruleMatches(meta, rule));
    }
    if (hits.length === 0) return false;
    return this.opts.matchAll ? hits.every(Boolean) : hits.some(Boolean);
  }

  private gitignoreMatch(meta: EntryMeta): boolean {
    return this.git?.ignored(meta.name, meta.directory) ?? false;
  }

  private keepMatch(meta: EntryMeta): boolean {
    return this.rules.some(
      (r) => r.kind.startsWith("keep_") && this.ruleMatches(meta, r),
    );
  }

  private winningExcludeId(meta: EntryMeta): string {
    for (const rule of this.rules) {
      if (!isExcludeKind(rule.kind) || !this.ruleMatches(meta, rule)) continue;
      return rule.id;
    }
    return this.gitignoreMatch(meta) ? "gitignore:1" : "";
  }

  private ruleMatches(meta: EntryMeta, rule: CompiledRule): boolean {
    switch (rule.kind) {
      case "exclude_dir":
      case "keep_dir":
        return this.dirPatternMatch(meta.name, rule.pattern);
      case "exclude_file":
      case "keep_file":
        if (meta.directory) return false;
        return this.filePatternMatch(meta.name, rule.pattern);
      case "exclude_path":
      case "keep_path":
        return this.pathRuleMatch(meta.name, rule.pattern);
      default:
        return false;
    }
  }

  private dirPatternMatch(entryName: string, pattern: string): boolean {
    const pat = parsePattern(pattern, "directory");
    const comps = pathComponents(entryName);
    return subsequenceMatch(comps, pat.components, pat.anchored);
  }

  private filePatternMatch(entryName: string, pattern: string): boolean {
    const pat = parsePattern(pattern, "file");
    const comps = pathComponents(entryName);
    return suffixMatch(comps, pat.components, pat.anchored);
  }

  private pathRuleMatch(entryName: string, pattern: string): boolean {
    if (pattern.includes("**")) {
      return pathDoublestarMatch(entryName, pattern);
    }
    const path = entryName.replaceAll("\\", "/");
    if (this.opts.ignoreCase) {
      return path.toLowerCase() === pattern.toLowerCase();
    }
    return path === pattern;
  }
}

function isExcludeKind(kind: string): boolean {
  return (
    kind === "exclude_dir" ||
    kind === "exclude_file" ||
    kind === "exclude_path"
  );
}

async function loadEntries(zipPath: string): Promise<EntryMeta[]> {
  const zipfile = await openZipPromise(zipPath);
  return new Promise((resolve, reject) => {
    const out: EntryMeta[] = [];
    zipfile.on("entry", (entry: Entry) => {
      const dir = /\/$/.test(entry.fileName);
      out.push({
        name: entry.fileName,
        size: entry.uncompressedSize,
        directory: dir || directoryEntry(entry.fileName),
      });
      zipfile.readEntry();
    });
    zipfile.on("end", () => resolve(out));
    zipfile.on("error", reject);
    zipfile.readEntry();
  });
}

function openZipPromise(path: string): Promise<import("yauzl").ZipFile> {
  return new Promise((resolve, reject) => {
    openZip(path, { lazyEntries: true }, (err, zipfile) => {
      if (err || !zipfile) {
        reject(err ?? new Error("failed to open zip"));
        return;
      }
      resolve(zipfile);
    });
  });
}