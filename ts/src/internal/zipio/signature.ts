// [IMPL-CLN_ZIP_ZIP_IO_TS]
import { open as openZip } from "yauzl";
import { newSafetyError } from "../errors/safety.js";

export type EntrySignature = {
  name: string;
  crc32: number;
  size: number;
  compressedSize: number;
  compressionMethod: number;
  comment: Buffer;
};

export async function signaturesForKept(
  sourcePath: string,
  keep: (name: string) => boolean,
): Promise<EntrySignature[]> {
  const zipfile = await openZipPromise(sourcePath);
  try {
    const entries = await readAllEntries(zipfile);
    return entries
      .filter((e) => keep(e.fileName))
      .map(signatureFromEntry);
  } finally {
    zipfile.close();
  }
}

export function signatureFromEntry(entry: import("yauzl").Entry): EntrySignature {
  return {
    name: entry.fileName,
    crc32: entry.crc32,
    size: entry.uncompressedSize,
    compressedSize: entry.compressedSize,
    compressionMethod: entry.compressionMethod,
    comment: Buffer.from(entry.comment ?? "", "utf8"),
  };
}

export async function sourceComment(sourcePath: string): Promise<string> {
  const zipfile = await openZipPromise(sourcePath);
  try {
    return zipfile.comment ?? "";
  } finally {
    zipfile.close();
  }
}

export async function validateRewrittenArchive(
  archivePath: string,
  expected: EntrySignature[],
  expectedComment: string,
): Promise<void> {
  const zipfile = await openZipPromise(archivePath);
  try {
    const entries = await readAllEntries(zipfile);
    const actual = entries.map(signatureFromEntry);
    if (actual.length !== expected.length) {
      throw newSafetyError(
        "rewritten ZIP entries do not match the retained source entries",
      );
    }
    for (let i = 0; i < expected.length; i++) {
      if (!signaturesEqual(expected[i]!, actual[i]!)) {
        throw newSafetyError(
          "rewritten ZIP entries do not match the retained source entries",
        );
      }
    }
    const comment = zipfile.comment ?? "";
    if (comment !== expectedComment) {
      throw newSafetyError(
        "rewritten ZIP comment does not match the source ZIP comment",
      );
    }
  } finally {
    zipfile.close();
  }
}

export async function zipEntryNames(path: string): Promise<string[]> {
  const zipfile = await openZipPromise(path);
  try {
    const entries = await readAllEntries(zipfile);
    return entries.map((e) => e.fileName);
  } finally {
    zipfile.close();
  }
}

function signaturesEqual(a: EntrySignature, b: EntrySignature): boolean {
  return (
    a.name === b.name &&
    a.crc32 === b.crc32 &&
    a.size === b.size &&
    a.compressedSize === b.compressedSize &&
    a.compressionMethod === b.compressionMethod &&
    a.comment.equals(b.comment)
  );
}

export async function fileSize(path: string): Promise<number> {
  const { stat } = await import("node:fs/promises");
  return (await stat(path)).size;
}

function openZipPromise(path: string): Promise<import("yauzl").ZipFile> {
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

function readAllEntries(
  zipfile: import("yauzl").ZipFile,
): Promise<import("yauzl").Entry[]> {
  return new Promise((resolve, reject) => {
    const entries: import("yauzl").Entry[] = [];
    zipfile.on("entry", (entry) => {
      entries.push(entry);
      zipfile.readEntry();
    });
    zipfile.on("end", () => resolve(entries));
    zipfile.on("error", reject);
    zipfile.readEntry();
  });
}