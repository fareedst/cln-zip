package cli

import (
	"fmt"
	"io"
	"os"

	"github.com/fareedst/cln-zip/go/internal/clnzip/report"
)

// [IMPL-CLN_ZIP_CLI_HELP_GO] [REQ-CLN_ZIP_HELP_FULL_CATALOG] Full flag catalog aligned to Ruby OptionParser.
func helpBody() string {
	name := "cln-zip-go"
	if len(os.Args) > 0 {
		name = filepathBase(os.Args[0])
	}
	return fmt.Sprintf(`usage: %s [OPTIONS] FILE.zip [FILE.zip ...]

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
`, name)
}

func filepathBase(p string) string {
	for i := len(p) - 1; i >= 0; i-- {
		if p[i] == '/' || p[i] == '\\' {
			return p[i+1:]
		}
	}
	return p
}

// WriteHelp emits the full flag catalog with optional ANSI highlights.
func WriteHelp(w io.Writer, jsonl, noColor bool) {
	color := report.ColorEnabled(w, noColor) && !jsonl
	text := helpBody()
	if !color {
		_, _ = io.WriteString(w, text)
		return
	}
	start := 0
	for i := 0; i <= len(text); i++ {
		if i == len(text) || text[i] == '\n' {
			line := text[start:i]
			if len(line) >= 6 && line[:6] == "usage:" {
				_, _ = fmt.Fprintln(w, report.PaintBold(line))
			} else {
				_, _ = fmt.Fprintln(w, report.HelpPaintFlags(line))
			}
			start = i + 1
		}
	}
}
