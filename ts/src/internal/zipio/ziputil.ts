import { open as openZip } from "yauzl";
import type { Entry } from "yauzl";

export function openZipPromise(
  path: string,
): Promise<import("yauzl").ZipFile> {
  return new Promise((resolve, reject) => {
    openZip(path, { lazyEntries: true }, (err, zipfile) => {
      if (err || !zipfile) {
        reject(err ?? new Error("failed to open zip"));
        return;
      }
      resolve(zipfile);
    });
  });
}

export async function forEachZipEntry(
  path: string,
  fn: (entry: Entry) => void,
): Promise<void> {
  const zipfile = await openZipPromise(path);
  await new Promise<void>((resolve, reject) => {
    zipfile.on("entry", (entry) => {
      fn(entry);
      zipfile.readEntry();
    });
    zipfile.on("end", () => {
      zipfile.close();
      resolve();
    });
    zipfile.on("error", (err) => {
      zipfile.close();
      reject(err);
    });
    zipfile.readEntry();
  });
}

export async function collectZipEntries(path: string): Promise<Entry[]> {
  const entries: Entry[] = [];
  await forEachZipEntry(path, (entry) => {
    entries.push(entry);
  });
  return entries;
}