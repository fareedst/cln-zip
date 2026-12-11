# Archive query (canonical)

**Scope:** [REQ-CLN_ZIP_ARCHIVE_QUERY](../requirements/REQ-CLN_ZIP_ARCHIVE_QUERY.yaml) terms for search, selection, inspection, and removal. Normative flag matrix: [working PLAN](../working/REQ-CLN_ZIP_ARCHIVE_QUERY/PLAN.md). Linked from [`routing.md`](routing.md).

| Term | Meaning |
| --- | --- |
| **discover** | Resolve input ZIP paths and enumerate stored entry names from the central directory. |
| **select** | Apply exclude rules (manual, gitignore, path, attributes) to mark candidate removals. |
| **protect** | Apply `keep-*` rules; protected entries are never removed. |
| **inspect** | Emit reports (`list`, `find`, `count`, formats) without mutating archives. |
| **execute** | Rewrite archives (in place, `--output-dir`, or with `--backup`). |
| **verify** | Post-write integrity checks when `--verify` is set. |
| **prune set** | Entries selected for removal after select, boolean composition, and protect. |
| **find mode** | `--find`: report the prune set; never writes. |
| **apply** | Explicit authorization for mutation when safety options are used; optional for legacy in-place write. |
| **help-spec** | `fixtures/cli/help-spec.yaml` — shared **`--examples`** catalog and short section text (parity class C). Not the source of `--help`. |
| **full help catalog** | Complete `--help` options list aligned to Ruby `OptionParser` (archive-query + legacy flags) on all spines ([REQ-CLN_ZIP_HELP_FULL_CATALOG](../working/REQ-CLN_ZIP_HELP_FULL_CATALOG/PLAN.md)). |
| **CLI operator reference** | `docs/cln-zip-cli-reference.md` — human grammar, mode lattice, grouped shipped flags, recipes, drift test ([REQ-CLN_ZIP_CLI_GRAMMAR_CATALOG](../requirements/REQ-CLN_ZIP_CLI_GRAMMAR_CATALOG.yaml)). |
| **rule hit** | Explain output tying an entry to a specific rule id (`--explain`). |
| **rule id** | Stable string `{source}:{ordinal}` on compiled rules (sources frozen in `fixtures/selection/vectors.json` meta). Winning rule id is the first matching exclude rule in compile order before protect. |
| **winning rule** | The exclude rule id reported by `--explain` for a prune-set entry; not used on `--list` output. |
| **rule class** | One of manual patterns, attribute filters, or gitignore. Composition is defined per class in the working PLAN. |
| **attribute filter** | `--min-size`, `--max-size`, `--older-than`, `--newer-than`. AND with a pattern or gitignore match. Directory entries are not removed by size or date alone. |
| **match-all** | `--match-all`: manual pattern predicates combine with AND. Default within manual patterns is OR. |
| **invert-match** | `--invert-match`: negate the manual-plus-attribute candidate set before protect. |
| **safety envelope** | `--backup`, `--output-dir`, or `--max-remove` / `--max-remove-percent`. Mutation with any of these requires `--apply`. |
| **stdin consumer** | A flag that reads stdin. At most one of `--gitignore-stdin` and `--zips-stdin`. |

**See also:** [output-modes.md](output-modes.md) (dry-run JSONL compat) · [multi-language-implementation.md](multi-language-implementation.md) (tri-spine IMPL).