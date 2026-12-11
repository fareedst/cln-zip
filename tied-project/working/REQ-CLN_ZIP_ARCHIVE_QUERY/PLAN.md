# PLAN: REQ-CLN_ZIP_ARCHIVE_QUERY

plan_phase: close-out-complete

## Refine changelog (2026-12-11)

- Resolved **operation modes** (`--list` / `--find` / `--dry-run` / write) and backward-compatible JSONL event names.
- Tightened **`--apply`** rules (when required vs no-op; conflicts with inspect flags).
- Committed **EntryClassifier** stability: facade over `SelectionEngine` for [REQ-CLN_ZIP_LIBRARY_API](tied-project/requirements/REQ-CLN_ZIP_LIBRARY_API.yaml).
- Added numbered **satisfaction criteria** (SC-AQ-*) mapped in `test-strategy.md`.
- Specified **help-spec** loading per spine (`go:embed`, TS import, Ruby read).
- Documented **stdin exclusivity** matrix and **non-goals**.
- Adjuncts: JEV plan-skills **skipped** — not required for this feature. Plan process tools **skipped** — no external MCP compose. CSR four-phase **refine** slugs walked (change-definition, risk-assessment, test-strategy). Assume-and-document **applied** (defaults table below).

## Refine changelog (2026-12-11, second pass)

- Restored the sponsor flag matrix that the first refine compressed out of the normative sections (pattern semantics, inspection, safety, input, JSONL event split).
- Locked reversible gaps: attribute composition, size suffixes, format defaults, limit timing, backup filename, config override, stdin consumers, shared exit 1.
- ARCH tokens stay **unsuffixed**. Taxonomy labels are full KC6 codes (`BHDCTL`, `BHCDOM`, `BHCPRS`), not the short `BHD` / `BHC` / `PRS` tags.
- `psi_label` values are PSI labels (`Defaulted` or `Assumed`). The `**` row stays a sponsor **costly choice**.
- Adjuncts this pass: JEV plan-skills **applied** (shadow `locally_skipped`, `local_bridge_failed`; keyword preload unchanged). Plan process tools **skipped** — draft CITDP has no `diff_scoped_crap`. CSR four-phase checklist: **applied** (refine slugs). Assume-and-document: **applied**.

## Refine changelog (2026-12-11, third pass)

- Specified **rule id** compile order, `{source}:{ordinal}` format, and **winning rule** for `--explain` (stable across spines via `vectors.json` meta).
- Added normative **attribute filters** table; promoted flags from vocab-only to PLAN.
- Locked **`--explain` + `--list`**: rule id omitted on list output; no usage error.
- Enumerated **unchanged behavior** for extended [REQ-CLN_ZIP_CLI_CONTRACT](tied-project/requirements/REQ-CLN_ZIP_CLI_CONTRACT.yaml) / [REQ-CLN_ZIP_OUTPUT_MODES](tied-project/requirements/REQ-CLN_ZIP_OUTPUT_MODES.yaml) (plural argv, gitignore, batching, show-unchanged, color/JSONL).
- Tightened **SC-AQ-05** to prune-set entries only; vocab scope link points at this PLAN until `@build-plan` mints REQ YAML.
- Adjuncts this pass: JEV plan-skills **skipped** — local bridge still unavailable. Plan process tools **skipped**. CSR four-phase checklist: **applied** (refine slugs). Assume-and-document: **applied** (rule-id format, explain on list).

## Context

Sponsor selected **full spec** delivery in one REQ: evolve **cln-zip** from in-place ZIP cleanup into a **composable archive query and transformation** tool. **Search and inspection** must be useful without removal. Removal remains one action on a precisely defined selection.

Tri-spine parity ([multi-language-implementation.md](tied-project/vocab/multi-language-implementation.md)): any new or extended **behavioral** [REQ-*] / unsuffixed [ARCH-*] must appear in **live** `IMPL-*_RUBY`, `IMPL-*_GO`, and `IMPL-*_TS` pseudo-code and code.

## Decisions (refined / accepted)

### Pipeline stages

Single code path **`SelectionPipeline.evaluate`** implements:

1. **Discover** — resolve ZIP paths (`positional`, `--zips`, `--zips-from`, `--zips-stdin`); open archives; enumerate entries (central directory).
2. **Select** — exclude rules (manual, gitignore, path, attributes); boolean composition.
3. **Protect** — `keep-*` rules remove entries from the prune set (protection wins).
4. **Inspect** — reporter output (`list`, `find`, `count`, `summary`, `explain`, formats).
5. **Execute** — prune/install only when mode allows mutation.
6. **Verify** — optional post-write integrity (`--verify`).

Preview and execute **must select the same entry set** given identical inputs and archive bytes.

### Operation modes (normative)

| Mode | Flags | Writes archive? | Entry set reported |
| --- | --- | --- | --- |
| **List** | `--list` (excludes optional) | Never | All entries |
| **Find** | `--find` (selection required unless only listing unmatched via `--show-unmatched`) | Never | Entries **selected for removal** after select∧protect (the prune set) |
| **Dry-run** | `--dry-run` (no `--find`) | Never | **Same prune set as find**; reporter keeps legacy phrasing (“would remove”, `entry_removed` JSONL events) |
| **Write** | default (no inspect-only flag) | Yes (in place or `--output-dir`) | Same as find; emits removal events on success path |

**Inspect-only flags** (never write): `--list`, `--find`, `--count` (implies find semantics), `--show-rules`, `--show-unmatched-rules`, `--show-unmatched`, `--summary`, `--explain` without a write mode.

**`--apply`:**

- **Required** for any mutation when `--backup`, `--output-dir`, or `--max-remove*` safety envelope is used.
- **Optional** for plain in-place write (status quo): omission of `--apply` still prunes when not in an inspect-only mode. When present on a plain write, it is redundant and honored.
- **Error** (exit 2) if `--apply` is combined with `--list`, `--find`, `--count`, `--dry-run`, `--summary`, `--show-rules`, `--show-unmatched`, or `--show-unmatched-rules`.

### Pattern semantics

| Property | Rule |
| --- | --- |
| Anchoring | Leading `/` on dir, file, and path patterns means ZIP root (existing). |
| Dir patterns | Consecutive component subsequence; each component globbed. `--keep-dir` uses the same matcher and then protects. |
| File patterns | Suffix over components; never matches directory entries. `--keep-file` same, then protects. |
| `--exclude-path` / `--keep-path` | Full normalized entry path. `**` allowed only on these two flags. |
| Implicit directories | Matching does not invent ZIP entries; only stored names match. |
| Case | Default sensitive. `--ignore-case` applies to manual and path rules only. Gitignore matching stays case-sensitive. |
| Regex | `--regex` applies to manual and path patterns only. Invalid regex is exit 2. |
| Boolean | Within manual patterns, default **OR**. `--match-all` switches manual patterns to **AND**. Gitignore OR manual unless `--match-all` is set, in which case gitignore AND manual (a gitignore hit alone is not enough). |
| Invert | `--invert-match` negates the manual-plus-attribute candidate set **before** protect. |
| Protect | `keep-*` wins after composition. A protected entry is never in the prune set. |
| Attributes | See **Attribute filters** below: AND with a pattern or gitignore hit; directories are not removed by size or date alone. |

### Attribute filters

| Flag | Semantics |
| --- | --- |
| `--min-size` / `--max-size` | Entry uncompressed size in bytes, or integer with optional SI suffix (`k`/`m`/`g`, case-insensitive, powers of 10). Invalid parse → exit 2. |
| `--older-than` / `--newer-than` | ISO date `YYYY-MM-DD` (UTC). Compare entry mtime from the ZIP local header. Invalid date → exit 2. |
| Sole-attribute removal | Size or date alone does **not** place an entry in the prune set. At least one manual, path, or gitignore exclude must match. |
| Directory entries | Never removed by size or date filters alone, even when a pattern also matches a parent path. |
| Composition | Attribute predicates AND the pattern/gitignore composition result per **Documented defaults** (attribute composition row). |

### Inspection and reporting

| Flag | Behavior |
| --- | --- |
| `--count` | Print the prune-set count only. Find semantics. Exit 0 when empty unless `--fail-on-no-match`. |
| `--summary` | Trailer of counts by rule id plus totals. Does not replace entry lines unless `--quiet`. |
| `--explain` | Add **winning rule id** on each reported **prune-set** entry (text column and JSONL `rule_id`). With `--list`, per-entry lines omit `rule_id` (no error). With no mode that emits prune-set lines, `--explain` alone is inspect-only and does not add a rule column. |
| `--show-rules` | Print compiled rules before entries. JSONL event `rule_defined`. |
| `--show-unmatched-rules` | Rules whose hit count is zero. |
| `--show-unmatched` | Entries not in the prune set. With `--find`, this replaces the prune-set listing. Inspect-only. |
| `--sort` | `name` (default), `size`, or `mtime`. Stable tie-break on entry name. |
| `--format` | `text` (default), `csv`, or `tsv`. `--jsonl` forces JSONL and ignores `--format`. |
| `--fields` | Comma-separated columns. Default field is `path`. |
| `--quiet` | Suppress per-entry lines. Summary and errors remain. |
| `--verbose` | Also list protected entries (`entry_kept`). |
| `--quiet` + `--verbose` | Exit 2. |

**JSONL** (stdout). Existing events stay: `entry_removed`, `zip_result`, `warning`, `error`, `run_summary`.

| Mode | Removal/match event |
| --- | --- |
| Dry-run and write | `entry_removed` (scripts that key only on this event keep working) |
| `--find` and `--list` | `entry_matched` (list emits one per stored entry; find emits one per prune-set entry) |
| `--verbose` | additional `entry_kept` |
| `--explain` | `rule_id` on match/removal events for prune-set output only; omitted on `--list` `entry_matched` events |
| `--show-rules` | `rule_defined` |

### Safety and exit

Existing codes stay: **0** success, **1** prune failure, **2** usage, **130** INT, **143** TERM.

| Flag | Behavior |
| --- | --- |
| `--fail-on-no-match` | After the batch, if every archive’s prune set is empty, exit **1** (same code as prune failure; JSONL `error` event `code` is `no_match`). |
| `--fail-fast` | Stop the batch on the first archive failure. Default remains continue-and-report. |
| `--max-remove N` | Gates **execute** only. Inspect modes still print the set and exit 0. Write refuses when the prune count is greater than N. |
| `--max-remove-percent P` | Same timing. Percent is `prune_count / entry_count * 100` for that archive. |
| `--backup` | Before write, copy the source to `{basename}.bak` beside the source (or beside the output file when `--output-dir` is set). macOS `cp -p`. Requires `--apply`. |
| `--output-dir DIR` | Write rewritten archives there under the same basename. Source bytes stay. Create `DIR` if missing. Requires `--apply`. |
| `--verify` | After a successful write, reopen and require the stored names to equal the kept set. Failure is exit 1. |

### Input

| Flag | Behavior |
| --- | --- |
| `--zips-from FILE` / `--exclude-dirs-from FILE` / `--exclude-files-from FILE` | One token per line. Blank lines and `#` comments skipped. |
| `--zips-stdin` | Same line rules from stdin. |
| `--config FILE` | Local YAML only. `version: 1`. Keys: `exclude_dirs`, `exclude_files`, `exclude_paths`, `keep_dirs`, `keep_files`, `keep_paths`, `zips`. CLI flags override file lists for the same key by **replacing** that list when the flag is present. Unknown keys and a non-file path (including a URL) are exit 2. |
| Stdin | At most one **stdin consumer**: `--gitignore-stdin` or `--zips-stdin`. Both set → exit 2. |

`--list` does not require an exclude rule. Every other mode still requires at least one exclude source (manual, path, gitignore, or attribute filter).

### Library API

Keep public **`EntryClassifier`** name; implement as a thin facade over **`SelectionEngine`** (`#prune?` ≡ would prune). Add **`SelectionEngine#explain(entry)`** and **`#evaluate_archive`** for embedders.

Rule record fields: `source`, `kind`, `pattern`, `precedence`, `id`.

#### Rule identifiers

Compile rules in this order; ordinals start at `1` within each source (argv order for repeated flags):

1. `exclude_dir` — each `--exclude-dir` / `--exclude-dirs` token in order.
2. `exclude_file` — each `--exclude-file` / `--exclude-files` token.
3. `exclude_path` — each `--exclude-path`.
4. `keep_dir`, `keep_file`, `keep_path` — protect rules (same matchers; used only in protect stage but ids are assigned at compile time).
5. Attribute predicates in fixed order when present: `attr_size_min` (`--min-size`), `attr_size_max` (`--max-size`), `attr_date_older` (`--older-than`), `attr_date_newer` (`--newer-than`).
6. `gitignore` — each loaded gitignore file in argv order, then lines top-to-bottom within a file.

**Id format:** `{source}:{ordinal}` (literal strings above; frozen in `fixtures/selection/vectors.json` under a `rule_id_sources` meta key).

**Winning rule** (`--explain`): among exclude rules (not keep-*), the lowest compile-order rule that contributed to placing the entry in the manual-plus-attribute candidate set **before** invert and protect. When multiple manual patterns OR together, the first matching exclude rule in compile order wins. Gitignore-only hits use the matching `gitignore:n` id. Keep rules never appear as winning ids on prune-set output.

`SelectionEngine#explain(entry)` returns the winning id string or `nil` when the entry is not in the prune set.

### Help and examples

- Shared **[`fixtures/cli/help-spec.yaml`](fixtures/cli/help-spec.yaml)** (parity class C).
- Ruby: load at runtime from repo-relative path (test + production).
- Go: `//go:embed` generated copy or embed YAML in `go/internal/clnzip/cli`.
- TS: import YAML (build) or checked-in generated `help-spec.ts` from same source; `verify-spines` fails if stale.
- **`--help`**: shortened sections + pointer to `--examples`. Section order: USAGE, PATTERN SEMANTICS, EXAMPLES categories.
- **`--examples`**: full categorized catalog from fixture.

### Adversarial inquiry

| Field | Value |
| --- | --- |
| `depth_tier` | `integrated` |
| `gate_policy` | `advisory` |
| `assurance_profile` | `baseline-functional` |
| `research_profile` | `integrated-agent` |
| Rationale | Broad CLI surface, external argv, tri-spine matcher parity |

## Unchanged behavior (extended REQs)

The following stay compatible with shipped behavior unless a row in **Operation modes** explicitly overrides it:

- **Plural argv groups** — `--exclude-dirs`, `--exclude-files`, `--gitignore-files`, `--zips` multi-target groups through a bare `--` (existing prescan).
- **Gitignore loading** — `--git-mode`, `--gitignore FILE`, `--gitignore-stdin`; case-sensitive gitignore matching.
- **Batch semantics** — per-archive failures reported; remaining archives continue unless `--fail-fast`.
- **Output modes** — [REQ-CLN_ZIP_OUTPUT_MODES](tied-project/requirements/REQ-CLN_ZIP_OUTPUT_MODES.yaml): `--dry-run` read-only semantics, `--jsonl` / `--no-color`, TTY color gate, `NO_COLOR`.
- **Hide unchanged** — [REQ-CLN_ZIP_HIDE_UNCHANGED](tied-project/requirements/REQ-CLN_ZIP_HIDE_UNCHANGED.yaml): default omission of unchanged archives from success output; `--show-unchanged` opt-in; inspect modes use read-only open paths without changing hide semantics on write/dry-run batches.
- **Exit codes** — 0 / 1 / 2 / 130 / 143 unchanged except new opt-in `--fail-on-no-match` (still exit 1).
- **CLI contract exception** — [REQ-CLN_ZIP_CLI_CONTRACT](tied-project/requirements/REQ-CLN_ZIP_CLI_CONTRACT.yaml) “requires exclude” does not apply to `--list` only; extend REQ text at enrollment to document the exception.

**TIED enrollment:** `@build-plan` step 1 mints `tied-project/requirements/REQ-CLN_ZIP_ARCHIVE_QUERY.yaml` and repoints [archive-query.md](tied-project/vocab/archive-query.md) scope link from this PLAN to the minted REQ detail.

## Non-goals

- Requiring `--apply` for all writes (deferred major version).
- `--config` include from remote URLs.
- Non-macOS `cp -p` metadata parity for `--backup` (document macOS boundary reuse).
- Changing [REQ-CLN_ZIP_HIDE_UNCHANGED](tied-project/requirements/REQ-CLN_ZIP_HIDE_UNCHANGED.yaml) probe behavior except where inspect modes share read-only open paths.
- A distinct exit code for `--fail-on-no-match` (shares exit 1 with prune failure).

## Architecture

```mermaid
flowchart TB
  discover[Discover]
  select[Select]
  protect[Protect]
  inspect[Inspect]
  execute[Execute]
  verify[Verify]
  discover --> select --> protect --> inspect
  inspect -->|"write mode authorized"| execute --> verify
```

### TIED tokens

**New:** `REQ-CLN_ZIP_ARCHIVE_QUERY`, `ARCH-CLN_ZIP_SELECTION_PIPELINE`, `ARCH-CLN_ZIP_SELECTION_ENGINE`, `IMPL-CLN_ZIP_SELECTION_*_{RUBY,GO,TS}`, `IMPL-CLN_ZIP_SELECTION_PIPELINE_*`, `IMPL-CLN_ZIP_CLI_HELP_*`.

**Extend:** `REQ-CLN_ZIP_CLI_CONTRACT`, `REQ-CLN_ZIP_EXCLUDE_PATTERN_SEMANTICS`, `REQ-CLN_ZIP_OUTPUT_MODES`, `REQ-CLN_ZIP_LIBRARY_API`, `ARCH-CLN_ZIP_REPORTER`, `ARCH-CLN_ZIP_PRUNER_PIPELINE`; argv/reporter/pruner IMPL per spine.

**ARCH names stay unsuffixed** until a KC6 rename wave. Record taxonomy on the detail, not in the token string:

| Token | KC6 label | Why |
| --- | --- | --- |
| `ARCH-CLN_ZIP_SELECTION_PIPELINE` | `BHDCTL` | Stage decomposition and control flow |
| `ARCH-CLN_ZIP_SELECTION_ENGINE` | `BHCDOM` | Match contract, same bucket as the gitignore engine |
| `ARCH-CLN_ZIP_REPORTER` | `BHCPRS` | Formats and event presentation |

## Satisfaction criteria (REQ enrollment)

| ID | Summary |
| --- | --- |
| SC-AQ-01 | `--list` without exclude rules prints all entry paths |
| SC-AQ-02 | `--find` and `--dry-run` select identical prune sets on same fixture |
| SC-AQ-03 | `--keep-path` blocks removal under excluded ancestors |
| SC-AQ-04 | `--exclude-path` with `**` matches cross-component paths (parity class C vectors) |
| SC-AQ-05 | `--explain` prints winning rule id per **prune-set** entry (text + JSONL); omitted on `--list` lines |
| SC-AQ-06 | `--apply` required with `--output-dir`; errors without |
| SC-AQ-07 | `--jsonl` retains `entry_removed` for dry-run; `--find` emits `entry_matched` |
| SC-AQ-08 | Tri-spine help includes fixture example ids |
| SC-AQ-09 | `--fail-on-no-match` exit 1 when prune set empty |
| SC-AQ-10 | Stdin conflict: `--gitignore-stdin` + `--zips-stdin` → usage error |
| SC-AQ-11 | `verify-spines` green with new suites |
| SC-AQ-12 | `EntryClassifier#prune?` agrees with CLI find on same options |
| SC-AQ-13 | Size or date filter AND a pattern or gitignore hit; a directory is not removed by size or date alone |
| SC-AQ-14 | Invalid `--regex` exits 2; `--ignore-case` does not change gitignore matches |
| SC-AQ-15 | `--invert-match` runs before protect; a keep rule still retains the entry |
| SC-AQ-16 | `--max-remove` blocks execute when exceeded; `--find` still prints the set and exits 0 |
| SC-AQ-17 | `--format csv` header is stable across spines |
| SC-AQ-18 | Default batch continues after one ZIP failure; `--fail-fast` stops |
| SC-AQ-19 | `--config` version 1 local YAML; CLI replaces a list when that flag is present; a URL is exit 2 |
| SC-AQ-20 | `--quiet` with `--verbose` is exit 2 |

## Steps (@build-plan)

1. **TIED** — MCP enroll REQ/ARCH/IMPL; pseudo-code all blocks; `pseudocode_validate`; `archive-query.md` vocab + routing row.
2. **Fixtures** — `help-spec.yaml`, `fixtures/archives/query/*.zip`, `fixtures/selection/vectors.json` (parity class C).
3. **RED Ruby** — `test/archive_query_test.rb`, `test/help_examples_test.rb`.
4. **GREEN Ruby** — `lib/cln_zip/selection/*`, pipeline, CLI, reporter extensions.
5. **RED/GREEN Go** — `go/internal/clnzip/selection/`.
6. **RED/GREEN TS** — `ts/src/internal/selection/`.
7. **Composition** — cross-spine JSONL snapshots; help embed sync check.
8. **Docs** — README, workflows hub, library API.
9. **Close** — `tied_validate_consistency`, `tied_verify`, adversarial inquiry four artifacts.

Internal dependency order: help fixture + vectors → engine core → protect/invert → inspect formats → attributes → safety/input flags.

## Documented defaults

| decision | default_chosen | rationale | alternate_path | psi_label | reversibility |
| --- | --- | --- | --- | --- | --- |
| Write without `--apply` | Allowed in-place | Backward compatibility | Major: require `--apply` | Defaulted | reversible |
| `--apply` with safety envelope | Required | Accidental backup or redirect should not write silently | Honor `--apply` as always optional | Defaulted | reversible |
| `--dry-run` vs `--find` events | Same prune set; dry-run keeps `entry_removed`; find uses `entry_matched` | Preserve scripts | Emit both events in both modes | Defaulted | reversible |
| `**` glob | Path and keep-path only | Sponsor semantic boundary | Full-path globs on dir/file | Defaulted | costly |
| Help source | `fixtures/cli/help-spec.yaml` | Parity | Per-language copy | Defaulted | reversible |
| Config | YAML v1 local file; CLI replaces a list when the flag is present | TIED ecosystem; predictable override | TOML, or append CLI onto file | Defaulted | reversible |
| Date filter | Entry mtime from ZIP; compare to UTC ISO date | Available on all spines | Central-directory UTC only | Defaulted | reversible |
| Attribute composition | AND with a pattern or gitignore hit; directories exempt from size and date | “Filter” reads as a constraint, not a new OR source | Attributes as independent OR rules | Assumed | reversible |
| `--match-all` and gitignore | Gitignore AND manual when `--match-all` is set | Sponsor left the per-class scope open | Gitignore stays OR even with `--match-all` | Assumed | reversible |
| Size suffixes | `k`/`m`/`g` are SI (1000, 10^6, 10^9), case-insensitive | Sponsor said SI suffixes | Powers of 1024 | Defaulted | reversible |
| Limit timing | `--max-remove*` blocks execute only | Inspect stays useful over the cap | Fail inspect modes too | Assumed | reversible |
| Backup filename | `{basename}.bak` beside source, or beside the output file | Obvious undo path | Timestamped sibling directory | Assumed | reversible |
| `--fail-on-no-match` code | Exit 1, shared with prune failure | Avoid a new public code | New exit 3 | Assumed | reversible |
| Quiet vs verbose | Both set is exit 2 | The flags contradict | Verbose wins | Assumed | reversible |
| KC6 in token strings | Unsuffixed names; labels on ARCH detail | Rename wave is not this REQ | Suffix tokens now | Assumed | reversible |
| Rule id format | `{source}:{ordinal}` with sources frozen in vectors meta | Stable explain and summary-by-rule-id | Free-form opaque ids | Defaulted | reversible |
| Explain on list | Omit `rule_id`; no usage error | List is catalog, not selection explain | Exit 2 when `--explain --list` | Assumed | reversible |

## Counterexamples (bind in tests)

- `--find` + `--apply` → usage error.
- Protected path under excluded dir → kept.
- `--invert-match` with `--match-all` → documented golden vectors only.
- Hidden unchanged + `--find` → still lists matches (probe/read path; no lock).
- JSONL consumer using only `entry_removed` on `--dry-run` → still works.
- `--find` JSONL has `entry_matched` and does not require `entry_removed`.
- Directory entry over `--min-size` with no pattern hit → not in the prune set.
- `--max-remove 0` with matches → `--find` exits 0 and lists them; write refuses.
- `--config https://…` → exit 2.
- Two exclude rules match same entry — `--explain` shows first in compile order, not last.
- `--list --explain` — paths print without `rule_id` column/field; exit 0.
- `--explain` alone (no find/dry-run/write/count) — no prune-set lines; no rule column added.

## Risks

- **Matcher drift** Ruby `fnmatch` vs Go vs TS — mitigate with `vectors.json` enforced on all spines.
- **Scope** — single REQ; mitigate executable help examples as regression tests.
- **mtime** — document best-effort; synthetic ZIP entries in fixtures.
- **Costly choice** — widening `**` onto dir/file patterns changes existing component semantics. Do not do that in this REQ.

## Handoff

- **Do next:** `@close-out` on this working folder (see `evidence/session-handoff.md`).
- **Artifacts:** `citdp-draft.yaml`, `test-strategy.md`, `tracker.yaml`, `evidence/session-handoff.md`.
- CSR four-phase checklist: applied (refine: weathering, token-alignment, drift-note, evaluation); third pass in `evidence/csr-phase-pass.md`.
- JEV plan-skills adjunct: skipped — local bridge unavailable (same shadow id as pass 2).
- Plan process tools adjunct: skipped — draft CITDP has no `diff_scoped_crap`.
- Assume-and-document adjunct: applied (rule-id format, explain on list).
