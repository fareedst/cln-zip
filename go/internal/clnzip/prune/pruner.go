// Package prune implements ZIP tree pruning with safe in-place replace.
// [IMPL-CLN_ZIP_PRUNER_PIPELINE_GO] [ARCH-CLN_ZIP_PRUNER_PIPELINE_GO] [REQ-CLN_ZIP_PRUNE_ENTRIES]
package prune

import (
	"fmt"
	"io"
	"os"
	"path/filepath"
	"strings"

	"github.com/fareedst/cln-zip/go/internal/clnzip/classify"
	clnziperrors "github.com/fareedst/cln-zip/go/internal/clnzip/errors"
	"github.com/fareedst/cln-zip/go/internal/clnzip/gitignore"
	"github.com/fareedst/cln-zip/go/internal/clnzip/plan"
	"github.com/fareedst/cln-zip/go/internal/clnzip/platform"
	"github.com/fareedst/cln-zip/go/internal/clnzip/report"
	"github.com/fareedst/cln-zip/go/internal/clnzip/zipio"
)

// Options configures ZipTreePruner.
type Options struct {
	ExcludeDirs    []string
	ExcludeFiles   []string
	Gitignore      *gitignore.RuleSet
	Stdout         io.Writer
	Stderr         io.Writer
	ShowUnchanged  bool
	DryRun         bool
	Reporter       *report.Reporter
	OnEvent        func(ProcessEvent)
}

// ZipTreePruner prunes ZIP archives in place.
type ZipTreePruner struct {
	classifier       *classify.Classifier
	stdout           io.Writer
	stderr           io.Writer
	showUnchanged    bool
	dryRun           bool
	skippedUnchanged int
	reporter         *report.Reporter
	onEvent          func(ProcessEvent)
}

// Classifier exposes the entry classifier for tests.
func (p *ZipTreePruner) Classifier() *classify.Classifier {
	return p.classifier
}

// New creates a ZipTreePruner after macOS runtime validation.
func New(opts Options) (*ZipTreePruner, error) {
	if err := platform.ValidatePruneRuntime(); err != nil {
		return nil, clnziperrors.NewPruneError("%s", err.Error())
	}
	if len(opts.ExcludeDirs) == 0 && len(opts.ExcludeFiles) == 0 &&
		(opts.Gitignore == nil || opts.Gitignore.Empty()) {
		return nil, fmt.Errorf("at least one exclude rule is required")
	}
	classifier, err := classify.NewClassifier(opts.ExcludeDirs, opts.ExcludeFiles, opts.Gitignore)
	if err != nil {
		return nil, err
	}
	stdout := opts.Stdout
	if stdout == nil {
		stdout = os.Stdout
	}
	stderr := opts.Stderr
	if stderr == nil {
		stderr = os.Stderr
	}
	rep := opts.Reporter
	if rep == nil {
		rep = report.NewReporter(stdout, stderr, false, false, opts.DryRun)
	}
	return &ZipTreePruner{
		classifier:    classifier,
		stdout:        stdout,
		stderr:        stderr,
		showUnchanged: opts.ShowUnchanged,
		dryRun:        opts.DryRun,
		reporter:      rep,
		onEvent:       opts.OnEvent,
	}, nil
}

// PruneFiles processes one or more ZIP paths.
func (p *ZipTreePruner) PruneFiles(zipPaths []string) error {
	if len(zipPaths) == 0 {
		return clnziperrors.NewPruneError("no ZIP files supplied")
	}
	failures := 0
	seen := map[string]struct{}{}
	for _, argument := range zipPaths {
		source, err := normalizeSourcePath(argument)
		if err != nil {
			failures++
			p.reportError(argument, err)
			continue
		}
		if _, ok := seen[source]; ok {
			failures++
			p.reportError(argument, fmt.Errorf("duplicate path argument"))
			continue
		}
		seen[source] = struct{}{}
		if err := p.pruneFile(source, argument); err != nil {
			failures++
			p.reportError(argument, err)
		}
	}
	p.reporter.Summary(len(zipPaths), failures, p.skippedUnchanged)
	p.emit(ProcessEvent{
		Type:             "run_summary",
		Processed:        len(zipPaths),
		Failed:           failures,
		SkippedUnchanged: p.skippedUnchanged,
		DryRun:           p.dryRun,
	})
	if failures > 0 {
		return clnziperrors.NewPruneError("%d file(s) failed", failures)
	}
	return nil
}

func (p *ZipTreePruner) pruneFile(sourcePath, displayPath string) error {
	rewrite, err := plan.BuildWithClassifier(sourcePath, p.classifier)
	if err != nil {
		return err
	}
	if !rewrite.Changed {
		if !p.showUnchanged {
			p.skippedUnchanged++
			return nil
		}
		p.reportRewrite(displayPath, rewrite)
		return nil
	}

	return platform.WithExclusiveLock(sourcePath, func(_ *os.File, original os.FileInfo) error {
		if p.dryRun {
			p.reportRewrite(displayPath, rewrite)
			return nil
		}
		stage, err := os.CreateTemp(filepath.Dir(sourcePath), ".archive.*")
		if err != nil {
			return err
		}
		stagePath := stage.Name()
		defer os.Remove(stagePath)

		signatures, comment, err := p.buildPrunedArchive(sourcePath, stage)
		_ = stage.Close()
		if err != nil {
			return err
		}
		if err := zipio.ValidateRewrittenArchive(stagePath, signatures, comment); err != nil {
			return err
		}
		if err := platform.InstallArchive(sourcePath, stagePath, original); err != nil {
			return err
		}
		p.reportRewrite(displayPath, rewrite)
		return nil
	})
}

func (p *ZipTreePruner) reportRewrite(displayPath string, rewrite *plan.Result) {
	if rewrite.Changed {
		for _, name := range rewrite.RemovedNames {
			p.reporter.Removed(displayPath, name, "")
			p.emit(ProcessEvent{
				Type:    "entry_removed",
				Zip:     displayPath,
				Entry:   name,
				DryRun:  p.dryRun,
			})
		}
	}
	p.reporter.Result(displayPath, rewrite.Removed, rewrite.Kept, rewrite.Changed)
	p.emit(ProcessEvent{
		Type:    "zip_result",
		Zip:     displayPath,
		Removed: rewrite.Removed,
		Kept:    rewrite.Kept,
		Changed: rewrite.Changed,
		DryRun:  p.dryRun,
	})
}

func (p *ZipTreePruner) emit(ev ProcessEvent) {
	if p.onEvent != nil {
		p.onEvent(ev)
	}
}

func (p *ZipTreePruner) buildPrunedArchive(sourcePath string, dest *os.File) ([]zipio.EntrySignature, string, error) {
	comment, err := zipio.SourceComment(sourcePath)
	if err != nil {
		return nil, "", err
	}
	keep := func(name string) bool { return !p.classifier.Prune(name) }
	if err := zipio.RawCopyKept(sourcePath, dest, keep); err != nil {
		return nil, "", err
	}
	if err := dest.Sync(); err != nil {
		return nil, "", err
	}
	signatures, err := zipio.SignaturesForKept(sourcePath, keep)
	if err != nil {
		return nil, "", err
	}
	return signatures, comment, nil
}

func (p *ZipTreePruner) reportError(displayPath string, err error) {
	msg := fmt.Sprintf("%T: %s", err, err.Error())
	p.reporter.Error(displayPath, msg)
	p.emit(ProcessEvent{Type: "error", Zip: displayPath, Message: msg, DryRun: p.dryRun})
}

func normalizeSourcePath(argument string) (string, error) {
	if argument == "" {
		return "", fmt.Errorf("empty path")
	}
	if strings.ContainsRune(argument, 0) {
		return "", fmt.Errorf("path contains a NUL byte")
	}
	abs, err := filepath.Abs(argument)
	if err != nil {
		return "", err
	}
	abs = filepath.Clean(abs)
	dir := filepath.Dir(abs)
	base := filepath.Base(abs)
	if realDir, err := filepath.EvalSymlinks(dir); err == nil {
		abs = filepath.Join(realDir, base)
	}
	return abs, nil
}