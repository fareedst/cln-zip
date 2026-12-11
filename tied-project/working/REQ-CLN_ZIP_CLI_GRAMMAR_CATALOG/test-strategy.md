# Test strategy: `REQ-CLN_ZIP_CLI_GRAMMAR_CATALOG`

**Scope:** Operator CLI reference doc + drift gate. No product CLI or parser changes.

## Shipped surface inventory (drift authority)

**`opts.on` long flags** in `lib/cln_zip/cli.rb` `build_option_parser` (37 option declarations; `-h`/`--help` count as one help pair):

`--list` `--find` `--count` `--explain` `--apply` `--output-dir` `--config` `--max-remove` `--fail-on-no-match` `--fail-fast` `--invert-match` `--match-all` `--regex` `--ignore-case` `--min-size` `--max-size` `--quiet` `--verbose` `--format` `--zips-stdin` `--git-mode` `--gitignore` `--gitignore-stdin` `--exclude-dir` `--exclude-file` `--exclude-path` `--keep-dir` `--keep-file` `--keep-path` `--dry-run` `--jsonl` `--no-color` `--show-unchanged` `--examples` `-h` / `--help`

**Plural prescan groups** (`ClnZip::CLI::MULTI_TARGET_OPTIONS`; documented in help footer, not separate `opts.on`):

`--exclude-dirs` `--exclude-files` `--gitignore-files` `--zips`

## Success criteria

| ID | Criterion | Method |
| --- | --- | --- |
| SC-CGC-01 | Every `opts.on("--…"` long flag in `build_option_parser` appears in doc §6 Flag reference (or explicit row for `-h`/`--help`) | `test/cli_reference_doc_test.rb` — parse or regex extract `cli.rb` vs doc body |
| SC-CGC-01b | All four plural prescan flags appear in §3 Invocation grammar and/or §6 with prescan semantics | Same test file: substring assert on `MULTI_TARGET_OPTIONS` members |
| SC-CGC-02 | Mode lattice table includes list / find / count / dry-run / write paths and `--list` exclude-waiver | Test comments checklist + substring asserts on mode names |
| SC-CGC-03 | ≥1 `recipe:` or `vector:` id per major task group (inspect, select, protect, JSONL, apply+output-dir, batch plural, git-mode, config, limits, failure modes, explain, attributes, invert/match-all/regex) | Doc substring asserts |
| SC-CGC-04 | Appendix A lists PLAN-only flags with **Specified, not on `--help`** framing; appendix tokens not stated as shipped in §6 | Appendix heading assert; negative grep: appendix-only names not in §6 without “not shipped” / appendix pointer |
| SC-CGC-05 | Relative links from `README.md` and `docs/PROJECT_OVERVIEW.md` to `docs/cln-zip-cli-reference.md` resolve | Path existence + markdown link parse (or simple substring + `File.exist?`) |
| SC-CGC-06 | Every `vector:<id>` cited in recipes exists in `fixtures/selection/vectors.json` | JSON load + set inclusion |
| SC-CGC-07 | Doc states relationship to `--help` / `--examples` / [REQ-CLN_ZIP_HELP_FULL_CATALOG](../REQ-CLN_ZIP_HELP_FULL_CATALOG/PLAN.md) (runtime vs human guide) | Substring assert on responsibility section |

## Recipe / vector coverage (design target)

Map all **18** `vectors.json` ids to a recipe subsection where `argv` is operator-meaningful (skip or footnote `stdin_conflict` if not copy-paste friendly):

`list_no_excludes` `find_dry_run_parity` `keep_path_override` `exclude_path_doublestar` `explain_winner` `explain_compile_order` `list_no_rule_id` `jsonl_dry_run` `jsonl_find` `fail_on_no_match` `stdin_conflict` `classifier_cli_find` `attribute_and_directory` `invalid_regex` `invert_before_protect` `max_remove_find_vs_write` `csv_header` `quiet_verbose_conflict`

Pad with **curated** `recipe:<slug>` rows (e.g. `--apply` + `--output-dir`, plural `--exclude-dirs`, `--git-mode`, `--config`) until **≥15** total worked examples.

## Proof boundaries

| Check | Pass criterion |
| --- | --- |
| Drift test only | Does not execute archives; static parse of `cli.rb` + doc |
| CI recipe spot-check | CITDP `command_seq` may run 2–3 `ruby cln-zip.rb` invocations on `fixtures/archives/query/*.zip` (optional manual evidence; not required for SC-CGC-01..07 GREEN) |
| Tri-spine | `./scripts/verify-spines.sh` unchanged — no new spine product tests; doc notes argv parity class via existing vectors runner |
| Help examples | `test/help_examples_test.rb` unchanged; doc may cross-link, not duplicate CI example ids |

## Environment

macOS; Ruby 3.3+ (minitest). No Go/Node required for doc test file.

## Security

Doc-only + static file reads; optional spot-check runs use fixture zips only.