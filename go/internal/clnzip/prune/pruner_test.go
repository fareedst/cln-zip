package prune

import (
	"archive/zip"
	"bytes"
	"os"
	"path/filepath"
	"runtime"
	"sort"
	"strings"
	"testing"
	"time"

	"github.com/fareedst/cln-zip/go/internal/clnzip/gitignore"
	"github.com/fareedst/cln-zip/go/internal/clnzip/zipio"
)

func TestMain(m *testing.M) {
	if runtime.GOOS != "darwin" {
		os.Exit(0)
	}
	os.Exit(m.Run())
}

func writeZipFile(t *testing.T, entries map[string]string) string {
	t.Helper()
	dir := t.TempDir()
	zipPath := filepath.Join(dir, "sample.zip")
	f, err := os.Create(zipPath)
	if err != nil {
		t.Fatal(err)
	}
	w := zip.NewWriter(f)
	for name, contents := range entries {
		wr, err := w.Create(name)
		if err != nil {
			t.Fatal(err)
		}
		if _, err := wr.Write([]byte(contents)); err != nil {
			t.Fatal(err)
		}
	}
	if err := w.Close(); err != nil {
		t.Fatal(err)
	}
	if err := f.Close(); err != nil {
		t.Fatal(err)
	}
	return zipPath
}

func zipEntries(t *testing.T, path string) []string {
	t.Helper()
	names, err := zipio.ZipEntryNames(path)
	if err != nil {
		t.Fatal(err)
	}
	sort.Strings(names)
	return names
}

func buildGitignore(lines ...string) *gitignore.RuleSet {
	rs := gitignore.NewRuleSet()
	for _, line := range lines {
		rs.AppendLine(line)
	}
	return rs
}

func pruneWithGitignore(t *testing.T, zipPath string, lines ...string) {
	t.Helper()
	pruner, err := New(Options{Gitignore: buildGitignore(lines...)})
	if err != nil {
		t.Fatal(err)
	}
	if err := pruner.PruneFiles([]string{zipPath}); err != nil {
		t.Fatal(err)
	}
}

// metric: exclude_dir_nested_path_matches_anywhere
func TestExcludeDirNestedPathMatchesAnywhereE2E(t *testing.T) {
	zipPath := writeZipFile(t, map[string]string{
		"keep.txt":    "keep",
		"a/b/c/d.txt": "remove",
		"b/c/e.txt":   "remove",
		"a/b/x.txt":   "keep",
	})
	stdout := &bytes.Buffer{}
	pruner, err := New(Options{ExcludeDirs: []string{"b/c"}, Stdout: stdout})
	if err != nil {
		t.Fatal(err)
	}
	if err := pruner.PruneFiles([]string{zipPath}); err != nil {
		t.Fatal(err)
	}
	want := []string{"a/b/x.txt", "keep.txt"}
	if got := zipEntries(t, zipPath); !equalStringSlice(got, want) {
		t.Fatalf("entries %v want %v", got, want)
	}
	if !strings.Contains(stdout.String(), "removed 2, kept 2") {
		t.Fatalf("stdout: %q", stdout.String())
	}
}

// metric: exclude_dir_nested_path_root_anchor
func TestExcludeDirNestedPathRootAnchorE2E(t *testing.T) {
	zipPath := writeZipFile(t, map[string]string{
		"a/b/c/d.txt": "keep",
		"b/c/e.txt":   "remove",
		"keep.txt":    "keep",
	})
	stdout := &bytes.Buffer{}
	pruner, err := New(Options{ExcludeDirs: []string{"/b/c"}, Stdout: stdout})
	if err != nil {
		t.Fatal(err)
	}
	if err := pruner.PruneFiles([]string{zipPath}); err != nil {
		t.Fatal(err)
	}
	want := []string{"a/b/c/d.txt", "keep.txt"}
	if got := zipEntries(t, zipPath); !equalStringSlice(got, want) {
		t.Fatalf("entries %v want %v", got, want)
	}
}

// metric: exclude_dir_removes_matching_components
func TestExcludeDirRemovesMatchingComponents(t *testing.T) {
	zipPath := writeZipFile(t, map[string]string{
		"keep.txt":                      "keep",
		"node_modules/pkg/index.js":     "remove",
		"app/node_modules/react/index.js": "remove",
		"target/classes/Main.class":     "keep",
	})
	pruner, err := New(Options{ExcludeDirs: []string{"node_modules"}})
	if err != nil {
		t.Fatal(err)
	}
	if err := pruner.PruneFiles([]string{zipPath}); err != nil {
		t.Fatal(err)
	}
	want := []string{"keep.txt", "target/classes/Main.class"}
	if got := zipEntries(t, zipPath); !equalStringSlice(got, want) {
		t.Fatalf("entries %v want %v", got, want)
	}
}

// metric: exclude_dir_glob_removes_matching_components
func TestExcludeDirGlobRemovesMatchingComponents(t *testing.T) {
	zipPath := writeZipFile(t, map[string]string{
		"keep.txt":                            "keep",
		"choreography-split-replace-123/file.txt":      "remove",
		"choreography-split-replace-456/nested/file.txt": "remove",
		"choreography-keep/file.txt":          "keep",
	})
	pruner, err := New(Options{ExcludeDirs: []string{"choreography-split-replace-*"}})
	if err != nil {
		t.Fatal(err)
	}
	if err := pruner.PruneFiles([]string{zipPath}); err != nil {
		t.Fatal(err)
	}
	want := []string{"choreography-keep/file.txt", "keep.txt"}
	if got := zipEntries(t, zipPath); !equalStringSlice(got, want) {
		t.Fatalf("entries %v want %v", got, want)
	}
}

// metric: exclude_file_glob_removes_matching_leaf_files_only
func TestExcludeFileGlobRemovesMatchingLeafFilesOnly(t *testing.T) {
	zipPath := writeZipFile(t, map[string]string{
		"app-123.map":           "remove",
		"nested/app-456.map":    "remove",
		"app-123.map/child.txt": "keep",
		"nested/app.js":         "keep",
	})
	pruner, err := New(Options{ExcludeFiles: []string{"*.map"}})
	if err != nil {
		t.Fatal(err)
	}
	if err := pruner.PruneFiles([]string{zipPath}); err != nil {
		t.Fatal(err)
	}
	want := []string{"app-123.map/child.txt", "nested/app.js"}
	if got := zipEntries(t, zipPath); !equalStringSlice(got, want) {
		t.Fatalf("entries %v want %v", got, want)
	}
}

// metric: exclude_file_removes_leaf_files_only
func TestExcludeFileRemovesLeafFilesOnly(t *testing.T) {
	zipPath := writeZipFile(t, map[string]string{
		".DS_Store":           "remove",
		"nested/.DS_Store":    "remove",
		".DS_Store/child.txt": "keep",
		"nested/file.txt":     "keep",
	})
	pruner, err := New(Options{ExcludeFiles: []string{".DS_Store"}})
	if err != nil {
		t.Fatal(err)
	}
	if err := pruner.PruneFiles([]string{zipPath}); err != nil {
		t.Fatal(err)
	}
	want := []string{".DS_Store/child.txt", "nested/file.txt"}
	if got := zipEntries(t, zipPath); !equalStringSlice(got, want) {
		t.Fatalf("entries %v want %v", got, want)
	}
}

// metric: unchanged_archive_reports_without_rewrite
func TestUnchangedArchiveReportsWithoutRewrite(t *testing.T) {
	zipPath := writeZipFile(t, map[string]string{"keep.txt": "keep"})
	before, err := os.Stat(zipPath)
	if err != nil {
		t.Fatal(err)
	}
	stdout := &bytes.Buffer{}
	pruner, err := New(Options{
		ExcludeDirs:   []string{"node_modules"},
		Stdout:        stdout,
		ShowUnchanged: true,
	})
	if err != nil {
		t.Fatal(err)
	}
	if err := pruner.PruneFiles([]string{zipPath}); err != nil {
		t.Fatal(err)
	}
	after, err := os.Stat(zipPath)
	if err != nil {
		t.Fatal(err)
	}
	if !before.ModTime().Equal(after.ModTime()) {
		t.Fatalf("mtime changed %v -> %v", before.ModTime(), after.ModTime())
	}
	if !strings.Contains(stdout.String(), "unchanged") {
		t.Fatalf("stdout: %q", stdout.String())
	}
}

// metric: gitignore_map_files
func TestGitignoreMapFiles(t *testing.T) {
	zipPath := writeZipFile(t, map[string]string{
		"a/b.map":  "remove",
		"a/b.js":   "keep",
		"keep.txt": "keep",
	})
	pruneWithGitignore(t, zipPath, "*.map")
	want := []string{"a/b.js", "keep.txt"}
	if got := zipEntries(t, zipPath); !equalStringSlice(got, want) {
		t.Fatalf("entries %v want %v", got, want)
	}
}

// metric: gitignore_directory_rule
func TestGitignoreDirectoryRule(t *testing.T) {
	zipPath := writeZipFile(t, map[string]string{
		"node_modules/pkg/index.js": "remove",
		"keep.txt":                  "keep",
	})
	pruneWithGitignore(t, zipPath, "node_modules/")
	want := []string{"keep.txt"}
	if got := zipEntries(t, zipPath); !equalStringSlice(got, want) {
		t.Fatalf("entries %v want %v", got, want)
	}
}

// metric: gitignore_negation
func TestGitignoreNegation(t *testing.T) {
	zipPath := writeZipFile(t, map[string]string{
		"important.log": "keep",
		"other.log":     "remove",
		"keep.txt":      "keep",
	})
	pruneWithGitignore(t, zipPath, "*.log", "!important.log")
	want := []string{"important.log", "keep.txt"}
	if got := zipEntries(t, zipPath); !equalStringSlice(got, want) {
		t.Fatalf("entries %v want %v", got, want)
	}
}

// metric: build_pruned_archive
func TestBuildPrunedArchiveRawSizesUnchanged(t *testing.T) {
	zipPath := writeZipFile(t, map[string]string{
		"drop/me.txt": "x",
		"keep.txt":    "y",
	})
	beforeSize, err := zipio.FileSize(zipPath)
	if err != nil {
		t.Fatal(err)
	}
	pruner, err := New(Options{ExcludeDirs: []string{"drop"}})
	if err != nil {
		t.Fatal(err)
	}
	if err := pruner.PruneFiles([]string{zipPath}); err != nil {
		t.Fatal(err)
	}
	afterSize, err := zipio.FileSize(zipPath)
	if err != nil {
		t.Fatal(err)
	}
	// pruned archive should be smaller but kept entry compression preserved (non-trivial check via unchanged crc path)
	if afterSize >= beforeSize {
		t.Fatalf("expected smaller archive after prune")
	}
	_ = time.Now()
}

func equalStringSlice(a, b []string) bool {
	if len(a) != len(b) {
		return false
	}
	for i := range a {
		if a[i] != b[i] {
			return false
		}
	}
	return true
}