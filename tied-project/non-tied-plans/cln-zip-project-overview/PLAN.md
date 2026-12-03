# PLAN: cln-zip project overview (docs-only)

plan_phase: post-build

**Track:** Non-TIED plan lane (`tied-project/non-tied-plans/cln-zip-project-overview/`).  
**Authority:** [`@project-overview`](../../../../.cursor/skills/project-overview/SKILL.md) · methodology [REQ-TIED_CLIENT_PROJECT_OVERVIEW_SKILL] (store; no client REQ minting).  
**Linked Cursor plan:** `.cursor/plans/cln-zip_project_overview_f080cc84.plan.md` (superseded for execution by this file).

## Context

| Item | State |
| --- | --- |
| Product | Single Ruby script [`cln-zip.rb`](../../../cln-zip.rb) (~1.3k lines): in-place ZIP pruning by exclude/gitignore rules; **macOS-only**; rubyzip with raw-copy APIs |
| Tests | **46** Minitest methods in [`test/`](../../../test/) (4 files); `ruby test/<file>_test.rb` from repo root |
| TIED | Client indexes in [`tied-project/`](../../); methodology stub in [`tied-bundle/`](../../../tied-bundle/) (read-only) |
| Docs gap | No `README.md`, no `docs/` |
| Template | Store [`project-overview.v1.template.md`](file:///Users/fareed/Documents/dev/chatgpt/stdd/tied-bundle/templates/project-overview.v1.template.md); writing guide not yet copied into client `tied-bundle/` until refresh |

## Decisions (resolved)

| Topic | Decision |
| --- | --- |
| README | Sponsor chose **minimal README**: purpose, Ruby/macOS/rubyzip/minitest deps, usage, test commands, `AGENTS.md` pointer, plus **Project overview** subsection with link only |
| Scope | **Docs-only**: create `docs/PROJECT_OVERVIEW.md` + `README.md`; **no** `cln-zip.rb`, **no** `test/`, **no** TIED YAML writes |
| Output path | Default `docs/PROJECT_OVERVIEW.md`; `renderer: github` |
| Preservation report | In chat after build; **not** committed |

## Product shape (for §3–§5 figures)

| Unit | Role |
| --- | --- |
| `extract_multi_target_options` / `parse_cli` | Plural argv pre-scan, OptionParser, exit codes 0/1/2/130/143 |
| `ZipTreePruner` | Per-ZIP orchestration: `archive_rewrite_plan` → lock/stage/validate/install or quiet skip |
| `GitignoreRuleSet` / `GitignoreWildmatch` | Gitignore merge with manual excludes |
| `Reporter` / `Palette` | Text, JSONL, color, dry-run, `skipped_unchanged` summary |
| `test/*_test.rb` | Unit evidence mapped to `REQ-CLN_ZIP_*` |

**Pipeline:** [`ARCH-CLN_ZIP_PRUNER_PIPELINE`](../../architecture-decisions/ARCH-CLN_ZIP_PRUNER_PIPELINE.yaml) + probe-before-lock for unchanged archives [`ARCH-CLN_ZIP_ARCHIVE_PROBE`](../../architecture-decisions/ARCH-CLN_ZIP_ARCHIVE_PROBE.yaml) (implemented: `archive_rewrite_plan` in `prune_file`).

```mermaid
%% palette: client-project-overview-writing.md (store)
flowchart TD
  parseCli[parse_cli]:::domHarnessBench
  pruner[ZipTreePruner]:::domAgentSurface
  probe[archive_rewrite_plan]:::domAgentSurface
  lock[with_locked_source]:::domEvidenceAssurance
  zipio[rubyzip]:::domEvidenceAssurance
  parseCli --> pruner
  pruner --> probe
  probe -->|changed or show_unchanged| lock
  probe -->|unchanged hidden| skipQuiet[skipped_unchanged]
  lock --> zipio
  classDef domHarnessBench fill:#fff3e0,stroke:#e65100
  classDef domAgentSurface fill:#e0f7fa,stroke:#006064
  classDef domEvidenceAssurance fill:#f3e5f5,stroke:#7b1fa2
```

## Deliverables

### 1. `docs/PROJECT_OVERVIEW.md`

Sections **1–11** in template order (store `reference.md`). Minimum content:

- **§1–2:** Maintainer/sponsor audience; one line: CLI that prunes matching ZIP entries in place on macOS.
- **§3 Fig 1:** Module/data flow with `dom.*` `classDef` + `%% palette:` comment (harness → agent surface → evidence/IO).
- **§4 Fig 2:** `sequenceDiagram` — operator → `parse_cli` → `prune_files` → per-file probe/lock/rewrite → `Reporter` (note participants vs `classDef` limitation per visual-encoding standards).
- **§5 Fig 3:** `prunable_entry?` decision (manual globs + gitignore last-match); cite `REQ-CLN_ZIP_EXCLUDE_PATTERN_SEMANTICS`, `REQ-CLN_ZIP_GITIGNORE_RULES`.
- **§6:** Brownfield arc: core pruner → gitignore → multi-target argv → output modes → hide unchanged (live in product; document default silence).
- **§7 Fig 4–5:** Fig 4 dashed probe-vs-full-pipeline; Fig 5 table **46** unit / **0** integration; command block below.
- **§8:** TIED mirror table — five rows → real paths (`cln-zip.rb`, `test/`, `tied-project/requirements.yaml`, `tied-project/working/REQ-CLN_ZIP_*`, `AGENTS.md`).
- **§9 Fig 6:** Product vs `tied-project/` vs `tied-bundle/`.
- **§10:** Verify commands (same as §7).
- **§11:** File map; [`output-modes.md`](../../vocab/output-modes.md); working PLAN pointers; no secrets from `notes/`.

### 2. `README.md` (new)

- Purpose; **Requirements:** Ruby, macOS, gems `rubyzip` + `minitest` (for tests).
- Usage from script header and `build_option_parser` help (excludes, `--git-mode`, plural options, `--dry-run` / `--jsonl`, default hide-unchanged vs `--show-unchanged`).
- Test invocation for all four test files.
- One line: contributor/agent rules in `AGENTS.md`.
- **`## Project overview`** — one short paragraph + `[Project overview](docs/PROJECT_OVERVIEW.md)`.

### 3. Preservation report (chat)

`files_touched`, Fig 1–6 status, `readme_subsection`, `semantic_changes: none`.

## Adversarial depth and gates

| Field | Value |
| --- | --- |
| `depth_tier` | `minimal` |
| `gate_policy` | `advisory` |
| Rationale | Documentation-only; no production behavior change |

Integrated adversarial inquiry **not** activated. Advisory checklist gate: skipped (no REQ-scoped Tracker; non-TIED lane).

## Steps (execution order)

1. **Discover (read-only).** Re-read CLI help, `prune_file` / `archive_rewrite_plan`, `tied-project/requirements.yaml` names for mirror table. Status: done.
2. **Draft overview.** Write `docs/PROJECT_OVERVIEW.md` (sections 1–11, six figures). Status: done.
3. **Draft README.** Minimal operator README + Project overview link. Status: done.
4. **Verify docs.** Self-check per store writing guide; run test suite to cite live count in Fig 5 / §10. Status: done.
5. **Handoff.** Preservation report in chat; update `evidence/session-handoff.md` on build/close. Status: done.

## Test strategy

See [`test-strategy.md`](test-strategy.md) (documentation verification — **no RED tests**).

## Out of scope

- TIED YAML / CITDP for client REQ tokens
- `tied-install --refresh` (optional follow-up for offline writing guide)
- `@workflow-visualization`
- Git commit unless sponsor requests

## Optional adjuncts

- **Jev plan-skills:** skipped this pass (no REQ token; `jev.plan_skills: true` in config — optional shadow deferred).
- **Plan process tools (DAE/BBCE):** skipped; no diff-scoped CRAP or BBCE slice.

## Risks

| Risk | Mitigation |
| --- | --- |
| Fig 5 count drifts | Re-run grep/`ruby test/*` before §10 |
| Mermaid render on GitHub | camelCase IDs; quoted edge labels; no `click` |
| README over-scoping | Patch only new file; no invented license |

## Verification (product suite — read-only confidence)

```bash
cd /Users/fareed/Documents/dev/ruby/cln-zip
ruby test/cln_zip_test.rb
ruby test/output_modes_test.rb
ruby test/hide_unchanged_test.rb
ruby test/multi_target_options_test.rb
```

`TIED_BASE_PATH`: `/Users/fareed/Documents/dev/ruby/cln-zip/tied-project` (confirmed via MCP; no writes).

## Do next

**`@build-plan`** — implement steps 1–4 (docs only). Alternatively **`@non-tied-build`** with this linked `PLAN.md` (same mutation boundary: no TIED YAML, no product code).