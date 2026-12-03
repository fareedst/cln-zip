# Test strategy — REQ-CLN_ZIP_GO_SPINE (multi-language)

**depth_tier:** integrated · **gate_policy:** advisory

## Active implementation spines

| Language | ARCH (layout) | IMPL pattern | Harness command | Mode B test_path |
| --- | --- | --- | --- | --- |
| Ruby | `ARCH-CLN_ZIP_*` (brownfield) | `IMPL-CLN_ZIP_*` | `ruby -Ilib test/<file>` | `test/` |
| Go | `ARCH-CLN_ZIP_*_GO` | `IMPL-CLN_ZIP_*_GO` | `cd go && go test ./...` | `go/...` |

## Parity classes

| Class | Scope | Notes |
| --- | --- | --- |
| A (mandatory) | All Ruby `test_*` methods below + REQ metrics | Go name: `Test` + camelCase(metric without `test_` prefix) |
| B (optional) | CLI signal exits 130/143 | REQ text only; composition smoke in Go, no Ruby witness today |
| C (fixtures) | `testdata/archives/` | Byte-identical ZIPs for prune + safe-replace |

## Metric convention

```go
// metric: exclude_dir_nested_path_matches_anywhere
func TestExcludeDirNestedPathMatchesAnywhere(t *testing.T) { ... }
```

Ruby method `test_foo_bar` → Go `// metric: foo_bar` → `TestFooBar`.

## Ruby test manifest (full parity)

### `test/cln_zip_test.rb` (28)

| metric | Go package |
| --- | --- |
| `exclude_dir_nested_path_matches_anywhere` | `internal/clnzip/classify` |
| `exclude_dir_nested_path_root_anchor` | `internal/clnzip/classify` |
| `exclude_file_nested_path_matches_anywhere` | `internal/clnzip/classify` |
| `exclude_file_nested_path_root_anchor` | `internal/clnzip/classify` |
| `exclude_dir_removes_matching_components` | `internal/clnzip/prune` |
| `exclude_dir_glob_removes_matching_components` | `internal/clnzip/prune` |
| `exclude_file_glob_removes_matching_leaf_files_only` | `internal/clnzip/prune` |
| `exclude_file_removes_leaf_files_only` | `internal/clnzip/prune` |
| `parse_cli_requires_excludes` | `internal/clnzip/cli` |
| `parse_cli_requires_zip_paths` | `internal/clnzip/cli` |
| `unchanged_archive_reports_without_rewrite` | `internal/clnzip/prune` |
| `invalid_exclude_patterns_are_rejected` | `internal/clnzip/classify` |
| `nested_exclude_patterns_are_accepted` | `internal/clnzip/classify` |
| `gitignore_map_files` | `internal/clnzip/gitignore` |
| `gitignore_directory_rule` | `internal/clnzip/gitignore` |
| `gitignore_root_anchored_directory` | `internal/clnzip/gitignore` |
| `gitignore_negation` | `internal/clnzip/gitignore` |
| `gitignore_negation_cannot_reinclude_under_excluded_directory` | `internal/clnzip/gitignore` |
| `gitignore_double_star_pattern` | `internal/clnzip/gitignore` |
| `gitignore_escaped_comment_is_a_pattern` | `internal/clnzip/gitignore` |
| `git_mode_loads_cwd_gitignore` | `internal/clnzip/gitignore` |
| `gitignore_file_flag` | `internal/clnzip/cli` |
| `gitignore_stdin_flag` | `internal/clnzip/cli` |
| `gitignore_merges_with_manual_excludes` | `internal/clnzip/gitignore` |
| *(plus safe/unsafe — see integration in pruner tests mirroring Ruby helpers)* | `internal/clnzip/prune`, `platform` |

Ruby also uses helper-backed metrics `build_pruned_archive`, `with_locked_source`, `verify_replacement!`, `validate_rewritten_archive!` from [`REQ-CLN_ZIP_SAFE_REPLACE`](../../requirements/REQ-CLN_ZIP_SAFE_REPLACE.yaml) / reject unsafe — witness via pruner integration tests with `// metric:` on those strings.

### `test/multi_target_options_test.rb` (8)

`plural_exclude_dirs_expands_to_singular`, `plural_group_ends_at_next_option`, `zips_option_collects_archives`, `plural_option_without_targets_raises`, `equals_form_is_rejected`, `bare_double_dash_ends_plural_group`, `gitignore_files_plural_loads_each_file`, `plural_options_end_to_end_prune` → `internal/clnzip/cli` (+ one e2e via `cmd/clnzip` if needed).

### `test/output_modes_test.rb` (7)

`dry_run_does_not_modify_archive`, `dry_run_matches_real_run`, `dry_run_reports_safety_failures`, `jsonl_events_parse`, `jsonl_has_no_color_and_json_errors`, `color_tty_gating`, `help_color` → `internal/clnzip/report` / `prune`.

### `test/hide_unchanged_test.rb` (7)

`default_hides_unchanged_stdout`, `show_unchanged_reports_unchanged_line`, `batch_hides_unchanged_lists_changed`, `hidden_unchanged_does_not_flock`, `jsonl_omits_hidden_zip_result`, `hidden_unchanged_still_reports_probe_error`, `parse_cli_show_unchanged_flag` → `report`, `prune`, `cli`.

### Library files (10)

| Ruby file | metric (actual method) | Go package |
| --- | --- | --- |
| `library_load_test.rb` | `top_level_aliases_match_cln_zip_namespace` → **Go:** `public_library_exports` (S-LIB-01 analog: exported types, not Ruby aliases) | `clnzip` |
| `library_load_test.rb` | `public_library_modules` | `clnzip` |
| `entry_classifier_test.rb` | `classifier_dir_nested_anywhere`, `classifier_dir_root_anchor`, `entry_decision_data_define` | `classify` / `clnzip` |
| `rewrite_plan_test.rb` | `rewrite_plan_unchanged`, `rewrite_plan_changed` | `plan` |
| `process_hooks_test.rb` | `hooks_receive_zip_result_without_reporter`, `hooks_entry_removed_dry_run` | `clnzip` |

Map to S-LIB-02..10 intent from [`REQ-CLN_ZIP_LIBRARY_API` working test-strategy](../../working/REQ-CLN_ZIP_LIBRARY_API/test-strategy.md) during **spine-library-api** (add `// metric:` comments matching Ruby method names).

## Build slice → expected Go test growth

| Slice | New Go tests (minimum) |
| --- | --- |
| spine-classify-plan | classifier + gitignore unit tests |
| spine-prune-replace | exclude e2e + safe/unsafe + probe |
| spine-reporter-cli | output + hide + multi-target + CLI |
| spine-library-api | library + hooks |

## RED / GREEN

Go-only RED for new code; Ruby unchanged unless Class C paths land.

## Verification

```bash
scripts/verify-both.sh   # after go-scaffold
```

Record manifest under `evidence/verification-evidence-manifest.v1.json` at verification phase.

## Class B (Go-only supplement)

| REQ | Behavior | Go witness |
| --- | --- | --- |
| `REQ-CLN_ZIP_CLI_CONTRACT` | Exit 2 on usage error | `// metric: cli_exit_usage` composition in `cmd/clnzip` |
| `REQ-CLN_ZIP_CLI_CONTRACT` | Exit 130/143 on SIGINT/SIGTERM | document in IMPL CLI Go; optional `// metric: cli_signal_exit` if testable without flake |