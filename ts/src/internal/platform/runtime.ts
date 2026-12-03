// [IMPL-CLN_ZIP_MACOS_BOUNDARY_TS] [ARCH-CLN_ZIP_MACOS_BOUNDARY_TS]
import { accessSync, constants, statSync } from "node:fs";

export const metadataCopyCommand = "/bin/cp";

export function validatePruneRuntime(): Error | null {
  if (process.platform !== "darwin") {
    return new Error("this implementation requires macOS");
  }
  try {
    const info = statSync(metadataCopyCommand);
    if (info.isDirectory()) {
      return new Error(`${metadataCopyCommand} is not executable`);
    }
    accessSync(metadataCopyCommand, constants.X_OK);
  } catch {
    return new Error(`${metadataCopyCommand} is not executable`);
  }
  return null;
}