// [IMPL-CLN_ZIP_LIBRARY_LOAD_TS] [ARCH-CLN_ZIP_LIBRARY_LAYOUT_TS] [REQ-CLN_ZIP_LIBRARY_API]
import type { Writable } from "node:stream";
import type { EntryDecision, Classifier } from "../internal/classify/classifier.js";
import {
  newClassifier,
  mustNewClassifier,
} from "../internal/classify/classifier.js";
import type { RuleSet } from "../internal/gitignore/ruleset.js";
import { newRuleSet } from "../internal/gitignore/ruleset.js";
import type { PlanResult } from "../internal/plan/rewrite.js";
import { buildWithClassifier } from "../internal/plan/rewrite.js";
import type { ProcessEvent } from "../internal/prune/events.js";
import {
  ZipTreePruner as InnerZipTreePruner,
  newZipTreePruner as createInnerPruner,
} from "../internal/prune/pruner.js";
import { silentReporter } from "../internal/report/silent.js";

export type { EntryDecision, PlanResult, ProcessEvent, RuleSet as GitignoreRuleSet };

export type EntryClassifier = Classifier;

export type PrunerConfig = {
  excludeDirs?: string[];
  excludeFiles?: string[];
  gitignore?: RuleSet | null;
  stdout?: Writable;
  stderr?: Writable;
  showUnchanged?: boolean;
  dryRun?: boolean;
  silentReporter?: boolean;
  onEvent?: (ev: ProcessEvent) => void;
};

export function newGitignoreRuleSet(): RuleSet {
  return newRuleSet();
}

export { newClassifier, mustNewClassifier };

export async function buildRewritePlan(
  sourcePath: string,
  classifier: Classifier,
): Promise<PlanResult> {
  return buildWithClassifier(sourcePath, classifier);
}

export async function newZipTreePruner(
  cfg: PrunerConfig,
): Promise<PublicZipTreePruner> {
  const opts = {
    excludeDirs: cfg.excludeDirs,
    excludeFiles: cfg.excludeFiles,
    gitignore: cfg.gitignore,
    stdout: cfg.stdout,
    stderr: cfg.stderr,
    showUnchanged: cfg.showUnchanged,
    dryRun: cfg.dryRun,
    onEvent: cfg.onEvent,
    reporter: cfg.silentReporter ? silentReporter() : undefined,
  };
  const inner = await createInnerPruner(opts);
  return new PublicZipTreePruner(inner);
}

class PublicZipTreePruner {
  private inner: InnerZipTreePruner;

  constructor(inner: InnerZipTreePruner) {
    this.inner = inner;
  }

  async pruneFiles(zipPaths: string[]): Promise<void> {
    return this.inner.pruneFiles(zipPaths);
  }

  classifier(): Classifier {
    return this.inner.classifierInstance();
  }
}

export { PublicZipTreePruner as ZipTreePruner };