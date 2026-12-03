# PLAN: cln-zip library API visualization (docs-only)

plan_phase: post-build

**Track:** Non-TIED — `tied-project/non-tied-plans/cln-zip-library-api-visualization/`  
**Authority:** [`@workflow-visualization`](../../../../.cursor/skills/workflow-visualization/SKILL.md) · mirror [`cln-zip-workflow-visualization`](../cln-zip-workflow-visualization/PLAN.md)  
**Parent:** [REQ-CLN_ZIP_LIBRARY_API](../../working/REQ-CLN_ZIP_LIBRARY_API/PLAN.md) (product shipped; commit may still be pending)

## Context

| Item | State |
| --- | --- |
| Product | `lib/cln_zip/` + thin [`cln-zip.rb`](../../../cln-zip.rb) shim |
| Docs | [`README.md`](../../../README.md) § Library snippet; [`PROJECT_OVERVIEW.md`](../../../docs/PROJECT_OVERVIEW.md) §3 module map — no embedder hub |
| Comprehension | **No** EDPC; tier **`source_static`** (`lib/`, `cln-zip.rb`, vocab, tests) |
| Operator hub | [`docs/cln-zip-workflows.md`](../../../docs/cln-zip-workflows.md) (complete) |

After the library split, embedders need a **dedicated visual guide**: inner classification vs outer rewrite, process hooks, barrel aliases, and how the CLI shim relates to `ClnZip::`.

## Decisions (refined)

| Topic | Decision |
| --- | --- |
| Primary output | [`docs/cln-zip-library-api.md`](../../../docs/cln-zip-library-api.md) |
| Comprehension tier | `source_static` |
| Diagram budget | **≥ 4** Mermaid blocks: load-order topology, inner vs outer, embedder sequence(s), CLI sequence |
| Operator overlap | Link to workflows hub A4; **do not** duplicate full ShellOperatorRun narrative |
| Mermaid style | camelCase node IDs; **no** `classDef` / color styling in new doc (unlike PROJECT_OVERVIEW Fig 1) |
| WIP / non-barrel | **Omit** [`lib/cln_zip/cli_wip.rb`](../../../lib/cln_zip/cli_wip.rb) from module inventory |

Ambiguity **accepted:** Diagram 3 may be one combined embedder sequence or two (probe-only vs hook-driven); both count toward the diagram budget.

## Source inventory (execution checklist)

| Layer | File | Public surface (Declared) |
| --- | --- | --- |
| Barrel | `lib/cln_zip.rb` | `require_relative` order; aliases `ZipTreePruner`, `parse_cli`, … |
| Inner | `exclude.rb` | `EntryClassifier`, `EntryDecision`, `#prune?`, `#each_decision` |
| Inner | `rewrite_plan.rb` | `RewritePlan.build` → `:changed`, `:removed`, `:kept`, `:removed_names`, `:signatures`, `:comment` |
| Inner | `entry_signature.rb` | `entry_signature` helper |
| Inner | `gitignore.rb` | `GitignoreRuleSet`, `GitignoreWildmatch`, `ClnZip.load_gitignore_rules` |
| Outer I/O | `pruner.rb` | `ZipTreePruner#initialize`, `#prune_files`; hooks via block |
| Harness | `cli.rb`, `reporter.rb`, `palette.rb` | `CLI.run!`, `parse_cli`, `Reporter` JSONL/text |
| Errors | `errors.rb` | `ClnZip::PruneError`, `ClnZip::SafetyError` |
| Shim | `cln-zip.rb` | `require_relative "lib/cln_zip"`; `ClnZip::CLI.run!` when main |

**Process hook** `:type` values (from `emit_process_event` in `pruner.rb`): `:entry_removed`, `:zip_result`, `:warning`, `:error`, `:run_summary`.

**Load acyclic rule:** `exclude` / `gitignore` do not require `pruner`; `rewrite_plan` → `exclude`, `entry_signature`, zip; `pruner` → `rewrite_plan`, `reporter`.

## Deliverables

### 1. `docs/cln-zip-library-api.md`

Hub-like front matter + API body (order fixed for `@build-plan`):

1. Title, stack (Ruby ≥ 3.3, rubyzip; cite `REQ-CLN_ZIP_LIBRARY_API` in prose only — no TIED YAML edits)
2. Comprehension source table (`source_static`; inputs listed)
3. Verification gaps (gemspec, macOS pruner checks, `each_decision` vs `RewritePlan.build`, no production observation)
4. Related links (PROJECT_OVERVIEW §3, workflows hub, vocab, working folder, this PLAN)
5. Module / load-order table + **Diagram 1** (flowchart: barrel → children; alias note)
6. Inner vs outer table + **Diagram 2** (inspect-only vs `ZipTreePruner` mutation path)
7. Public API quick reference (classifier, rewrite hash, pruner `reporter: nil` vs `:default`, event hash keys)
8. Embedder paths (inspect-only; hook-driven; README pattern as Declared citation) + **Diagram 3** (sequenceDiagram)
9. CLI shim path + **Diagram 4** (sequenceDiagram: `cln-zip.rb` → `CLI.run!` → pruner, default reporter)
10. Barrel aliases and require guidance (`lib/cln_zip` vs `cln-zip`)
11. Optional tests pointer (`test/library_load_test.rb`)

### 2. Cross-links (minimal patches)

| Target | Change |
| --- | --- |
| `docs/README.md` | Index row → library API doc |
| `docs/PROJECT_OVERVIEW.md` | §11 file map + blurb; optional one sentence in §3 for embedders |
| `docs/cln-zip-workflows.md` | Related links + short **Library embedders** paragraph (3–4 sentences) |
| `tied-project/vocab/library-api.md` | **Visual guide** link at top |

### 3. Chat close-out

Paths touched, **diagram count**, module file count (9 under `lib/cln_zip/` + barrel + shim).

## Adversarial depth and gates

| Field | Value |
| --- | --- |
| `depth_tier` | `minimal` |
| `gate_policy` | `advisory` |

Checklist `pre_implementation`: skipped (non-TIED; no REQ tracker).

## Steps (execution order)

1. **static-inventory** — Confirm table above against `lib/cln_zip*` and hook `:type` call sites. Status: done.
2. **write-library-doc** — Author `docs/cln-zip-library-api.md` (≥ 4 Mermaid). Status: done.
3. **cross-link** — Patch README, PROJECT_OVERVIEW, workflows hub, vocab. Status: done.
4. **verify-static** — Grep doc paths; optional `ruby test/library_load_test.rb`; chat summary. Status: done (2 tests, 6 assertions GREEN; no path literals in new doc).
5. **handoff-sync** — Update `evidence/session-handoff.md` after build. Status: done.

## Test strategy

See [`test-strategy.md`](test-strategy.md). **No RED tests** — doc-only.

## Out of scope

- TIED YAML / REQ status changes; gemspec; `lib/` or `test/` product edits
- `notes/` literals; automatic git
- REQ-CLN_ZIP_LIBRARY_API close-out from this track alone

## Optional adjuncts

- **Jev plan-skills:** skipped (no new REQ token).
- **Plan process tools (DAE/BBCE):** skipped.

## Verification (optional commands)

```bash
cd /Users/fareed/Documents/dev/ruby/cln-zip
ruby test/library_load_test.rb
rg -i 'bkpdir|/Users/' docs/cln-zip-library-api.md
```

## Do next

Optional sponsor git commit for docs only. This track does not close `REQ-CLN_ZIP_LIBRARY_API`.

## Changelog

- 2026-12-03: Seeded from handoff after REQ-CLN_ZIP_LIBRARY_API build.
- 2026-12-03: `@refine-plan` — expanded inventory, deliverable outline, test-strategy, execution steps; Do next → `@build-plan`.
- 2026-12-03: `@build-plan` — shipped `docs/cln-zip-library-api.md` (4 Mermaid), cross-links, static verify.