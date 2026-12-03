package classify

import (
	"testing"

	"github.com/fareedst/cln-zip/go/internal/clnzip/gitignore"
)

// metric: classifier_dir_nested_anywhere
func TestClassifierDirNestedAnywhere(t *testing.T) {
	c := MustNewClassifier([]string{"b/c"}, nil, nil)
	if !c.Prune("a/b/c/d.txt") {
		t.Fatal("expected prune")
	}
	if c.Prune("a/b/x.txt") {
		t.Fatal("expected keep")
	}
}

// metric: classifier_dir_root_anchor
func TestClassifierDirRootAnchor(t *testing.T) {
	c := MustNewClassifier([]string{"/b/c"}, nil, nil)
	if c.Prune("a/b/c/d.txt") {
		t.Fatal("expected keep")
	}
	if !c.Prune("b/c/e.txt") {
		t.Fatal("expected prune")
	}
}

// metric: entry_decision_data_define
func TestEntryDecisionDataDefine(t *testing.T) {
	zipPath := writeTestZip(t, map[string]string{
		"a/b/c/d.txt": "x",
		"keep.txt":    "y",
	})
	c := MustNewClassifier([]string{"b/c"}, nil, nil)
	decisions, err := c.EachDecision(zipPath)
	if err != nil {
		t.Fatal(err)
	}
	var pruned *EntryDecision
	for i := range decisions {
		if decisions[i].Entry == "a/b/c/d.txt" {
			pruned = &decisions[i]
			break
		}
	}
	if pruned == nil {
		t.Fatal("missing entry decision")
	}
	if pruned.Decision != DecisionPrune {
		t.Fatalf("got %q want prune", pruned.Decision)
	}
}

// metric: exclude_dir_nested_path_matches_anywhere
func TestExcludeDirNestedPathMatchesAnywhere(t *testing.T) {
	c := MustNewClassifier([]string{"b/c"}, nil, nil)
	cases := map[string]bool{
		"a/b/c/d.txt": true,
		"b/c/e.txt":   true,
		"a/b/x.txt":   false,
		"keep.txt":    false,
	}
	for entry, want := range cases {
		if c.Prune(entry) != want {
			t.Fatalf("%s: got %v want %v", entry, c.Prune(entry), want)
		}
	}
}

// metric: exclude_dir_nested_path_root_anchor
func TestExcludeDirNestedPathRootAnchor(t *testing.T) {
	c := MustNewClassifier([]string{"/b/c"}, nil, nil)
	if c.Prune("a/b/c/d.txt") {
		t.Fatal("expected keep")
	}
	if !c.Prune("b/c/e.txt") {
		t.Fatal("expected prune")
	}
}

// metric: exclude_file_nested_path_matches_anywhere
func TestExcludeFileNestedPathMatchesAnywhere(t *testing.T) {
	c := MustNewClassifier(nil, []string{"foo/bar.txt"}, nil)
	if !c.Prune("a/foo/bar.txt") || !c.Prune("foo/bar.txt") {
		t.Fatal("expected prune leaf paths")
	}
	if c.Prune("foo/bar/baz.txt") {
		t.Fatal("expected keep")
	}
}

// metric: exclude_file_nested_path_root_anchor
func TestExcludeFileNestedPathRootAnchor(t *testing.T) {
	c := MustNewClassifier(nil, []string{"/foo/bar.txt"}, nil)
	if c.Prune("a/foo/bar.txt") {
		t.Fatal("expected keep")
	}
	if !c.Prune("foo/bar.txt") {
		t.Fatal("expected prune")
	}
}

// metric: invalid_exclude_patterns_are_rejected
func TestInvalidExcludePatternsAreRejected(t *testing.T) {
	for _, p := range []string{".", "..", "a//b", "/"} {
		if _, err := NewClassifier([]string{p}, nil, nil); err == nil {
			t.Fatalf("expected error for %q", p)
		}
	}
	if _, err := NewClassifier(nil, []string{"a//b"}, nil); err == nil {
		t.Fatal("expected error for file pattern")
	}
}

// metric: nested_exclude_patterns_are_accepted
func TestNestedExcludePatternsAreAccepted(t *testing.T) {
	if _, err := NewClassifier([]string{"playwright/.cache"}, nil, nil); err != nil {
		t.Fatal(err)
	}
	if _, err := NewClassifier(nil, []string{"foo/bar.txt"}, nil); err != nil {
		t.Fatal(err)
	}
}

func buildGitignore(lines ...string) *gitignore.RuleSet {
	rs := gitignore.NewRuleSet()
	for _, line := range lines {
		rs.AppendLine(line)
	}
	return rs
}

// metric: gitignore_merges_with_manual_excludes
func TestGitignoreMergesWithManualExcludes(t *testing.T) {
	c := MustNewClassifier([]string{"temp"}, nil, buildGitignore("node_modules/"))
	if !c.Prune("node_modules/a.js") || !c.Prune("temp/a.txt") {
		t.Fatal("expected both excluded")
	}
	if c.Prune("keep.txt") {
		t.Fatal("expected keep")
	}
}