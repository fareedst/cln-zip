package zipio

import (
	"archive/zip"
	"os"
	"path/filepath"
	"testing"
)

// metric: validate_rewritten_archive
func TestValidateRewrittenArchive(t *testing.T) {
	dir := t.TempDir()
	source := filepath.Join(dir, "source.zip")
	stage := filepath.Join(dir, "stage.zip")
	writePair(t, source, map[string]string{"a.txt": "aaa", "b.txt": "bbb"})
	keep := func(name string) bool { return name == "a.txt" }
	stageFile, err := os.Create(stage)
	if err != nil {
		t.Fatal(err)
	}
	if err := RawCopyKept(source, stageFile, keep); err != nil {
		t.Fatal(err)
	}
	_ = stageFile.Close()

	signatures, err := SignaturesForKept(source, keep)
	if err != nil {
		t.Fatal(err)
	}
	comment, err := SourceComment(source)
	if err != nil {
		t.Fatal(err)
	}
	if err := ValidateRewrittenArchive(stage, signatures, comment); err != nil {
		t.Fatal(err)
	}
}

func writePair(t *testing.T, path string, entries map[string]string) {
	t.Helper()
	f, err := os.Create(path)
	if err != nil {
		t.Fatal(err)
	}
	w := zip.NewWriter(f)
	for name, body := range entries {
		wr, _ := w.Create(name)
		_, _ = wr.Write([]byte(body))
	}
	_ = w.Close()
	_ = f.Close()
}