// Package report formats CLI output (text, JSONL, color).
// [IMPL-CLN_ZIP_REPORTER_GO] [ARCH-CLN_ZIP_REPORTER_GO] [REQ-CLN_ZIP_OUTPUT_MODES]
package report

import (
	"encoding/json"
	"fmt"
	"io"
	"os"
)

// Reporter emits user-visible prune results.
type Reporter struct {
	stdout  io.Writer
	stderr  io.Writer
	jsonl   bool
	color   bool
	dryRun  bool
}

// NewReporter builds a reporter.
func NewReporter(stdout, stderr io.Writer, jsonl, color, dryRun bool) *Reporter {
	return &Reporter{
		stdout: stdout,
		stderr: stderr,
		jsonl:  jsonl,
		color:  color,
		dryRun: dryRun,
	}
}

// ColorEnabled reports whether color may be used for stdout.
func ColorEnabled(w io.Writer, noColor bool) bool {
	if noColor {
		return false
	}
	if noColorEnvSet() {
		return false
	}
	tty, ok := w.(interface{ IsTerminal() bool })
	if !ok {
		return false
	}
	return tty.IsTerminal()
}

func noColorEnvSet() bool {
	v, ok := os.LookupEnv("NO_COLOR")
	return ok && v != ""
}

// Result prints a per-archive summary line or JSONL zip_result event.
func (r *Reporter) Result(zip string, removed, kept int, changed bool) {
	if r.jsonl {
		_ = r.emit(map[string]any{
			"event":   "zip_result",
			"zip":     zip,
			"removed": removed,
			"kept":    kept,
			"changed": changed,
			"dry_run": r.dryRun,
		})
		return
	}
	verb := "removed"
	if r.dryRun {
		verb = "would remove"
	}
	var text string
	if changed {
		text = fmt.Sprintf("%s: %s %d, kept %d", zip, verb, removed, kept)
	} else {
		text = fmt.Sprintf("%s: %s 0, kept %d (unchanged)", zip, verb, kept)
	}
	_, _ = fmt.Fprintln(r.stdout, paint(text, green, r.color))
}

// Removed reports one pruned entry (dry-run text list or JSONL).
func (r *Reporter) Removed(zip, entry, ruleID string) {
	if r.jsonl {
		ev := map[string]any{
			"event":   "entry_removed",
			"zip":     zip,
			"entry":   entry,
			"dry_run": r.dryRun,
		}
		if ruleID != "" {
			ev["rule_id"] = ruleID
		}
		_ = r.emit(ev)
		return
	}
	if r.dryRun {
		if ruleID != "" {
			_, _ = fmt.Fprintf(r.stdout, "  %s %s\n", entry, ruleID)
		} else {
			_, _ = fmt.Fprintf(r.stdout, "  %s\n", entry)
		}
	}
}

// Matched reports find/list inspection lines or JSONL entry_matched.
func (r *Reporter) Matched(zip, entry, ruleID string, listMode bool) {
	if r.jsonl {
		ev := map[string]any{
			"event":   "entry_matched",
			"zip":     zip,
			"entry":   entry,
			"dry_run": r.dryRun,
		}
		if ruleID != "" && !listMode {
			ev["rule_id"] = ruleID
		}
		_ = r.emit(ev)
		return
	}
	if listMode {
		_, _ = fmt.Fprintln(r.stdout, entry)
		return
	}
	if ruleID != "" {
		_, _ = fmt.Fprintf(r.stdout, "%s %s\n", entry, ruleID)
	} else {
		_, _ = fmt.Fprintln(r.stdout, entry)
	}
}

// Warning prints a warning (stderr text or JSONL on stdout).
func (r *Reporter) Warning(zip, message string) {
	if r.jsonl {
		_ = r.emit(map[string]any{"event": "warning", "zip": zip, "message": message})
		return
	}
	_, _ = fmt.Fprintf(r.stderr, "WARNING: %s\n", message)
}

// Error prints a failure (JSONL error on stdout; text on stderr).
func (r *Reporter) Error(zip, message string) {
	if r.jsonl {
		_ = r.emit(map[string]any{"event": "error", "zip": zip, "message": message})
		return
	}
	line := fmt.Sprintf("ERROR: %s: %s", zip, message)
	_, _ = fmt.Fprintln(r.stderr, paint(line, red, r.color))
}

// Summary emits run_summary (JSONL only).
func (r *Reporter) Summary(processed, failed, skippedUnchanged int) {
	if !r.jsonl {
		return
	}
	_ = r.emit(map[string]any{
		"event":             "run_summary",
		"processed":         processed,
		"failed":            failed,
		"skipped_unchanged": skippedUnchanged,
		"dry_run":           r.dryRun,
	})
}

func (r *Reporter) emit(hash map[string]any) error {
	b, err := json.Marshal(hash)
	if err != nil {
		return err
	}
	_, err = fmt.Fprintln(r.stdout, string(b))
	return err
}