// [IMPL-CLN_ZIP_ARCHIVE_PROBE_TS] [ARCH-CLN_ZIP_ARCHIVE_PROBE_TS] [REQ-CLN_ZIP_HIDE_UNCHANGED]
import { lstat } from "node:fs/promises";
import { open as openZip } from "yauzl";
import type { Classifier } from "../classify/classifier.js";
import { newSafetyError } from "../errors/safety.js";

export type PlanResult = {
  changed: boolean;
  removed: number;
  kept: number;
  removedNames: string[] | null;
};

export type Pruner = {
  prune(entryName: string): boolean;
};

export async function build(
  sourcePath: string,
  classifier: Pruner,
): Promise<PlanResult> {
  let info;
  try {
    info = await lstat(sourcePath);
  } catch (err) {
    throw err;
  }
  if (info.isSymbolicLink()) {
    throw newSafetyError("symbolic links are not rewritten");
  }
  if (!info.isFile()) {
    throw newSafetyError("not a regular file");
  }

  const { entries, encrypted, nulInName } = await readZipMetadata(sourcePath);
  if (nulInName) {
    throw newSafetyError("ZIP entry name contains a NUL byte");
  }
  if (encrypted) {
    throw newSafetyError("encrypted ZIP entries are not rewritten");
  }

  const kept: string[] = [];
  const removed: string[] = [];
  for (const name of entries) {
    if (classifier.prune(name)) {
      removed.push(name);
    } else {
      kept.push(name);
    }
  }

  if (removed.length === 0) {
    return {
      changed: false,
      removed: 0,
      kept: kept.length,
      removedNames: null,
    };
  }

  return {
    changed: true,
    removed: removed.length,
    kept: kept.length,
    removedNames: removed,
  };
}

export async function buildWithClassifier(
  sourcePath: string,
  classifier: Classifier,
): Promise<PlanResult> {
  return build(sourcePath, classifier);
}

type ZipMeta = {
  entries: string[];
  encrypted: boolean;
  nulInName: boolean;
};

async function readZipMetadata(sourcePath: string): Promise<ZipMeta> {
  const zipfile = await openZipPromise(sourcePath);
  return new Promise((resolve, reject) => {
    const entries: string[] = [];
    let encrypted = false;
    let nulInName = false;
    zipfile.on("entry", (entry) => {
      if (entry.fileName.includes("\0")) {
        nulInName = true;
      }
      if ((entry.generalPurposeBitFlag & 0x1) !== 0) {
        encrypted = true;
      }
      entries.push(entry.fileName);
      zipfile.readEntry();
    });
    zipfile.on("end", () => {
      zipfile.close();
      resolve({ entries, encrypted, nulInName });
    });
    zipfile.on("error", (err) => {
      zipfile.close();
      reject(err);
    });
    zipfile.readEntry();
  });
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