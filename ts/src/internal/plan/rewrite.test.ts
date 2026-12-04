import assert from "node:assert/strict";
import { test } from "node:test";
import { mustNewClassifier } from "../classify/classifier.js";
import { writeTestZip } from "../testutil/zip.js";
import { buildWithClassifier } from "./rewrite.js";

// [IMPL-CLN_ZIP_ARCHIVE_PROBE_TS] [ARCH-CLN_ZIP_ARCHIVE_PROBE_TS] [REQ-CLN_ZIP_HIDE_UNCHANGED] How: lstat source; readZipMetadata; classifier.prune per name; changed false when removed count zero.
// metric: rewrite_plan_unchanged
test("rewrite_plan_unchanged", async () => {
  const zipPath = await writeTestZip({ "keep.txt": "k" });
  const classifier = mustNewClassifier(["missing"], [], null);
  const plan = await buildWithClassifier(zipPath, classifier);
  assert.ok(!plan.changed);
  assert.equal(plan.removed, 0);
  assert.equal(plan.kept, 1);
});

// metric: rewrite_plan_changed
test("rewrite_plan_changed", async () => {
  const zipPath = await writeTestZip({
    "drop/me.txt": "x",
    "keep.txt": "y",
  });
  const classifier = mustNewClassifier(["drop"], [], null);
  const plan = await buildWithClassifier(zipPath, classifier);
  assert.ok(plan.changed);
  assert.ok(plan.removedNames?.includes("drop/me.txt"));
});