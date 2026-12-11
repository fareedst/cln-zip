package selection

import (
	"fmt"

	"github.com/fareedst/cln-zip/go/internal/clnzip/gitignore"
	"github.com/fareedst/cln-zip/go/internal/clnzip/report"
)

// InspectReporter emits list/find/dry-run lines.
type InspectReporter interface {
	Matched(zip, entry, ruleID string, listMode bool)
	Removed(zip, entry, ruleID string)
	Summary(processed, failed, skippedUnchanged int)
}

type pipelineReporter struct {
	inner *report.Reporter
}

func (p pipelineReporter) Matched(zip, entry, ruleID string, listMode bool) {
	p.inner.Matched(zip, entry, ruleID, listMode)
}

func (p pipelineReporter) Removed(zip, entry, ruleID string) {
	p.inner.Removed(zip, entry, ruleID)
}

func (p pipelineReporter) Summary(processed, failed, skippedUnchanged int) {
	p.inner.Summary(processed, failed, skippedUnchanged)
}

// RunInspect evaluates selection per archive for list/find/dry-run modes.
func RunInspect(
	zipPaths []string,
	opts Options,
	git *gitignore.RuleSet,
	rep *report.Reporter,
) error {
	listMode := opts.List
	findMode := opts.Find
	dryRun := opts.DryRun
	pr := pipelineReporter{inner: rep}

	eng, err := NewEngine(opts, git)
	if err != nil {
		return err
	}

	failures := 0
	for _, zip := range zipPaths {
		res, err := eng.EvaluateArchive(zip)
		if err != nil {
			failures++
			rep.Error(zip, err.Error())
			continue
		}
		if listMode {
			for _, name := range res.AllEntries {
				pr.Matched(zip, name, "", true)
			}
			continue
		}
		for _, name := range res.PruneSet {
			rid := ""
			if opts.Explain {
				rid = res.WinnerMap[name]
			}
			if dryRun {
				pr.Removed(zip, name, rid)
			} else if findMode {
				pr.Matched(zip, name, rid, false)
			}
		}
	}
	pr.Summary(len(zipPaths), failures, 0)
	if failures > 0 {
		return fmt.Errorf("%d file(s) failed", failures)
	}
	return nil
}

// OptionsFromCLI maps CLI-style flags into selection.Options.
func OptionsFromCLI(
	list, find, dryRun, explain, invert, matchAll, regex, ignoreCase bool,
	excludeDirs, excludeFiles, excludePaths, keepDirs, keepFiles, keepPaths []string,
	minSize *int64,
) Options {
	return Options{
		List:         list,
		Find:         find,
		DryRun:       dryRun,
		Explain:      explain,
		ExcludeDirs:  excludeDirs,
		ExcludeFiles: excludeFiles,
		ExcludePaths: excludePaths,
		KeepDirs:     keepDirs,
		KeepFiles:    keepFiles,
		KeepPaths:    keepPaths,
		InvertMatch:  invert,
		MatchAll:     matchAll,
		Regex:        regex,
		IgnoreCase:   ignoreCase,
		MinSize:      minSize,
	}
}

var _ InspectReporter = pipelineReporter{}