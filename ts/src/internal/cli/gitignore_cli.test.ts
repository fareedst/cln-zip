import assert from "node:assert/strict";
import { mkdtemp, writeFile } from "node:fs/promises";
import { tmpdir } from "node:os";
import path from "node:path";
import { Writable } from "node:stream";
import { test } from "node:test";
import { newZipTreePruner } from "../prune/pruner.js";
import { zipEntryNames } from "../zipio/signature.js";
import { writeStoredZip } from "../testutil/stored-zip.js";
import { parseArgv } from "./parse.js";

function silentWriters(): { stdout: Writable; stderr: Writable } {
  return {
    stdout: new Writable({ write(_c, _e, cb) { cb(); } }),
    stderr: new Writable({ write(_c, _e, cb) { cb(); } }),
  };
}

// metric: gitignore_files_plural_loads_each_file
test("gitignore_files_plural_loads_each_file", async () => {
  const dir = await mkdtemp(path.join(tmpdir(), "clnzip-git-"));
  const g1 = path.join(dir, "g1");
  const g2 = path.join(dir, "g2");
  await writeFile(g1, "*.map\n", "utf8");
  await writeFile(g2, "*.log\n", "utf8");
  const { stdout, stderr } = silentWriters();
  const cfg = parseArgv(
    ["x.zip", "--gitignore-files", g1, g2],
    null,
    stdout,
    stderr,
  );
  assert.ok(cfg.gitignore?.ignored("a/b.map", false));
  assert.ok(cfg.gitignore?.ignored("c.log", false));
});

// metric: plural_options_end_to_end_prune
test("plural_options_end_to_end_prune", async (t) => {
  if (process.platform !== "darwin") {
    t.skip("macOS pruner");
  }
  const dir = await mkdtemp(path.join(tmpdir(), "clnzip-e2e-"));
  const zipPath = path.join(dir, "sample.zip");
  await writeStoredZip(zipPath, {
    "node_modules/pkg/index.js": "remove",
    "keep.txt": "keep",
  });
  const { stdout, stderr } = silentWriters();
  const cfg = parseArgv(
    ["--exclude-dirs", "node_modules", "--zips", zipPath],
    null,
    stdout,
    stderr,
  );
  const p = await newZipTreePruner({
    excludeDirs: cfg.excludeDirs,
    stdout,
    stderr,
  });
  await p.pruneFiles(cfg.zipPaths);
  const names = await zipEntryNames(zipPath);
  assert.equal(names.length, 1);
  assert.equal(names[0], "keep.txt");
});