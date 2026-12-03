// [IMPL-CLN_ZIP_ENTRY_CLASSIFIER_TS] [ARCH-CLN_ZIP_ARCHIVE_PROBE_TS]
import { open as openZip } from "yauzl";
import type { RuleSet } from "../gitignore/ruleset.js";
import {
  directoryEntry,
  normalizePatterns,
  normalizedComponents,
  subsequenceMatch,
  suffixMatch,
  type ExcludePattern,
} from "./exclude.js";

export type Decision = "keep" | "prune";

export type EntryDecision = { entry: string; decision: Decision };

export type GitignoreEvaluator = {
  ignored(entryName: string, directory: boolean): boolean;
};

export class Classifier {
  private excludeDirs: ExcludePattern[];
  private excludeFiles: ExcludePattern[];
  private gitignore: GitignoreEvaluator | null;

  constructor(
    excludeDirs: ExcludePattern[],
    excludeFiles: ExcludePattern[],
    git: GitignoreEvaluator | null,
  ) {
    this.excludeDirs = excludeDirs;
    this.excludeFiles = excludeFiles;
    this.gitignore = git;
  }

  prune(entryName: string): boolean {
    const components = normalizedComponents(entryName);
    let manualDir = false;
    for (const pattern of this.excludeDirs) {
      if (
        subsequenceMatch(components, pattern.components, pattern.anchored)
      ) {
        manualDir = true;
        break;
      }
    }
    let manualFile = false;
    if (!directoryEntry(entryName)) {
      for (const pattern of this.excludeFiles) {
        if (suffixMatch(components, pattern.components, pattern.anchored)) {
          manualFile = true;
          break;
        }
      }
    }
    let gitMatch = false;
    if (this.gitignore !== null) {
      gitMatch = this.gitignore.ignored(
        entryName,
        directoryEntry(entryName),
      );
    }
    return manualDir || manualFile || gitMatch;
  }

  async eachDecision(zipPath: string): Promise<EntryDecision[]> {
    const zipfile = await openZipPromise(zipPath);
    try {
      const entries = await readZipEntryNames(zipfile);
      const out: EntryDecision[] = [];
      for (const name of entries) {
        const decision: Decision = this.prune(name) ? "prune" : "keep";
        out.push({ entry: name, decision });
      }
      return out;
    } finally {
      zipfile.close();
    }
  }
}

export function newClassifier(
  excludeDirs: string[],
  excludeFiles: string[],
  git: RuleSet | null,
): Classifier {
  const dirPatterns = normalizePatterns(excludeDirs, "directory");
  const filePatterns = normalizePatterns(excludeFiles, "file");
  let gi: GitignoreEvaluator | null = null;
  if (git !== null && !git.empty()) {
    gi = git;
  }
  return new Classifier(dirPatterns, filePatterns, gi);
}

export function mustNewClassifier(
  excludeDirs: string[],
  excludeFiles: string[],
  git: RuleSet | null,
): Classifier {
  return newClassifier(excludeDirs, excludeFiles, git);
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

function readZipEntryNames(zipfile: import("yauzl").ZipFile): Promise<string[]> {
  return new Promise((resolve, reject) => {
    const names: string[] = [];
    zipfile.on("entry", (entry) => {
      if (/\/$/.test(entry.fileName)) {
        names.push(entry.fileName);
      } else {
        names.push(entry.fileName);
      }
      zipfile.readEntry();
    });
    zipfile.on("end", () => resolve(names));
    zipfile.on("error", reject);
    zipfile.readEntry();
  });
}