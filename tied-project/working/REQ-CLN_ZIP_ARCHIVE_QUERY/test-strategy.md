# Test strategy: REQ-CLN_ZIP_ARCHIVE_QUERY

RED before product code per spine. Tag assertions with **SC-AQ-01** through **SC-AQ-20** in test names or comments; mirror **S-NN** statements in IMPL reporter/selection sidecars for adversarial inquiry.

## Shared fixtures (parity class C)

| Artifact | Purpose |
| --- | --- |
| `fixtures/selection/vectors.json` | Named cases: argv fragments + expected prune/keep sets per archive; `rule_id_sources` meta freezes compile-order source strings; vectors `explain_winner`, `explain_compile_order`, `list_no_rule_id` bind SC-AQ-05 |
| `fixtures/archives/query/*.zip` | Small synthetic ZIPs (anchor, nested dir, keep-path, sizes, mtime) |
| `fixtures/cli/help-spec.yaml` | Section text + example ids; executable subset flagged `ci: true` |

Each spine runs the same vector ids in `archive_query_*` tests (Ruby test class, Go `TestVector*`, TS `test("vector_*")`).

## SC-AQ to vector / test map (all spines)

| SC | Vector id(s) | Ruby | Go | TS |
| --- | --- | --- | --- | --- |
| SC-AQ-01 | `list_no_excludes` | `test_list_without_excludes` | `TestVectorListNoExcludes` | `vector_list_no_excludes` |
| SC-AQ-02 | `find_dry_run_parity` | `test_find_and_dry_run_same_prune_set` | `TestVectorFindDryRunParity` | `vector_find_dry_run_parity` |
| SC-AQ-03 | `keep_path_override` | `test_keep_path_overrides_exclude` | `TestVectorKeepPathOverride` | `vector_keep_path_override` |
| SC-AQ-04 | `exclude_path_doublestar` | `test_exclude_path_doublestar` | `TestVectorExcludePathDoublestar` | `vector_exclude_path_doublestar` |
| SC-AQ-05 | `explain_winner`, `explain_compile_order`, `list_no_rule_id` | `test_explain_rule_hit`, `test_explain_compile_order`, `test_list_omits_rule_id` | same vector ids | same vector ids |
| SC-AQ-06 | `apply_output_dir` | `test_apply_required_with_output_dir` | `TestVectorApplyOutputDir` | `vector_apply_output_dir` |
| SC-AQ-07 | `jsonl_dry_run`, `jsonl_find` | `test_jsonl_entry_removed_compat_dry_run`, `test_jsonl_find_emits_entry_matched` | vector ids | vector ids |
| SC-AQ-08 | _(help-spec ci ids)_ | `test_help_includes_ci_example_ids` | help embed test | help staleness test |
| SC-AQ-09 | `fail_on_no_match` | `test_fail_on_no_match_exit` | `TestVectorFailOnNoMatch` | `vector_fail_on_no_match` |
| SC-AQ-10 | `stdin_conflict` | `test_stdin_conflict_gitignore_and_zips` | CLI parse test | CLI parse test |
| SC-AQ-11 | _(suite enrollment)_ | N/A (driver) | N/A | N/A |
| SC-AQ-12 | `classifier_cli_find` | `test_classifier_matches_cli_find` | `TestVectorClassifierCliFind` | `vector_classifier_cli_find` |
| SC-AQ-13 | `attribute_and_directory` | `test_attribute_and_skips_directory` | `TestVectorAttributeAndDirectory` | `vector_attribute_and_directory` |
| SC-AQ-14 | `invalid_regex`, `ignore_case_gitignore` | `test_invalid_regex_and_ignore_case_gitignore` | vector ids | vector ids |
| SC-AQ-15 | `invert_before_protect` | `test_invert_before_protect` | `TestVectorInvertBeforeProtect` | `vector_invert_before_protect` |
| SC-AQ-16 | `max_remove_find_vs_write` | `test_max_remove_blocks_write_not_find` | `TestVectorMaxRemoveFindVsWrite` | `vector_max_remove_find_vs_write` |
| SC-AQ-17 | `csv_header` | `test_format_csv_header_stable` | `TestVectorCsvHeader` | `vector_csv_header` |
| SC-AQ-18 | `fail_fast_batch` | `test_fail_fast_stops_batch` | `TestVectorFailFastBatch` | `vector_fail_fast_batch` |
| SC-AQ-19 | `config_yaml_override`, `config_url_rejected` | `test_config_yaml_cli_override_and_url_rejected` | vector ids | vector ids |
| SC-AQ-20 | `quiet_verbose_conflict` | `test_quiet_and_verbose_conflict` | `TestVectorQuietVerboseConflict` | `vector_quiet_verbose_conflict` |

**SC-AQ-11:** After new tests land, extend `scripts/verify-spines.sh` to run `test/archive_query_test.rb`, `test/help_examples_test.rb`, Go selection/CLI packages, and `npm test --prefix ts` selection suites. Gate: `./scripts/verify-spines.sh` exit 0 in CITDP `evidence.command_seq` (already listed).

## Ruby (detail)

| Criterion | Test file | Test name (metric) |
| --- | --- | --- |
| SC-AQ-01 | `test/archive_query_test.rb` | `test_list_without_excludes` |
| SC-AQ-02 | `test/archive_query_test.rb` | `test_find_and_dry_run_same_prune_set` |
| SC-AQ-03 | `test/archive_query_test.rb` | `test_keep_path_overrides_exclude` |
| SC-AQ-04 | `test/archive_query_test.rb` | `test_exclude_path_doublestar` |
| SC-AQ-05 | `test/archive_query_test.rb` | `test_explain_rule_hit`, `test_explain_compile_order`, `test_list_omits_rule_id` |
| SC-AQ-06 | `test/archive_query_test.rb` | `test_apply_required_with_output_dir` |
| SC-AQ-07 | `test/archive_query_test.rb` | `test_jsonl_entry_removed_compat_dry_run` and `test_jsonl_find_emits_entry_matched` |
| SC-AQ-09 | `test/archive_query_test.rb` | `test_fail_on_no_match_exit` |
| SC-AQ-10 | `test/archive_query_test.rb` | `test_stdin_conflict_gitignore_and_zips` |
| SC-AQ-12 | `test/archive_query_test.rb` | `test_classifier_matches_cli_find` |
| SC-AQ-13 | `test/archive_query_test.rb` | `test_attribute_and_skips_directory` |
| SC-AQ-14 | `test/archive_query_test.rb` | `test_invalid_regex_and_ignore_case_gitignore` |
| SC-AQ-15 | `test/archive_query_test.rb` | `test_invert_before_protect` |
| SC-AQ-16 | `test/archive_query_test.rb` | `test_max_remove_blocks_write_not_find` |
| SC-AQ-17 | `test/archive_query_test.rb` | `test_format_csv_header_stable` |
| SC-AQ-18 | `test/archive_query_test.rb` | `test_fail_fast_stops_batch` |
| SC-AQ-19 | `test/archive_query_test.rb` | `test_config_yaml_cli_override_and_url_rejected` |
| SC-AQ-20 | `test/archive_query_test.rb` | `test_quiet_and_verbose_conflict` |
| SC-AQ-08 | `test/help_examples_test.rb` | `test_help_includes_ci_example_ids` |
| SC-AQ-11 | `scripts/verify-spines.sh` | script includes new paths; full run green |

Help runner: for each `ci: true` example in help-spec, shell out or invoke CLI with fixture paths; assert exit 0 and snapshot key stdout lines.

## Go

Package `go/internal/clnzip/selection` — vector tests from JSON for SC-AQ-01..07, 12..20. CLI tests in `go/internal/clnzip/cli` for parse errors (`apply`+`dry-run`, stdin conflict). Help embed test compares example id list to fixture.

## TypeScript

`ts/src/internal/selection/*.test.ts` — vectors for SC-AQ-01..07, 12..20. `ts/src/internal/cli/*.test.ts` — argv conflicts. Help spec staleness test vs fixture hash.

## Composition

- `scripts/verify-spines.sh` must include new Ruby/Go/TS test paths (update script in build step if missing).
- Optional golden file: `fixtures/expected/jsonl-find-sample.jsonl` for one vector on all spines.

## Regression

Run full existing suites after GREEN each spine:

```text
ruby test/cln_zip_test.rb
ruby test/output_modes_test.rb
ruby test/multi_target_options_test.rb
ruby test/hide_unchanged_test.rb
go test ./...
npm test --prefix ts
```

## Proof boundaries

- No CI batch over sponsor backup ZIP globs.
- mtime tests use ZIP entries with explicit `mtime` set in fixture builder (Ruby script or committed binary).
- `--verify` tests use round-trip open count only on temp dirs.

## Manual verification (PLAN)

- Sponsor example block from original request: run tri-spine CLIs on `sample.zip` / `*.zip` with `--dry-run` and `--find` compare output sets.
- `cln-zip.rb --examples | head` matches fixture categories.