# PLAN: CLI grammar and operator reference catalog

plan_phase: close-out-complete  
**prompt_type:** close-out  
**REQ token:** `REQ-CLN_ZIP_CLI_GRAMMAR_CATALOG`  
**Working root:** `tied-project/working/REQ-CLN_ZIP_CLI_GRAMMAR_CATALOG/`  
**Linked Cursor plan:** `.cursor/plans/cli_grammar_catalog_doc_6ba44dbd.plan.md`

## Request (one sentence)

Add **`docs/cln-zip-cli-reference.md`**: a single operator-facing CLI reference (grammar, grouped flags, composition, JSONL/exit semantics, vector-backed task recipes) with a **Ruby drift test** against shipped `OptionParser` flags, under full TIED tracking.

## Sponsor intent (resolved)

Users who learn from **command grammar** and **worked argv** need one thorough, scannable catalog—not scattered README snippets, short `--examples`, or `vectors.json` alone.

| Topic | Resolution |
| --- | --- |
| Shipped vs future flags | **Shipped primary** + **Appendix A** for PLAN-only / not-on-`--help` flags (`shipped_plus_appendix`) |
| Runtime vs human guide | **`--help` / `--examples`** remain quick runtime reference ([REQ-CLN_ZIP_HELP_FULL_CATALOG](../REQ-CLN_ZIP_HELP_FULL_CATALOG/PLAN.md) — full catalog on all spines); this doc is the **authoritative human guide** for grammar and recipes |
| Flag inventory authority | Ruby [`lib/cln_zip/cli.rb`](../../../lib/cln_zip/cli.rb) `build_option_parser` + plural prescan note (`MULTI_TARGET_OPTIONS`) |
| Semantics authority | [REQ-CLN_ZIP_ARCHIVE_QUERY](../REQ-CLN_ZIP_ARCHIVE_QUERY/PLAN.md) (mode lattice, `--apply`, JSONL matrix, composition) |
| Executable examples | [`fixtures/selection/vectors.json`](../../../fixtures/selection/vectors.json) (18 vectors) + curated `recipe:<slug>` padding |

**Costly choices:** none.

## Artifact relationships

```mermaid
flowchart TB
  subgraph runtime [Runtime_CLI]
    help["--help full catalog"]
    examples["--examples help-spec.yaml"]
  end
  subgraph authoritative [Normative_sources]
    cliRb["lib/cln_zip/cli.rb"]
    plan["ARCHIVE_QUERY PLAN"]
    vectors["vectors.json"]
  end
  subgraph human [Human_operator_doc]
    doc["docs/cln-zip-cli-reference.md"]
    drift["test/cli_reference_doc_test.rb"]
  end
  cliRb --> help
  cliRb --> drift
  drift --> doc
  plan --> doc
  vectors --> doc
  help -.->|"flag list not duplicated wholesale"| doc
  examples -.->|"5 short examples only"| doc
```

| Source | Role |
| --- | --- |
| `lib/cln_zip/cli.rb` | Shipped flag inventory + drift gate |
| `fixtures/cli/help-spec.yaml` | Pattern blurbs; `--examples` only (unchanged count) |
| Archive-query PLAN | Mode lattice, safety envelope, JSONL events, composition |
| `tied-project/vocab/archive-query.md` | Pipeline terms (discover → select → protect → inspect → execute) |
| `docs/cln-zip-workflows.md` | Operator flows—**link**, do not duplicate pipeline prose |

## Depth / gates

- **`depth_tier`:** `minimal`
- **`gate_policy`:** `advisory`

### Adjuncts

- JEV plan-skills: **skipped** — local bridge unused
- Plan process tools: **skipped** — no DAE/BBCE compose required
- CSR four-phase checklist: **skipped** — `csr-four-phase-agent-checklist.yaml` not present in client `tied-bundle/`; no representation edits authorized at refine
- Assume-and-document: **applied** (defaults table below)

## TIED enrollment (`@build-plan` step 1)

| Token | Purpose |
| --- | --- |
| **REQ-CLN_ZIP_CLI_GRAMMAR_CATALOG** | One committed operator CLI reference + drift gate |
| **ARCH-CLN_ZIP_CLI_OPERATOR_REFERENCE** | Doc is single human authority; defers shipped flag list to Ruby parser; tri-spine argv parity referenced via vectors runner |
| **IMPL-CLN_ZIP_CLI_REFERENCE_DOC** | Drift test + doc maintenance (Ruby minitest; no product CLI change) |

Mint indexes and detail YAML via **tied-yaml MCP / `tied-cli.sh`** after **`tied_config_get_base_path`** matches this repo’s `tied-project/`. Author **`IMPL-CLN_ZIP_CLI_REFERENCE_DOC-pseudocode.md`** before RED.

**Vocab RECORD (build step):** add **CLI operator reference** → `docs/cln-zip-cli-reference.md` in [`tied-project/vocab/archive-query.md`](../../vocab/archive-query.md).

## Document outline: `docs/cln-zip-cli-reference.md`

Follow [`tied-bundle/docs/documentation-principles.md`](../../../tied-bundle/docs/documentation-principles.md): one responsibility per section; **Declared** (shipped CLI) vs **Derived** (inferred from PLAN/tests) vs **Specified, not shipped** (Appendix A).

1. **Title and responsibility** — Human CLI grammar catalog; macOS; Ruby / Go / TS entry points (`ruby cln-zip.rb`, `cln-zip-go`, `cln-zip-ts`, `scripts/dev-all.sh run -- …`).
2. **How to read this doc** — Vs `--help` (full flag list), `--examples` (short catalog), workflows hub; when to use find/dry-run before write.
3. **Invocation grammar**
   - `cln-zip [OPTIONS] FILE.zip …`
   - Plural prescan: `--exclude-dirs`, `--exclude-files`, `--gitignore-files`, `--zips` until next option or bare `--`
   - Positional ZIPs vs `--zips`; stdin consumers (`--zips-stdin`, `--gitignore-stdin`) and mutual exclusion
4. **Operation modes (mode lattice)** — Table: list / find / count / dry-run / write; reporting vs mutation; exclude requirement (`--list` waiver per [REQ-CLN_ZIP_CLI_CONTRACT](../../requirements/REQ-CLN_ZIP_CLI_CONTRACT.yaml) + archive-query PLAN).
5. **Pipeline vocabulary** — discover → select → protect → inspect → execute (link vocab; no long duplication).
6. **Flag reference (shipped)** — Grouped tables:
   - **Inspect:** `--list`, `--find`, `--count`, `--explain`, `--dry-run`
   - **Select:** `--exclude-*`, plurals, `--git-mode`, `--gitignore*`, `--match-all`, `--invert-match`, `--regex`, `--ignore-case`, `--min-size`, `--max-size`
   - **Protect:** `--keep-dir/file/path`
   - **Output:** `--jsonl`, `--no-color`, `--format`, `--quiet`, `--verbose`, `--show-unchanged`
   - **Safety / write:** `--apply`, `--output-dir`, `--max-remove`; default in-place write without `--apply` (legacy)
   - **Batch / exit:** `--fail-fast`, `--fail-on-no-match`
   - **Input / config:** `--config`, `--zips-stdin`
   - **Help:** `--help`, `--examples`
   - Rows: flag, arity, mode interaction, common exit 2 causes, recipe id pointer.
7. **Pattern semantics** — Anchor `/`, `**` on path flags, dir vs file vs path (condensed from help-spec + PLAN).
8. **Composition rules** — Bullets: `--apply` + `--output-dir`; inspect vs write; attribute filters need pattern/git hit; `--quiet` + `--verbose`; JSONL vs `--format`.
9. **JSONL and exit codes** — Events by mode; `run_summary`; `rule_id` with `--explain`; exits 0/1/2/130/143.
10. **Task recipes** — ≥15 copy-paste commands with one-line intent:
    - Name each vector-backed row `vector:<id>` (all 18 ids in `vectors.json`; footnote `stdin_conflict` if not paste-friendly).
    - Add `recipe:<slug>` for gaps: `--apply` + `--output-dir`, plural batch, `--git-mode`, `--config`, etc.
    - Paths: `{repo}/fixtures/archives/query/*.zip` in prose.
11. **Appendix A — Specified, not on `--help`** — `--backup`, `--verify`, date attrs without CLI, `--show-rules*`, `--summary`, `--sort`, `--fields`, `*-from` bulk inputs, `--max-remove-percent` — PLAN semantics only.
12. **Verification gaps** — Doc is `source_static`; drift test guards shipped names; recipe runtime success optional (CI subset via `help_examples_test.rb` cross-ref).
13. **Related links** — README, workflows, library API, archive-query PLAN, help-spec, HELP_FULL_CATALOG PLAN.

**Cross-links (minimal):**

- [`README.md`](../../../README.md) — one sentence under Usage / archive query
- [`docs/PROJECT_OVERVIEW.md`](../../../docs/PROJECT_OVERVIEW.md) — docs table row
- [`docs/cln-zip-workflows.md`](../../../docs/cln-zip-workflows.md) — Related links bullet

## Documented defaults

| decision | default_chosen | rationale | alternate_path | psi_label | reversibility |
| --- | --- | --- | --- | --- | --- |
| Doc path | `docs/cln-zip-cli-reference.md` | Matches `docs/cln-zip-*` hub | `docs/CLI.md` | Defaulted | reversible |
| Flag authority | Ruby `build_option_parser` | HELP_FULL_CATALOG + drift alignment | Generate from Go help | Defaulted | reversible |
| Examples depth | All 18 vectors + curated recipes | Tested compositions | help-spec 5 only | Assumed | reversible |
| Future flags | Appendix A labeled | Sponsor choice | Shipped-only doc | Defaulted | reversible |
| Drift gate | Minitest parses `opts.on` + plural list | Cheap shipped-surface sync | None | Defaulted | reversible |
| README edit | Single link addition | Discoverability | OVERVIEW only | Defaulted | reversible |
| Tri-spine prose | Ruby argv in recipes; parity via vectors | Reader simplicity | Per-spine recipe blocks | Defaulted | reversible |

## Success criteria

See [`test-strategy.md`](test-strategy.md) (`SC-CGC-01` .. `SC-CGC-07`).

## Implementation sequence (`@build-plan`)

1. **tied-records** — Mint REQ/ARCH/IMPL; persist CITDP; pseudo-code sidecar for `IMPL-CLN_ZIP_CLI_REFERENCE_DOC`
2. **red-drift** — `test/cli_reference_doc_test.rb` (fails on missing doc / flags)
3. **author-doc** — Full `docs/cln-zip-cli-reference.md` per outline
4. **cross-links** — README, PROJECT_OVERVIEW, workflows; vocab RECORD
5. **green** — SC-CGC-*; `verify-spines.sh` (unchanged expectation: green)
6. **validate** — `tied_validate_consistency`; checklist verification / close-out per agent checklist

## Out of scope

- Expanding `help-spec.yaml` example count
- Product CLI / tri-spine parser changes
- Replacing archive-query PLAN as normative future-flag spec
- Duplicating full `--help` text in markdown

## Pre-implementation gate

Advisory `tied_checklist_gate_validate` (`phase: pre_implementation`) **allowed** — receipt `gates/pre_implementation-2026-12-11T17-54-25-745Z.json` (refine-plan 2026-12-11).