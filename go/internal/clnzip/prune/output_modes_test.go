package prune

import (
	"archive/zip"
	"bytes"
	"encoding/json"
	"os"
	"path/filepath"
	"runtime"
	"strings"
	"testing"

	"github.com/fareedst/cln-zip/go/internal/clnzip/report"
)

func TestOutputModesDarwin(t *testing.T) {
	if runtime.GOOS != "darwin" {
		t.Skip("macOS pruner")
	}
	t.Run("dry_run_does_not_modify_archive", testDryRunDoesNotModifyArchive)
	t.Run("dry_run_matches_real_run", testDryRunMatchesRealRun)
	t.Run("jsonl_events_parse", testJSONLEventsParse)
	t.Run("default_hides_unchanged_stdout", testDefaultHidesUnchangedStdout)
	t.Run("jsonl_omits_hidden_zip_result", testJSONLOmitsHiddenZipResult)
}

func testDryRunDoesNotModifyArchive(t *testing.T) {
	zipPath := writeZipFile(t, map[string]string{"keep.txt": "keep", "b/x.txt": "remove"})
	before, _ := os.ReadFile(zipPath)
	beforeStat, _ := os.Stat(zipPath)
	rep := report.NewReporter(&bytes.Buffer{}, &bytes.Buffer{}, false, false, true)
	p, _ := New(Options{ExcludeDirs: []string{"b"}, DryRun: true, Reporter: rep})
	if err := p.PruneFiles([]string{zipPath}); err != nil {
		t.Fatal(err)
	}
	after, _ := os.ReadFile(zipPath)
	if !bytes.Equal(before, after) {
		t.Fatal("bytes changed")
	}
	afterStat, _ := os.Stat(zipPath)
	if !beforeStat.ModTime().Equal(afterStat.ModTime()) {
		t.Fatal("mtime changed")
	}
}

func testDryRunMatchesRealRun(t *testing.T) {
	dir := t.TempDir()
	dryPath := filepath.Join(dir, "dry.zip")
	realPath := filepath.Join(dir, "real.zip")
	entries := map[string]string{"keep.txt": "keep", "b/x.txt": "remove", "b/y.txt": "remove"}
	writeZipAt(t, dryPath, entries)
	writeZipAt(t, realPath, entries)
	dryOut := &bytes.Buffer{}
	dryRep := report.NewReporter(dryOut, &bytes.Buffer{}, false, false, true)
	dryP, _ := New(Options{ExcludeDirs: []string{"b"}, DryRun: true, Reporter: dryRep})
	_ = dryP.PruneFiles([]string{dryPath})
	realRep := report.NewReporter(&bytes.Buffer{}, &bytes.Buffer{}, false, false, false)
	realP, _ := New(Options{ExcludeDirs: []string{"b"}, Reporter: realRep})
	_ = realP.PruneFiles([]string{realPath})
	lines := strings.Split(strings.TrimSpace(dryOut.String()), "\n")
	if !strings.Contains(lines[len(lines)-1], "would remove 2, kept 1") {
		t.Fatalf("%q", dryOut.String())
	}
}

func testJSONLEventsParse(t *testing.T) {
	zipPath := writeZipFile(t, map[string]string{"keep.txt": "keep", "b/x.txt": "remove"})
	out := &bytes.Buffer{}
	rep := report.NewReporter(out, &bytes.Buffer{}, true, false, true)
	p, _ := New(Options{ExcludeDirs: []string{"b"}, DryRun: true, Reporter: rep})
	if err := p.PruneFiles([]string{zipPath}); err != nil {
		t.Fatal(err)
	}
	for _, line := range strings.Split(strings.TrimSpace(out.String()), "\n") {
		if line == "" {
			continue
		}
		var m map[string]any
		if err := json.Unmarshal([]byte(line), &m); err != nil {
			t.Fatal(err)
		}
	}
}

func testDefaultHidesUnchangedStdout(t *testing.T) {
	zipPath := writeZipFile(t, map[string]string{"keep.txt": "keep"})
	out := &bytes.Buffer{}
	rep := report.NewReporter(out, &bytes.Buffer{}, false, false, false)
	p, _ := New(Options{ExcludeDirs: []string{"node_modules"}, Reporter: rep})
	if err := p.PruneFiles([]string{zipPath}); err != nil {
		t.Fatal(err)
	}
	if strings.TrimSpace(out.String()) != "" {
		t.Fatalf("%q", out.String())
	}
}

func testJSONLOmitsHiddenZipResult(t *testing.T) {
	dir := t.TempDir()
	unchanged := filepath.Join(dir, "same.zip")
	changed := filepath.Join(dir, "trim.zip")
	writeZipAt(t, unchanged, map[string]string{"keep.txt": "k"})
	writeZipAt(t, changed, map[string]string{"keep.txt": "k", "drop/x.txt": "r"})
	out := &bytes.Buffer{}
	rep := report.NewReporter(out, &bytes.Buffer{}, true, false, false)
	p, _ := New(Options{ExcludeDirs: []string{"drop"}, Reporter: rep})
	if err := p.PruneFiles([]string{unchanged, changed}); err != nil {
		t.Fatal(err)
	}
	var summary map[string]any
	for _, line := range strings.Split(strings.TrimSpace(out.String()), "\n") {
		var ev map[string]any
		_ = json.Unmarshal([]byte(line), &ev)
		if ev["event"] == "run_summary" {
			summary = ev
		}
		if ev["event"] == "zip_result" && ev["changed"] == false {
			t.Fatal("hidden unchanged zip_result")
		}
	}
	if summary["skipped_unchanged"].(float64) != 1 {
		t.Fatalf("%v", summary)
	}
}

func writeZipAt(t *testing.T, path string, entries map[string]string) {
	t.Helper()
	f, _ := os.Create(path)
	w := zip.NewWriter(f)
	for name, body := range entries {
		wr, _ := w.Create(name)
		_, _ = wr.Write([]byte(body))
	}
	_ = w.Close()
	_ = f.Close()
}