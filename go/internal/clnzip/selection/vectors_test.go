package selection_test

import (
	"encoding/json"
	"os"
	"path/filepath"
	"reflect"
	"testing"

	"github.com/fareedst/cln-zip/go/internal/clnzip/classify"
	"github.com/fareedst/cln-zip/go/internal/clnzip/selection"
)

type vectorsDoc struct {
	Vectors []vectorCase `json:"vectors"`
}

type vectorCase struct {
	ID      string   `json:"id"`
	Archive string   `json:"archive"`
	Argv    []string `json:"argv"`
	Expect  struct {
		Exit         *int              `json:"exit"`
		ListEntries  []string          `json:"list_entries"`
		PruneSet     []string          `json:"prune_set"`
		RuleIDs      map[string]string `json:"rule_ids"`
		MustNotPrune []string          `json:"must_not_prune"`
	} `json:"expect"`
}

var engineSkip = map[string]bool{
	"jsonl_dry_run": true, "jsonl_find": true, "fail_on_no_match": true,
	"stdin_conflict": true, "quiet_verbose_conflict": true, "invalid_regex": true,
	"max_remove_find_vs_write": true, "csv_header": true,
}

func TestVectorsArchiveQuery(t *testing.T) {
	root := repoRoot(t)
	raw, err := os.ReadFile(filepath.Join(root, "fixtures/selection/vectors.json"))
	if err != nil {
		t.Fatal(err)
	}
	var doc vectorsDoc
	if err := json.Unmarshal(raw, &doc); err != nil {
		t.Fatal(err)
	}
	archDir := filepath.Join(root, "fixtures/archives/query")

	for _, vc := range doc.Vectors {
		vc := vc
		t.Run(vc.ID, func(t *testing.T) {
			if engineSkip[vc.ID] {
				t.Skip("CLI-only vector")
			}
			opts, err := selection.ParseArgv(vc.Argv)
			if err != nil {
				if _, ok := err.(*selection.UnsupportedFlagError); ok {
					t.Skip(err.Error())
				}
				t.Fatal(err)
			}
			zipPath := filepath.Join(archDir, vc.Archive)
			eng, err := selection.NewEngine(opts, nil)
			if err != nil {
				t.Fatal(err)
			}
			res, err := eng.EvaluateArchive(zipPath)
			if err != nil {
				t.Fatal(err)
			}
			if vc.Expect.ListEntries != nil {
				if !reflect.DeepEqual(res.AllEntries, vc.Expect.ListEntries) {
					t.Fatalf("list_entries: got %v want %v", res.AllEntries, vc.Expect.ListEntries)
				}
			}
			if vc.Expect.PruneSet != nil {
				if !reflect.DeepEqual(res.PruneSet, vc.Expect.PruneSet) {
					t.Fatalf("prune_set: got %v want %v", res.PruneSet, vc.Expect.PruneSet)
				}
			}
			if vc.Expect.RuleIDs != nil {
				for entry, rid := range vc.Expect.RuleIDs {
					if res.WinnerMap[entry] != rid {
						t.Fatalf("rule_id %s: got %q want %q", entry, res.WinnerMap[entry], rid)
					}
				}
			}
			if vc.ID == "classifier_cli_find" {
				c := classify.MustNewClassifier(opts.ExcludeDirs, opts.ExcludeFiles, nil)
				for _, name := range res.AllEntries {
					prune := c.Prune(name)
					inSet := contains(res.PruneSet, name)
					if prune != inSet {
						t.Fatalf("classifier mismatch on %s prune=%v set=%v", name, prune, inSet)
					}
				}
			}
		})
	}
}

func repoRoot(t *testing.T) string {
	t.Helper()
	if root := os.Getenv("CLN_ZIP_REPO_ROOT"); root != "" {
		return root
	}
	wd, _ := os.Getwd()
	dir := wd
	for {
		if _, err := os.Stat(filepath.Join(dir, "fixtures/selection/vectors.json")); err == nil {
			return dir
		}
		parent := filepath.Dir(dir)
		if parent == dir {
			t.Fatal("fixtures/selection/vectors.json not found")
		}
		dir = parent
	}
}

func contains(list []string, item string) bool {
	for _, x := range list {
		if x == item {
			return true
		}
	}
	return false
}