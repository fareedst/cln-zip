package cli

import (
	stderrors "errors"
	"fmt"
	"io"
	"os"

	clnziperrors "github.com/fareedst/cln-zip/go/internal/clnzip/errors"
	"github.com/fareedst/cln-zip/go/internal/clnzip/prune"
	"github.com/fareedst/cln-zip/go/internal/clnzip/report"
	"github.com/fareedst/cln-zip/go/internal/clnzip/selection"
)

// Run parses argv and executes the CLI (exit codes match Ruby: 0, 1, 2).
func Run(argv []string) int {
	cfg, err := ParseArgv(argv, os.Stdin, os.Stdout, os.Stderr)
	if err != nil {
		var missing *MissingArgError
		if stderrors.As(err, &missing) {
			_, _ = fmt.Fprintln(os.Stderr, err.Error())
			WriteHelp(os.Stderr, false, false)
			return 2
		}
		var usage *UsageError
		if stderrors.As(err, &usage) {
			_, _ = fmt.Fprintln(os.Stderr, usage.Error())
			WriteHelp(os.Stderr, false, false)
			return 2
		}
		_, _ = fmt.Fprintln(os.Stderr, err.Error())
		return 2
	}
	if cfg.Examples {
		_ = WriteExamples(cfg.Stdout)
		return 0
	}
	if cfg.Help {
		// [IMPL-CLN_ZIP_CLI_HELP_GO] [REQ-CLN_ZIP_HELP_FULL_CATALOG] Full catalog, not short help-spec.
		WriteHelp(cfg.Stdout, cfg.JSONL, cfg.NoColor)
		return 0
	}

	color := report.ColorEnabled(cfg.Stdout, cfg.NoColor) && !cfg.JSONL
	rep := report.NewReporter(cfg.Stdout, cfg.Stderr, cfg.JSONL, color, cfg.DryRun)

	if cfg.UsesSelectionPipeline() {
		opts := selection.OptionsFromCLI(
			cfg.List, cfg.Find, cfg.DryRun, cfg.Explain, cfg.InvertMatch,
			false, false, false,
			cfg.ExcludeDirs, cfg.ExcludeFiles, cfg.ExcludePaths,
			nil, nil, cfg.KeepPaths,
			nil,
		)
		if err := selection.RunInspect(cfg.ZipPaths, opts, cfg.Gitignore, rep); err != nil {
			_, _ = fmt.Fprintf(cfg.Stderr, "FAILED: %s\n", err.Error())
			return 1
		}
		return 0
	}

	pruner, err := prune.New(prune.Options{
		ExcludeDirs:   cfg.ExcludeDirs,
		ExcludeFiles:  cfg.ExcludeFiles,
		Gitignore:     cfg.Gitignore,
		Stdout:        cfg.Stdout,
		Stderr:        cfg.Stderr,
		Reporter:      rep,
		ShowUnchanged: cfg.ShowUnchanged,
		DryRun:        cfg.DryRun,
	})
	if err != nil {
		_, _ = fmt.Fprintln(os.Stderr, err.Error())
		return 2
	}
	if err := pruner.PruneFiles(cfg.ZipPaths); err != nil {
		var pe *clnziperrors.PruneError
		if stderrors.As(err, &pe) && cfg.JSONL {
			return 1
		}
		if stderrors.As(err, &pe) {
			_, _ = fmt.Fprintf(os.Stderr, "FAILED: %s\n", pe.Error())
		}
		return 1
	}
	return 0
}

// TtyWriter marks a writer as a terminal (for tests).
type TtyWriter struct {
	io.Writer
}

func (TtyWriter) IsTerminal() bool { return true }