// [IMPL-CLN_ZIP_SELECTION_PIPELINE_TS] [REQ-CLN_ZIP_ARCHIVE_QUERY]

import type { Reporter } from "../report/reporter.ts";
import type { RuleSet } from "../gitignore/ruleset.ts";
import { SelectionEngine } from "./engine.ts";
import type { SelectionOptions } from "./options.ts";

export async function runInspect(
  zipPaths: string[],
  opts: SelectionOptions,
  git: RuleSet | null,
  rep: Reporter,
): Promise<number> {
  let failures = 0;
  for (const zip of zipPaths) {
    try {
      const res = await SelectionEngine.evaluateArchive(zip, opts, git);
      if (opts.list) {
        for (const name of res.allEntries) {
          rep.matched(zip, name, "", true);
        }
        continue;
      }
      for (const name of res.pruneSet) {
        const rid = opts.explain ? res.winnerMap[name] ?? "" : "";
        if (opts.dryRun) {
          rep.removed(zip, name, rid);
        } else if (opts.find) {
          rep.matched(zip, name, rid, false);
        }
      }
    } catch (err) {
      failures++;
      rep.error(zip, `${(err as Error).constructor.name}: ${(err as Error).message}`);
    }
  }
  rep.summary(zipPaths.length, failures, 0);
  return failures > 0 ? 1 : 0;
}

export function usesSelectionPipeline(cfg: {
  list?: boolean;
  find?: boolean;
  dryRun?: boolean;
  explain?: boolean;
  excludePaths?: string[];
  keepPaths?: string[];
  invertMatch?: boolean;
}): boolean {
  if (cfg.list || cfg.find || cfg.dryRun || cfg.explain) return true;
  return (
    (cfg.excludePaths?.length ?? 0) > 0 ||
    (cfg.keepPaths?.length ?? 0) > 0 ||
    !!cfg.invertMatch
  );
}