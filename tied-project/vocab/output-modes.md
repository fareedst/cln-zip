# Output modes glossary

**Scope:** Client-owned terms for REQ-CLN_ZIP_OUTPUT_MODES. Linked from [`routing.md`](routing.md).

| Term | Meaning |
|------|---------|
| dry run | `--dry-run`. Reports the entries a real run would remove and writes nothing. The archive is opened read-only, and all pre-checks still run, so exit codes match a real run. |
| reporter | `Reporter` in `cln-zip.rb`. The single owner of user-visible output: results and events to stdout, errors and warnings to stderr. |
| JSONL event | One JSON object per line on stdout (`--jsonl`). Event types: `entry_removed`, `zip_result`, `warning`, `error`, `run_summary`. |
| color gate | `color_enabled?(io, no_color:)`. Color applies only when the stream is a TTY, `--no-color` is absent, and `NO_COLOR` is unset or empty. |
| palette | `Palette` in `cln-zip.rb`. ANSI codes. `Palette.paint` returns text unchanged unless enabled. |
| archive probe | Read-only `archive_rewrite_plan` before `with_locked_source`. Decides whether any entry would be removed. |
| show unchanged | `--show-unchanged`. Opt in to the `(unchanged)` summary line and JSONL `zip_result` for archives with nothing to remove. |
| skipped unchanged | Count of input ZIPs that had no prunable entries and were omitted from success output when hiding is enabled. Exposed as `skipped_unchanged` on JSONL `run_summary`. |
