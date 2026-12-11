// [IMPL-CLN_ZIP_REPORTER_TS] [ARCH-CLN_ZIP_REPORTER_TS] [REQ-CLN_ZIP_OUTPUT_MODES]
import type { Writable } from "node:stream";
import { green, paint, red } from "./palette.js";

export type TerminalWriter = Writable & {
  isTTY?: boolean;
  isTerminal?: () => boolean;
};

export function colorEnabled(w: Writable, noColor: boolean): boolean {
  if (noColor) {
    return false;
  }
  if (process.env.NO_COLOR !== undefined && process.env.NO_COLOR !== "") {
    return false;
  }
  const tty = w as TerminalWriter;
  if (typeof tty.isTerminal === "function") {
    return tty.isTerminal();
  }
  return Boolean(tty.isTTY);
}

export type ReporterOptions = {
  stdout: Writable;
  stderr: Writable;
  jsonl?: boolean;
  color?: boolean;
  dryRun?: boolean;
};

export class Reporter {
  private stdout: Writable;
  private stderr: Writable;
  private jsonl: boolean;
  private color: boolean;
  private dryRun: boolean;

  constructor(opts: ReporterOptions) {
    this.stdout = opts.stdout;
    this.stderr = opts.stderr;
    this.jsonl = opts.jsonl ?? false;
    this.color = opts.color ?? false;
    this.dryRun = opts.dryRun ?? false;
  }

  result(zip: string, removed: number, kept: number, changed: boolean): void {
    if (this.jsonl) {
      this.emit({
        event: "zip_result",
        zip,
        removed,
        kept,
        changed,
        dry_run: this.dryRun,
      });
      return;
    }
    const verb = this.dryRun ? "would remove" : "removed";
    let text: string;
    if (changed) {
      text = `${zip}: ${verb} ${removed}, kept ${kept}`;
    } else {
      text = `${zip}: ${verb} 0, kept ${kept} (unchanged)`;
    }
    this.stdout.write(paint(text, green, this.color) + "\n");
  }

  removed(zip: string, entry: string, ruleId = ""): void {
    if (this.jsonl) {
      const ev: Record<string, unknown> = {
        event: "entry_removed",
        zip,
        entry,
        dry_run: this.dryRun,
      };
      if (ruleId) ev.rule_id = ruleId;
      this.emit(ev);
      return;
    }
    if (this.dryRun) {
      const line = ruleId ? `  ${entry} ${ruleId}\n` : `  ${entry}\n`;
      this.stdout.write(line);
    }
  }

  matched(
    zip: string,
    entry: string,
    ruleId: string,
    listMode: boolean,
  ): void {
    if (this.jsonl) {
      const ev: Record<string, unknown> = {
        event: "entry_matched",
        zip,
        entry,
        dry_run: this.dryRun,
      };
      if (ruleId && !listMode) ev.rule_id = ruleId;
      this.emit(ev);
      return;
    }
    if (listMode) {
      this.stdout.write(`${entry}\n`);
      return;
    }
    const line = ruleId ? `${entry} ${ruleId}\n` : `${entry}\n`;
    this.stdout.write(line);
  }

  warning(zip: string, message: string): void {
    if (this.jsonl) {
      this.emit({ event: "warning", zip, message });
      return;
    }
    this.stderr.write(`WARNING: ${message}\n`);
  }

  error(zip: string, message: string): void {
    if (this.jsonl) {
      this.emit({ event: "error", zip, message });
      return;
    }
    const line = `ERROR: ${zip}: ${message}`;
    this.stderr.write(paint(line, red, this.color) + "\n");
  }

  summary(processed: number, failed: number, skippedUnchanged: number): void {
    if (!this.jsonl) {
      return;
    }
    this.emit({
      event: "run_summary",
      processed,
      failed,
      skipped_unchanged: skippedUnchanged,
      dry_run: this.dryRun,
    });
  }

  private emit(hash: Record<string, unknown>): void {
    this.stdout.write(`${JSON.stringify(hash)}\n`);
  }
}

export function newReporter(
  stdout: Writable,
  stderr: Writable,
  jsonl: boolean,
  color: boolean,
  dryRun: boolean,
): Reporter {
  return new Reporter({ stdout, stderr, jsonl, color, dryRun });
}