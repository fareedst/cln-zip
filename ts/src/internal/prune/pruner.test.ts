import assert from "node:assert/strict";
import { readdir, stat } from "node:fs/promises";
import path from "node:path";
import { test } from "node:test";
import { RuleSet } from "../gitignore/ruleset.js";
import { writeTestZip } from "../testutil/zip.js";
import { fileSize, zipEntryNames } from "../zipio/signature.js";
import { newZipTreePruner } from "./pruner.js";

const darwin = process.platform === "darwin";

function sort(names: string[]): string[] {
  return [...names].sort();
}

function equalStringSlice(a: string[], b: string[]): boolean {
  if (a.length !== b.length) {
    return false;
  }
  for (let i = 0; i < a.length; i++) {
    if (a[i] !== b[i]) {
      return false;
    }
  }
  return true;
}

async function zipEntries(path: string): Promise<string[]> {
  return sort(await zipEntryNames(path));
}

function buildGitignore(lines: string[]): RuleSet {
  const rs = new RuleSet();
  for (const line of lines) {
    rs.appendLine(line);
  }
  return rs;
}

async function pruneWithGitignore(
  zipPath: string,
  lines: string[],
): Promise<void> {
  const pruner = await newZipTreePruner({ gitignore: buildGitignore(lines) });
  await pruner.pruneFiles([zipPath]);
}

// [IMPL-CLN_ZIP_PRUNER_PIPELINE_TS] [ARCH-CLN_ZIP_PRUNER_PIPELINE_TS] [REQ-CLN_ZIP_PRUNE_ENTRIES] How: dedupe realpaths; per file pruneFile; summary; throw if failures.
// metric: exclude_dir_nested_path_matches_anywhere
test(
  "metric_exclude_dir_nested_path_matches_anywhere",
  { skip: !darwin },
  async () => {
    const zipPath = await writeTestZip({
      "keep.txt": "keep",
      "a/b/c/d.txt": "remove",
      "b/c/e.txt": "remove",
      "a/b/x.txt": "keep",
    });
    const chunks: string[] = [];
    const stdout = {
      write(chunk: string | Uint8Array) {
        chunks.push(String(chunk));
        return true;
      },
    } as NodeJS.WriteStream;
    const pruner = await newZipTreePruner({
      excludeDirs: ["b/c"],
      stdout,
    });
    await pruner.pruneFiles([zipPath]);
    const want = ["a/b/x.txt", "keep.txt"];
    const got = await zipEntries(zipPath);
    assert.ok(equalStringSlice(got, want));
    assert.ok(chunks.join("").includes("removed 2, kept 2"));
  },
);

// metric: exclude_dir_nested_path_root_anchor
test(
  "metric_exclude_dir_nested_path_root_anchor",
  { skip: !darwin },
  async () => {
    const zipPath = await writeTestZip({
      "a/b/c/d.txt": "keep",
      "b/c/e.txt": "remove",
      "keep.txt": "keep",
    });
    const pruner = await newZipTreePruner({ excludeDirs: ["/b/c"] });
    await pruner.pruneFiles([zipPath]);
    const want = ["a/b/c/d.txt", "keep.txt"];
    assert.ok(equalStringSlice(await zipEntries(zipPath), want));
  },
);

// metric: exclude_dir_removes_matching_components
test(
  "metric_exclude_dir_removes_matching_components",
  { skip: !darwin },
  async () => {
    const zipPath = await writeTestZip({
      "keep.txt": "keep",
      "node_modules/pkg/index.js": "remove",
      "app/node_modules/react/index.js": "remove",
      "target/classes/Main.class": "keep",
    });
    const pruner = await newZipTreePruner({ excludeDirs: ["node_modules"] });
    await pruner.pruneFiles([zipPath]);
    const want = ["keep.txt", "target/classes/Main.class"];
    assert.ok(equalStringSlice(await zipEntries(zipPath), want));
  },
);

// metric: exclude_dir_glob_removes_matching_components
test(
  "metric_exclude_dir_glob_removes_matching_components",
  { skip: !darwin },
  async () => {
    const zipPath = await writeTestZip({
      "keep.txt": "keep",
      "choreography-split-replace-123/file.txt": "remove",
      "choreography-split-replace-456/nested/file.txt": "remove",
      "choreography-keep/file.txt": "keep",
    });
    const pruner = await newZipTreePruner({
      excludeDirs: ["choreography-split-replace-*"],
    });
    await pruner.pruneFiles([zipPath]);
    const want = ["choreography-keep/file.txt", "keep.txt"];
    assert.ok(equalStringSlice(await zipEntries(zipPath), want));
  },
);

// metric: exclude_file_glob_removes_matching_leaf_files_only
test(
  "metric_exclude_file_glob_removes_matching_leaf_files_only",
  { skip: !darwin },
  async () => {
    const zipPath = await writeTestZip({
      "app-123.map": "remove",
      "nested/app-456.map": "remove",
      "app-123.map/child.txt": "keep",
      "nested/app.js": "keep",
    });
    const pruner = await newZipTreePruner({ excludeFiles: ["*.map"] });
    await pruner.pruneFiles([zipPath]);
    const want = ["app-123.map/child.txt", "nested/app.js"];
    assert.ok(equalStringSlice(await zipEntries(zipPath), want));
  },
);

// metric: exclude_file_removes_leaf_files_only
test(
  "metric_exclude_file_removes_leaf_files_only",
  { skip: !darwin },
  async () => {
    const zipPath = await writeTestZip({
      ".DS_Store": "remove",
      "nested/.DS_Store": "remove",
      ".DS_Store/child.txt": "keep",
      "nested/file.txt": "keep",
    });
    const pruner = await newZipTreePruner({ excludeFiles: [".DS_Store"] });
    await pruner.pruneFiles([zipPath]);
    const want = [".DS_Store/child.txt", "nested/file.txt"];
    assert.ok(equalStringSlice(await zipEntries(zipPath), want));
  },
);

// metric: unchanged_archive_reports_without_rewrite
test(
  "metric_unchanged_archive_reports_without_rewrite",
  { skip: !darwin },
  async () => {
    const zipPath = await writeTestZip({ "keep.txt": "keep" });
    const before = await stat(zipPath);
    const chunks: string[] = [];
    const stdout = {
      write(chunk: string | Uint8Array) {
        chunks.push(String(chunk));
        return true;
      },
    } as NodeJS.WriteStream;
    const pruner = await newZipTreePruner({
      excludeDirs: ["node_modules"],
      stdout,
      showUnchanged: true,
    });
    await pruner.pruneFiles([zipPath]);
    const after = await stat(zipPath);
    assert.equal(before.mtimeMs, after.mtimeMs);
    assert.ok(chunks.join("").includes("unchanged"));
  },
);

// metric: gitignore_map_files
test("metric_gitignore_map_files", { skip: !darwin }, async () => {
  const zipPath = await writeTestZip({
    "a/b.map": "remove",
    "a/b.js": "keep",
    "keep.txt": "keep",
  });
  await pruneWithGitignore(zipPath, ["*.map"]);
  const want = ["a/b.js", "keep.txt"];
  assert.ok(equalStringSlice(await zipEntries(zipPath), want));
});

// metric: gitignore_directory_rule
test("metric_gitignore_directory_rule", { skip: !darwin }, async () => {
  const zipPath = await writeTestZip({
    "node_modules/pkg/index.js": "remove",
    "keep.txt": "keep",
  });
  await pruneWithGitignore(zipPath, ["node_modules/"]);
  const want = ["keep.txt"];
  assert.ok(equalStringSlice(await zipEntries(zipPath), want));
});

// metric: gitignore_negation
test("metric_gitignore_negation", { skip: !darwin }, async () => {
  const zipPath = await writeTestZip({
    "important.log": "keep",
    "other.log": "remove",
    "keep.txt": "keep",
  });
  await pruneWithGitignore(zipPath, ["*.log", "!important.log"]);
  const want = ["important.log", "keep.txt"];
  assert.ok(equalStringSlice(await zipEntries(zipPath), want));
});

// metric: build_pruned_archive
test(
  "metric_build_pruned_archive",
  { skip: !darwin },
  async () => {
    const zipPath = await writeTestZip({
      "drop/me.txt": "x",
      "keep.txt": "y",
    });
    const beforeSize = await fileSize(zipPath);
    const pruner = await newZipTreePruner({ excludeDirs: ["drop"] });
    await pruner.pruneFiles([zipPath]);
    const afterSize = await fileSize(zipPath);
    assert.ok(afterSize < beforeSize);
  },
);

// [REQ-CLN_ZIP_STAGE_TEMP_CLEANUP] SC-STAGE-01 staging dir beside archive must not leak after successful prune
test(
  "metric_stage_temp_dir_removed_after_prune",
  { skip: !darwin },
  async () => {
    const zipPath = await writeTestZip({
      "drop/me.txt": "x",
      "keep.txt": "y",
    });
    const parent = path.dirname(zipPath);
    const pruner = await newZipTreePruner({ excludeDirs: ["drop"] });
    await pruner.pruneFiles([zipPath]);
    const leftovers = (await readdir(parent)).filter((name) =>
      name.startsWith(".archive."),
    );
    assert.equal(
      leftovers.length,
      0,
      `leftover staging dirs: ${leftovers.join(", ")}`,
    );
  },
);