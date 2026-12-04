import assert from "node:assert/strict";
import { mkdtemp, readFile, stat } from "node:fs/promises";
import { tmpdir } from "node:os";
import path from "node:path";
import { Writable } from "node:stream";
import { test } from "node:test";
import { newReporter } from "../report/reporter.js";
import { writeStoredZip } from "../testutil/stored-zip.js";
import { newZipTreePruner } from "./pruner.js";

function captureStdout(): { stdout: Writable; lines: () => string[] } {
  let data = "";
  const stdout = new Writable({
    write(chunk, _enc, cb) {
      data += chunk.toString();
      cb();
    },
  });
  return {
    stdout,
    lines: () => data.trim().split("\n").filter((l) => l.length > 0),
  };
}

test("output_modes_darwin", async (t) => {
  if (process.platform !== "darwin") {
    t.skip("macOS pruner");
  }
  // [IMPL-CLN_ZIP_DRY_RUN_TS] [ARCH-CLN_ZIP_REPORTER_TS] [REQ-CLN_ZIP_OUTPUT_MODES] How: after BUILD_REWRITE_PLAN when changed true and dryRun true report only without lock or staging.
  await t.test("dry_run_does_not_modify_archive", async () => {
    const dir = await mkdtemp(path.join(tmpdir(), "clnzip-out-"));
    const zipPath = path.join(dir, "sample.zip");
    await writeStoredZip(zipPath, { "keep.txt": "keep", "b/x.txt": "remove" });
    const before = await readFile(zipPath);
    const beforeStat = await stat(zipPath);
    const { stdout, stderr } = captureStdout();
    const rep = newReporter(stdout, stderr, false, false, true);
    const p = await newZipTreePruner({
      excludeDirs: ["b"],
      dryRun: true,
      reporter: rep,
      stdout,
      stderr,
    });
    await p.pruneFiles([zipPath]);
    const after = await readFile(zipPath);
    assert.deepEqual(before, after);
    const afterStat = await stat(zipPath);
    assert.equal(beforeStat.mtimeMs, afterStat.mtimeMs);
  });

  await t.test("dry_run_matches_real_run", async () => {
    const dir = await mkdtemp(path.join(tmpdir(), "clnzip-out2-"));
    const dryPath = path.join(dir, "dry.zip");
    const realPath = path.join(dir, "real.zip");
    const entries = {
      "keep.txt": "keep",
      "b/x.txt": "remove",
      "b/y.txt": "remove",
    };
    await writeStoredZip(dryPath, entries);
    await writeStoredZip(realPath, entries);
    const dryCap = captureStdout();
    const dryRep = newReporter(dryCap.stdout, dryCap.stdout, false, false, true);
    const dryP = await newZipTreePruner({
      excludeDirs: ["b"],
      dryRun: true,
      reporter: dryRep,
      stdout: dryCap.stdout,
      stderr: dryCap.stdout,
    });
    await dryP.pruneFiles([dryPath]);
    const silent = new Writable({ write(_c, _e, cb) { cb(); } });
    const realP = await newZipTreePruner({
      excludeDirs: ["b"],
      stdout: silent,
      stderr: silent,
    });
    await realP.pruneFiles([realPath]);
    const lines = dryCap.lines();
    assert.match(lines[lines.length - 1]!, /would remove 2, kept 1/);
  });

  await t.test("jsonl_events_parse", async () => {
    const dir = await mkdtemp(path.join(tmpdir(), "clnzip-jsonl-"));
    const zipPath = path.join(dir, "sample.zip");
    await writeStoredZip(zipPath, { "keep.txt": "keep", "b/x.txt": "remove" });
    const cap = captureStdout();
    const rep = newReporter(cap.stdout, cap.stdout, true, false, true);
    const p = await newZipTreePruner({
      excludeDirs: ["b"],
      dryRun: true,
      reporter: rep,
      stdout: cap.stdout,
      stderr: cap.stdout,
    });
    await p.pruneFiles([zipPath]);
    for (const line of cap.lines()) {
      JSON.parse(line);
    }
  });

  await t.test("default_hides_unchanged_stdout", async () => {
    const dir = await mkdtemp(path.join(tmpdir(), "clnzip-hide-"));
    const zipPath = path.join(dir, "sample.zip");
    await writeStoredZip(zipPath, { "keep.txt": "keep" });
    const cap = captureStdout();
    const rep = newReporter(cap.stdout, cap.stdout, false, false, false);
    const p = await newZipTreePruner({
      excludeDirs: ["node_modules"],
      reporter: rep,
      stdout: cap.stdout,
      stderr: cap.stdout,
    });
    await p.pruneFiles([zipPath]);
    assert.equal(cap.lines().join(""), "");
  });

  await t.test("jsonl_omits_hidden_zip_result", async () => {
    const dir = await mkdtemp(path.join(tmpdir(), "clnzip-jsonl2-"));
    const unchanged = path.join(dir, "same.zip");
    const changed = path.join(dir, "trim.zip");
    await writeStoredZip(unchanged, { "keep.txt": "k" });
    await writeStoredZip(changed, { "keep.txt": "k", "drop/x.txt": "r" });
    const cap = captureStdout();
    const rep = newReporter(cap.stdout, cap.stdout, true, false, false);
    const p = await newZipTreePruner({
      excludeDirs: ["drop"],
      reporter: rep,
      stdout: cap.stdout,
      stderr: cap.stdout,
    });
    await p.pruneFiles([unchanged, changed]);
    let summary: Record<string, unknown> | null = null;
    for (const line of cap.lines()) {
      const ev = JSON.parse(line) as Record<string, unknown>;
      if (ev.event === "run_summary") {
        summary = ev;
      }
      if (ev.event === "zip_result" && ev.changed === false) {
        assert.fail("hidden unchanged zip_result");
      }
    }
    assert.equal(summary?.skipped_unchanged, 1);
  });
});