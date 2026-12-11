package cli

import (
	"fmt"
	"io"
	"os"
	"strings"

	"github.com/fareedst/cln-zip/go/internal/clnzip/gitignore"
	"github.com/fareedst/cln-zip/go/internal/clnzip/report"
)

func (c *Config) UsesSelectionPipeline() bool {
	if c.List || c.Find || c.Explain || c.DryRun {
		return true
	}
	return len(c.ExcludePaths) > 0 || len(c.KeepPaths) > 0 || c.InvertMatch
}

// Config is the parsed CLI invocation.
type Config struct {
	ExcludeDirs    []string
	ExcludeFiles   []string
	ZipPaths       []string
	Gitignore      *gitignore.RuleSet
	GitMode        bool
	GitignoreFiles []string
	GitignoreStdin bool
	DryRun         bool
	JSONL          bool
	NoColor        bool
	ShowUnchanged  bool
	Stdout         io.Writer
	Stderr         io.Writer
	Stdin          io.Reader
	Help           bool
	Examples       bool
	List           bool
	Find           bool
	Explain        bool
	ExcludePaths   []string
	KeepPaths      []string
	InvertMatch    bool
}

// ParseArgv parses argv like the Ruby CLI (prescan + flags).
func ParseArgv(argv []string, stdin io.Reader, stdout, stderr io.Writer) (*Config, error) {
	if stdin == nil {
		stdin = os.Stdin
	}
	if stdout == nil {
		stdout = os.Stdout
	}
	if stderr == nil {
		stderr = os.Stderr
	}

	for _, arg := range argv {
		if strings.Contains(arg, "=") && strings.HasPrefix(arg, "--") {
			for key := range multiTargetOptions {
				if strings.HasPrefix(arg, key+"=") {
					return nil, &UsageError{Msg: fmt.Sprintf("invalid option %s", arg)}
				}
			}
		}
	}

	remaining, groups, err := ExtractMultiTargetOptions(argv)
	if err != nil {
		return nil, err
	}

	cfg := &Config{Stdout: stdout, Stderr: stderr, Stdin: stdin}
	cfg.ExcludeDirs = append(cfg.ExcludeDirs, groups.ExcludeDirs...)
	cfg.ExcludeFiles = append(cfg.ExcludeFiles, groups.ExcludeFiles...)
	cfg.GitignoreFiles = append(cfg.GitignoreFiles, groups.GitignoreFiles...)

	zipPositional, err := parseSingularFlags(remaining, cfg)
	if err != nil {
		return nil, err
	}
	cfg.ZipPaths = append(zipPositional, groups.Zips...)

	if cfg.Help || cfg.Examples {
		return cfg, nil
	}

	rep := report.NewReporter(cfg.Stdout, cfg.Stderr, cfg.JSONL, false, cfg.DryRun)
	cwd, _ := os.Getwd()
	rules, err := gitignore.LoadRules(
		cfg.GitMode,
		cfg.GitignoreFiles,
		cfg.GitignoreStdin,
		cfg.Stdin,
		cwd,
		rep,
	)
	if err != nil {
		return nil, err
	}
	if rules != nil && !rules.Empty() {
		cfg.Gitignore = rules
	}

	hasManual := len(cfg.ExcludeDirs) > 0 || len(cfg.ExcludeFiles) > 0 || len(cfg.ExcludePaths) > 0
	hasGit := cfg.Gitignore != nil && !cfg.Gitignore.Empty()
	if !cfg.List && !hasManual && !hasGit {
		return nil, &UsageError{Msg: "at least one exclude rule is required"}
	}
	if len(cfg.ZipPaths) == 0 {
		return nil, &UsageError{Msg: "at least one ZIP file is required"}
	}
	return cfg, nil
}

func parseSingularFlags(argv []string, cfg *Config) ([]string, error) {
	var zips []string
	needValue := func(i int, opt string) (string, error) {
		if i+1 >= len(argv) {
			return "", &UsageError{Msg: fmt.Sprintf("%s: flag needs an argument", opt)}
		}
		return argv[i+1], nil
	}
	for i := 0; i < len(argv); i++ {
		tok := argv[i]
		if tok == "--" {
			zips = append(zips, argv[i+1:]...)
			break
		}
		if !strings.HasPrefix(tok, "-") {
			zips = append(zips, tok)
			continue
		}
		switch tok {
		case "--git-mode":
			cfg.GitMode = true
		case "--gitignore-stdin":
			cfg.GitignoreStdin = true
		case "--gitignore":
			v, err := needValue(i, tok)
			if err != nil {
				return nil, err
			}
			cfg.GitignoreFiles = append(cfg.GitignoreFiles, v)
			i++
		case "--exclude-dir":
			v, err := needValue(i, tok)
			if err != nil {
				return nil, err
			}
			cfg.ExcludeDirs = append(cfg.ExcludeDirs, v)
			i++
		case "--exclude-file":
			v, err := needValue(i, tok)
			if err != nil {
				return nil, err
			}
			cfg.ExcludeFiles = append(cfg.ExcludeFiles, v)
			i++
		case "--list":
			cfg.List = true
		case "--find":
			cfg.Find = true
		case "--explain":
			cfg.Explain = true
		case "--exclude-path":
			v, err := needValue(i, tok)
			if err != nil {
				return nil, err
			}
			cfg.ExcludePaths = append(cfg.ExcludePaths, v)
			i++
		case "--keep-path":
			v, err := needValue(i, tok)
			if err != nil {
				return nil, err
			}
			cfg.KeepPaths = append(cfg.KeepPaths, v)
			i++
		case "--invert-match":
			cfg.InvertMatch = true
		case "--dry-run":
			cfg.DryRun = true
		case "--jsonl":
			cfg.JSONL = true
		case "--no-color":
			cfg.NoColor = true
		case "--show-unchanged":
			cfg.ShowUnchanged = true
		case "--examples":
			cfg.Examples = true
		case "-h", "--help":
			cfg.Help = true
		default:
			return nil, &UsageError{Msg: fmt.Sprintf("invalid option %s", tok)}
		}
	}
	return zips, nil
}