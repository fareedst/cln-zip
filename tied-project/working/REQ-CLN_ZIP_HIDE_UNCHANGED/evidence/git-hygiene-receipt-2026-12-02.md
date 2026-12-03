# Git hygiene receipt (close-out preview)

- **Date:** 2026-12-02
- **Request:** REQ-CLN_ZIP_HIDE_UNCHANGED
- **Mode:** `plan_close_out`, `apply: false`
- **Scope:** Feature files listed by `tied_git_hygiene` preview

## Staging map (proposed)

| Path | Note |
| --- | --- |
| `cln-zip.rb` | Product: probe path, `--show-unchanged`, JSONL `skipped_unchanged` |
| `test/hide_unchanged_test.rb` | New SC-HIDE tests |
| `test/cln_zip_test.rb` | Legacy unchanged test uses `show_unchanged: true` |
| `test/output_modes_test.rb` | `NO_COLOR` isolation in `test_help_color` |
| `tied-project/requirements.yaml`, `requirements/REQ-CLN_ZIP_HIDE_UNCHANGED.yaml` | REQ index + detail |
| `tied-project/architecture-decisions*`, `implementation-decisions*` | ARCH/IMPL tokens |
| `tied-project/citdp/CITDP-REQ-CLN_ZIP_HIDE_UNCHANGED.yaml` | CITDP |
| `tied-project/vocab/output-modes.md` | Vocab |
| `tied-project/working/REQ-CLN_ZIP_HIDE_UNCHANGED/` | Plan, tracker, evidence |

## Exclude from commit

| Path | Note |
| --- | --- |
| `notes/` | Local notes |
| `.claude/` | IDE noise |
| Unrelated `tied-project/working/REQ-CLN_ZIP_MULTI_TARGET_OPTIONS/` dirty files | Other REQ WIP |

## Not applied

No `tied_git_hygiene` `apply: true` run. No commit made (close_out gate blocked).