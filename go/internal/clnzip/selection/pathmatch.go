package selection

import (
	"path/filepath"
	"regexp"
	"strings"
)

func normalizeEntryPath(name string) string {
	return strings.TrimSuffix(strings.ReplaceAll(name, `\`, `/`), "/")
}

func directoryEntry(name string) bool {
	return strings.HasSuffix(strings.ReplaceAll(name, `\`, `/`), "/")
}

func pathDoublestarMatch(entryName, pattern string) bool {
	path := strings.ReplaceAll(entryName, `\`, `/`)
	pat := strings.ReplaceAll(pattern, `\`, `/`)
	if !strings.Contains(pat, "**") {
		return path == pat
	}
	re := globPathToRegexp(pat)
	return re.MatchString(path)
}

func globPathToRegexp(glob string) *regexp.Regexp {
	var b strings.Builder
	b.WriteString(`\A`)
	for i := 0; i < len(glob); i++ {
		if i+1 < len(glob) && glob[i:i+2] == "**" {
			b.WriteString(".*")
			i++
			continue
		}
		c := glob[i]
		switch c {
		case '*', '?', '.', '+', '(', ')', '|', '^', '$', '{', '}', '[', ']', '\\':
			b.WriteByte('\\')
			b.WriteByte(c)
		default:
			b.WriteByte(c)
		}
	}
	b.WriteString(`\z`)
	return regexp.MustCompile(b.String())
}

func fullPathMatch(entryName, pattern string, regex, ignoreCase bool) bool {
	path := strings.ReplaceAll(entryName, `\`, `/`)
	pat := strings.ReplaceAll(pattern, `\`, `/`)
	if regex {
		re, err := regexp.Compile(pat)
		if err != nil {
			panic(err)
		}
		return re.MatchString(path)
	}
	if ignoreCase {
		return strings.EqualFold(path, pat)
	}
	return path == pat
}

func pathComponents(entryName string) []string {
	parts := strings.Split(strings.ReplaceAll(entryName, `\`, `/`), "/")
	out := make([]string, 0, len(parts))
	for _, p := range parts {
		if p != "" {
			out = append(out, p)
		}
	}
	return out
}

func componentGlob(pattern, component string) bool {
	ok, _ := filepath.Match(pattern, component)
	return ok
}