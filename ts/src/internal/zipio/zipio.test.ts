// metric: validate_rewritten_archive
import assert from "node:assert/strict";
import { createWriteStream } from "node:fs";
import { mkdtemp } from "node:fs/promises";
import path from "node:path";
import { tmpdir } from "node:os";
import { test } from "node:test";
import yazl from "yazl";
import { rawCopyKept } from "./rawcopy.js";
import {
  signaturesForKept,
  sourceComment,
  validateRewrittenArchive,
} from "./signature.js";

const darwin = process.platform === "darwin";

async function writePair(
  filePath: string,
  entries: Record<string, string>,
): Promise<void> {
  const zipfile = new yazl.ZipFile();
  for (const [name, body] of Object.entries(entries)) {
    zipfile.addBuffer(Buffer.from(body, "utf8"), name);
  }
  await new Promise<void>((resolve, reject) => {
    const out = createWriteStream(filePath);
    zipfile.outputStream.pipe(out);
    out.on("close", () => resolve());
    out.on("error", reject);
    zipfile.outputStream.on("error", reject);
    zipfile.end();
  });
}

// [IMPL-CLN_ZIP_ZIP_IO_TS] [ARCH-CLN_ZIP_ZIP_IO_TS] [REQ-CLN_ZIP_SAFE_REPLACE] How: yauzl openRead; for each kept entry yazl addReadStream with same compressed size and CRC; no deflate recompression.
test(
  "metric_validate_rewritten_archive",
  { skip: !darwin },
  async () => {
    const dir = await mkdtemp(path.join(tmpdir(), "clnzip-zipio-"));
    const source = path.join(dir, "source.zip");
    const stage = path.join(dir, "stage.zip");
    await writePair(source, { "a.txt": "aaa", "b.txt": "bbb" });
    const keep = (name: string) => name === "a.txt";
    await rawCopyKept(source, stage, keep);

    const signatures = await signaturesForKept(source, keep);
    const comment = await sourceComment(source);
    await validateRewrittenArchive(stage, signatures, comment);
    assert.ok(true);
  },
);