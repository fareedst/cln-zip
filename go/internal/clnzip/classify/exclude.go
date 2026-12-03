// Package classify implements entry matching for ZIP prune decisions.
// [IMPL-CLN_ZIP_ENTRY_CLASSIFIER_GO] [REQ-CLN_ZIP_EXCLUDE_PATTERN_SEMANTICS]
package classify

import (
	"fmt"
	"path/filepath"
	"strings"
)

// ExcludePattern is a parsed manual exclude rule.
type ExcludePattern struct {
	Anchored   bool
	Components []string
}

// ParsePattern parses one exclude-dir or exclude-file pattern.
func ParsePattern(name, label string) (ExcludePattern, error) {
	if name == "" || strings.ContainsRune(name, 0) || strings.Contains(name, `\`) {
		return ExcludePattern{}, fmt.Errorf("invalid exclude %s pattern: %q", label, name)
	}
	anchored := strings.HasPrefix(name, "/")
	path := name
	if anchored {
		path = path[1:]
	}
	path = strings.ReplaceAll(path, `\`, `/`)
	if path == "" {
		return ExcludePattern{}, fmt.Errorf("invalid exclude %s pattern: %q", label, name)
	}
	parts := strings.Split(path, "/")
	for _, c := range parts {
		if c == "" || c == "." || c == ".." {
			return ExcludePattern{}, fmt.Errorf("invalid exclude %s pattern: %q", label, name)
		}
	}
	return ExcludePattern{Anchored: anchored, Components: parts}, nil
}

// NormalizePatterns parses and freezes a list of exclude patterns.
func NormalizePatterns(names []string, label string) ([]ExcludePattern, error) {
	out := make([]ExcludePattern, 0, len(names))
	for _, n := range names {
		p, err := ParsePattern(n, label)
		if err != nil {
			return nil, err
		}
		out = append(out, p)
	}
	return out, nil
}

func componentMatchGlob(pattern, component string) bool {
	ok, _ := filepath.Match(pattern, component)
	return ok
}

func subsequenceMatch(components, patternComponents []string, anchored bool) bool {
	length := len(patternComponents)
	if length == 0 || len(components) < length {
		return false
	}
	var starts []int
	if anchored {
		starts = []int{0}
	} else {
		for i := 0; i <= len(components)-length; i++ {
			starts = append(starts, i)
		}
	}
	for _, start := range starts {
		if componentsMatchGlob(components[start:start+length], patternComponents) {
			return true
		}
	}
	return false
}

func suffixMatch(components, patternComponents []string, anchored bool) bool {
	length := len(patternComponents)
	if length == 0 || len(components) < length {
		return false
	}
	start := len(components) - length
	if anchored && start != 0 {
		return false
	}
	return componentsMatchGlob(components[start:], patternComponents)
}

func componentsMatchGlob(entryComponents, patternComponents []string) bool {
	if len(entryComponents) != len(patternComponents) {
		return false
	}
	for i, pattern := range patternComponents {
		if !componentMatchGlob(pattern, entryComponents[i]) {
			return false
		}
	}
	return true
}

func normalizedComponents(entryName string) []string {
	n := strings.ReplaceAll(entryName, `\`, `/`)
	parts := strings.Split(n, "/")
	out := make([]string, 0, len(parts))
	for _, p := range parts {
		if p != "" {
			out = append(out, p)
		}
	}
	return out
}

func directoryEntry(entryName string) bool {
	return strings.HasSuffix(strings.ReplaceAll(entryName, `\`, `/`), "/")
}