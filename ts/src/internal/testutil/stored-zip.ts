import { createWriteStream } from "node:fs";
import yazl from "yazl";

export async function writeStoredZip(
  zipPath: string,
  entries: Record<string, string>,
): Promise<void> {
  const zipfile = new yazl.ZipFile();
  for (const [name, contents] of Object.entries(entries)) {
    const buf = Buffer.from(contents, "utf8");
    zipfile.addBuffer(buf, name, { compress: false });
  }
  await new Promise<void>((resolve, reject) => {
    const out = createWriteStream(zipPath);
    zipfile.outputStream.pipe(out);
    out.on("close", () => resolve());
    out.on("error", reject);
    zipfile.outputStream.on("error", reject);
    zipfile.end();
  });
}