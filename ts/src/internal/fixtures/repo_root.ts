import { access } from "node:fs/promises";
import path from "node:path";

export async function repoRoot(): Promise<string> {
  const fromEnv = process.env.CLN_ZIP_REPO_ROOT;
  if (fromEnv) {
    return fromEnv;
  }
  let dir = process.cwd();
  for (;;) {
    const manifest = path.join(dir, "testdata", "archives", "manifest.v1.json");
    try {
      await access(manifest);
      return dir;
    } catch {
      const parent = path.dirname(dir);
      if (parent === dir) {
        throw new Error("testdata/archives/manifest.v1.json not found from cwd");
      }
      dir = parent;
    }
  }
}