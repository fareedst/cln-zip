// [REQ-CLN_ZIP_ARCHIVE_QUERY] parity class C vectors — SC-AQ engine subset

import assert from "node:assert/strict";
import { readFile } from "node:fs/promises";
import path from "node:path";
import { describe, it } from "node:test";
import { mustNewClassifier } from "../classify/classifier.js";
import { repoRoot } from "../fixtures/repo_root.js";
import { SelectionEngine } from "./engine.js";
import { parseArgv, UnsupportedFlagError } from "./options.js";

type VectorCase = {
  id: string;
  archive: string;
  argv: string[];
  expect: {
    list_entries?: string[];
    prune_set?: string[];
    rule_ids?: Record<string, string>;
  };
};

const ENGINE_SKIP = new Set([
  "jsonl_dry_run",
  "jsonl_find",
  "fail_on_no_match",
  "stdin_conflict",
  "quiet_verbose_conflict",
  "invalid_regex",
  "max_remove_find_vs_write",
  "csv_header",
]);

describe("archive query vectors", () => {
  it("matches fixtures/selection/vectors.json", async () => {
    const root = await repoRoot();
    const raw = await readFile(
      path.join(root, "fixtures/selection/vectors.json"),
      "utf8",
    );
    const doc = JSON.parse(raw) as { vectors: VectorCase[] };
    const archDir = path.join(root, "fixtures/archives/query");

    for (const vc of doc.vectors) {
      if (ENGINE_SKIP.has(vc.id)) {
        continue;
      }
      let opts;
      try {
        opts = parseArgv(vc.argv);
      } catch (e) {
        if (e instanceof UnsupportedFlagError) {
          continue;
        }
        throw e;
      }
      const zipPath = path.join(archDir, vc.archive);
      const res = await SelectionEngine.evaluateArchive(zipPath, opts, null);

      if (vc.expect.list_entries) {
        assert.deepEqual(
          res.allEntries,
          [...vc.expect.list_entries].sort(),
          vc.id,
        );
      }
      if (vc.expect.prune_set) {
        assert.deepEqual(res.pruneSet, [...vc.expect.prune_set].sort(), vc.id);
      }
      if (vc.expect.rule_ids) {
        for (const [entry, rid] of Object.entries(vc.expect.rule_ids)) {
          assert.equal(res.winnerMap[entry], rid, `${vc.id} ${entry}`);
        }
      }
      if (vc.id === "classifier_cli_find") {
        const c = mustNewClassifier(opts.excludeDirs ?? [], opts.excludeFiles ?? [], null);
        for (const name of res.allEntries) {
          assert.equal(
            c.prune(name),
            res.pruneSet.includes(name),
            `${vc.id} classifier ${name}`,
          );
        }
      }
    }
  });
});