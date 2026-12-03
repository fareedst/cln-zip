# Test strategy: REQ-CLN_ZIP_HIDE_UNCHANGED

Tests live in **`test/hide_unchanged_test.rb`** (new file, same pattern as `test/output_modes_test.rb`). RED before product code. Tag assertions with **S-NN** statement IDs in IMPL sidecars for adversarial inquiry (parenthesis-free `assert_equal` form where the analyzer requires it).

| Criterion | Test name (metric) | Notes |
| --- | --- | --- |
| SC-HIDE-01 default hides unchanged archive text output | `test_default_hides_unchanged_stdout` | One fixture ZIP with no matching excludes; `ZipTreePruner` default `show_unchanged: false`; `stdout` empty; archive bytes and mtime unchanged |
| SC-HIDE-02 `--show-unchanged` reports line | `test_show_unchanged_reports_unchanged_line` | Same fixture with `show_unchanged: true` or `parse_cli` with flag; assert `(unchanged)` substring (preserves legacy behavior when opted in) |
| SC-HIDE-03 mixed batch lists only changed | `test_batch_hides_unchanged_lists_changed` | ZIP A unchanged + ZIP B one removal; default → stdout matches B only, not A |
| SC-HIDE-04 hidden unchanged skips lock path | `test_hidden_unchanged_does_not_flock` | Stub or spy: `File#flock` not called for hidden unchanged; optional second assert on mtime. Changed ZIP still calls flock |
| SC-HIDE-05 JSONL skip and run_summary | `test_jsonl_omits_hidden_zip_result` | `jsonl: true`, hidden unchanged + one changed; parse lines; no `zip_result` with `changed: false` when hidden; last `run_summary` has `skipped_unchanged: 1` (adjust counts for fixture) |
| SC-HIDE-06 probe still rejects unsafe unchanged | `test_hidden_unchanged_still_reports_probe_error` | Encrypted or symlink fixture with no prunable entries; still `Reporter#error` / JSONL `error` event |
| Regression changed archives | existing `test/output_modes_test.rb`, pruning tests in `test/cln_zip_test.rb` | Changed-archive dry-run, JSONL, and rewrite behavior unchanged |
| Legacy test move | `test_unchanged_archive_reports_without_rewrite` in `test/cln_zip_test.rb` | Pass `show_unchanged: true` on pruner (or CLI flag) so it still expects `(unchanged)` |

**Proof boundary:** unit tests use `StringIO`, temp ZIPs, and optional `flock` stub on `File` instances. No real batch glob run in CI. Manual batch check uses sponsor paths in PLAN.md Verification.

**Suite order after GREEN:**

```text
ruby test/hide_unchanged_test.rb
ruby test/cln_zip_test.rb
ruby test/output_modes_test.rb
ruby test/multi_target_options_test.rb
```