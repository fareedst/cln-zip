import assert from "node:assert/strict";
import { Writable } from "node:stream";
import { test } from "node:test";
import { colorEnabled } from "../report/reporter.js";
import { parseArgv } from "./parse.js";
import { ttyWriter, writeHelp } from "./help.js";

function buffers(): {
  stdout: Writable;
  stderr: Writable;
  outText: () => string;
} {
  let out = "";
  const stdout = new Writable({
    write(chunk, _enc, cb) {
      out += chunk.toString();
      cb();
    },
  });
  const stderr = new Writable({
    write(_chunk, _enc, cb) {
      cb();
    },
  });
  return { stdout, stderr, outText: () => out };
}

// metric: parse_cli_requires_excludes
test("parse_cli_requires_excludes", () => {
  const { stdout, stderr } = buffers();
  assert.throws(
    () => parseArgv(["sample.zip"], null, stdout, stderr),
    /at least one exclude rule/,
  );
});

// metric: parse_cli_requires_zip_paths
test("parse_cli_requires_zip_paths", () => {
  const { stdout, stderr } = buffers();
  assert.throws(
    () => parseArgv(["--exclude-dir", "node_modules"], null, stdout, stderr),
    /at least one ZIP file/,
  );
});

// [IMPL-CLN_ZIP_ARGV_PRESCAN_TS] [ARCH-CLN_ZIP_ARGV_PRESCAN_TS] [REQ-CLN_ZIP_MULTI_TARGET_OPTIONS] How: scan argv; plural flag consumes targets until next option or --.
// metric: plural_exclude_dirs_expands_to_singular
test("plural_exclude_dirs_expands_to_singular", () => {
  const { stdout, stderr } = buffers();
  const cfg = parseArgv(
    ["x.zip", "--exclude-dirs", "a", "b", "c"],
    null,
    stdout,
    stderr,
  );
  assert.equal(cfg.excludeDirs.length, 3);
  assert.equal(cfg.zipPaths[0], "x.zip");
});

// metric: plural_group_ends_at_next_option
test("plural_group_ends_at_next_option", () => {
  const { stdout, stderr } = buffers();
  const cfg = parseArgv(
    ["x.zip", "--exclude-dirs", "a", "b", "--exclude-file", "f"],
    null,
    stdout,
    stderr,
  );
  assert.equal(cfg.excludeDirs.length, 2);
  assert.equal(cfg.excludeFiles.length, 1);
});

// metric: zips_option_collects_archives
test("zips_option_collects_archives", () => {
  const { stdout, stderr } = buffers();
  const cfg = parseArgv(
    ["x.zip", "--exclude-file", "f", "--zips", "a.zip", "b.zip"],
    null,
    stdout,
    stderr,
  );
  assert.deepEqual(cfg.zipPaths, ["x.zip", "a.zip", "b.zip"]);
});

// metric: plural_option_without_targets_raises
test("plural_option_without_targets_raises", () => {
  const { stdout, stderr } = buffers();
  assert.throws(() =>
    parseArgv(
      ["--exclude-dirs", "--exclude-file", "f", "x.zip"],
      null,
      stdout,
      stderr,
    ),
  );
  assert.throws(() =>
    parseArgv(
      ["x.zip", "--exclude-files", "f", "--exclude-dirs"],
      null,
      stdout,
      stderr,
    ),
  );
});

// metric: equals_form_is_rejected
test("equals_form_is_rejected", () => {
  const { stdout, stderr } = buffers();
  assert.throws(() =>
    parseArgv(["--exclude-dirs=a", "x.zip"], null, stdout, stderr),
  );
});

// metric: bare_double_dash_ends_plural_group
test("bare_double_dash_ends_plural_group", () => {
  const { stdout, stderr } = buffers();
  const cfg = parseArgv(
    ["--exclude-dirs", "a", "--", "x.zip"],
    null,
    stdout,
    stderr,
  );
  assert.equal(cfg.excludeDirs.length, 1);
  assert.equal(cfg.zipPaths[0], "x.zip");
});

// metric: parse_cli_show_unchanged_flag
test("parse_cli_show_unchanged_flag", () => {
  const { stdout, stderr } = buffers();
  const cfg = parseArgv(
    ["--exclude-dir", "node_modules", "--show-unchanged", "sample.zip"],
    null,
    stdout,
    stderr,
  );
  assert.ok(cfg.showUnchanged);
});

// metric: color_tty_gating
test("color_tty_gating", () => {
  const prev = process.env.NO_COLOR;
  try {
    delete process.env.NO_COLOR;
    const tty = ttyWriter(
      new Writable({
        write(_c, _e, cb) {
          cb();
        },
      }),
    );
    assert.ok(colorEnabled(tty, false));
    assert.ok(!colorEnabled(new Writable({ write(_c, _e, cb) { cb(); } }), false));
    assert.ok(!colorEnabled(tty, true));
    process.env.NO_COLOR = "1";
    assert.ok(!colorEnabled(tty, false));
    process.env.NO_COLOR = "";
    assert.ok(colorEnabled(tty, false));
  } finally {
    if (prev === undefined) {
      delete process.env.NO_COLOR;
    } else {
      process.env.NO_COLOR = prev;
    }
  }
});

// metric: help_color
test("help_color", () => {
  const prev = process.env.NO_COLOR;
  try {
    delete process.env.NO_COLOR;
    const plain = buffers();
    writeHelp(plain.stdout, false, false);
    assert.ok(!plain.outText().includes("\x1b["));
    let colored = "";
    const coloredOut = ttyWriter(
      new Writable({
        write(chunk, _enc, cb) {
          colored += chunk.toString();
          cb();
        },
      }),
    );
    writeHelp(coloredOut, false, false);
    assert.ok(colored.includes("\x1b["));
  } finally {
    if (prev === undefined) {
      delete process.env.NO_COLOR;
    } else {
      process.env.NO_COLOR = prev;
    }
  }
});