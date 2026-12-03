package fixtures

import (
	"os"
	"path/filepath"
	"testing"
)

// RepoRoot returns the repository root (parent of go/).
func RepoRoot(t *testing.T) string {
	t.Helper()
	if root := os.Getenv("CLN_ZIP_REPO_ROOT"); root != "" {
		return root
	}
	wd, err := os.Getwd()
	if err != nil {
		t.Fatal(err)
	}
	dir := wd
	for {
		if _, err := os.Stat(filepath.Join(dir, "testdata", "archives", "manifest.v1.json")); err == nil {
			return dir
		}
		parent := filepath.Dir(dir)
		if parent == dir {
			t.Fatal("testdata/archives/manifest.v1.json not found from cwd")
		}
		dir = parent
	}
}