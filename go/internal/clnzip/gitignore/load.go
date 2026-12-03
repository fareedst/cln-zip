package gitignore

import (
	"fmt"
	"io"
	"os"
	"path/filepath"
)

// Loader surfaces warnings during rule load.
type Loader interface {
	Warning(zip, message string)
}

// LoadRules builds a RuleSet from git-mode, files, and optional stdin.
func LoadRules(gitMode bool, files []string, readStdin bool, stdin io.Reader, cwd string, warn Loader) (*RuleSet, error) {
	rs := NewRuleSet()
	if gitMode {
		path := filepath.Join(cwd, ".gitignore")
		if st, err := os.Stat(path); err == nil && !st.IsDir() {
			if err := rs.AppendFile(path); err != nil {
				return nil, err
			}
		} else if warn != nil {
			warn.Warning("", fmt.Sprintf(".gitignore not found in %s", cwd))
		}
	}
	for _, file := range files {
		if err := rs.AppendFile(file); err != nil {
			return nil, err
		}
	}
	if readStdin && stdin != nil {
		rs.AppendReader(stdin)
	}
	return rs, nil
}