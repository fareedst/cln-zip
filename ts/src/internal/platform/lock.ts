// [IMPL-CLN_ZIP_MACOS_BOUNDARY_TS] [ARCH-CLN_ZIP_MACOS_BOUNDARY_TS] [REQ-CLN_ZIP_SAFE_REPLACE]
import { flock, flockSync } from "fs-ext";
import type { Stats } from "node:fs";
import { open, stat, lstat, type FileHandle } from "node:fs/promises";
import path from "node:path";
import { newSafetyError } from "../errors/safety.js";

export async function withExclusiveLock<T>(
  filePath: string,
  fn: (fh: FileHandle, info: Stats) => Promise<T>,
): Promise<T> {
  let pathInfo: Stats;
  try {
    pathInfo = await lstat(filePath);
  } catch (err) {
    const code = (err as NodeJS.ErrnoException).code;
    if (code === "ENOENT") {
      throw new Error("not found");
    }
    throw err;
  }
  if (pathInfo.isSymbolicLink()) {
    throw newSafetyError("symbolic links are not rewritten");
  }
  if (!pathInfo.isFile()) {
    throw newSafetyError("not a regular file");
  }
  const parent = path.dirname(filePath);
  if (!modeWritable(pathInfo.mode)) {
    throw newSafetyError("not writable");
  }
  if (parent !== "" && parent !== "." && !(await pathWritable(parent))) {
    throw newSafetyError("parent directory is not writable");
  }
  await validateParentDirectory(parent);

  const handle = await open(filePath, "r+");
  try {
    await flockPromise(handle.fd, "exnb");
    const openInfo = await handle.stat();
    if (!sameInode(pathInfo, openInfo)) {
      throw newSafetyError("file changed while it was being opened");
    }
    return await fn(handle, pathInfo);
  } finally {
    try {
      flockSync(handle.fd, "un");
    } catch {
      // ignore
    }
    await handle.close();
  }
}

function flockPromise(fd: number, flags: "exnb"): Promise<void> {
  return new Promise((resolve, reject) => {
    flock(fd, flags, (err) => {
      if (err) {
        if (err.code === "EAGAIN" || err.code === "EWOULDBLOCK") {
          reject(
            newSafetyError("could not acquire an exclusive file lock"),
          );
          return;
        }
        reject(err);
        return;
      }
      resolve();
    });
  });
}

function sameInode(a: Stats, b: Stats): boolean {
  if (a.dev !== b.dev || a.ino !== b.ino) {
    return a.mtimeMs === b.mtimeMs && a.size === b.size;
  }
  return true;
}

function modeWritable(mode: number): boolean {
  if ((mode & 0o200) !== 0) {
    return true;
  }
  return (mode & 0o222) !== 0;
}

async function pathWritable(p: string): Promise<boolean> {
  try {
    const info = await stat(p);
    return modeWritable(info.mode);
  } catch {
    return false;
  }
}

async function validateParentDirectory(directory: string): Promise<void> {
  if (directory === "" || directory === ".") {
    return;
  }
  const info = await stat(directory);
  const mode = info.mode & 0o777;
  const writableByOthers = (mode & 0o022) !== 0;
  const sticky = (info.mode & 0o20000) !== 0;
  if (writableByOthers && !sticky) {
    throw newSafetyError(
      "parent directory is group- or world-writable without the sticky bit",
    );
  }
}