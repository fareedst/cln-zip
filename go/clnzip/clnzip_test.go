package clnzip

import (
	"archive/zip"
	"bytes"
	"os"
	"path/filepath"
	"runtime"
	"strings"
	"testing"
)

// metric: public_library_exports
func TestPublicLibraryExports(t *testing.T) {
	_ = (*ZipTreePruner)(nil)
	_ = (*EntryClassifier)(nil)
	_ = (*GitignoreRuleSet)(nil)
	_ = (*PlanResult)(nil)
	_ = EntryDecision{}
}

// metric: public_library_modules
func TestPublicLibraryModules(t *testing.T) {
	clf, err := NewClassifier([]string{"b/c"}, nil, nil)
	if err != nil {
		t.Fatal(err)
	}
	if clf == nil {
		t.Fatal("classifier")
	}
	dir := t.TempDir()
	zipPath := filepath.Join(dir, "sample.zip")
	writeZip(t, zipPath, map[string]string{"keep.txt": "k"})
	_, err = BuildRewritePlan(zipPath, clf)
	if err != nil {
		t.Fatal(err)
	}
	decisions, err := clf.EachDecision(zipPath)
	if err != nil || len(decisions) == 0 {
		t.Fatal("each decision")
	}
}

// metric: hooks_receive_zip_result_without_reporter
func TestHooksReceiveZipResultWithoutReporter(t *testing.T) {
	if runtime.GOOS != "darwin" {
		t.Skip("macOS pruner")
	}
	dir := t.TempDir()
	zipPath := filepath.Join(dir, "sample.zip")
	writeZip(t, zipPath, map[string]string{"drop/x.txt": "x", "keep.txt": "y"})
	var results []ProcessEvent
	p, err := NewZipTreePruner(PrunerConfig{
		ExcludeDirs:    []string{"drop"},
		SilentReporter: true,
		OnEvent: func(ev ProcessEvent) {
			if ev.Type == "zip_result" {
				results = append(results, ev)
			}
		},
	})
	if err != nil {
		t.Fatal(err)
	}
	if err := p.PruneFiles([]string{zipPath}); err != nil {
		t.Fatal(err)
	}
	if len(results) != 1 || !results[0].Changed {
		t.Fatalf("%v", results)
	}
}

// metric: hooks_entry_removed_dry_run
func TestHooksEntryRemovedDryRun(t *testing.T) {
	if runtime.GOOS != "darwin" {
		t.Skip("macOS pruner")
	}
	dir := t.TempDir()
	zipPath := filepath.Join(dir, "sample.zip")
	writeZip(t, zipPath, map[string]string{"a/b/c/d.txt": "x", "keep.txt": "y"})
	var removed []string
	out := &bytes.Buffer{}
	p, err := NewZipTreePruner(PrunerConfig{
		ExcludeDirs: []string{"b/c"},
		DryRun:      true,
		Stdout:      out,
		OnEvent: func(ev ProcessEvent) {
			if ev.Type == "entry_removed" {
				removed = append(removed, ev.Entry)
			}
		},
	})
	if err != nil {
		t.Fatal(err)
	}
	if err := p.PruneFiles([]string{zipPath}); err != nil {
		t.Fatal(err)
	}
	if len(removed) != 1 || removed[0] != "a/b/c/d.txt" {
		t.Fatalf("%v", removed)
	}
	if !strings.Contains(out.String(), "would remove") {
		t.Fatalf("%q", out.String())
	}
}

func writeZip(t *testing.T, path string, entries map[string]string) {
	t.Helper()
	f, err := os.Create(path)
	if err != nil {
		t.Fatal(err)
	}
	w := zip.NewWriter(f)
	for name, body := range entries {
		wr, err := w.Create(name)
		if err != nil {
			t.Fatal(err)
		}
		if _, err := wr.Write([]byte(body)); err != nil {
			t.Fatal(err)
		}
	}
	_ = w.Close()
	_ = f.Close()
}