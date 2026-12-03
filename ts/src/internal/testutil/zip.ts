import { mkdtemp } from "node:fs/promises";
import { tmpdir } from "node:os";
import path from "node:path";
import yazl from "yazl";
import { createWriteStream } from "node:fs";

export async function writeTestZip(
  entries: Record<string, string>,
): Promise<string> {
  const dir = await mkdtemp(path.join(tmpdir(), "clnzip-ts-"));
  const zipPath = path.join(dir, "sample.zip");
  const zipfile = new yazl.ZipFile();
  for (const [name, contents] of Object.entries(entries)) {
    zipfile.addBuffer(Buffer.from(contents, "utf8"), name);
  }
  await new Promise<void>((resolve, reject) => {
    const out = createWriteStream(zipPath);
    zipfile.outputStream.pipe(out);
    out.on("close", () => resolve());
    out.on("error", reject);
    zipfile.outputStream.on("error", reject);
    zipfile.end();
  });
  return zipPath;
}