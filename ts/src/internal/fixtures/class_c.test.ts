import assert from "node:assert/strict";
import { copyFile, mkdtemp, readFile, writeFile } from "node:fs/promises";
import os from "node:os";
import path from "node:path";
import { test } from "node:test";
import { newZipTreePruner } from "../../clnzip/index.js";
import { signaturesForKept, sourceComment, validateRewrittenArchive, zipEntryNames } from "../zipio/signature.js";
import { repoRoot } from "./repo_root.js";

type ManifestV1 = {
  fixtures: Array<{
    id: string;
    input: string;
    golden: string;
    prune: { exclude_dirs: string[] };
  }>;
};

const darwin = process.platform === "darwin";

// metric: class_c_fixture_parity
test("class_c_fixture_parity", { skip: !darwin }, async (t) => {
  const root = await repoRoot();
  const manifestPath = path.join(root, "testdata", "archives", "manifest.v1.json");
  const manifest = JSON.parse(await readFile(manifestPath, "utf8")) as ManifestV1;
  const archDir = path.join(root, "testdata", "archives");

  for (const fx of manifest.fixtures) {
    await t.test(fx.id, async () => {
      const inputSrc = path.join(archDir, fx.input);
      const goldenPath = path.join(archDir, fx.golden);
      const golden = await readFile(goldenPath);

      const work = await mkdtemp(path.join(os.tmpdir(), "clnzip-ts-c-"));
      const zipPath = path.join(work, fx.input);
      await copyFile(inputSrc, zipPath);

      const pruner = await newZipTreePruner({
        excludeDirs: fx.prune.exclude_dirs,
        silentReporter: true,
      });
      await pruner.pruneFiles([zipPath]);

      const got = await readFile(zipPath);
      if (got.equals(golden)) {
        return;
      }

      const wantNames = await zipEntryNames(goldenPath);
      const kept = new Set(wantNames);
      const keep = (name: string) => kept.has(name);
      const signatures = await signaturesForKept(inputSrc, keep);
      const comment = await sourceComment(inputSrc);
      await validateRewrittenArchive(zipPath, signatures, comment);

      const gotNames = await zipEntryNames(zipPath);
      assert.deepEqual(gotNames, wantNames);
    });
  }
});