// [IMPL-CLN_ZIP_MACOS_BOUNDARY_TS]
import { createReadStream, createWriteStream } from "node:fs";
import { open, rename, stat, unlink, utimes } from "node:fs/promises";
import { spawnSync } from "node:child_process";
import path from "node:path";
import { pipeline } from "node:stream/promises";
import { newSafetyError } from "../errors/safety.js";

const metadataCopyCommand = "/bin/cp";

export async function installArchive(
  sourcePath: string,
  stagePath: string,
  original: Awaited<ReturnType<typeof stat>>,
): Promise<void> {
  const dir = path.dirname(sourcePath);
  const replacementPath = path.join(
    dir,
    `.replacement.${process.pid}.${Date.now()}`,
  );

  const copyMeta = spawnSync(metadataCopyCommand, ["-p", sourcePath, replacementPath], {
    encoding: "utf8",
  });
  if (copyMeta.status !== 0) {
    const detail = copyMeta.stderr?.trim() || copyMeta.error?.message || "";
    await safeUnlink(replacementPath);
    throw newSafetyError(
      detail
        ? `could not copy filesystem metadata: ${detail}`
        : "could not copy filesystem metadata",
    );
  }

  try {
    await overwriteFile(replacementPath, stagePath, original);
    await verifyReplacement(replacementPath, stagePath, original);
    await rename(replacementPath, sourcePath);
    await syncDirectory(dir);
  } catch (err) {
    await safeUnlink(replacementPath);
    throw err;
  }
}

async function overwriteFile(
  replacementPath: string,
  stagePath: string,
  original: Awaited<ReturnType<typeof stat>>,
): Promise<void> {
  const dest = createWriteStream(replacementPath, { flags: "w" });
  try {
    await pipeline(createReadStream(stagePath), dest);
  } catch (err) {
    throw newSafetyError((err as Error).message);
  }
  const fh = await open(replacementPath, "r+");
  try {
    await fh.sync();
  } finally {
    await fh.close();
  }
  const t = original.mtime;
  await utimes(replacementPath, t, t);
}

async function verifyReplacement(
  replacementPath: string,
  stagePath: string,
  original: Awaited<ReturnType<typeof stat>>,
): Promise<void> {
  const info = await stat(replacementPath);
  if (!info.isFile()) {
    throw newSafetyError("replacement is not a regular file");
  }
  const stageInfo = await stat(stagePath);
  if (info.size !== stageInfo.size) {
    throw newSafetyError("replacement size is incorrect");
  }
  if ((Number(info.mode) & 0o777) !== (Number(original.mode) & 0o777)) {
    throw newSafetyError("replacement mode changed");
  }
}

async function syncDirectory(dir: string): Promise<void> {
  try {
    const d = await open(dir, "r");
    await d.sync();
    await d.close();
  } catch {
    // best effort
  }
}

async function safeUnlink(p: string): Promise<void> {
  try {
    await unlink(p);
  } catch {
    // ignore
  }
}