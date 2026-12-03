package cli

import (
	"archive/zip"
	"bytes"
	"os"
	"path/filepath"
	"runtime"
	"testing"

	"github.com/fareedst/cln-zip/go/internal/clnzip/prune"
	"github.com/fareedst/cln-zip/go/internal/clnzip/zipio"
)

// metric: gitignore_files_plural_loads_each_file
func TestGitignoreFilesPluralLoadsEachFile(t *testing.T) {
	dir := t.TempDir()
	g1 := filepath.Join(dir, "g1")
	g2 := filepath.Join(dir, "g2")
	_ = os.WriteFile(g1, []byte("*.map\n"), 0o644)
	_ = os.WriteFile(g2, []byte("*.log\n"), 0o644)
	cfg, err := ParseArgv([]string{"x.zip", "--gitignore-files", g1, g2}, nil, &bytes.Buffer{}, &bytes.Buffer{})
	if err != nil {
		t.Fatal(err)
	}
	if !cfg.Gitignore.Ignored("a/b.map", false) || !cfg.Gitignore.Ignored("c.log", false) {
		t.Fatal("gitignore rules")
	}
}

// metric: plural_options_end_to_end_prune
func TestPluralOptionsEndToEndPrune(t *testing.T) {
	if runtime.GOOS != "darwin" {
		t.Skip("macOS pruner")
	}
	dir := t.TempDir()
	zipPath := filepath.Join(dir, "sample.zip")
	writeCLIZip(t, zipPath, map[string]string{
		"node_modules/pkg/index.js": "remove",
		"keep.txt":                  "keep",
	})
	cfg, err := ParseArgv([]string{"--exclude-dirs", "node_modules", "--zips", zipPath}, nil, &bytes.Buffer{}, &bytes.Buffer{})
	if err != nil {
		t.Fatal(err)
	}
	p, err := prune.New(prune.Options{
		ExcludeDirs: cfg.ExcludeDirs,
		Stdout:      &bytes.Buffer{},
		Stderr:      &bytes.Buffer{},
	})
	if err != nil {
		t.Fatal(err)
	}
	if err := p.PruneFiles(cfg.ZipPaths); err != nil {
		t.Fatal(err)
	}
	names, _ := zipio.ZipEntryNames(zipPath)
	if len(names) != 1 || names[0] != "keep.txt" {
		t.Fatalf("%v", names)
	}
}

func writeCLIZip(t *testing.T, path string, entries map[string]string) {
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
	if err := w.Close(); err != nil {
		t.Fatal(err)
	}
	if err := f.Close(); err != nil {
		t.Fatal(err)
	}
}