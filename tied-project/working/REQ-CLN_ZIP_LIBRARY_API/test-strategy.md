# Test strategy: REQ-CLN_ZIP_LIBRARY_API

RED before product code for **new** behaviors. Existing 46 tests must stay green after **lib-extract** (phase 1). Tag new assertions with **S-LIB-NN** in IMPL sidecars when authored.

**Runtime:** Ruby **3.3.3** (rbenv). Proof boundary: no test asserts compatibility with Ruby 3.0–3.2.

## Regression (no behavior change)

| File | Count | Role |
| --- | ---: | --- |
| `test/cln_zip_test.rb` | 24 | Excludes, gitignore, safety, `parse_cli` |
| `test/output_modes_test.rb` | 7 | Dry-run, JSONL, color |
| `test/hide_unchanged_test.rb` | 7 | Probe-before-lock |
| `test/multi_target_options_test.rb` | 8 | Plural argv prescan |

After phase 1, all files still `require_relative "../cln-zip"` unless sponsor opts into `lib/cln_zip` requires in the same change.

## New unit files

| Criterion | Test (metric) | Notes |
| --- | --- | --- |
| S-LIB-01 barrel aliases | `test_library_load_top_level_aliases` in `test/library_load_test.rb` | `ZipTreePruner`, `GitignoreRuleSet`, `parse_cli` resolve; `ClnZip::ZipTreePruner` identical |
| S-LIB-02 classifier parity | `test_classifier_matches_pruner_dir_file_rules` | Same fixtures as exclude tests; classifier only, no `prune_files` |
| S-LIB-03 git via classifier | `test_classifier_honors_gitignore` | `GitignoreRuleSet` + classifier; negation / directory-only |
| S-LIB-04 rewrite plan unchanged | `test_rewrite_plan_unchanged_hash` | `changed: false`, counts match prior probe |
| S-LIB-05 rewrite plan changed | `test_rewrite_plan_changed_names` | `removed_names` stable order vs partition |
| S-LIB-06 each_decision enum | `test_each_decision_enumerator` | `enum_for(:each_decision)` yields same decisions as manual loop |
| S-LIB-06b entry decision type | `test_entry_decision_data_define` | Yields `ClnZip::EntryDecision` with `#entry` and `#decision` when Data.define adopted |
| S-LIB-07 hooks zip_result | `test_hooks_receive_zip_result` | `reporter: nil`; block captures `:zip_result` |
| S-LIB-08 hooks entry_removed dry-run | `test_hooks_entry_removed_dry_run` | Dry-run emits `:entry_removed` without write |
| S-LIB-09 reporter default unchanged | `test_no_block_uses_reporter_stdout` | No block → existing green line behavior |
| S-LIB-10 JSONL unchanged | reuse `output_modes_test.rb` | No edits expected; run in battery |

## Module validation ([REQ-MODULE_VALIDATION])

| Module | Validation |
| --- | --- |
| `ClnZip::EntryClassifier` / `Exclude` | Unit tests only; no filesystem rewrite |
| `ClnZip::RewritePlan` | Temp ZIPs; read-only |
| `ClnZip::GitignoreRuleSet` | Existing coverage in `cln_zip_test.rb` + classifier tests |
| `ClnZip::ZipTreePruner` | Integration via existing suite + hooks tests |
| `ClnZip::CLI` | `multi_target_options_test.rb` + `parse_cli` tests |

## Proof boundaries

- No RubyGems install in CI
- macOS + rubyzip APIs unchanged
- Hooks tests use temp dirs and `StringIO`; no network

## Suite order (verification)

```text
ruby test/library_load_test.rb
ruby test/entry_classifier_test.rb
ruby test/rewrite_plan_test.rb
ruby test/process_hooks_test.rb
ruby test/cln_zip_test.rb
ruby test/output_modes_test.rb
ruby test/hide_unchanged_test.rb
ruby test/multi_target_options_test.rb
```