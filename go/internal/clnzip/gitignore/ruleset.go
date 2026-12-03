// Package gitignore evaluates .gitignore-style rules for ZIP entries.
// [IMPL-CLN_ZIP_GITIGNORE_ENGINE_GO] [ARCH-CLN_ZIP_GITIGNORE_ENGINE_GO] [REQ-CLN_ZIP_GITIGNORE_RULES]
package gitignore

import (
	"bufio"
	"fmt"
	"io"
	"os"
	"strings"
)

// Rule is one parsed gitignore line.
type Rule struct {
	Pattern       string
	Negated       bool
	DirectoryOnly bool
	Anchored      bool
	HasSlash      bool
}

// RuleSet holds ordered gitignore rules (last match wins).
type RuleSet struct {
	rules []Rule
}

// NewRuleSet creates an empty rule set.
func NewRuleSet() *RuleSet {
	return &RuleSet{}
}

// Empty reports whether no rules are loaded.
func (rs *RuleSet) Empty() bool {
	return len(rs.rules) == 0
}

// AppendLine parses and appends one gitignore line.
func (rs *RuleSet) AppendLine(line string) {
	rule := parseLine(line)
	if rule == nil {
		return
	}
	rs.rules = append(rs.rules, *rule)
}

// AppendFile reads rules from a file path.
func (rs *RuleSet) AppendFile(path string) error {
	info, err := os.Stat(path)
	if err != nil || info.IsDir() {
		return fmt.Errorf("gitignore file not found: %s", path)
	}
	f, err := os.Open(path)
	if err != nil {
		return fmt.Errorf("gitignore file not found: %s", path)
	}
	defer f.Close()
	sc := bufio.NewScanner(f)
	for sc.Scan() {
		rs.AppendLine(sc.Text())
	}
	return sc.Err()
}

// AppendReader reads rules from an io.Reader.
func (rs *RuleSet) AppendReader(r io.Reader) {
	sc := bufio.NewScanner(r)
	for sc.Scan() {
		rs.AppendLine(sc.Text())
	}
}

// Ignored reports whether entryName is excluded (directory flag from ZIP entry).
func (rs *RuleSet) Ignored(entryName string, directory bool) bool {
	path := normalizeEntryPath(entryName)
	if path == "" {
		return false
	}
	checks := pathsToCheck(path, directory)
	ignored := false
	for index, check := range checks {
		checkPath, checkDirectory := check.path, check.directory
		for _, rule := range rs.rules {
			if !ruleMatches(rule, checkPath, checkDirectory) {
				continue
			}
			ignored = !rule.Negated
		}
		if ignored && index < len(checks)-1 {
			return true
		}
	}
	return ignored
}

func parseLine(rawLine string) *Rule {
	line := stripTrailingSpaces(rawLine)
	line = stripComment(line)
	line = strings.TrimSpace(line)
	if line == "" {
		return nil
	}
	negated := false
	if strings.HasPrefix(line, "!") {
		negated = true
		line = strings.TrimSpace(line[1:])
		if line == "" {
			return nil
		}
	}
	directoryOnly := strings.HasSuffix(line, "/")
	if directoryOnly {
		line = strings.TrimSuffix(line, "/")
	}
	anchored := strings.HasPrefix(line, "/")
	if anchored {
		line = line[1:]
	}
	if line == "" {
		return nil
	}
	hasSlash := strings.Contains(line, "/")
	return &Rule{
		Pattern:       unescapePattern(line),
		Negated:       negated,
		DirectoryOnly: directoryOnly,
		Anchored:      anchored,
		HasSlash:      hasSlash,
	}
}

func stripTrailingSpaces(line string) string {
	runes := []rune(line)
	for len(runes) > 0 && (runes[len(runes)-1] == ' ' || runes[len(runes)-1] == '\t') {
		if len(runes) >= 2 && runes[len(runes)-2] == '\\' {
			break
		}
		runes = runes[:len(runes)-1]
	}
	return string(runes)
}

func stripComment(line string) string {
	var result strings.Builder
	escaped := false
	for _, char := range line {
		if escaped {
			result.WriteRune(char)
			escaped = false
			continue
		}
		if char == '\\' {
			escaped = true
			result.WriteRune(char)
			continue
		}
		if char == '#' {
			break
		}
		result.WriteRune(char)
	}
	return result.String()
}

func unescapePattern(pattern string) string {
	var result strings.Builder
	escaped := false
	for _, char := range pattern {
		if escaped {
			result.WriteRune(char)
			escaped = false
			continue
		}
		if char == '\\' {
			escaped = true
			continue
		}
		result.WriteRune(char)
	}
	return result.String()
}

func normalizeEntryPath(entryName string) string {
	p := strings.ReplaceAll(entryName, `\`, `/`)
	p = strings.TrimSuffix(p, "/")
	return p
}

type pathCheck struct {
	path      string
	directory bool
}

func pathsToCheck(path string, directory bool) []pathCheck {
	parts := strings.Split(path, "/")
	checks := make([]pathCheck, 0, len(parts))
	for i := range parts {
		prefix := strings.Join(parts[:i+1], "/")
		prefixDirectory := i < len(parts)-1 || directory
		checks = append(checks, pathCheck{path: prefix, directory: prefixDirectory})
	}
	return checks
}

func ruleMatches(rule Rule, path string, directory bool) bool {
	if rule.DirectoryOnly && !directory {
		return false
	}
	return MatchPattern(rule.Pattern, path, rule.DirectoryOnly, rule.Anchored, rule.HasSlash)
}