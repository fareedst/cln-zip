import assert from "node:assert/strict";
import { mkdtemp } from "node:fs/promises";
import { tmpdir } from "node:os";
import path from "node:path";
import { Writable } from "node:stream";
import { test } from "node:test";
import { writeStoredZip } from "../internal/testutil/stored-zip.js";
import {
  buildRewritePlan,
  newClassifier,
  newZipTreePruner,
  type EntryClassifier,
  type GitignoreRuleSet,
  type PlanResult,
  type ProcessEvent,
  ZipTreePruner,
  type EntryDecision,
} from "./index.js";

// [IMPL-CLN_ZIP_LIBRARY_LOAD_TS] [ARCH-CLN_ZIP_LIBRARY_LAYOUT_TS] [REQ-CLN_ZIP_LIBRARY_API] How: map PrunerConfig to internal newZipTreePruner; optional silentReporter.
// metric: public_library_exports
test("public_library_exports", () => {
  const _p: ZipTreePruner | null = null;
  const _c: EntryClassifier | null = null;
  const _g: GitignoreRuleSet | null = null;
  const _pl: PlanResult | null = null;
  const _ev: ProcessEvent = { type: "zip_result" };
  const _ed: EntryDecision = { entry: "a", decision: "keep" };
  assert.equal(_p, null);
  assert.equal(_c, null);
  assert.equal(_g, null);
  assert.equal(_pl, null);
  assert.equal(_ev.type, "zip_result");
  assert.equal(_ed.decision, "keep");
});

// metric: public_library_modules
test("public_library_modules", async () => {
  const clf = newClassifier(["b/c"], [], null);
  const dir = await mkdtemp(path.join(tmpdir(), "clnzip-lib-"));
  const zipPath = path.join(dir, "sample.zip");
  await writeStoredZip(zipPath, { "keep.txt": "k" });
  await buildRewritePlan(zipPath, clf);
  const decisions = await clf.eachDecision(zipPath);
  assert.ok(decisions.length > 0);
});

// [IMPL-CLN_ZIP_PROCESS_HOOKS_TS] [ARCH-CLN_ZIP_PROCESS_HOOKS_TS] [REQ-CLN_ZIP_LIBRARY_API] How: ZipTreePruner emit calls optional onEvent with typed payload.
// metric: hooks_receive_zip_result_without_reporter
test("hooks_receive_zip_result_without_reporter", async (t) => {
  if (process.platform !== "darwin") {
    t.skip("macOS pruner");
  }
  const dir = await mkdtemp(path.join(tmpdir(), "clnzip-hooks-"));
  const zipPath = path.join(dir, "sample.zip");
  await writeStoredZip(zipPath, { "drop/x.txt": "x", "keep.txt": "y" });
  const results: ProcessEvent[] = [];
  const p = await newZipTreePruner({
    excludeDirs: ["drop"],
    silentReporter: true,
    onEvent: (ev) => {
      if (ev.type === "zip_result") {
        results.push(ev);
      }
    },
  });
  await p.pruneFiles([zipPath]);
  assert.equal(results.length, 1);
  assert.ok(results[0]?.changed);
});

// metric: hooks_entry_removed_dry_run
test("hooks_entry_removed_dry_run", async (t) => {
  if (process.platform !== "darwin") {
    t.skip("macOS pruner");
  }
  const dir = await mkdtemp(path.join(tmpdir(), "clnzip-hooks-dry-"));
  const zipPath = path.join(dir, "sample.zip");
  await writeStoredZip(zipPath, { "a/b/c/d.txt": "x", "keep.txt": "y" });
  const removed: string[] = [];
  let out = "";
  const stdout = new Writable({
    write(chunk, _enc, cb) {
      out += chunk.toString();
      cb();
    },
  });
  const p = await newZipTreePruner({
    excludeDirs: ["b/c"],
    dryRun: true,
    stdout,
    onEvent: (ev) => {
      if (ev.type === "entry_removed" && ev.entry) {
        removed.push(ev.entry);
      }
    },
  });
  await p.pruneFiles([zipPath]);
  assert.equal(removed.length, 1);
  assert.equal(removed[0], "a/b/c/d.txt");
  assert.match(out, /would remove/);
});