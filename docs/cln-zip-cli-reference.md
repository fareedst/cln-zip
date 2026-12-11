# cln-zip CLI reference (operator grammar catalog)

**Responsibility:** This document is the **authoritative human guide** for cln-zip command grammar, mode behavior, flag groupings, composition rules, JSONL and exit semantics, and copy-paste task recipes. It targets **macOS** operators using the Ruby primary entry (`ruby cln-zip.rb`), with notes that Go (`cln-zip-go`) and TypeScript (`cln-zip-ts`) follow the same argv contract when parity tests pass.

**Declared:** Shipped flags and runtime behavior described in §6 come from `lib/cln_zip/cli.rb` (`build_option_parser`) plus plural prescan groups.

**Derived:** Mode lattice details, safety envelope, and JSONL event matrix align with the archive-query working PLAN and [REQ-CLN_ZIP_CLI_CONTRACT](../tied-project/requirements/REQ-CLN_ZIP_CLI_CONTRACT.yaml).

---

## 2. How to read this document

| Surface | Role |
| --- | --- |
| **`ruby cln-zip.rb --help`** | **Runtime full flag catalog** on stdout ([REQ-CLN_ZIP_HELP_FULL_CATALOG](../tied-project/working/REQ-CLN_ZIP_HELP_FULL_CATALOG/PLAN.md)) — complete Options list, not duplicated here |
| **`--examples`** | Short categorized examples from `fixtures/cli/help-spec.yaml` (five CI-backed samples) |
| **This file** | Grammar, mental model, grouped reference, composition, recipes |
| **[Workflow hub](cln-zip-workflows.md)** | End-to-end operator flows (link out; do not duplicate) |
| **`fixtures/selection/vectors.json`** | Executable argv oracles for tri-spine parity (recipes cite `vector:<id>`) |

Use **`--find`** or **`--dry-run`** before any mutating invocation when learning a new exclude set. Tri-spine argv parity is enforced by the vectors runner and `./scripts/verify-spines.sh`; recipes below use **Ruby** argv unless noted.

---

## 3. Invocation grammar

**Declared** usage shape:

```text
cln-zip [OPTIONS] FILE.zip [FILE.zip ...]
```

Ruby shim: `ruby cln-zip.rb …` from the repository root (or a symlink on `PATH`).

### Positional archives

- One or more `FILE.zip` paths after options, **or**
- **`--zips`** plural prescan (see below) instead of trailing paths, **or**
- **`--zips-stdin`** (one path per line; mutually exclusive with **`--gitignore-stdin`**).

### Plural prescan groups

**Declared:** These flags consume **all following bare tokens** until the next option or a bare `--` separator (same class as `ClnZip::CLI::MULTI_TARGET_OPTIONS`):

| Flag | Values |
| --- | --- |
| `--exclude-dirs` | Dir subsequence patterns (repeatable targets in one group) |
| `--exclude-files` | File suffix patterns |
| `--gitignore-files` | Paths to gitignore-format rule files |
| `--zips` | Archive paths |

Example:

```bash
ruby cln-zip.rb --exclude-dirs node_modules 'playwright/.cache' \
  --exclude-files '*.map' -- dist/a.zip dist/b.zip
```

Singular `--exclude-dir`, `--exclude-file`, and `--gitignore` remain available and may repeat on the OptionParser line.

---

## 4. Operation modes (mode lattice)

| Mode | Flags | Reports | Mutates disk | Exclude rules required? |
| --- | --- | --- | --- | --- |
| **List** | `--list` | All stored entry paths | No | **No** — **exclude waiver** for inspection-only listing |
| **Find** | `--find` | Prune set (entries selected for removal) | No | Yes (exclude source or git/attribute path per PLAN) |
| **Count** | `--count` | Prune-set cardinality only | No | Yes (find semantics) |
| **Dry-run** | `--dry-run` (+ excludes) | Removal-style report; no write | No | Yes |
| **Write** | default (exclude flags, no inspect-only flags) | Per-archive success / errors | Yes (in-place) | Yes |

**Derived:** `--explain` augments find/list/dry-run output with **winning rule id** on prune-set rows (not on pure `--list` rule ids). `--apply` is required when using certain **safety envelope** flags (`--output-dir`, `--max-remove`, …) per archive-query PLAN; legacy in-place write may proceed without `--apply` when no safety envelope flag is set.

Inspect flags (`--list`, `--find`, `--count`, `--explain`, `--dry-run`) must not be combined with a write path that mutates archives.

---

## 5. Pipeline vocabulary

Short map to [archive-query glossary](../tied-project/vocab/archive-query.md):

**discover** → **select** (exclude / git / attributes) → **protect** (`keep-*`) → **inspect** (list / find / count / formats) → **execute** (rewrite in place or `--output-dir`).

---

## 6. Flag reference (shipped)

Grouped tables list **Declared** shipped flags. Arity `·` = optional value; `+` = repeatable pattern argument on the singular flags.

### Inspect

| Flag | Arity | Notes | Recipe |
| --- | --- | --- | --- |
| `--list` | · | All entries; exclude rules not required | `vector:list_no_excludes` |
| `--find` | · | Prune set only | `vector:classifier_cli_find` |
| `--count` | · | Count prune set | (use with find argv) |
| `--explain` | · | Winning `rule_id` on prune output | `vector:explain_winner` |
| `--dry-run` | · | Removal report; no write | `vector:jsonl_dry_run` |

### Select (exclude)

| Flag | Arity | Notes | Recipe |
| --- | --- | --- | --- |
| `--exclude-dir` | + | Dir subsequence pattern | `vector:find_dry_run_parity` |
| `--exclude-file` | + | File suffix pattern | `vector:attribute_and_directory` |
| `--exclude-path` | + | Full path; `**` allowed | `vector:exclude_path_doublestar` |
| `--exclude-dirs` | prescan | Plural prescan group | `recipe:plural-exclude-dirs` |
| `--exclude-files` | prescan | Plural prescan group | `recipe:plural-exclude-dirs` |
| `--git-mode` | · | Load cwd `.gitignore` | `recipe:git-mode` |
| `--gitignore` | + | Extra gitignore file | `recipe:git-mode` |
| `--gitignore-stdin` | · | Stdin gitignore rules | see `vector:stdin_conflict` |
| `--gitignore-files` | prescan | Plural prescan group | — |
| `--match-all` | · | AND manual patterns; AND git with manual | — |
| `--invert-match` | · | Invert candidates before protect | `vector:invert_before_protect` |
| `--regex` | · | Regex manual/path patterns | `vector:invalid_regex` |
| `--ignore-case` | · | Case-insensitive patterns | — |
| `--min-size` | · | Attribute filter (bytes/SI) | `vector:attribute_and_directory` |
| `--max-size` | · | Attribute filter | — |

### Protect

| Flag | Arity | Notes | Recipe |
| --- | --- | --- | --- |
| `--keep-dir` | + | Protect dir pattern | — |
| `--keep-file` | + | Protect file suffix | — |
| `--keep-path` | + | Protect path; `**` allowed | `vector:keep_path_override` |

### Output

| Flag | Arity | Notes | Recipe |
| --- | --- | --- | --- |
| `--jsonl` | · | JSON lines on stdout; no color | `vector:jsonl_find` |
| `--no-color` | · | Disable ANSI color | — |
| `--format` | · | `text`, `csv`, `tsv` (find/list) | `vector:csv_header` |
| `--quiet` | · | Suppress per-entry lines | `vector:quiet_verbose_conflict` |
| `--verbose` | · | Include protected entries | `vector:quiet_verbose_conflict` |
| `--show-unchanged` | · | Report unchanged archives | — |

### Safety / write

| Flag | Arity | Notes | Recipe |
| --- | --- | --- | --- |
| `--apply` | · | Authorize mutation with safety envelope | `recipe:apply-output-dir` |
| `--output-dir` | · | Redirect writes (needs `--apply`) | `recipe:apply-output-dir` |
| `--max-remove` | · | Cap prune count on write | `vector:max_remove_find_vs_write` |

Default **write** (no `--dry-run`, no inspect-only flags) rewrites matching entries **in place** when rules match.

### Batch / exit discipline

| Flag | Arity | Notes | Recipe |
| --- | --- | --- | --- |
| `--fail-fast` | · | Stop batch on first archive error | — |
| `--fail-on-no-match` | · | Exit 1 if every prune set empty | `vector:fail_on_no_match` |

### Input / config

| Flag | Arity | Notes | Recipe |
| --- | --- | --- | --- |
| `--config` | · | YAML v1 local config file | `recipe:config-yaml` |
| `--zips-stdin` | · | ZIP paths from stdin | `vector:stdin_conflict` (conflict demo) |
| `--zips` | prescan | Archive list prescan | `recipe:plural-exclude-dirs` |

### Help

| Flag | Arity | Notes | Recipe |
| --- | --- | --- | --- |
| `-h` | · | Full runtime catalog | — |
| `--help` | · | Same as `-h` | — |
| `--examples` | · | help-spec categorized examples | — |

---

## 7. Pattern semantics

**Declared** (condensed from help-spec + classifier):

- Leading **`/`** on a pattern anchors to the ZIP root.
- **`--exclude-dir`** / **`--keep-dir`**: directory **subsequence** match on entry paths.
- **`--exclude-file`** / **`--keep-file`**: **suffix** match on file entries.
- **`--exclude-path`** / **`--keep-path`**: full entry path; `**` glob segments allowed on these path flags only.
- **`--regex`** / **`--ignore-case`** apply to manual and path-style patterns as documented on `--help`.

---

## 8. Composition rules

**Derived** normative bullets:

- **`--apply`** is required when **`--output-dir`** (or other safety envelope flags in PLAN) accompanies a write.
- Do not combine **inspect** flags with an in-place **write** in one invocation.
- **Attribute filters** (`--min-size`, `--max-size`) require a pattern or git hit in the same rule composition (directories alone are not removed by size).
- **`--quiet`** and **`--verbose`** together → exit **2** (`vector:quiet_verbose_conflict`).
- **`--jsonl`** implies machine stream on stdout; **`--format`** applies to text/csv/tsv find/list, not JSONL shape.
- At most **one** stdin consumer among **`--gitignore-stdin`** and **`--zips-stdin`**.

---

## 9. JSONL and exit codes

**Derived** JSONL events (by mode):

| Mode | Typical events |
| --- | --- |
| Dry-run / write preview | `entry_removed`, `run_summary` (`dry_run: true` on dry-run) |
| Find | `entry_matched`, `run_summary` (no `entry_removed`) |
| Explain | adds `rule_id` on matched rows |

**Declared** exit codes:

| Code | Meaning |
| --- | --- |
| 0 | Success |
| 1 | Operational failure (e.g. `--fail-on-no-match`, write refused by `--max-remove`) |
| 2 | Usage / validation error |
| 130 / 143 | Interrupt / terminate |

---

## 10. Task recipes (worked examples)

Fixture archives live under `{repo}/fixtures/archives/query/`. Replace `{repo}` with your clone root.

### Inspect

<!-- recipe-group:inspect -->

**vector:list_no_excludes** — catalog all stored paths without exclude rules:

```bash
ruby cln-zip.rb --list {repo}/fixtures/archives/query/catalog.zip
```

**vector:list_no_rule_id** — list ignores explain rule ids:

```bash
ruby cln-zip.rb --list --explain {repo}/fixtures/archives/query/catalog.zip
```

### Select

<!-- recipe-group:select -->

**vector:find_dry_run_parity** — preview prune set for a dir exclude:

```bash
ruby cln-zip.rb --exclude-dir drop --find {repo}/fixtures/archives/query/catalog.zip
```

**vector:exclude_path_doublestar** — path glob prune set:

```bash
ruby cln-zip.rb --exclude-path '**/b/**' --find {repo}/fixtures/archives/query/nested-paths.zip
```

**vector:classifier_cli_find** — CLI find matches classifier prune set:

```bash
ruby cln-zip.rb --exclude-dir drop --find {repo}/fixtures/archives/query/catalog.zip
```

**vector:invalid_regex** — bad regex exits 2:

```bash
ruby cln-zip.rb --regex --exclude-dir '[invalid' --find {repo}/fixtures/archives/query/catalog.zip
```

### Protect

<!-- recipe-group:protect -->

**vector:keep_path_override** — keep one path under a broad exclude:

```bash
ruby cln-zip.rb --exclude-dir drop --keep-path drop/a.txt --find {repo}/fixtures/archives/query/catalog.zip
```

**vector:invert_before_protect** — invert then protect:

```bash
ruby cln-zip.rb --invert-match --exclude-dir drop --keep-path drop/a.txt --find \
  {repo}/fixtures/archives/query/catalog.zip
```

### JSONL

<!-- recipe-group:jsonl -->

**vector:jsonl_dry_run** — JSONL dry-run stream:

```bash
ruby cln-zip.rb --exclude-dir drop --dry-run --jsonl {repo}/fixtures/archives/query/catalog.zip
```

**vector:jsonl_find** — JSONL find stream:

```bash
ruby cln-zip.rb --exclude-dir drop --find --jsonl {repo}/fixtures/archives/query/catalog.zip
```

### Apply and output-dir

<!-- recipe-group:apply-output-dir -->

**recipe:apply-output-dir** — write to a directory with explicit apply (use a **copy** of a fixture):

```bash
mkdir -p /tmp/cln-zip-out
cp {repo}/fixtures/archives/query/catalog.zip /tmp/catalog-copy.zip
ruby cln-zip.rb --apply --output-dir /tmp/cln-zip-out --exclude-dir drop /tmp/catalog-copy.zip
```

### Batch plural prescan

<!-- recipe-group:batch-plural -->

**recipe:plural-exclude-dirs** — plural dir + file prescan:

```bash
ruby cln-zip.rb --exclude-dirs drop meta --exclude-files '*.txt' --dry-run \
  {repo}/fixtures/archives/query/catalog.zip
```

### Git-mode

<!-- recipe-group:git-mode -->

**recipe:git-mode** — load cwd `.gitignore` plus manual exclude (run from a directory with `.gitignore`):

```bash
cd {repo} && ruby cln-zip.rb --git-mode --exclude-dir drop --find fixtures/archives/query/catalog.zip
```

### Config

<!-- recipe-group:config -->

**recipe:config-yaml** — load local YAML config (path must exist on your machine):

```bash
ruby cln-zip.rb --config ./my-cln-zip-config.yaml --find {repo}/fixtures/archives/query/catalog.zip
```

### Limits

<!-- recipe-group:limits -->

**vector:max_remove_find_vs_write** — find succeeds; write with `--max-remove 0` refuses:

```bash
ruby cln-zip.rb --exclude-dir drop --max-remove 0 --find {repo}/fixtures/archives/query/catalog.zip
# write variant exits 1 with same exclude when prune non-empty
```

### Failure modes

<!-- recipe-group:failure-modes -->

**vector:fail_on_no_match** — exit 1 when prune set empty:

```bash
ruby cln-zip.rb --find --fail-on-no-match --exclude-dir nomatch-dir \
  {repo}/fixtures/archives/query/catalog.zip
```

**vector:stdin_conflict** — *not paste-friendly*: demonstrates exit **2** when both stdin consumers are set (see vectors.json).

### Explain

<!-- recipe-group:explain -->

**vector:explain_winner** — winning exclude rule id:

```bash
ruby cln-zip.rb --exclude-dir drop --exclude-file a.txt --find --explain \
  {repo}/fixtures/archives/query/catalog.zip
```

**vector:explain_compile_order** — first matching rule ordinal:

```bash
ruby cln-zip.rb --exclude-dir drop --exclude-dir meta --find --explain \
  {repo}/fixtures/archives/query/catalog.zip
```

### Attributes

<!-- recipe-group:attributes -->

**vector:attribute_and_directory** — size attribute AND file pattern:

```bash
ruby cln-zip.rb --min-size 1000 --exclude-file big.bin --find \
  {repo}/fixtures/archives/query/sizes.zip
```

### Invert, match-all, regex

<!-- recipe-group:invert-match-all-regex -->

**vector:csv_header** — CSV find output:

```bash
ruby cln-zip.rb --exclude-dir drop --find --format csv {repo}/fixtures/archives/query/catalog.zip
```

**vector:quiet_verbose_conflict** — conflicting output flags:

```bash
ruby cln-zip.rb --quiet --verbose --list {repo}/fixtures/archives/query/catalog.zip
```

---

## 11. Appendix A — Specified, not on `--help`

**Specified, not on `--help`:** The following appear in archive-query PLAN or engine hooks but are **not** shipped CLI flags today. Do not assume they exist in `build_option_parser`.

| Flag / feature | Intended role (PLAN only) |
| --- | --- |
| `--backup` | Safety envelope backup copy before write |
| `--verify` | Post-write integrity pass |
| `--older-than` / `--newer-than` | Date attribute filters (engine hooks; no CLI yet) |
| `--show-rules` / `--show-unmatched*` | Debug rule listing |
| `--summary` | Aggregate reporting |
| `--sort` / `--fields` | Output shaping |
| `*-from` file bulk inputs | Bulk pattern files |
| `--max-remove-percent` | Percentage cap on removals |

---

## 12. Verification gaps

- This document is **source_static** at authoring time; `test/cli_reference_doc_test.rb` guards shipped flag **names** against `cli.rb`.
- Recipe **runtime** success is optional in CI; `test/help_examples_test.rb` covers help-spec CI ids. Tri-spine argv oracles: `fixtures/selection/vectors.json` via `./scripts/verify-spines.sh`.

---

## 13. Related links

- [README](../README.md)
- [Project overview](PROJECT_OVERVIEW.md)
- [Workflow hub](cln-zip-workflows.md)
- [Library API](cln-zip-library-api.md)
- Archive-query PLAN: `tied-project/working/REQ-CLN_ZIP_ARCHIVE_QUERY/PLAN.md`
- Help-spec: `fixtures/cli/help-spec.yaml`
- Full `--help` catalog: `tied-project/working/REQ-CLN_ZIP_HELP_FULL_CATALOG/PLAN.md`