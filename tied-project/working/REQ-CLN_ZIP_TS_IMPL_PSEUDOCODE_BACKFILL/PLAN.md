# PLAN: REQ-CLN_ZIP_TS_IMPL_PSEUDOCODE_BACKFILL

plan_phase: post-build

## Context

**cln-zip** has three green implementation spines (Ruby, Go, TypeScript). [`REQ-CLN_ZIP_TS_SPINE`](../REQ-CLN_ZIP_TS_SPINE/PLAN.md) shipped `ts/` and enrolled twelve `IMPL-*_TS` index records, but only **`IMPL-CLN_ZIP_ZIP_IO_TS-pseudocode.md`** exists and **no** `IMPL-*_TS` detail YAML sets `essence_pseudocode_path`. Wave B ([`REQ-CLN_ZIP_RUBY_SUFFIX_WAVE_B`](../REQ-CLN_ZIP_RUBY_SUFFIX_WAVE_B/PLAN.md)) closed — pseudo-code token comments must cite **`IMPL-*_RUBY`**.

This REQ is **brownfield LEAP**: document shipped TypeScript in full `essence_pseudocode` sidecars, wire TIED paths, validate pseudo-code, and align **`ts/**/*.test.ts`** block-lead comments (three-way audit). **No** product behavior change unless discovery proves a contract gap (then LEAP proposal first).

**Methodology:** [multi-language-client-implementation.md](../../../tied-bundle/docs/multi-language-client-implementation.md) — full sidecar per `IMPL-*_{LANG}`.

**Jev plan-skills / DAE plan adjuncts:** **Skipped** (no credential or MCP enrollment change).

## Refine summary (confirmed)

| Topic | Decision |
| --- | --- |
| Umbrella | `REQ-CLN_ZIP_TS_IMPL_PSEUDOCODE_BACKFILL` |
| Depth | **Full behavioral** blocks LEAP’d from `ts/src` (not GO Wave A `MODULE_PARITY` stubs) |
| Three-way | **In scope** — literal block-lead in cited test files + production where testable |
| Proof | `scripts/verify-spines.sh` unchanged exit 0; pseudocode gates clean |
| Depth (inquiry) | `minimal` · `gate_policy: advisory` |
| `async_in_scope` | **true** (Node `fs`, locks, subprocess — catalog async rows in build) |

## Refinements (refine-plan pass 1)

1. **Twelve IMPL tokens** — All `IMPL-CLN_ZIP_*_TS` in [impl-pseudocode-manifest.md](evidence/impl-pseudocode-manifest.md); ZIP I/O sidecar exists but lacks YAML path link.
2. **Authoring order** — classify/gitignore/probe → prune/macos/zipio → reporter/color/dry-run/argv → library/hooks (matches TS spine slices).
3. **Ruby reference** — Six `*_RUBY-pseudocode.md` files for behavioral modules; others lean on Go sidecar + `ts/src`.
4. **Production comments** — Three-way slice adds block-leads in `ts/src` only where checklist marks Active testable blocks (comment-only).
5. **IMPL status** — `Planned` → `Active` after sidecar + gate; run `tied_verify` if verification-gated promotion applies.

## Refinements (refine-plan pass 2)

6. **Traceability path repair** — Several `IMPL-*_TS.yaml` `traceability.tests` paths are stale (`internal/clnzip/…`, `clnzip.test.ts`, `cmd/clnzip/cli.test.ts`). Build slice **`repair-ts-traceability-paths`** aligns YAML to disk per [traceability-path-repair.md](evidence/traceability-path-repair.md) before three-way audit.
7. **ENTRY_CLASSIFIER architecture** — `ARCH-CLN_ZIP_ARCHIVE_PROBE_TS` on classifier IMPL is **intentional** (mirrors Go); see [arch-token-guide.md](evidence/arch-token-guide.md).
8. **Satisfaction criteria** — Draft at [evidence/req-enrollment-draft.yaml](evidence/req-enrollment-draft.yaml) (`S-TSPC-01`..`04`).
9. **No new product tests** — Unless pseudocode exposes untested FAILURE_MODES; then `@leap-proposal` before RED.
10. **Inherited validate gap** — `REQ-TIED_QMM_METHODOLOGY_CLIENT_RESOURCES` may warn on merged validate; acceptance uses **project** TS IMPL enrollment + pseudocode gates.

## Refinements (refine-plan pass 3)

11. **Checklist entry** — Brownfield: start `@build-plan` at **`enroll-req`** with TIED prepared in working folder; pseudo-code owner steps dominate (no GREEN product code).
12. **Plan quiescence** — Ambiguity cleared; costly choice locked (full behavioral depth). **Do next:** **`@build-plan`** starting **`enroll-req`**.
13. **Pre-implementation gate** — Advisory receipt under `gates/` after CITDP + tracker on disk.

## Refinements (refine-plan pass 4)

14. **Gate receipt** — `gates/pre_implementation-2026-12-04T00-10-02-540Z.json` (`allowed: true`, depth minimal).
15. **Tracker dispositions** — `change-definition`, `impact-discovery`, `risk-assessment`, `test-strategy`, `session-bootstrap` completed; `sub-adversarial-inquiry-pass` not_applicable.
16. **Traceability drift** — Documented in [traceability-path-repair.md](evidence/traceability-path-repair.md); mandatory before three-way.
17. **Plan quiescence** — Ready for **`@build-plan`**.

## Refinements (refine-plan pass 5)

18. **Production paths** — [production-path-matrix.md](evidence/production-path-matrix.md): TS uses `ts/src/internal/report/` (not `reporter/`); classify/plan under `internal/classify` and `internal/plan`.
19. **ARCH tokens** — [arch-token-guide.md](evidence/arch-token-guide.md): `ENTRY_CLASSIFIER_TS` → `ARCH-CLN_ZIP_ARCHIVE_PROBE_TS` is **intentional** (Go parity); do not invent `ARCH-*_CLASSIFIER_*`.
20. **Async catalog** — [async-catalog-scope.md](evidence/async-catalog-scope.md) lists IMPLs that need async boundary rows at `gate-pseudocode`.
21. **Build sequence** — Strict order: `enroll-req` → `repair-ts-traceability-paths` → pseudo-code slices (classify → prune → reporter → library) → `wire-tied-paths` → `gate-pseudocode` → `three-way-ts-tests` → `verify-close`. Do not wire `essence_pseudocode_path` until matching sidecar file exists on disk.
22. **Checklist build entry** — Brownfield TIED-only + comment LEAP: skip `unit-test-red` / `unit-test-green` for product logic; pseudo-code owner steps + `three-way-alignment-*` + verification gate.
23. **Plan quiescence (final)** — No open refine ambiguity; **`@build-plan`** only.

## Umbrella acceptance

`REQ-CLN_ZIP_TS_IMPL_PSEUDOCODE_BACKFILL` satisfies when:

1. All twelve `IMPL-*_TS` have sidecar files + `implementation_approach.essence_pseudocode_path`.
2. `pseudocode_validate` / `pseudocode_analyze` (`gate_mode: true`) clean per IMPL.
3. Three-way block-lead pass complete for test files in manifest.
4. `scripts/verify-spines.sh` exits 0.
5. Project-scoped `tied_validate_consistency` clean (or documented inherited waiver).

## Plan execution steps

| Slug | Summary |
| --- | --- |
| **enroll-req** | `REQ-CLN_ZIP_TS_IMPL_PSEUDOCODE_BACKFILL` + semantic token (MCP) |
| **impact-impl-inventory** | Freeze [impl-pseudocode-manifest.md](evidence/impl-pseudocode-manifest.md) |
| **repair-ts-traceability-paths** | Fix `traceability.tests` in `IMPL-*_TS.yaml` vs actual `ts/` tree |
| **pseudocode-classify-ts** | Sidecars: entry classifier, gitignore, archive probe |
| **pseudocode-prune-zipio-ts** | Sidecars: pruner, macOS boundary; LEAP ZIP I/O + path link |
| **pseudocode-reporter-cli-ts** | Sidecars: reporter, color, dry-run, argv prescan |
| **pseudocode-library-ts** | Sidecars: library load, process hooks |
| **wire-tied-paths** | `essence_pseudocode_path` on all twelve IMPL details |
| **gate-pseudocode** | Layer B+C for changed sidecars |
| **three-way-ts-tests** | Block-lead comments in manifest test files (+ prod where required) |
| **verify-close** | Harness, `tied_validate_consistency`, verification gate, close-out |

## Architecture (traceability flow)

```mermaid
flowchart LR
  subgraph shipped [Shipped_TS]
    Code[ts_src]
    Tests[ts_tests]
  end
  subgraph leap [LEAP_artifacts]
    PC[IMPL_TS_pseudocode_md]
    YAML[IMPL_TS_yaml_paths]
  end
  subgraph refs [References]
    RubyPC[IMPL_RUBY_sidecars]
    GoPC[IMPL_GO_sidecars]
  end
  Code --> PC
  Tests --> PC
  RubyPC --> PC
  GoPC --> PC
  PC --> YAML
```

## Risks

| Risk | Mitigation |
| --- | --- |
| Pseudocode invents behavior not in code | LEAP rule: code + green tests authoritative |
| Stale `traceability.tests` breaks three-way | `repair-ts-traceability-paths` first |
| Async catalog omissions | `async_in_scope: true`; catalog rows in gate slice |
| Scope creep into Ruby/Go pseudo-code | Non-goal; TS files only unless LEAP proposal |

## Out of scope

- Ruby/Go pseudo-code rewrites
- Product logic changes in `lib/`, `go/`, `ts/` (except comment-only block-leads)
- npm publish; methodology edits under `tied-bundle/`

## Verification (target battery)

```bash
scripts/verify-spines.sh
# per-IMPL (build slice gate-pseudocode):
# pseudocode_validate / pseudocode_analyze via tied-cli or MCP
tied_validate_consistency  # project scope
```