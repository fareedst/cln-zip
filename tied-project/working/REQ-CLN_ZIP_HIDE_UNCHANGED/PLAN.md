# PLAN: REQ-CLN_ZIP_HIDE_UNCHANGED

plan_phase: pre-implementation

## Context

`cln-zip.rb` processes one or many input ZIP paths (positional and `--zips`). For each archive it opens the file, applies exclude rules, and when at least one entry would be removed it takes an exclusive lock and rewrites in place. When **no** entry matches, it still takes the lock today, reports a green line such as `path.zip: removed 0, kept N (unchanged)`, and skips the rewrite.

Batch backups (for example `hl7receiver-*.zip` with `--exclude-dirs .git`) often leave most archives unchanged. The sponsor wants **quiet default output** and a **lighter path** for those archives: a read-only **archive probe** instead of `flock`, Tempfile staging, and `install_archive!`.

## Decisions (confirmed with sponsor)

- **Unit of “no changes”:** an **input ZIP path** for which `removed_entries` is empty after exclude/gitignore matching (not individual entries).
- **Default:** hide unchanged archives — no per-zip **stdout** line in text mode; no `zip_result` in JSONL when `changed` is false.
- **Opt-in:** `--show-unchanged` restores the current `(unchanged)` summary line (and JSONL `zip_result` for unchanged archives). No separate `--hide-unchanged` flag.
- **“Skip open” (sponsor choice):** cannot mean zero I/O. The tool still **opens the ZIP read-only** and runs entry-level safety checks through the partition step in `build_pruned_archive`. It **does not** call `with_locked_source` (no exclusive lock, no writable-parent checks, no stage/install) when the archive is unchanged **and** hiding is enabled.
- **Errors:** probe failures (missing file, encrypted entries, NUL names, preamble, central-directory mismatch, etc.) are still reported per archive via `Reporter#error`; exit semantics unchanged.
- **JSONL `run_summary`:** add integer `skipped_unchanged`. Keep `processed` equal to the number of ZIP arguments supplied (including silently skipped unchanged archives). Keep `failed` as today.
- **Interaction with [REQ-CLN_ZIP_OUTPUT_MODES](tied-project/requirements/REQ-CLN_ZIP_OUTPUT_MODES.yaml):** default text output for **unchanged** archives is **no longer** the green `(unchanged)` line. Default output for **changed** archives and all `--dry-run` / `--jsonl` behavior for changed archives stay as implemented for OUTPUT_MODES. Scripts that grep `(unchanged)` must pass `--show-unchanged`.

## Architecture

```mermaid
flowchart TD
  eachZip[Each ZIP argument] --> probe[analyze_archive read-only]
  probe --> error{Probe error?}
  error -->|yes| reportErr[Reporter error]
  error -->|no| prunable{Any removed entries?}
  prunable -->|yes| full[with_locked_source rewrite or dry-run]
  prunable -->|no| show{show_unchanged?}
  show -->|no| skip[Increment skipped_unchanged silent]
  show -->|yes| reportOnly[Reporter result unchanged line]
  full --> report[Reporter result and entry_removed]
```

New token **`ARCH-CLN_ZIP_ARCHIVE_PROBE`**: seam between read-only **analyze** and locked **rewrite**. Reporter gating stays on **`ARCH-CLN_ZIP_REPORTER`** via **`IMPL-CLN_ZIP_REPORTER_RUBY`**.

## Refinements from review

1. **Extract `analyze_archive(source_path)`** from the front half of `build_pruned_archive` (open, central-directory checks, partition). Return the existing rewrite hash without writing. `build_pruned_archive` calls `analyze_archive` then performs stage/write when `changed` and `stage_file` is set.
2. **`prune_file` control flow**
   - `rewrite = analyze_archive(source_path)`
   - If `!rewrite[:changed] && !@show_unchanged` → increment `@skipped_unchanged`, return (no lock, no report).
   - If `!rewrite[:changed] && @show_unchanged` → `report_rewrite` only (no lock).
   - If `rewrite[:changed]` → existing `with_locked_source` path (dry-run or real rewrite); unchanged from OUTPUT_MODES for this branch.
3. **`Reporter#result`:** emit text or `zip_result` only when `changed || @show_unchanged` (reporter needs `show_unchanged` or the caller skips `result` for hidden unchanged).
4. **`Reporter#summary`:** when `jsonl`, include `skipped_unchanged:` on `run_summary`.
5. **Help and header comment:** document default silence, `--show-unchanged`, and the probe vs full-pipeline trade-off (no lock on hidden unchanged).
6. **Breaking change:** document in REQ description and help.

## Adversarial inquiry and gates

| Field | Value |
| --- | --- |
| `depth_tier` | `integrated` |
| `gate_policy` | `advisory` |
| `assurance_profile` | `baseline-functional` |
| `research_profile` | `integrated-agent` |
| Rationale | CLI argv is external input; unchanged hidden path skips lock (sponsor-accepted **costly choice**) |

Counterexamples to bind in tests:

- Unchanged archive hidden → stdout empty; bytes and mtime unchanged; `flock` not invoked (spy or stub).
- Mixed batch → only changed archives listed by default.
- `--show-unchanged` → `(unchanged)` substring present for an unchanged fixture.
- Encrypted or unsafe unchanged archive → error still reported when hidden (probe runs).
- JSONL → no `zip_result` with `changed: false` when hidden; `run_summary.skipped_unchanged` correct.

## Steps

1. **TIED records.** `feature_create` and author `REQ-CLN_ZIP_HIDE_UNCHANGED` (SC-HIDE-01..05), `ARCH-CLN_ZIP_ARCHIVE_PROBE`, extend or add `IMPL-CLN_ZIP_ARCHIVE_PROBE_RUBY` and `IMPL-CLN_ZIP_REPORTER_RUBY`. Update `semantic-tokens.yaml`. Write `tied-project/citdp/CITDP-REQ-CLN_ZIP_HIDE_UNCHANGED.yaml` after implementation per CITDP policy; keep `citdp-draft.yaml` in this folder until then. Status: pending.
2. **IMPL pseudo-code** with token comments and S-NN behavior statements (probe, reporter gating, CLI flag, `run_summary` field). Run `pseudocode_validate`. Status: pending.
3. **Vocabulary.** Extend [`tied-project/vocab/output-modes.md`](tied-project/vocab/output-modes.md): archive probe, show unchanged, skipped unchanged. Status: pending.
4. **RED tests** in `test/hide_unchanged_test.rb`; adjust `test_unchanged_archive_reports_without_rewrite` to use `show_unchanged: true` (or CLI). Status: pending.
5. **Implement** in `cln-zip.rb`. Status: pending.
6. **Gate and verify.** Advisory `tied_checklist_gate_validate` (`pre_implementation`), full test suite, verification-phase adversarial inquiry, manifest, `tied_verify`. Status: pending.

## Test strategy

See [`test-strategy.md`](test-strategy.md) in this folder.

## Out of scope

- Skipping the read-only ZIP open (impossible without losing correctness).
- Heuristic “unchanged” without reading the central directory (mtime/size of outer file).
- `--show-unchanged=` or other `=` forms.
- Changing exit codes.
- Non-macOS support.

## Optional adjuncts

- **Jev plan-skills:** `tied_jev_vocab_shadow` run for `refine-plan` (advisory; keyword PRELOAD remains authoritative). No evidence file persisted this pass.
- **Plan process tools (DAE/BBCE):** skipped; no CRAP-scoped diff or BBCE slice declared in CITDP.

## Risks

- **Process:** product code before pre_implementation gate (seen on prior features). Mitigation: steps 1–4 before step 5.
- **Safety:** hidden unchanged archives skip writable and hard-link checks that live only in `with_locked_source`. Accepted because no write occurs; probe still rejects symlink path, encryption, NUL names, and inconsistent directories.
- **OUTPUT_MODES regression:** ensure changed-archive dry-run and JSONL tests stay green; only unchanged default **text** silence is new.

## Verification

- `ruby test/cln_zip_test.rb`, `ruby test/multi_target_options_test.rb`, `ruby test/output_modes_test.rb`, `ruby test/hide_unchanged_test.rb`.
- Manual: command from [`notes/2026-12-02.md`](notes/2026-12-02.md) against `hl7receiver-*.zip` — output only for archives that actually remove `.git` entries.