# PLAN: cln-zip workflow visualization (docs-only)

plan_phase: post-build

**Track:** Non-TIED plan lane (`tied-project/non-tied-plans/cln-zip-workflow-visualization/`).  
**Authority:** [`@workflow-visualization`](../../../../.cursor/skills/workflow-visualization/SKILL.md) · methodology [REQ-TIED_WORKFLOW_VISUALIZATION_SKILL] (store; no client REQ minting).  
**Linked Cursor plan:** `.cursor/plans/cln-zip_workflow_viz_e8439991.plan.md` (superseded for execution by this file).

## Context

| Item | State |
| --- | --- |
| Product | [`cln-zip.rb`](../../../cln-zip.rb) — macOS CLI, in-place ZIP pruning |
| Docs | [`docs/PROJECT_OVERVIEW.md`](../../../docs/PROJECT_OVERVIEW.md) exists; no workflow hub yet |
| Comprehension | **No** `tied-project/working/*/evidence/edpc/`; tier **`source_static`** |
| Sponsor scope | **`hub_only: true`** — foundation A1–A4 plus **one diagram per inventoried flow** (≤3 flows) |

## Decisions (resolved)

| Topic | Decision |
| --- | --- |
| Output | `docs/cln-zip-workflows.md` (hub only; no satellites) |
| `project` slug | `cln-zip` |
| Operator notes | Generic “backup ZIP glob + excludes” prose only; **no** literals from [`notes/2026-12-02.md`](../../../notes/2026-12-02.md) |
| README root | **Do not** edit [`README.md`](../../../README.md) unless sponsor reopens scope |
| Cross-link | Patch [`docs/PROJECT_OVERVIEW.md`](../../../docs/PROJECT_OVERVIEW.md) §11 with workflows link |
| Preservation | Inventory count + gaps in chat after build |

## Workflow inventory (≤3 for hub_only)

| Name | Class | Evidence tier | Citation (Declared) | Anchor |
| --- | --- | --- | --- | --- |
| ShellOperatorRun | operator | source_static | `README.md`, `cln-zip.rb` main | A4 |
| BatchZipPrune | batch/ops | source_static | CLI help, `REQ-CLN_ZIP_CLI_CONTRACT` | Flow 2 |
| InPlaceRewrite | critical domain | source_static | `prune_file`, `archive_rewrite_plan`, `with_locked_source` | Flow 3 |

**Not evidenced (one line each in hub §Verification gaps):** external APIs, databases, UI channels, EDPC artifacts, production runtime observation.

## Deliverables

### 1. `docs/cln-zip-workflows.md`

Hub template order (store `reference.md`):

1. Title, stack summary  
2. Comprehension source + **`source_static`** + optional baseline revision (no auto-git)  
3. **Verification gaps**  
4. Related links (`PROJECT_OVERVIEW.md`, `README.md`, `tied-project/working/REQ-CLN_ZIP_*`)  
5. **Workflow inventory** (table above)  
6. **Foundation A1–A4** — 2–4 sentences each, **Derived** vs **Declared** label where useful; **A4** includes primary `sequenceDiagram`  
7. **Flow sections** — one Mermaid diagram each for BatchZipPrune and InPlaceRewrite (ShellOperatorRun covered by A4 or explicit short section; avoid duplicate diagrams)  
8. No `cln-zip-integrations.md` (no external integrators)

**Diagram budget (hub_only):** A1–A3 may use compact `flowchart` each **or** prose-only if redundant with A4; minimum **4** Mermaid blocks: A4 sequence + BatchZipPrune + InPlaceRewrite + at least one context/topology figure (A1 or A2).

### 2. `docs/README.md`

Index linking `PROJECT_OVERVIEW.md` and `cln-zip-workflows.md`.

### 3. `docs/PROJECT_OVERVIEW.md` (minimal patch)

§11 appendix row or bullet: workflow hub path.

## Adversarial depth and gates

| Field | Value |
| --- | --- |
| `depth_tier` | `minimal` |
| `gate_policy` | `advisory` |

Checklist `pre_implementation`: skipped (non-TIED; no REQ tracker).

## Steps (execution order)

1. **static-inventory** — Confirm three flows and citations in `cln-zip.rb` / README. Status: done.
2. **write-hub** — Author `docs/cln-zip-workflows.md`. Status: done.
3. **docs-index** — Add `docs/README.md`; link from PROJECT_OVERVIEW §11. Status: done.
4. **verify-static** — Run four test files; chat summary (paths, count=3, gaps). Status: done.
5. **handoff-sync** — Update this folder `session-handoff.md`; optional check on project-overview optional step. Status: done.

## Test strategy

See [`test-strategy.md`](test-strategy.md). **No RED tests** — doc-only.

## Out of scope

- TIED YAML; `cln-zip.rb` / `test/` edits
- `migrate_reports: true`
- EDPC engagement
- Git commit unless sponsor requests

## Optional adjuncts

- **Jev plan-skills:** skipped (no REQ token).
- **Plan process tools (DAE/BBCE):** skipped.

## Verification

```bash
cd /Users/fareed/Documents/dev/ruby/cln-zip
ruby test/cln_zip_test.rb
ruby test/output_modes_test.rb
ruby test/hide_unchanged_test.rb
ruby test/multi_target_options_test.rb
```

## Do next

**`@build-plan`** — execute steps 1–4 (docs only).