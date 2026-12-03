package cli

import "strings"

// [IMPL-CLN_ZIP_ARGV_PRESCAN_GO] [ARCH-CLN_ZIP_ARGV_PRESCAN_GO] [REQ-CLN_ZIP_MULTI_TARGET_OPTIONS]

var multiTargetOptions = map[string]struct{}{
	"--exclude-dirs":    {},
	"--exclude-files":   {},
	"--gitignore-files": {},
	"--zips":            {},
}

// PluralGroups holds targets collected before flag parsing.
type PluralGroups struct {
	ExcludeDirs      []string
	ExcludeFiles     []string
	GitignoreFiles   []string
	Zips             []string
}

// ExtractMultiTargetOptions splits plural option runs from argv.
func ExtractMultiTargetOptions(argv []string) (remaining []string, groups PluralGroups, err error) {
	i := 0
	for i < len(argv) {
		token := argv[i]
		if strings.Contains(token, "=") && strings.HasPrefix(token, "--") {
			return nil, groups, &UsageError{Msg: fmtInvalidEquals(token)}
		}
		if _, ok := multiTargetOptions[token]; ok {
			i++
			var targets []string
			for i < len(argv) && !stringsHasOptionPrefix(argv[i]) {
				targets = append(targets, argv[i])
				i++
			}
			if len(targets) == 0 {
				return nil, groups, &MissingArgError{Option: token}
			}
			switch token {
			case "--exclude-dirs":
				groups.ExcludeDirs = append(groups.ExcludeDirs, targets...)
			case "--exclude-files":
				groups.ExcludeFiles = append(groups.ExcludeFiles, targets...)
			case "--gitignore-files":
				groups.GitignoreFiles = append(groups.GitignoreFiles, targets...)
			case "--zips":
				groups.Zips = append(groups.Zips, targets...)
			}
			continue
		}
		if token == "--" {
			remaining = append(remaining, argv[i:]...)
			break
		}
		remaining = append(remaining, token)
		i++
	}
	return remaining, groups, nil
}

func stringsHasOptionPrefix(s string) bool {
	return len(s) > 0 && s[0] == '-'
}