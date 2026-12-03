package cli

import (
	"bytes"
	"os"
	"strings"
	"testing"

	"github.com/fareedst/cln-zip/go/internal/clnzip/report"
)

// metric: parse_cli_requires_excludes
func TestParseCliRequiresExcludes(t *testing.T) {
	_, err := ParseArgv([]string{"sample.zip"}, nil, &bytes.Buffer{}, &bytes.Buffer{})
	if err == nil {
		t.Fatal("expected error")
	}
	if !strings.Contains(err.Error(), "at least one exclude rule") {
		t.Fatalf("%v", err)
	}
}

// metric: parse_cli_requires_zip_paths
func TestParseCliRequiresZipPaths(t *testing.T) {
	_, err := ParseArgv([]string{"--exclude-dir", "node_modules"}, nil, &bytes.Buffer{}, &bytes.Buffer{})
	if err == nil {
		t.Fatal("expected error")
	}
	if !strings.Contains(err.Error(), "at least one ZIP file") {
		t.Fatalf("%v", err)
	}
}

// metric: plural_exclude_dirs_expands_to_singular
func TestPluralExcludeDirsExpandsToSingular(t *testing.T) {
	cfg, err := ParseArgv([]string{"x.zip", "--exclude-dirs", "a", "b", "c"}, nil, &bytes.Buffer{}, &bytes.Buffer{})
	if err != nil {
		t.Fatal(err)
	}
	if len(cfg.ExcludeDirs) != 3 || cfg.ZipPaths[0] != "x.zip" {
		t.Fatalf("%v %v", cfg.ExcludeDirs, cfg.ZipPaths)
	}
}

// metric: plural_group_ends_at_next_option
func TestPluralGroupEndsAtNextOption(t *testing.T) {
	cfg, err := ParseArgv([]string{"x.zip", "--exclude-dirs", "a", "b", "--exclude-file", "f"}, nil, &bytes.Buffer{}, &bytes.Buffer{})
	if err != nil {
		t.Fatal(err)
	}
	if len(cfg.ExcludeDirs) != 2 || len(cfg.ExcludeFiles) != 1 {
		t.Fatalf("%v %v", cfg.ExcludeDirs, cfg.ExcludeFiles)
	}
}

// metric: zips_option_collects_archives
func TestZipsOptionCollectsArchives(t *testing.T) {
	cfg, err := ParseArgv([]string{"x.zip", "--exclude-file", "f", "--zips", "a.zip", "b.zip"}, nil, &bytes.Buffer{}, &bytes.Buffer{})
	if err != nil {
		t.Fatal(err)
	}
	want := []string{"x.zip", "a.zip", "b.zip"}
	if len(cfg.ZipPaths) != 3 {
		t.Fatalf("%v", cfg.ZipPaths)
	}
	for i := range want {
		if cfg.ZipPaths[i] != want[i] {
			t.Fatalf("%v", cfg.ZipPaths)
		}
	}
}

// metric: plural_option_without_targets_raises
func TestPluralOptionWithoutTargetsRaises(t *testing.T) {
	_, err := ParseArgv([]string{"--exclude-dirs", "--exclude-file", "f", "x.zip"}, nil, &bytes.Buffer{}, &bytes.Buffer{})
	if err == nil {
		t.Fatal("expected error")
	}
	_, err = ParseArgv([]string{"x.zip", "--exclude-files", "f", "--exclude-dirs"}, nil, &bytes.Buffer{}, &bytes.Buffer{})
	if err == nil {
		t.Fatal("expected error")
	}
}

// metric: equals_form_is_rejected
func TestEqualsFormIsRejected(t *testing.T) {
	_, err := ParseArgv([]string{"--exclude-dirs=a", "x.zip"}, nil, &bytes.Buffer{}, &bytes.Buffer{})
	if err == nil {
		t.Fatal("expected error")
	}
}

// metric: bare_double_dash_ends_plural_group
func TestBareDoubleDashEndsPluralGroup(t *testing.T) {
	cfg, err := ParseArgv([]string{"--exclude-dirs", "a", "--", "x.zip"}, nil, &bytes.Buffer{}, &bytes.Buffer{})
	if err != nil {
		t.Fatal(err)
	}
	if len(cfg.ExcludeDirs) != 1 || cfg.ZipPaths[0] != "x.zip" {
		t.Fatalf("%v %v", cfg.ExcludeDirs, cfg.ZipPaths)
	}
}

// metric: parse_cli_show_unchanged_flag
func TestParseCliShowUnchangedFlag(t *testing.T) {
	cfg, err := ParseArgv([]string{"--exclude-dir", "node_modules", "--show-unchanged", "sample.zip"}, nil, &bytes.Buffer{}, &bytes.Buffer{})
	if err != nil {
		t.Fatal(err)
	}
	if !cfg.ShowUnchanged {
		t.Fatal("expected show unchanged")
	}
}

// metric: color_tty_gating
func TestColorTTYGating(t *testing.T) {
	os.Unsetenv("NO_COLOR")
	tty := TtyWriter{Writer: &bytes.Buffer{}}
	if !report.ColorEnabled(tty, false) {
		t.Fatal("tty")
	}
	if report.ColorEnabled(&bytes.Buffer{}, false) {
		t.Fatal("non-tty")
	}
	if report.ColorEnabled(tty, true) {
		t.Fatal("no-color flag")
	}
	t.Setenv("NO_COLOR", "1")
	if report.ColorEnabled(tty, false) {
		t.Fatal("NO_COLOR=1")
	}
	t.Setenv("NO_COLOR", "")
	if !report.ColorEnabled(tty, false) {
		t.Fatal("empty NO_COLOR")
	}
}

// metric: help_color
func TestHelpColor(t *testing.T) {
	var buf bytes.Buffer
	WriteHelp(&buf, false, false)
	if strings.Contains(buf.String(), "\x1b[") {
		t.Fatal("plain help should not have ansi")
	}
	var colored bytes.Buffer
	WriteHelp(TtyWriter{Writer: &colored}, false, false)
	if !strings.Contains(colored.String(), "\x1b[") {
		t.Fatal("tty help should have ansi")
	}
}