// [IMPL-CLN_ZIP_PRUNER_PIPELINE_TS]
import { mkdtemp, realpath, unlink } from "node:fs/promises";
import { tmpdir } from "node:os";
import path from "node:path";
import type { Writable } from "node:stream";
import { Classifier, newClassifier } from "../classify/classifier.js";
import { newPruneError, newPruneErrorf, PruneError } from "../errors/prune.js";
import type { RuleSet } from "../gitignore/ruleset.js";
import { installArchive } from "../platform/install.js";
import { withExclusiveLock } from "../platform/lock.js";
import { validatePruneRuntime } from "../platform/runtime.js";
import { buildWithClassifier } from "../plan/rewrite.js";
import type { Reporter } from "../report/reporter.js";
import { newReporter } from "../report/reporter.js";
import { rawCopyKept } from "../zipio/rawcopy.js";
import {
  signaturesForKept,
  sourceComment,
  validateRewrittenArchive,
} from "../zipio/signature.js";
import type { ProcessEvent } from "./events.js";

export type { ProcessEvent };

export type PruneOptions = {
  excludeDirs?: string[];
  excludeFiles?: string[];
  gitignore?: RuleSet | null;
  stdout?: Writable;
  stderr?: Writable;
  showUnchanged?: boolean;
  dryRun?: boolean;
  reporter?: Reporter;
  onEvent?: (ev: ProcessEvent) => void;
};

export class ZipTreePruner {
  private classifier: Classifier;
  private showUnchanged: boolean;
  private dryRun: boolean;
  private skippedUnchanged = 0;
  private reporter: Reporter;
  private onEvent?: (ev: ProcessEvent) => void;

  constructor(
    classifier: Classifier,
    private stdout: Writable,
    private stderr: Writable,
    opts: {
      showUnchanged: boolean;
      dryRun: boolean;
      reporter: Reporter;
      onEvent?: (ev: ProcessEvent) => void;
    },
  ) {
    this.classifier = classifier;
    this.showUnchanged = opts.showUnchanged;
    this.dryRun = opts.dryRun;
    this.reporter = opts.reporter;
    this.onEvent = opts.onEvent;
  }

  classifierInstance(): Classifier {
    return this.classifier;
  }

  async pruneFiles(zipPaths: string[]): Promise<void> {
    if (zipPaths.length === 0) {
      throw newPruneError("no ZIP files supplied");
    }
    let failures = 0;
    const seen = new Set<string>();
    for (const argument of zipPaths) {
      let source: string;
      try {
        source = await normalizeSourcePath(argument);
      } catch (err) {
        failures++;
        this.reportError(argument, err as Error);
        continue;
      }
      if (seen.has(source)) {
        failures++;
        this.reportError(argument, new Error("duplicate path argument"));
        continue;
      }
      seen.add(source);
      try {
        await this.pruneFile(source, argument);
      } catch (err) {
        failures++;
        this.reportError(argument, err as Error);
      }
    }
    this.reporter.summary(
      zipPaths.length,
      failures,
      this.skippedUnchanged,
    );
    this.emit({
      type: "run_summary",
      processed: zipPaths.length,
      failed: failures,
      skippedUnchanged: this.skippedUnchanged,
      dryRun: this.dryRun,
    });
    if (failures > 0) {
      throw newPruneErrorf("%d file(s) failed", failures);
    }
  }

  private async pruneFile(
    sourcePath: string,
    displayPath: string,
  ): Promise<void> {
    const rewrite = await buildWithClassifier(sourcePath, this.classifier);
    if (!rewrite.changed) {
      if (!this.showUnchanged) {
        this.skippedUnchanged++;
        return;
      }
      this.reportRewrite(displayPath, rewrite);
      return;
    }

    if (this.dryRun) {
      this.reportRewrite(displayPath, rewrite);
      return;
    }

    await withExclusiveLock(sourcePath, async (_fh, original) => {
      const stageDir = await mkdtemp(path.join(path.dirname(sourcePath), ".archive."));
      const stagePath = path.join(stageDir, "stage.zip");
      try {
        const keep = (name: string) => !this.classifier.prune(name);
        await rawCopyKept(sourcePath, stagePath, keep);
        const comment = await sourceComment(sourcePath);
        const signatures = await signaturesForKept(sourcePath, keep);
        await validateRewrittenArchive(stagePath, signatures, comment);
        await installArchive(sourcePath, stagePath, original);
        this.reportRewrite(displayPath, rewrite);
      } finally {
        await unlink(stagePath).catch(() => undefined);
      }
    });
  }

  private reportRewrite(
    displayPath: string,
    rewrite: Awaited<ReturnType<typeof buildWithClassifier>>,
  ): void {
    if (rewrite.changed && rewrite.removedNames) {
      for (const name of rewrite.removedNames) {
        this.reporter.removed(displayPath, name);
        this.emit({
          type: "entry_removed",
          zip: displayPath,
          entry: name,
          dryRun: this.dryRun,
        });
      }
    }
    this.reporter.result(
      displayPath,
      rewrite.removed,
      rewrite.kept,
      rewrite.changed,
    );
    this.emit({
      type: "zip_result",
      zip: displayPath,
      removed: rewrite.removed,
      kept: rewrite.kept,
      changed: rewrite.changed,
      dryRun: this.dryRun,
    });
  }

  private emit(ev: ProcessEvent): void {
    this.onEvent?.(ev);
  }

  private reportError(displayPath: string, err: Error): void {
    const msg = `${err.constructor.name}: ${err.message}`;
    this.reporter.error(displayPath, msg);
    this.emit({
      type: "error",
      zip: displayPath,
      message: msg,
      dryRun: this.dryRun,
    });
  }
}

export async function newZipTreePruner(
  opts: PruneOptions,
): Promise<ZipTreePruner> {
  const runtimeErr = validatePruneRuntime();
  if (runtimeErr) {
    throw newPruneError(runtimeErr.message);
  }
  const excludeDirs = opts.excludeDirs ?? [];
  const excludeFiles = opts.excludeFiles ?? [];
  const git = opts.gitignore ?? null;
  if (
    excludeDirs.length === 0 &&
    excludeFiles.length === 0 &&
    (git === null || git.empty())
  ) {
    throw new Error("at least one exclude rule is required");
  }
  const classifier = newClassifier(excludeDirs, excludeFiles, git);
  const stdout = opts.stdout ?? process.stdout;
  const stderr = opts.stderr ?? process.stderr;
  const rep =
    opts.reporter ??
    newReporter(stdout, stderr, false, false, opts.dryRun ?? false);
  return new ZipTreePruner(classifier, stdout, stderr, {
    showUnchanged: opts.showUnchanged ?? false,
    dryRun: opts.dryRun ?? false,
    reporter: rep,
    onEvent: opts.onEvent,
  });
}

async function normalizeSourcePath(argument: string): Promise<string> {
  if (argument === "") {
    throw new Error("empty path");
  }
  if (argument.includes("\0")) {
    throw new Error("path contains a NUL byte");
  }
  const abs = path.resolve(argument);
  const dir = path.dirname(abs);
  const base = path.basename(abs);
  let realDir: string;
  try {
    realDir = await realpath(dir);
  } catch {
    return abs;
  }
  return path.join(realDir, base);
}

export function isPruneError(err: unknown): err is PruneError {
  return err instanceof PruneError;
}