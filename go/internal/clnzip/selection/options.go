// Package selection implements archive query selection (parity class C).
// [IMPL-CLN_ZIP_SELECTION_ENGINE_GO] [ARCH-CLN_ZIP_SELECTION_ENGINE] [REQ-CLN_ZIP_ARCHIVE_QUERY]
package selection

import (
	"strconv"
	"strings"
)

// Options mirrors Ruby CLI selection flags used by vectors.json.
type Options struct {
	List         bool
	Find         bool
	DryRun       bool
	ExcludeDirs  []string
	ExcludeFiles []string
	ExcludePaths []string
	KeepDirs     []string
	KeepFiles    []string
	KeepPaths    []string
	InvertMatch  bool
	MatchAll     bool
	Regex        bool
	IgnoreCase   bool
	MinSize      *int64
	MaxSize      *int64
	Explain      bool
}

// ParseArgv parses vector argv fragments (no ZIP path).
func ParseArgv(argv []string) (Options, error) {
	var o Options
	for i := 0; i < len(argv); i++ {
		switch argv[i] {
		case "--list":
			o.List = true
		case "--find":
			o.Find = true
		case "--dry-run":
			o.DryRun = true
		case "--explain":
			o.Explain = true
		case "--invert-match":
			o.InvertMatch = true
		case "--match-all":
			o.MatchAll = true
		case "--regex":
			o.Regex = true
		case "--ignore-case":
			o.IgnoreCase = true
		case "--exclude-dir":
			i++
			o.ExcludeDirs = append(o.ExcludeDirs, argv[i])
		case "--exclude-file":
			i++
			o.ExcludeFiles = append(o.ExcludeFiles, argv[i])
		case "--exclude-path":
			i++
			o.ExcludePaths = append(o.ExcludePaths, argv[i])
		case "--keep-dir":
			i++
			o.KeepDirs = append(o.KeepDirs, argv[i])
		case "--keep-file":
			i++
			o.KeepFiles = append(o.KeepFiles, argv[i])
		case "--keep-path":
			i++
			o.KeepPaths = append(o.KeepPaths, argv[i])
		case "--min-size":
			i++
			n, err := parseByteSize(argv[i])
			if err != nil {
				return o, err
			}
			o.MinSize = &n
		case "--max-size":
			i++
			n, err := parseByteSize(argv[i])
			if err != nil {
				return o, err
			}
			o.MaxSize = &n
		default:
			if strings.HasPrefix(argv[i], "-") {
				return o, errUnknownFlag(argv[i])
			}
		}
	}
	return o, nil
}

func parseByteSize(raw string) (int64, error) {
	s := strings.TrimSpace(strings.ToLower(raw))
	if s == "" {
		return 0, errInvalidSize(raw)
	}
	mult := int64(1)
	switch s[len(s)-1] {
	case 'k':
		mult = 1_000
		s = s[:len(s)-1]
	case 'm':
		mult = 1_000_000
		s = s[:len(s)-1]
	case 'g':
		mult = 1_000_000_000
		s = s[:len(s)-1]
	}
	n, err := strconv.ParseInt(s, 10, 64)
	if err != nil {
		return 0, errInvalidSize(raw)
	}
	return n * mult, nil
}

func errUnknownFlag(f string) error {
	return &UnsupportedFlagError{Flag: f}
}

// UnsupportedFlagError marks argv features handled only in CLI tests.
type UnsupportedFlagError struct {
	Flag string
}

func (e *UnsupportedFlagError) Error() string {
	return "unsupported in engine vector argv: " + e.Flag
}

func errInvalidSize(raw string) error {
	return &InvalidSizeError{Value: raw}
}

type InvalidSizeError struct {
	Value string
}

func (e *InvalidSizeError) Error() string {
	return "invalid size: " + e.Value
}