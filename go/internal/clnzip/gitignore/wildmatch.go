package gitignore

import (
	"path/filepath"
	"regexp"
	"strings"
)

// MatchPattern implements gitignore wildmatch semantics for one rule pattern.
func MatchPattern(pattern, path string, directoryOnly, anchored, hasSlash bool) bool {
	if path == "" {
		return false
	}
	path = strings.ReplaceAll(path, `\`, `/`)
	matchPattern := pattern
	matchAnchored := anchored
	if !hasSlash && !matchAnchored {
		matchPattern = "**/" + matchPattern
	} else if hasSlash {
		matchAnchored = true
	}
	matched := matchGlob(matchPattern, path, matchAnchored)
	if !matched {
		return false
	}
	if !directoryOnly {
		return true
	}
	return directoryOnly
}

func matchGlob(pattern, path string, anchored bool) bool {
	if strings.Contains(pattern, "**") {
		re := compileDoubleStarPattern(pattern, anchored)
		return re.MatchString(path)
	}
	if anchored {
		ok, _ := filepath.Match(pattern, path)
		return ok
	}
	parts := strings.Split(path, "/")
	for i := range parts {
		suffix := strings.Join(parts[i:], "/")
		ok, _ := filepath.Match(pattern, suffix)
		if ok {
			return true
		}
	}
	return false
}

func compileDoubleStarPattern(pattern string, anchored bool) *regexp.Regexp {
	var source strings.Builder
	source.WriteString(`\A`)
	index := 0
	for index < len(pattern) {
		char := pattern[index]
		if char == '\\' && index+1 < len(pattern) {
			source.WriteString(regexp.QuoteMeta(string(pattern[index+1])))
			index += 2
			continue
		}
		if index+3 <= len(pattern) && pattern[index:index+3] == "**/" {
			source.WriteString(`(?:.*/)*`)
			index += 3
			continue
		}
		if index+2 <= len(pattern) && pattern[index:index+2] == "**" {
			source.WriteString(`.*`)
			index += 2
			if index < len(pattern) && pattern[index] == '/' {
				source.WriteString(`/`)
				index++
			}
			continue
		}
		switch char {
		case '*':
			source.WriteString(`[^/]*`)
		case '?':
			source.WriteString(`[^/]`)
		default:
			source.WriteString(regexp.QuoteMeta(string(char)))
		}
		index++
	}
	source.WriteString(`\z`)
	if !anchored {
		// non-anchored ** patterns still use \A..\z on full suffix paths from caller
	}
	re, _ := regexp.Compile(source.String())
	return re
}