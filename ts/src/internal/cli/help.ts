// [IMPL-CLN_ZIP_CLI_HELP_TS] [REQ-CLN_ZIP_HELP_FULL_CATALOG]
import type { Writable } from "node:stream";
import path from "node:path";
import { colorEnabled } from "../report/reporter.js";
import { helpPaintFlags, paintBold } from "../report/color.js";
import { loadHelpSpec, writeExamplesCatalog } from "./helpspec.js";
import type { TerminalWriter } from "../report/reporter.js";

function helpBody(): string {
  let name = "cln-zip-ts";
  if (process.argv.length > 0 && process.argv[0]) {
    name = path.basename(process.argv[0]!);
  }
  return `usage: ${name} [OPTIONS] FILE.zip [FILE.zip ...]

Removes matching ZIP entries in place.
Use --list to inspect all entries without exclude rules.
Other modes require at least one exclude source unless only listing.

Options:
  --list                  List all stored entries (no exclude rules required)
  --find                  List entries selected for removal (prune set)
  --count                 Print prune-set count only (find semantics)
  --explain               Include winning rule id on prune-set output
  --apply                 Authorize mutation with safety envelope flags
  --output-dir DIR        Write rewritten archives to DIR (requires --apply)
  --config FILE           Load YAML v1 config (local file only)
  --max-remove N          Refuse write when prune count exceeds N
  --fail-on-no-match      Exit 1 when every archive prune set is empty
  --fail-fast             Stop batch on first archive failure
  --invert-match          Invert manual+attribute candidates before protect
  --match-all             AND manual patterns; AND gitignore with manual
  --regex                 Treat manual/path patterns as regular expressions
  --ignore-case           Case-insensitive manual/path patterns
  --min-size SIZE         Minimum uncompressed size (bytes or SI suffix)
  --max-size SIZE         Maximum uncompressed size
  --quiet                 Suppress per-entry lines
  --verbose               Also list protected entries
  --format FMT            text, csv, or tsv (find/list)
  --zips-stdin            Read ZIP paths from stdin (one per line)
  --git-mode              Load .gitignore from the current working directory
  --gitignore FILE        Load additional gitignore-format rules from FILE
  --gitignore-stdin       Load additional gitignore-format rules from stdin
  --exclude-dir PATTERN   Exclude entries matching dir subsequence PATTERN
  --exclude-file PATTERN  Exclude file entries matching suffix PATTERN
  --exclude-path PATH     Exclude full entry paths (** allowed)
  --keep-dir PATTERN      Protect entries matching dir PATTERN
  --keep-file PATTERN     Protect file entries matching suffix PATTERN
  --keep-path PATH        Protect exact entry paths (** allowed)
  --dry-run               Report entries that would be removed; write nothing
  --jsonl                 Emit one JSON object per line on stdout; no color
  --no-color              Disable color (NO_COLOR also disables color)
  --show-unchanged        List archives that would not change
  --examples              Show categorized examples from help-spec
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
