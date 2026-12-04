import assert from "node:assert/strict";
import { test } from "node:test";
import { newRuleSet } from "../gitignore/ruleset.js";
import { writeTestZip } from "../testutil/zip.js";
import { mustNewClassifier, newClassifier } from "./classifier.js";

function buildGitignore(...lines: string[]) {
  const rs = newRuleSet();
  for (const line of lines) {
    rs.appendLine(line);
  }
  return rs;
}

// [IMPL-CLN_ZIP_ENTRY_CLASSIFIER_TS] [ARCH-CLN_ZIP_ARCHIVE_PROBE_TS] [REQ-CLN_ZIP_EXCLUDE_PATTERN_SEMANTICS] How: manual exclude-dirs subsequence, exclude-files suffix, then gitignore evaluator.
// metric: classifier_dir_nested_anywhere
test("classifier_dir_nested_anywhere", () => {
  const c = mustNewClassifier(["b/c"], [], null);
  assert.ok(c.prune("a/b/c/d.txt"));
  assert.ok(!c.prune("a/b/x.txt"));
});

// metric: classifier_dir_root_anchor
test("classifier_dir_root_anchor", () => {
  const c = mustNewClassifier(["/b/c"], [], null);
  assert.ok(!c.prune("a/b/c/d.txt"));
  assert.ok(c.prune("b/c/e.txt"));
});

// metric: entry_decision_data_define
test("entry_decision_data_define", async () => {
  const zipPath = await writeTestZip({
    "a/b/c/d.txt": "x",
    "keep.txt": "y",
  });
  const c = mustNewClassifier(["b/c"], [], null);
  const decisions = await c.eachDecision(zipPath);
  const pruned = decisions.find((d) => d.entry === "a/b/c/d.txt");
  assert.ok(pruned);
  assert.equal(pruned.decision, "prune");
});

// metric: exclude_dir_nested_path_matches_anywhere
test("exclude_dir_nested_path_matches_anywhere", () => {
  const c = mustNewClassifier(["b/c"], [], null);
  const cases: Record<string, boolean> = {
    "a/b/c/d.txt": true,
    "b/c/e.txt": true,
    "a/b/x.txt": false,
    "keep.txt": false,
  };
  for (const [entry, want] of Object.entries(cases)) {
    assert.equal(c.prune(entry), want, entry);
  }
});

// metric: exclude_dir_nested_path_root_anchor
test("exclude_dir_nested_path_root_anchor", () => {
  const c = mustNewClassifier(["/b/c"], [], null);
  assert.ok(!c.prune("a/b/c/d.txt"));
  assert.ok(c.prune("b/c/e.txt"));
});

// metric: exclude_file_nested_path_matches_anywhere
test("exclude_file_nested_path_matches_anywhere", () => {
  const c = mustNewClassifier([], ["foo/bar.txt"], null);
  assert.ok(c.prune("a/foo/bar.txt"));
  assert.ok(c.prune("foo/bar.txt"));
  assert.ok(!c.prune("foo/bar/baz.txt"));
});

// metric: exclude_file_nested_path_root_anchor
test("exclude_file_nested_path_root_anchor", () => {
  const c = mustNewClassifier([], ["/foo/bar.txt"], null);
  assert.ok(!c.prune("a/foo/bar.txt"));
  assert.ok(c.prune("foo/bar.txt"));
});

// metric: invalid_exclude_patterns_are_rejected
test("invalid_exclude_patterns_are_rejected", () => {
  for (const p of [".", "..", "a//b", "/"]) {
    assert.throws(() => newClassifier([p], [], null));
  }
  assert.throws(() => newClassifier([], ["a//b"], null));
});

// metric: nested_exclude_patterns_are_accepted
test("nested_exclude_patterns_are_accepted", () => {
  assert.doesNotThrow(() =>
    newClassifier(["playwright/.cache"], [], null),
  );
  assert.doesNotThrow(() => newClassifier([], ["foo/bar.txt"], null));
});

// metric: gitignore_merges_with_manual_excludes
test("gitignore_merges_with_manual_excludes", () => {
  const c = mustNewClassifier(
    ["temp"],
    [],
    buildGitignore("node_modules/"),
  );
  assert.ok(c.prune("node_modules/a.js"));
  assert.ok(c.prune("temp/a.txt"));
  assert.ok(!c.prune("keep.txt"));
});