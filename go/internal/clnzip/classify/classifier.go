package classify

import (
	"archive/zip"

	"github.com/fareedst/cln-zip/go/internal/clnzip/gitignore"
)

// Decision is keep or prune for one ZIP entry.
type Decision string

const (
	DecisionKeep  Decision = "keep"
	DecisionPrune Decision = "prune"
)

// EntryDecision pairs an entry name with a prune decision.
type EntryDecision struct {
	Entry    string
	Decision Decision
}

// GitignoreEvaluator matches gitignore rule sets.
type GitignoreEvaluator interface {
	Ignored(entryName string, directory bool) bool
}

// Classifier applies manual excludes and optional gitignore rules.
type Classifier struct {
	excludeDirs  []ExcludePattern
	excludeFiles []ExcludePattern
	gitignore    GitignoreEvaluator
}

// NewClassifier builds a classifier from exclude lists and optional gitignore.
func NewClassifier(excludeDirs, excludeFiles []string, git *gitignore.RuleSet) (*Classifier, error) {
	dirPatterns, err := NormalizePatterns(excludeDirs, "directory")
	if err != nil {
		return nil, err
	}
	filePatterns, err := NormalizePatterns(excludeFiles, "file")
	if err != nil {
		return nil, err
	}
	var gi GitignoreEvaluator
	if git != nil && !git.Empty() {
		gi = git
	}
	return &Classifier{
		excludeDirs:  dirPatterns,
		excludeFiles: filePatterns,
		gitignore:    gi,
	}, nil
}

// MustNewClassifier panics on invalid patterns (tests only).
func MustNewClassifier(excludeDirs, excludeFiles []string, git *gitignore.RuleSet) *Classifier {
	c, err := NewClassifier(excludeDirs, excludeFiles, git)
	if err != nil {
		panic(err)
	}
	return c
}

// Prune reports whether entryName should be removed.
func (c *Classifier) Prune(entryName string) bool {
	components := normalizedComponents(entryName)
	manualDir := false
	for _, pattern := range c.excludeDirs {
		if subsequenceMatch(components, pattern.Components, pattern.Anchored) {
			manualDir = true
			break
		}
	}
	manualFile := false
	if !directoryEntry(entryName) {
		for _, pattern := range c.excludeFiles {
			if suffixMatch(components, pattern.Components, pattern.Anchored) {
				manualFile = true
				break
			}
		}
	}
	var gitMatch bool
	if c.gitignore != nil {
		gitMatch = c.gitignore.Ignored(entryName, directoryEntry(entryName))
	}
	return manualDir || manualFile || gitMatch
}

// EachDecision opens zipPath and returns one decision per entry.
func (c *Classifier) EachDecision(zipPath string) ([]EntryDecision, error) {
	r, err := zip.OpenReader(zipPath)
	if err != nil {
		return nil, err
	}
	defer r.Close()
	out := make([]EntryDecision, 0, len(r.File))
	for _, entry := range r.File {
		d := DecisionKeep
		if c.Prune(entry.Name) {
			d = DecisionPrune
		}
		out = append(out, EntryDecision{Entry: entry.Name, Decision: d})
	}
	return out, nil
}
