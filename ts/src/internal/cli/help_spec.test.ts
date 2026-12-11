// [REQ-CLN_ZIP_ARCHIVE_QUERY] SC-AQ-08

import assert from "node:assert/strict";
import { createHash } from "node:crypto";
import { readFile } from "node:fs/promises";
import path from "node:path";
import { describe, it } from "node:test";
import { repoRoot } from "../fixtures/repo_root.ts";
import {
  embeddedHelpSpecBytes,
  loadHelpSpec,
  writeExamplesCatalog,
} from "./helpspec.ts";

describe("help-spec embed", () => {
  it("matches repo fixture bytes", async () => {
    const root = await repoRoot();
    const canonical = await readFile(
      path.join(root, "fixtures/cli/help-spec.yaml"),
    );
    const embed = embeddedHelpSpecBytes();
    const a = createHash("sha256").update(canonical).digest("hex");
    const b = createHash("sha256").update(embed).digest("hex");
    assert.equal(a, b, "ts help-spec.yaml is stale; copy from fixtures/cli/");
  });

  it("lists ci example ids in --examples catalog", () => {
    const spec = loadHelpSpec();
    const ci = spec.examples.filter((e) => e.ci).map((e) => e.id);
    assert.ok(ci.length > 0);
    let out = "";
    writeExamplesCatalog((s) => {
      out += s;
    }, spec);
    for (const id of ci) {
      assert.ok(out.includes(id), id);
    }
  });
});