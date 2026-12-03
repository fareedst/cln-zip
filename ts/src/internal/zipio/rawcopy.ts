// [IMPL-CLN_ZIP_ZIP_IO_TS] [ARCH-CLN_ZIP_ZIP_IO_TS] [REQ-CLN_ZIP_SAFE_REPLACE]
import { createWriteStream } from "node:fs";
import { open, type FileHandle } from "node:fs/promises";
import type { Entry } from "yauzl";
import { newSafetyError } from "../errors/safety.js";
import { sourceComment } from "./signature.js";
import { collectZipEntries } from "./ziputil.js";

const LOCAL_HDR = 30;
const CD_HDR = 46;
const SIG_LOCAL = 0x04034b50;
const SIG_CD = 0x02014b50;
const SIG_EOCD = 0x06054b50;

export async function rawCopyKept(
  sourcePath: string,
  destPath: string,
  keep: (name: string) => boolean,
): Promise<void> {
  const entries = await collectZipEntries(sourcePath);
  for (const entry of entries) {
    if ((entry.generalPurposeBitFlag & 0x1) !== 0) {
      throw newSafetyError("encrypted ZIP entries are not rewritten");
    }
  }

  const kept = entries.filter((e) => keep(e.fileName));
  const comment = await sourceComment(sourcePath);

  const srcFd = await open(sourcePath, "r");
  const parts: Buffer[] = [];
  const cdParts: Buffer[] = [];
  let offset = 0;

  try {
    for (const entry of kept) {
      const localSlice = await readLocalFileRecord(srcFd, entry);
      parts.push(localSlice);
      cdParts.push(buildCentralDirectoryRecord(entry, offset));
      offset += localSlice.length;
    }
  } finally {
    await srcFd.close();
  }

  const localData = Buffer.concat(parts);
  const cdData = Buffer.concat(cdParts);
  const eocd = buildEocd(cdData.length, offset, kept.length, comment);

  await writeFile(destPath, Buffer.concat([localData, cdData, eocd]));
}

async function readLocalFileRecord(
  srcFd: FileHandle,
  entry: Entry,
): Promise<Buffer> {
  const headerPrefix = Buffer.alloc(LOCAL_HDR);
  await srcFd.read(headerPrefix, 0, LOCAL_HDR, entry.relativeOffsetOfLocalHeader);
  const sig = headerPrefix.readUInt32LE(0);
  if (sig !== SIG_LOCAL) {
    throw new Error(
      `invalid local header for ${JSON.stringify(entry.fileName)}`,
    );
  }
  const fileNameLength = headerPrefix.readUInt16LE(26);
  const extraFieldLength = headerPrefix.readUInt16LE(28);
  const total =
    LOCAL_HDR + fileNameLength + extraFieldLength + entry.compressedSize;
  const buf = Buffer.alloc(total);
  await srcFd.read(buf, 0, total, entry.relativeOffsetOfLocalHeader);
  return buf;
}

function buildCentralDirectoryRecord(entry: Entry, localOffset: number): Buffer {
  const nameBuf = Buffer.from(entry.fileName, "utf8");
  const extraBuf = packExtraFields(entry);
  const commentBuf = entry.comment
    ? Buffer.from(entry.comment, "utf8")
    : Buffer.alloc(0);

  const hdr = Buffer.alloc(CD_HDR);
  hdr.writeUInt32LE(SIG_CD, 0);
  hdr.writeUInt16LE(entry.versionMadeBy, 4);
  hdr.writeUInt16LE(entry.versionNeededToExtract, 6);
  hdr.writeUInt16LE(entry.generalPurposeBitFlag, 8);
  hdr.writeUInt16LE(entry.compressionMethod, 10);
  hdr.writeUInt16LE(entry.lastModFileTime, 12);
  hdr.writeUInt16LE(entry.lastModFileDate, 14);
  hdr.writeUInt32LE(entry.crc32 >>> 0, 16);
  hdr.writeUInt32LE(entry.compressedSize >>> 0, 20);
  hdr.writeUInt32LE(entry.uncompressedSize >>> 0, 24);
  hdr.writeUInt16LE(nameBuf.length, 28);
  hdr.writeUInt16LE(extraBuf.length, 30);
  hdr.writeUInt16LE(commentBuf.length, 32);
  hdr.writeUInt16LE(0, 34);
  hdr.writeUInt16LE(entry.internalFileAttributes, 36);
  hdr.writeUInt32LE(entry.externalFileAttributes >>> 0, 38);
  hdr.writeUInt32LE(localOffset >>> 0, 42);
  return Buffer.concat([hdr, nameBuf, extraBuf, commentBuf]);
}

function packExtraFields(entry: Entry): Buffer {
  if (!entry.extraFields?.length) {
    return Buffer.alloc(0);
  }
  return Buffer.concat(
    entry.extraFields.map((f) => {
      const b = Buffer.alloc(4 + f.data.length);
      b.writeUInt16LE(f.id, 0);
      b.writeUInt16LE(f.data.length, 2);
      f.data.copy(b, 4);
      return b;
    }),
  );
}

function buildEocd(
  cdSize: number,
  cdOffset: number,
  entryCount: number,
  comment: string,
): Buffer {
  const commentBuf = Buffer.from(comment, "utf8");
  const buf = Buffer.alloc(22 + commentBuf.length);
  buf.writeUInt32LE(SIG_EOCD, 0);
  buf.writeUInt16LE(0, 4);
  buf.writeUInt16LE(0, 6);
  buf.writeUInt16LE(entryCount, 8);
  buf.writeUInt16LE(entryCount, 10);
  buf.writeUInt32LE(cdSize >>> 0, 12);
  buf.writeUInt32LE(cdOffset >>> 0, 16);
  buf.writeUInt16LE(commentBuf.length, 20);
  commentBuf.copy(buf, 22);
  return buf;
}

async function writeFile(destPath: string, data: Buffer): Promise<void> {
  const out = createWriteStream(destPath);
  await new Promise<void>((resolve, reject) => {
    out.on("error", reject);
    out.on("finish", resolve);
    out.write(data);
    out.end();
  });
}