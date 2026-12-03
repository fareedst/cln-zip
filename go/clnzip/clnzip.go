// Package clnzip is the public embedder API for in-place ZIP pruning.
// [IMPL-CLN_ZIP_LIBRARY_LOAD_GO] [ARCH-CLN_ZIP_LIBRARY_LAYOUT_GO] [REQ-CLN_ZIP_LIBRARY_API]
package clnzip

import (
	"io"

	"github.com/fareedst/cln-zip/go/internal/clnzip/classify"
	"github.com/fareedst/cln-zip/go/internal/clnzip/gitignore"
	"github.com/fareedst/cln-zip/go/internal/clnzip/plan"
	"github.com/fareedst/cln-zip/go/internal/clnzip/prune"
	"github.com/fareedst/cln-zip/go/internal/clnzip/report"
)

// EntryDecision is one classifier outcome per ZIP entry.
type EntryDecision = classify.EntryDecision

// EntryClassifier matches ZIP paths against exclude and gitignore rules.
type EntryClassifier = classify.Classifier

// GitignoreRuleSet holds ordered gitignore rules.
type GitignoreRuleSet = gitignore.RuleSet

// PlanResult is a read-only rewrite summary.
type PlanResult = plan.Result

// ProcessEvent is emitted to optional prune hooks.
type ProcessEvent = prune.ProcessEvent

// ZipTreePruner rewrites ZIP archives in place.
type ZipTreePruner struct {
	inner *prune.ZipTreePruner
}

// PrunerConfig configures a public ZipTreePruner.
type PrunerConfig struct {
	ExcludeDirs    []string
	ExcludeFiles   []string
	Gitignore      *GitignoreRuleSet
	Stdout         io.Writer
	Stderr         io.Writer
	ShowUnchanged  bool
	DryRun         bool
	SilentReporter bool
	OnEvent        func(ProcessEvent)
}

// NewClassifier constructs an entry classifier.
func NewClassifier(excludeDirs, excludeFiles []string, git *GitignoreRuleSet) (*EntryClassifier, error) {
	return classify.NewClassifier(excludeDirs, excludeFiles, git)
}

// NewGitignoreRuleSet creates an empty gitignore rule set.
func NewGitignoreRuleSet() *GitignoreRuleSet {
	return gitignore.NewRuleSet()
}

// BuildRewritePlan inspects a ZIP without writing.
func BuildRewritePlan(sourcePath string, classifier *EntryClassifier) (*PlanResult, error) {
	return plan.BuildWithClassifier(sourcePath, classifier)
}

// NewZipTreePruner constructs an in-place pruner (macOS only).
func NewZipTreePruner(cfg PrunerConfig) (*ZipTreePruner, error) {
	opts := prune.Options{
		ExcludeDirs:   cfg.ExcludeDirs,
		ExcludeFiles:  cfg.ExcludeFiles,
		Gitignore:     cfg.Gitignore,
		Stdout:        cfg.Stdout,
		Stderr:        cfg.Stderr,
		ShowUnchanged: cfg.ShowUnchanged,
		DryRun:        cfg.DryRun,
		OnEvent:       cfg.OnEvent,
	}
	if cfg.SilentReporter {
		opts.Reporter = report.Silent()
	}
	inner, err := prune.New(opts)
	if err != nil {
		return nil, err
	}
	return &ZipTreePruner{inner: inner}, nil
}

// PruneFiles processes archives.
func (p *ZipTreePruner) PruneFiles(zipPaths []string) error {
	return p.inner.PruneFiles(zipPaths)
}

// Classifier returns the pruner's classifier.
func (p *ZipTreePruner) Classifier() *EntryClassifier {
	return p.inner.Classifier()
}