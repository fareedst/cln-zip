package gitignore

import "testing"

// metric: gitignore_escaped_comment_is_a_pattern
func TestGitignoreEscapedCommentIsAPattern(t *testing.T) {
	rs := NewRuleSet()
	rs.AppendLine(`\#not-a-comment`)
	if rs.Ignored("not-a-comment", false) {
		t.Fatal("expected not ignored")
	}
	if !rs.Ignored("#not-a-comment", false) {
		t.Fatal("expected ignored")
	}
}

// metric: gitignore_map_files
func TestGitignoreMapFilesClassifier(t *testing.T) {
	rs := buildRules("*.map")
	assertIgnored(t, rs, "a/b.map", true)
	assertIgnored(t, rs, "a/b.js", false)
}

// metric: gitignore_directory_rule
func TestGitignoreDirectoryRule(t *testing.T) {
	rs := buildRules("node_modules/")
	assertIgnored(t, rs, "node_modules/pkg/index.js", true)
	assertIgnored(t, rs, "keep.txt", false)
}

// metric: gitignore_root_anchored_directory
func TestGitignoreRootAnchoredDirectory(t *testing.T) {
	rs := buildRules("/dist/")
	assertIgnored(t, rs, "dist/a.txt", true)
	assertIgnored(t, rs, "app/dist/a.txt", false)
}

// metric: gitignore_negation
func TestGitignoreNegation(t *testing.T) {
	rs := buildRules("*.log", "!important.log")
	assertIgnored(t, rs, "important.log", false)
	assertIgnored(t, rs, "other.log", true)
}

// metric: gitignore_negation_cannot_reinclude_under_excluded_directory
func TestGitignoreNegationCannotReincludeUnderExcludedDirectory(t *testing.T) {
	rs := buildRules("build/", "!build/keep.txt")
	assertIgnored(t, rs, "build/keep.txt", true)
	assertIgnored(t, rs, "build/other.txt", true)
}

// metric: gitignore_double_star_pattern
func TestGitignoreDoubleStarPattern(t *testing.T) {
	rs := buildRules("**/cache/")
	assertIgnored(t, rs, "a/cache/file.txt", true)
	assertIgnored(t, rs, "cache/file.txt", true)
	assertIgnored(t, rs, "keep.txt", false)
}

func buildRules(lines ...string) *RuleSet {
	rs := NewRuleSet()
	for _, line := range lines {
		rs.AppendLine(line)
	}
	return rs
}

func assertIgnored(t *testing.T, rs *RuleSet, entry string, want bool) {
	t.Helper()
	got := rs.Ignored(entry, false)
	if got != want {
		t.Fatalf("%q: got %v want %v", entry, got, want)
	}
}