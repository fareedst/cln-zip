// Package prune implements ZIP tree pruning with safe in-place replace.
// [IMPL-CLN_ZIP_PRUNER_PIPELINE_GO] [ARCH-CLN_ZIP_PRUNER_PIPELINE_GO] [REQ-CLN_ZIP_PRUNE_ENTRIES]
package prune

import (
	"bytes"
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
}

// ZipTreePruner prunes ZIP archives in place.
type ZipTreePruner struct {
	classifier       *classify.Classifier
	stdout           io.Writer
	stderr           io.Writer
	showUnchanged    bool
	dryRun           bool
	skippedUnchanged int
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
	return &ZipTreePruner{
		classifier:    classifier,
		stdout:        stdout,
		stderr:        stderr,
		showUnchanged: opts.ShowUnchanged,
		dryRun:        opts.DryRun,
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
		p.reportResult(displayPath, rewrite)
		return nil
	}

	return platform.WithExclusiveLock(sourcePath, func(_ *os.File, original os.FileInfo) error {
		if p.dryRun {
			p.reportResult(displayPath, rewrite)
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
		p.reportResult(displayPath, rewrite)
		return nil
	})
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

func (p *ZipTreePruner) reportResult(displayPath string, rewrite *plan.Result) {
	verb := "removed"
	if p.dryRun {
		verb = "would remove"
	}
	var buf bytes.Buffer
	if rewrite.Changed {
		fmt.Fprintf(&buf, "%s: %s %d, kept %d\n", displayPath, verb, rewrite.Removed, rewrite.Kept)
	} else {
		fmt.Fprintf(&buf, "%s: %s 0, kept %d (unchanged)\n", displayPath, verb, rewrite.Kept)
	}
	_, _ = io.WriteString(p.stdout, buf.String())
}

func (p *ZipTreePruner) reportError(displayPath string, err error) {
	_, _ = fmt.Fprintf(p.stderr, "ERROR: %s: %T: %s\n", displayPath, err, err.Error())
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