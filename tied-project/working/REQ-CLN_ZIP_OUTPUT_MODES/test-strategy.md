# Test strategy: REQ-CLN_ZIP_OUTPUT_MODES

Tests go in `test/output_modes_test.rb` (new file, same pattern as `test/multi_target_options_test.rb`). They are written RED before any product code.

| Criterion | Test | Notes |
| --- | --- | --- |
| SC-OUT-01 dry run leaves archive bytes, mtime, and inode unchanged; exit 0 | test_dry_run_does_not_modify_archive | Compare SHA-256 and `File.stat` before and after |
| SC-OUT-02 dry-run entry list equals the entries a real run removes; counts match | test_dry_run_matches_real_run | Run both on copies of the same fixture |
| SC-OUT-03 dry run still rejects unsafe input (symlink, hard link, encrypted, NUL name, preamble) | test_dry_run_reports_safety_failures | One case per rejection; each must raise the same error as a real run |
| SC-OUT-04 JSONL: every line parses; event types and fields match the plan; `dry_run` flag set | test_jsonl_events_parse, test_jsonl_dry_run_flag | Assert the event sequence for a two-ZIP run |
| SC-OUT-05 JSONL output has no ANSI sequences; errors appear as `error` events on stdout | test_jsonl_has_no_color_and_json_errors | Force a failing ZIP path |
| SC-OUT-06 color enabled only for a TTY; disabled by `--no-color` and by `NO_COLOR` | test_color_tty_gating | `StringIO` with `tty?` stubbed true/false; set and unset `ENV["NO_COLOR"]` |
| SC-OUT-07 help has ANSI on a TTY; plain otherwise and under `--no-color` | test_help_color | Call the help-rendering path with a fake TTY |
| Regression | existing 32 runs in `test/cln_zip_test.rb` plus `test/multi_target_options_test.rb` unchanged | Default output must stay byte-identical |

Proof boundary: unit tests use `StringIO` and temporary ZIPs. The TTY path is covered by stubbing `tty?`, not by a real pseudo-terminal. The real-TTY check is manual (see PLAN.md Verification).
