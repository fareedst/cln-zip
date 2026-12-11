// [REQ-CLN_ZIP_STAGE_TEMP_CLEANUP] SC-STAGE-02 staging GC when run callback throws.
import assert from "node:assert/strict";
import { writeFile } from "node:fs/promises";
import { readdir } from "node:fs/promises";
import path from "node:path";
import { test } from "node:test";
import { writeTestZip } from "../testutil/zip.js";
import { withCoLocatedArchiveStage } from "./stage.js";

const darwin = process.platform === "darwin";

test(
  "metric_stage_temp_dir_removed_after_validate_failure",
  { skip: !darwin },
  async () => {
    const zipPath = await writeTestZip({ "keep.txt": "y" });
    const parent = path.dirname(zipPath);

    await assert.rejects(() =>
      withCoLocatedArchiveStage(zipPath, async (stagePath) => {
        await writeFile(stagePath, "partial");
        throw new Error("SC-STAGE-02 injected stage failure");
      }),
    );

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