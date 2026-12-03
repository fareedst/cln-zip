# PLAN: REQ-CLN_ZIP_RUBY_SUFFIX_WAVE_B

plan_phase: post-build

## Context

**cln-zip** runs three implementation spines (Ruby, Go, TypeScript) under one REQ stack. Wave A added `_GO` and `_TS` while Ruby remained the **brownfield anchor** (unsuffixed `IMPL-*` and mostly unsuffixed `ARCH-*`). This REQ is the **umbrella for Wave B**: atomic TIED/LEAP migration to `*_RUBY` IMPL symmetry and a clear **behavioral vs layout ARCH** split per [`tied-bundle/docs/multi-language-client-implementation.md`](../../../tied-bundle/docs/multi-language-client-implementation.md) ([PROC-MULTI_LANGUAGE_CLIENT]).

**Does not** change runtime behavior, duplicate product REQs, or rename `REQ-*`.

**Prerequisite:** Tri-spine green on disk ([`REQ-CLN_ZIP_TS_SPINE`](../REQ-CLN_ZIP_TS_SPINE/PLAN.md) close-out); sponsor may land TS traceable commit before build.

**Disambiguation:** `leap-ruby-suffix-wave-b` optional slices in Go/TS PLANs **defer** to this REQ.

## Refine summary (confirmed)

| Topic | Decision |
| --- | --- |
| Umbrella | `REQ-CLN_ZIP_RUBY_SUFFIX_WAVE_B` |
| Migration | **Atomic** — one LEAP pass, one commit |
| Tooling | Prefer MCP `tied_token_rename` (opt-in); fallback index/detail move + `tied_validate_consistency` |
| Proof | `scripts/verify-spines.sh` unchanged exit 0 |
| Depth | `minimal` · `gate_policy: advisory` (TIED/docs only) |
| Jev / DAE plan adjuncts | **Skipped** (not in scope) |

## Refinements (refine-plan pass 1)

1. **IMPL rule (uniform)** — Every brownfield `IMPL-CLN_ZIP_<NAME>` without suffix renames to `IMPL-CLN_ZIP_<NAME>_RUBY` (11 tokens). Pseudo-code sidecars and `[PROC-IMPL_PSEUDOCODE_TOKENS]` comments updated in the same pass.
2. **ARCH rule (classify before rename)** — Each unsuffixed `ARCH-CLN_ZIP_<NAME>` is **behavioral** (keep token, retarget traceability to `IMPL-*_RUBY`) **or** **split** if detail mixes contract + Ruby layout. **Only mandatory split today:** `ARCH-CLN_ZIP_LIBRARY_LAYOUT` → behavioral body + new `ARCH-CLN_ZIP_LIBRARY_LAYOUT_RUBY` ( `_GO` / `_TS` already exist).
3. **No `ARCH-*_RUBY` for purely behavioral records** — e.g. `ARCH-CLN_ZIP_REPORTER`, `ARCH-CLN_ZIP_ARGV_PRESCAN`, `ARCH-CLN_ZIP_PRUNER_PIPELINE` stay unsuffixed; their `decision` text is spine-neutral.
4. **`composed_with` triads** — All `IMPL-*_GO` / `IMPL-*_TS` records must list matching `IMPL-*_RUBY` in `related_decisions.composed_with` (replace brownfield unsuffixed IMPL).
5. **Forbidden stale references** — Post-build `rg` for old IMPL/ARCH keys from [token-rename-manifest.md](evidence/token-rename-manifest.md) (allowlist: this REQ working folder history, `leap-proposals/`).

## Refinements (refine-plan pass 2)

6. **Rename order (atomic pass internals)** — (a) enroll `REQ-CLN_ZIP_RUBY_SUFFIX_WAVE_B`, (b) split `LIBRARY_LAYOUT`, (c) rename IMPL batch, (d) retarget indexes + `composed_with`, (e) retarget `lib/`, `test/`, docs comments, (f) grep gate, (g) validate + harness.
7. **ZIP I/O** — No `IMPL-CLN_ZIP_ZIP_IO` / `ARCH-CLN_ZIP_ZIP_IO` for Ruby; do not invent Ruby ZIP ARCH.
8. **Brownfield ARCH inventory** — Eight unsuffixed layout/behavior ARCH in index; seven **retain** as behavioral; one **split** (`LIBRARY_LAYOUT`). See manifest § ARCH disposition.
9. **Regression scope** — Ruby minitest file list unchanged; Go/TS comment-only token updates where files cite old IMPL names.
10. **Inherited consistency gap** — `REQ-TIED_QMM_METHODOLOGY_CLIENT_RESOURCES` may still fail merged validate; Wave B acceptance uses **project** token enrollment + grep gate.

## Refinements (refine-plan pass 3)

11. **`scripts/check-token-refs.sh` (optional build slice)** — Add thin wrapper: read manifest forbidden keys, `rg --glob '!tied-project/working/**'`; cite in REQ satisfaction criteria `stale_unsuffixed_refs_zero`.
12. **Vocab RECORD** — [multi-language-implementation.md](../../vocab/multi-language-implementation.md): **Wave B**, brownfield anchor, behavioral ARCH retention rule.
13. **LEAP proposal** — If `tied_token_rename` cannot batch all 11 IMPL in one call, write `tied-project/working/REQ-CLN_ZIP_RUBY_SUFFIX_WAVE_B/evidence/leap-proposal-wave-b.json` before sponsor continues (atomic intent preserved).
14. **Close-out** — Same envelope pattern as TS spine; manifest command = `verify-spines.sh` + grep script; **no** new product tests.
15. **Ordering vs TS commit** — If TS tree still uncommitted, Wave B commit may include TS + rename in one atomic commit **only if sponsor explicitly merges scopes**; default: TS commit first, Wave B second.

## Architecture (target)

```mermaid
flowchart TB
  subgraph shared [LanguageIndependent]
    REQ[REQ_product_star]
    BehArch[ARCH_behavioral_unsuffixed]
  end
  subgraph ruby [Ruby_spine]
    AR[ARCH_LAYOUT_RUBY_optional]
    IR[IMPL_star_RUBY]
  end
  subgraph go [Go_spine]
    AG[ARCH_star_GO]
    IG[IMPL_star_GO]
  end
  subgraph ts [TS_spine]
    AT[ARCH_star_TS]
    IT[IMPL_star_TS]
  end
  REQ --> BehArch
  BehArch --> IR
  BehArch --> IG
  BehArch --> IT
  AR --> IR
  IR ---|composed_with| IG
  IR ---|composed_with| IT
```

## Build slices

| Slug | Outcome |
| --- | --- |
| **enroll-req-wave-b** | `REQ-CLN_ZIP_RUBY_SUFFIX_WAVE_B` + semantic token; satisfaction criteria |
| **split-library-layout-arch** | Behavioral `ARCH-CLN_ZIP_LIBRARY_LAYOUT` + `ARCH-CLN_ZIP_LIBRARY_LAYOUT_RUBY` |
| **rename-impl-ruby-atomic** | 11 `IMPL-*_RUBY` via `tied_token_rename` or LEAP batch |
| **retarget-composed-with** | `_GO` / `_TS` IMPL `composed_with` → `_RUBY` |
| **retarget-comments-docs** | `lib/`, `test/`, `docs/`, index traceability |
| **grep-stale-tokens** | Manifest-driven zero stale refs |
| **verify-spines-regression** | Harness green |
| **wave-b-validate-close-out** | `tied_validate_consistency` (project scope) + close-out evidence |

## Umbrella acceptance (draft)

`REQ-CLN_ZIP_RUBY_SUFFIX_WAVE_B` satisfies when:

1. All manifest IMPL rows show `_RUBY` enrolled with detail files.
2. `composed_with` triads complete for parallel IMPL families.
3. `scripts/verify-spines.sh` exits 0.
4. Stale-reference grep clean per manifest.
5. Project-scoped `tied_validate_consistency` clean (or documented inherited waiver).

## Refinements (refine-plan pass 4)

16. **Pseudo-code sidecars** — Rename files with IMPL: `IMPL-CLN_ZIP_{ARGV_PRESCAN,ARCHIVE_PROBE,COLOR,DRY_RUN,GITIGNORE_ENGINE,REPORTER}-pseudocode.md` → `*_RUBY-pseudocode.md`; update H1 token in file; IMPLs without sidecars skip file rename.
17. **`composed_with`** — 22 detail files (`*_GO`, `*_TS`); see [composed-with-retarget-manifest.md](evidence/composed-with-retarget-manifest.md); `ZIP_IO_*` only retargets pruner brownfield link.
18. **`async_in_scope: false`** on tracker impact-discovery (not a Node async feature).
19. **Indexes** — `implementation-decisions.yaml` / `architecture-decisions.yaml` keys move with `tied_token_rename`; brownfield detail paths become `IMPL-*_RUBY.yaml`.
20. **ARCH traceability** — Behavioral ARCH `traceability.implementation` lists point at `IMPL-*_RUBY`; `ARCH-CLN_ZIP_LIBRARY_LAYOUT.traceability` may list layout Ruby IMPL after split.

## Refinements (refine-plan pass 5 — optional pass 3 closed)

21. **REQ enrollment draft** — [evidence/req-enrollment-draft.yaml](evidence/req-enrollment-draft.yaml) holds index-shaped body for `S-WB-01..04`; build slice `enroll-req-wave-b` copies via MCP (no disk write to `requirements/` in plan mode).
22. **LIBRARY_LAYOUT split** — Sponsor sign-off outline: [evidence/library-layout-split-spec.md](evidence/library-layout-split-spec.md); behavioral vs `_RUBY` field targets locked.
23. **`check-token-refs.sh`** — argv/exit contract: [evidence/check-token-refs-script-spec.md](evidence/check-token-refs-script-spec.md); optional until `grep-stale-tokens` slice.
24. **Plan quiescence** — No open refine ambiguity; Jev/DAE adjuncts skipped (PLAN § Refine summary); **`@build-plan`** is next with `enroll-req-wave-b`.

## Close-out (2026-12-03)

- **REQ status:** Implemented (`tied_verify` @ `7d9e59c`)
- **Commits:** `d440a2d` (feature), `7d9e59c` (SHA evidence)
- **Adjuncts:** Jev/DAE skipped