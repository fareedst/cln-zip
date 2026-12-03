package fixtures

import (
	"bytes"
	"encoding/json"
	"os"
	"path/filepath"
	"testing"

	"github.com/fareedst/cln-zip/go/internal/clnzip/prune"
	"github.com/fareedst/cln-zip/go/internal/clnzip/zipio"
)

func entryNamesFromGolden(t *testing.T, goldenPath string) []string {
	t.Helper()
	names, err := zipio.ZipEntryNames(goldenPath)
	if err != nil {
		t.Fatal(err)
	}
	return names
}

func equalStrings(a, b []string) bool {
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

// manifestV1 is testdata/archives/manifest.v1.json.
type manifestV1 struct {
	Fixtures []struct {
		ID     string `json:"id"`
		Input  string `json:"input"`
		Golden string `json:"golden"`
		Prune  struct {
			ExcludeDirs []string `json:"exclude_dirs"`
		} `json:"prune"`
		SHA256 struct {
			Input  string `json:"input"`
			Golden string `json:"golden"`
		} `json:"sha256"`
	} `json:"fixtures"`
}

// metric: class_c_fixture_parity
func TestClassCFixtureParityAfterPrune(t *testing.T) {
	root := RepoRoot(t)
	manifestPath := filepath.Join(root, "testdata", "archives", "manifest.v1.json")
	raw, err := os.ReadFile(manifestPath)
	if err != nil {
		t.Fatal(err)
	}
	var manifest manifestV1
	if err := json.Unmarshal(raw, &manifest); err != nil {
		t.Fatal(err)
	}
	archDir := filepath.Join(root, "testdata", "archives")

	for _, fx := range manifest.Fixtures {
		fx := fx
		t.Run(fx.ID, func(t *testing.T) {
			inputSrc := filepath.Join(archDir, fx.Input)
			goldenPath := filepath.Join(archDir, fx.Golden)
			golden, err := os.ReadFile(goldenPath)
			if err != nil {
				t.Fatal(err)
			}

			work := t.TempDir()
			zipPath := filepath.Join(work, fx.Input)
			inBytes, err := os.ReadFile(inputSrc)
			if err != nil {
				t.Fatal(err)
			}
			if err := os.WriteFile(zipPath, inBytes, 0o644); err != nil {
				t.Fatal(err)
			}

			pruner, err := prune.New(prune.Options{ExcludeDirs: fx.Prune.ExcludeDirs})
			if err != nil {
				t.Fatal(err)
			}
			if err := pruner.PruneFiles([]string{zipPath}); err != nil {
				t.Fatal(err)
			}

			got, err := os.ReadFile(zipPath)
			if err != nil {
				t.Fatal(err)
			}
			if bytes.Equal(got, golden) {
				return
			}
			kept := map[string]struct{}{}
			for _, n := range entryNamesFromGolden(t, goldenPath) {
				kept[n] = struct{}{}
			}
			keep := func(name string) bool {
				_, ok := kept[name]
				return ok
			}
			signatures, err := zipio.SignaturesForKept(inputSrc, keep)
			if err != nil {
				t.Fatal(err)
			}
			comment, err := zipio.SourceComment(inputSrc)
			if err != nil {
				t.Fatal(err)
			}
			if err := zipio.ValidateRewrittenArchive(zipPath, signatures, comment); err != nil {
				t.Fatalf("Class C signature parity: %v", err)
			}
			gotNames, err := zipio.ZipEntryNames(zipPath)
			if err != nil {
				t.Fatal(err)
			}
			wantNames, err := zipio.ZipEntryNames(goldenPath)
			if err != nil {
				t.Fatal(err)
			}
			if !equalStrings(gotNames, wantNames) {
				t.Fatalf("entry names %v want %v", gotNames, wantNames)
			}
		})
	}
}