package cli

import (
	"fmt"
	"io"
	"os"

	"github.com/fareedst/cln-zip/go/internal/clnzip/report"
)

func helpBody() string {
	name := "cln-zip-go"
	if len(os.Args) > 0 {
		name = filepathBase(os.Args[0])
	}
	return fmt.Sprintf(`usage: %s [OPTIONS] FILE.zip [FILE.zip ...]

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

// WriteHelp emits help text with optional ANSI highlights.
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