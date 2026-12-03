// [REQ-CLN_ZIP_TS_SPINE] [ARCH-CLN_ZIP_LIBRARY_LAYOUT_TS]
// metric: ts_scaffold_package_contract
import assert from "node:assert/strict";
import { existsSync, readFileSync } from "node:fs";
import path from "node:path";
import { fileURLToPath } from "node:url";
import { test } from "node:test";

const tsRoot = path.join(path.dirname(fileURLToPath(import.meta.url)), "..");
const srcRoot = path.join(tsRoot, "src");
const repoRoot = path.join(tsRoot, "..");

test("ts_scaffold_package_contract", () => {
  const pkg = JSON.parse(
    readFileSync(path.join(tsRoot, "package.json"), "utf8"),
  ) as {
    name: string;
    type: string;
    engines?: { node?: string };
    scripts?: { test?: string; typecheck?: string };
    bin?: Record<string, string>;
  };
  assert.equal(pkg.name, "@fareedst/cln-zip-ts");
  assert.equal(pkg.type, "module");
  assert.match(pkg.engines?.node ?? "", /20/);
  assert.match(pkg.scripts?.test ?? "", /tsx --test/);
  assert.equal(pkg.scripts?.typecheck, "tsc -b");
  assert.equal(
    pkg.bin?.["cln-zip-ts"],
    "./dist/cmd/clnzip/cli.js",
  );
  assert.ok(
    existsSync(path.join(repoRoot, "scripts", "verify-spines.sh")),
    "verify-spines.sh",
  );
});

// metric: ts_import_firewall_dirs
test("ts_import_firewall_dirs", () => {
  const dirs = [
    "cmd/clnzip",
    "clnzip",
    "internal/classify",
    "internal/gitignore",
    "internal/plan",
    "internal/prune",
    "internal/cli",
    "internal/report",
    "internal/platform",
    "internal/zipio",
  ];
  for (const dir of dirs) {
    assert.ok(existsSync(path.join(srcRoot, dir)), dir);
  }
});