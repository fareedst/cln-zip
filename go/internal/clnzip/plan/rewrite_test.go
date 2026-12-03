package plan

import (
	"archive/zip"
	"os"
	"path/filepath"
	"testing"

	"github.com/fareedst/cln-zip/go/internal/clnzip/classify"
)

func writeZip(t *testing.T, entries map[string]string) string {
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

// metric: rewrite_plan_unchanged
func TestRewritePlanUnchanged(t *testing.T) {
	zipPath := writeZip(t, map[string]string{"keep.txt": "k"})
	classifier := classify.MustNewClassifier([]string{"missing"}, nil, nil)
	plan, err := BuildWithClassifier(zipPath, classifier)
	if err != nil {
		t.Fatal(err)
	}
	if plan.Changed {
		t.Fatal("expected unchanged")
	}
	if plan.Removed != 0 || plan.Kept != 1 {
		t.Fatalf("removed=%d kept=%d", plan.Removed, plan.Kept)
	}
}

// metric: rewrite_plan_changed
func TestRewritePlanChanged(t *testing.T) {
	zipPath := writeZip(t, map[string]string{
		"drop/me.txt": "x",
		"keep.txt":    "y",
	})
	classifier := classify.MustNewClassifier([]string{"drop"}, nil, nil)
	plan, err := BuildWithClassifier(zipPath, classifier)
	if err != nil {
		t.Fatal(err)
	}
	if !plan.Changed {
		t.Fatal("expected changed")
	}
	found := false
	for _, name := range plan.RemovedNames {
		if name == "drop/me.txt" {
			found = true
			break
		}
	}
	if !found {
		t.Fatalf("removed names: %v", plan.RemovedNames)
	}
}