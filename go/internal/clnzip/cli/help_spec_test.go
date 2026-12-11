package cli

import (
	"bytes"
	"crypto/sha256"
	"encoding/hex"
	"os"
	"path/filepath"
	"strings"
	"testing"

	"github.com/fareedst/cln-zip/go/internal/clnzip/fixtures"
)

// metric: help_spec_embed_staleness [REQ-CLN_ZIP_ARCHIVE_QUERY] SC-AQ-08
func TestHelpSpecEmbedMatchesRepoFixture(t *testing.T) {
	root := fixtures.RepoRoot(t)
	canonical, err := os.ReadFile(filepath.Join(root, "fixtures/cli/help-spec.yaml"))
	if err != nil {
		t.Fatal(err)
	}
	sum := sha256.Sum256(canonical)
	embedSum := sha256.Sum256(embeddedHelpSpec)
	if hex.EncodeToString(embedSum[:]) != hex.EncodeToString(sum[:]) {
		t.Fatal("embedded help-spec.yaml is stale; copy fixtures/cli/help-spec.yaml to go/internal/clnzip/cli/")
	}
}

func TestHelpIncludesCIExampleIDs(t *testing.T) {
	doc, err := loadHelpSpec()
	if err != nil {
		t.Fatal(err)
	}
	ids := ciExampleIDs(doc)
	if len(ids) == 0 {
		t.Fatal("expected ci example ids")
	}
	var buf bytes.Buffer
	if err := WriteExamples(&buf); err != nil {
		t.Fatal(err)
	}
	out := buf.String()
	for _, id := range ids {
		if !strings.Contains(out, id) {
			t.Fatalf("missing example id %q in --examples output", id)
		}
	}
}