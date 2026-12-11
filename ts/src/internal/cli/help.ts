// [IMPL-CLN_ZIP_CLI_TS]
import type { Writable } from "node:stream";
import path from "node:path";
import { colorEnabled } from "../report/reporter.js";
import { helpPaintFlags, paintBold } from "../report/color.js";
import {
  loadHelpSpec,
  writeExamplesCatalog,
  writeShortHelp,
} from "./helpspec.ts";
import type { TerminalWriter } from "../report/reporter.js";

function helpBody(): string {
  let name = "cln-zip-ts";
  if (process.argv.length > 0 && process.argv[0]) {
    name = path.basename(process.argv[0]!);
  }
  return `usage: ${name} [OPTIONS] FILE.zip [FILE.zip ...]

Removes matching ZIP entries in place.
Requires at least one exclude source: manual patterns and/or gitignore rules.

Options:
  --git-mode              Load .gitignore from the current working directory
  --gitignore FILE        Load additional gitignore-format rules from FILE
  --gitignore-stdin       Load additional gitignore-format rules from stdin
  --exclude-dir PATTERN   Exclude directory path components (glob)
  --exclude-file PATTERN  Exclude file path suffix (glob)
  --dry-run               Report entries that would be removed; write nothing
  --jsonl                 Emit one JSON object per line on stdout; no color
  --no-color              Disable color (NO_COLOR also disables color)
  --show-unchanged        List archives that would not change
  -h, --help              Show this help

Plural options (targets until next option or --):
  --exclude-dirs PATTERN...
  --exclude-files PATTERN...
  --gitignore-files FILE...
  --zips FILE.zip...
`;
}

export function writeExamplesHelp(w: Writable): void {
  const spec = loadHelpSpec();
  writeExamplesCatalog((s) => w.write(s), spec);
}

export function writeHelp(
  w: Writable,
  jsonl: boolean,
  noColor: boolean,
): void {
  const color = colorEnabled(w, noColor) && !jsonl;
  try {
    const spec = loadHelpSpec();
    let text = "";
    writeShortHelp((s) => {
      text += s;
    }, spec);
    if (!color) {
      w.write(text);
      return;
    }
    for (const line of text.split("\n")) {
      if (line.length >= 6 && line.startsWith("usage:")) {
        w.write(paintBold(line) + "\n");
      } else {
        w.write(helpPaintFlags(line) + "\n");
      }
    }
    return;
  } catch {
    /* fall through */
  }
  const text = helpBody();
  if (!color) {
    w.write(text);
    return;
  }
  let start = 0;
  for (let i = 0; i <= text.length; i++) {
    if (i === text.length || text[i] === "\n") {
      const line = text.slice(start, i);
      if (line.length >= 6 && line.startsWith("usage:")) {
        w.write(paintBold(line) + "\n");
      } else {
        w.write(helpPaintFlags(line) + "\n");
      }
      start = i + 1;
    }
  }
}

export type TtyWriter = TerminalWriter;

export function ttyWriter(inner: Writable): TtyWriter {
  const w = inner as TtyWriter;
  w.isTerminal = () => true;
  (w as { isTTY?: boolean }).isTTY = true;
  return w;
}