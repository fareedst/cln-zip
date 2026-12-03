# PLAN: REQ-CLN_ZIP_OUTPUT_MODES

plan_phase: pre-implementation

## Context

`cln-zip.rb` rewrites ZIP archives in place with no preview, no machine-readable output, and no color control. This plan adds:

- `--dry-run`: report what would be removed, without writing.
- `--jsonl`: one JSON object per line for real and dry runs.
- `--no-color`: force plain output. `NO_COLOR` in the environment has the same effect.
- Informational color (menu/help, per-ZIP output) on a TTY only.

Existing tests (`test/cln_zip_test.rb`, `test/multi_target_options_test.rb`) assert plain substrings on `StringIO` stdout. Default output must stay byte-identical when none of the new flags is set and stdout is not a TTY.

## Decisions (confirmed with sponsor)

- Flag names: `--dry-run`, `--jsonl`, `--no-color`.
- Streams: results and previews go to stdout. Errors and warnings go to stderr.
- Color: on only when the target stream is a TTY, `--no-color` is absent, and `NO_COLOR` is unset or empty. `--jsonl` never colors.
- `--jsonl`: errors and warnings become JSON events on stdout. Exit codes are unchanged.
- Dry-run detail: list each entry that would be removed, then `would remove N, kept M` per ZIP.

## Refinements from review

1. **Dry-run never writes.** It opens the source `File::RDONLY` and keeps the `flock` and all safety pre-checks (symlink, hard link, encryption, NUL name, preamble, central-directory count, parent-directory mode). It skips the stage file, `fsync`, `validate_rewritten_archive!`, `install_archive!`, and the disk-space check.
   - Trade-off: the writable-parent and writable-file checks stay, so a dry run fails in the same places a real run would. This keeps exit codes identical. It also means a dry run on a read-only archive reports an error instead of a preview. Record this in the help text.
2. **Real-run output is unchanged** when no new flag is set. Only the existing `puts` and `warn` call sites are routed through the reporter.
3. **Every stderr write goes through the reporter.** This includes `warn "Interrupted"`, `warn "Terminated"`, `warn "FAILED: ..."`, the `load_gitignore_rules` warning, and the `sync_directory` warning. In `--jsonl` mode each becomes a JSON event on stdout.
4. **Help output** colors only when `$stdout.tty?` and color is enabled. `--help` always prints plain text under `--jsonl`. The usage dump on parse error uses the stderr TTY check.
5. **Color is gated by a single predicate**, `color_enabled?(io, no_color:)`. Tests inject a `StringIO` with `tty?` stubbed. No gem dependency.

## Steps

1. **TIED records first.** Author `REQ-CLN_ZIP_OUTPUT_MODES` with its satisfaction criteria (SC-OUT-01..07) through the tied-yaml MCP, after `tied_config_get_base_path` confirms the `tied-project/` target. Add `ARCH-CLN_ZIP_REPORTER` and `IMPL-CLN_ZIP_REPORTER_RUBY`, `IMPL-CLN_ZIP_DRY_RUN_RUBY`, and `IMPL-CLN_ZIP_COLOR_RUBY`. Record each new token in `semantic-tokens.yaml`. Status: pending.
2. **IMPL pseudo-code with token comments**, per `[PROC-IMPL_PSEUDOCODE_TOKENS]`. Cover the Reporter, the dry-run branch in `prune_file` and `build_pruned_archive`, the color predicate, and the parse_cli flag additions. Status: pending.
3. **Vocabulary.** Create `tied-project/vocab/output-modes.md` with terms: dry run, reporter, JSONL event, color gate. Link it from `tied-project/vocab/routing.md` (client glossary table). Status: pending.
4. **RED tests** in a new file `test/output_modes_test.rb`, written before any product code. Status: pending.
5. **Implement** in `cln-zip.rb`: `Reporter` class, `Palette`/`color_enabled?`, dry-run branch, parse_cli flags, help text, main wiring, `require "json"`. Update the usage comment at the top of the file. Status: pending.
6. **Gate and verify.** Run `tied_checklist_gate_validate` (phase `pre_implementation`, advisory), then the full suite, then adversarial inquiry, then manifest and `tied_verify`. Status: pending.

## Test strategy

See `test-strategy.md` in this folder.

## Out of scope

- `--color=always|auto|never` and other `=` forms. Exact option names only, matching REQ-CLN_ZIP_MULTI_TARGET_OPTIONS.
- Changing exit codes.
- Non-macOS support.

## Risks

- Repeating the previous feature's deviation (product code before the gate). Mitigation: steps 1 to 4 must finish before step 5 starts.
- Close-out blockers seen last time (missing inquiry activation, typed evidence). Plan the inquiry and manifest runs before the close-out gate, not after.
- JSONL error events on stdout: a consumer that reads stderr for failures will miss them. Exit codes still signal failure.

## Verification

- `ruby test/cln_zip_test.rb`, `ruby test/multi_target_options_test.rb`, and `ruby test/output_modes_test.rb` all pass.
- Manual: `ruby cln-zip.rb --dry-run --exclude-dirs node_modules app.zip` leaves the file byte-identical (compare SHA-256 before and after).
- Manual: `ruby cln-zip.rb --dry-run --jsonl ...` produces one JSON object per line (`| python3 -m json.tool` per line, or `jq -c .`).
- Manual: `script -q /dev/null ruby cln-zip.rb --help` shows ANSI codes; `ruby cln-zip.rb --help | cat` shows none; `NO_COLOR=1 script -q ...` shows none.
