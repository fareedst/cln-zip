package selection

import (
	"archive/zip"
	"fmt"
	"path/filepath"
	"regexp"
	"sort"
	"strings"

	"github.com/fareedst/cln-zip/go/internal/clnzip/classify"
	"github.com/fareedst/cln-zip/go/internal/clnzip/gitignore"
)

type compiledRule struct {
	source  string
	kind    string
	pattern string
	id      string
}

type entryMeta struct {
	name      string
	size      int64
	directory bool
}

// Result is one archive evaluation.
type Result struct {
	PruneSet    []string
	WinnerMap   map[string]string
	AllEntries  []string
}

// Engine evaluates prune sets for archive query.
type Engine struct {
	opts  Options
	git   *gitignore.RuleSet
	rules []compiledRule
}

// NewEngine builds an engine; git may be nil.
func NewEngine(opts Options, git *gitignore.RuleSet) (*Engine, error) {
	e := &Engine{opts: opts, git: git}
	e.rules = e.compileRules()
	return e, nil
}

// EvaluateArchive opens zipPath and returns prune/list results.
func (e *Engine) EvaluateArchive(zipPath string) (Result, error) {
	entries, err := e.loadEntries(zipPath)
	if err != nil {
		return Result{}, err
	}
	if e.opts.List {
		names := make([]string, 0, len(entries))
		for _, en := range entries {
			names = append(names, normalizeEntryPath(en.name))
		}
		sort.Strings(names)
		return Result{AllEntries: names}, nil
	}
	prune, winners := e.evaluateEntries(entries)
	return Result{
		PruneSet:   prune,
		WinnerMap:  winners,
		AllEntries: entryNamesSorted(entries),
	}, nil
}

func (e *Engine) compileRules() []compiledRule {
	var rules []compiledRule
	ordinal := map[string]int{}
	add := func(source, kind, pattern string) {
		ordinal[source]++
		rules = append(rules, compiledRule{
			source: source, kind: kind, pattern: pattern,
			id: fmt.Sprintf("%s:%d", source, ordinal[source]),
		})
	}
	for _, p := range e.opts.ExcludeDirs {
		add("exclude_dir", "exclude_dir", p)
	}
	for _, p := range e.opts.ExcludeFiles {
		add("exclude_file", "exclude_file", p)
	}
	for _, p := range e.opts.ExcludePaths {
		add("exclude_path", "exclude_path", p)
	}
	for _, p := range e.opts.KeepDirs {
		add("keep_dir", "keep_dir", p)
	}
	for _, p := range e.opts.KeepFiles {
		add("keep_file", "keep_file", p)
	}
	for _, p := range e.opts.KeepPaths {
		add("keep_path", "keep_path", p)
	}
	return rules
}

func (e *Engine) loadEntries(zipPath string) ([]entryMeta, error) {
	r, err := zip.OpenReader(zipPath)
	if err != nil {
		return nil, err
	}
	defer r.Close()
	var out []entryMeta
	for _, f := range r.File {
		out = append(out, entryMeta{
			name:      f.Name,
			size:      int64(f.UncompressedSize64),
			directory: f.FileInfo().IsDir() || directoryEntry(f.Name),
		})
	}
	return out, nil
}

func (e *Engine) evaluateEntries(entries []entryMeta) ([]string, map[string]string) {
	var prune []string
	winners := map[string]string{}
	for _, meta := range entries {
		name := normalizeEntryPath(meta.name)
		protected := e.keepMatch(meta)
		candidate := e.composeCandidate(meta)
		if e.opts.InvertMatch {
			candidate = !candidate
		}
		if protected || !candidate {
			continue
		}
		prune = append(prune, name)
		winners[name] = e.winningExcludeID(meta)
	}
	sort.Strings(prune)
	return prune, winners
}

func (e *Engine) composeCandidate(meta entryMeta) bool {
	manual := e.manualPatternHit(meta)
	git := e.gitignoreMatch(meta)
	var patternHit bool
	if e.opts.MatchAll {
		patternHit = manual && (git || e.git == nil || e.git.Empty())
	} else {
		patternHit = manual || git
	}
	if !patternHit {
		return false
	}
	if e.opts.MinSize != nil || e.opts.MaxSize != nil {
		if meta.directory {
			return false
		}
		if !manual && !git {
			return false
		}
		if e.opts.MinSize != nil && meta.size < *e.opts.MinSize {
			return false
		}
		if e.opts.MaxSize != nil && meta.size > *e.opts.MaxSize {
			return false
		}
	}
	return true
}

func (e *Engine) manualPatternHit(meta entryMeta) bool {
	var hits []bool
	for _, rule := range e.rules {
		if !excludeKind(rule.kind) {
			continue
		}
		hits = append(hits, e.ruleMatches(meta, rule))
	}
	if len(hits) == 0 {
		return false
	}
	if e.opts.MatchAll {
		for _, h := range hits {
			if !h {
				return false
			}
		}
		return true
	}
	for _, h := range hits {
		if h {
			return true
		}
	}
	return false
}

func (e *Engine) gitignoreMatch(meta entryMeta) bool {
	if e.git == nil || e.git.Empty() {
		return false
	}
	return e.git.Ignored(meta.name, meta.directory)
}

func (e *Engine) keepMatch(meta entryMeta) bool {
	for _, rule := range e.rules {
		if strings.HasPrefix(rule.kind, "keep_") && e.ruleMatches(meta, rule) {
			return true
		}
	}
	return false
}

func (e *Engine) winningExcludeID(meta entryMeta) string {
	for _, rule := range e.rules {
		if !excludeKind(rule.kind) || !e.ruleMatches(meta, rule) {
			continue
		}
		return rule.id
	}
	if e.gitignoreMatch(meta) {
		return "gitignore:1"
	}
	return ""
}

func excludeKind(kind string) bool {
	return kind == "exclude_dir" || kind == "exclude_file" || kind == "exclude_path"
}

func (e *Engine) ruleMatches(meta entryMeta, rule compiledRule) bool {
	switch rule.kind {
	case "exclude_dir", "keep_dir":
		return e.dirPatternMatch(meta.name, rule.pattern)
	case "exclude_file", "keep_file":
		if meta.directory {
			return false
		}
		return e.filePatternMatch(meta.name, rule.pattern)
	case "exclude_path", "keep_path":
		return e.pathRuleMatch(meta.name, rule.pattern)
	default:
		return false
	}
}

func (e *Engine) dirPatternMatch(entryName, pattern string) bool {
	pat, err := classify.ParsePattern(pattern, "directory")
	if err != nil {
		return false
	}
	comps := pathComponents(entryName)
	return classifySubsequence(comps, pat.Components, pat.Anchored, e.opts.Regex, e.opts.IgnoreCase)
}

func (e *Engine) filePatternMatch(entryName, pattern string) bool {
	pat, err := classify.ParsePattern(pattern, "file")
	if err != nil {
		return false
	}
	comps := pathComponents(entryName)
	return classifySuffix(comps, pat.Components, pat.Anchored, e.opts.Regex, e.opts.IgnoreCase)
}

func (e *Engine) pathRuleMatch(entryName, pattern string) bool {
	if strings.Contains(pattern, "**") {
		return pathDoublestarMatch(entryName, pattern)
	}
	return fullPathMatch(entryName, pattern, e.opts.Regex, e.opts.IgnoreCase)
}

func classifySubsequence(components, patternComponents []string, anchored, regex, ignoreCase bool) bool {
	length := len(patternComponents)
	if length == 0 || len(components) < length {
		return false
	}
	starts := []int{0}
	if !anchored {
		starts = make([]int, 0, len(components)-length+1)
		for i := 0; i <= len(components)-length; i++ {
			starts = append(starts, i)
		}
	}
	for _, start := range starts {
		ok := true
		for i, p := range patternComponents {
			if !matchComponent(p, components[start+i], regex, ignoreCase) {
				ok = false
				break
			}
		}
		if ok {
			return true
		}
	}
	return false
}

func classifySuffix(components, patternComponents []string, anchored, regex, ignoreCase bool) bool {
	length := len(patternComponents)
	if length == 0 || len(components) < length {
		return false
	}
	start := len(components) - length
	if anchored && start != 0 {
		return false
	}
	for i, p := range patternComponents {
		if !matchComponent(p, components[start+i], regex, ignoreCase) {
			return false
		}
	}
	return true
}

func matchComponent(pattern, component string, regex, ignoreCase bool) bool {
	if regex {
		re, err := regexp.Compile(pattern)
		if err != nil {
			panic(err)
		}
		return re.MatchString(component)
	}
	if ignoreCase {
		ok, _ := filepath.Match(strings.ToLower(pattern), strings.ToLower(component))
		return ok
	}
	return componentGlob(pattern, component)
}

func entryNamesSorted(entries []entryMeta) []string {
	names := make([]string, 0, len(entries))
	for _, e := range entries {
		names = append(names, normalizeEntryPath(e.name))
	}
	sort.Strings(names)
	return names
}