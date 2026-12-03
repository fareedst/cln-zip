// [IMPL-CLN_ZIP_REPORTER_TS]
import { Writable } from "node:stream";
import { Reporter } from "./reporter.js";

class Discard extends Writable {
  _write(_chunk: unknown, _enc: BufferEncoding, cb: (error?: Error | null) => void): void {
    cb();
  }
}

export function silentReporter(): Reporter {
  const discard = new Discard();
  return new Reporter({
    stdout: discard,
    stderr: discard,
    jsonl: false,
    color: false,
    dryRun: false,
  });
}