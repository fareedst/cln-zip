import assert from "node:assert/strict";
import { test } from "node:test";
import { newRuleSet } from "./ruleset.js";

function buildRules(...lines: string[]) {
  const rs = newRuleSet();
  for (const line of lines) {
    rs.appendLine(line);
  }
  return rs;
}

function assertIgnored(
  rs: ReturnType<typeof buildRules>,
  entry: string,
  want: boolean,
) {
  const got = rs.ignored(entry, false);
  assert.equal(got, want, entry);
}

// [IMPL-CLN_ZIP_GITIGNORE_ENGINE_TS] [ARCH-CLN_ZIP_GITIGNORE_ENGINE_TS] [REQ-CLN_ZIP_GITIGNORE_RULES] How: pathsToCheck ladder; last matching rule wins negation.
// metric: gitignore_escaped_comment_is_a_pattern
test("gitignore_escaped_comment_is_a_pattern", () => {
  const rs = newRuleSet();
  rs.appendLine("\\#not-a-comment");
  assert.ok(!rs.ignored("not-a-comment", false));
  assert.ok(rs.ignored("#not-a-comment", false));
});

// metric: gitignore_map_files
test("gitignore_map_files", () => {
  const rs = buildRules("*.map");
  assertIgnored(rs, "a/b.map", true);
  assertIgnored(rs, "a/b.js", false);
});

// metric: gitignore_directory_rule
test("gitignore_directory_rule", () => {
  const rs = buildRules("node_modules/");
  assertIgnored(rs, "node_modules/pkg/index.js", true);
  assertIgnored(rs, "keep.txt", false);
});

// metric: gitignore_root_anchored_directory
test("gitignore_root_anchored_directory", () => {
  const rs = buildRules("/dist/");
  assertIgnored(rs, "dist/a.txt", true);
  assertIgnored(rs, "app/dist/a.txt", false);
});

// metric: gitignore_negation
test("gitignore_negation", () => {
  const rs = buildRules("*.log", "!important.log");
  assertIgnored(rs, "important.log", false);
  assertIgnored(rs, "other.log", true);
});

// metric: gitignore_negation_cannot_reinclude_under_excluded_directory
test("gitignore_negation_cannot_reinclude_under_excluded_directory", () => {
  const rs = buildRules("build/", "!build/keep.txt");
  assertIgnored(rs, "build/keep.txt", true);
  assertIgnored(rs, "build/other.txt", true);
});

// metric: gitignore_double_star_pattern
test("gitignore_double_star_pattern", () => {
  const rs = buildRules("**/cache/");
  assertIgnored(rs, "a/cache/file.txt", true);
  assertIgnored(rs, "cache/file.txt", true);
  assertIgnored(rs, "keep.txt", false);
});