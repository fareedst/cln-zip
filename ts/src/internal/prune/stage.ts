// [IMPL-CLN_ZIP_PRUNER_PIPELINE_TS] [REQ-CLN_ZIP_STAGE_TEMP_CLEANUP] Co-located archive staging with finally GC.
import { mkdtemp, rm, unlink } from "node:fs/promises";
import path from "node:path";

export async function withCoLocatedArchiveStage<T>(
  sourcePath: string,
  run: (stagePath: string) => Promise<T>,
): Promise<T> {
  const stageDir = await mkdtemp(
    path.join(path.dirname(sourcePath), ".archive."),
  );
  const stagePath = path.join(stageDir, "stage.zip");
  try {
    return await run(stagePath);
  } finally {
    await unlink(stagePath).catch(() => undefined);
    await rm(stageDir, { recursive: true, force: true }).catch(() => undefined);
  }
}