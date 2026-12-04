# PLAN: README multi-language experiment

plan_phase: post-build

**Track:** Non-TIED — `tied-project/non-tied-plans/readme-multi-language-experiment/`  
**Linked Cursor plan:** `.cursor/plans/readme_multi-language_experiment_e1caf5d2.plan.md` (conceptual mirror; this file is canonical on disk).

## Request (one sentence)

Update [README.md](../../../README.md) with a **Multi-language experiment** section that explains the tri-spine (Ruby, Go, TypeScript) implementation pilot, emerging TIED patterns, verification harness, and Mermaid visuals—following [documentation principles](../../../tied-bundle/docs/documentation-principles.md) and without duplicating [docs/PROJECT_OVERVIEW.md](../../../docs/PROJECT_OVERVIEW.md).

## Sponsor resolutions (refine pass)

| Open topic | Resolution | Source |
| --- | --- | --- |
| README section title | `## Multi-language experiment` | Refine default 2026-12-03 |
| Section placement | Opening product paragraph → **Multi-language experiment** → **Requirements** → **Library** (Ruby-only) → **Usage** → **Tests** → **TIED** → **Project overview** | Refine: deps after experiment context |
| Go `### Go spine` subsection | **Remove**; fold CLI/embed + Class C pointer into experiment section | Refine: single narrative |
| TypeScript in README | **Add** to Requirements (Node **20+**); quickstart `cd ts && npm ci && npm run build` then `./node_modules/.bin/cln-zip-ts` or `npx cln-zip-ts` after build (`package-lock.json` present) | Refine pass 2 |
| Primary operator path | **Fact:** `ruby cln-zip.rb` remains the default CLI; Go/TS are **active parity spines** (compiled / Node binaries), not forks | Refine |
| Go/TS wording | Replace **optional** Go spine language with **active implementation spine** where tri-spine is described | Refine |
| TIED surface in README | Name `[REQ-TIED_MULTI_LANGUAGE_CLIENT]` once in prose (inherited methodology token); **link** [multi-language client implementation](../../../tied-bundle/docs/multi-language-client-implementation.md) + [glossary](../../vocab/multi-language-implementation.md)—no client REQ YAML path (no `tied-project/requirements/REQ-TIED_MULTI_LANGUAGE_CLIENT.yaml` on disk) | Refine pass 2 |
| PROJECT_OVERVIEW sync | **Deferred** optional follow-up (preface “optional Go”, test counts)—not in this build unless sponsor expands scope | Refine |
| Visual count | **Two** Mermaid figures in README (intent vs spines; verify flow); prose restates each | Original plan |

## Open questions (none blocking)

| Item | Status |
| --- | --- |
| Include third diagram (parity Class A/B/C) | **Deferred** — table in prose is enough for README; avoids diagram overload |
| Mention Wave B by name | **Yes** — one row in patterns table only (traceability, not behavior) |
| Second refine without new sponsor notes | **Accepted** — verify disk paths, REQ link target, TS install command; mark `plan_phase: build-ready` |

## Build readiness

All sponsor resolutions locked; no blocking open questions. Next skill: `@non-tied-build`.

## Context

| Item | State |
| --- | --- |
| README today | Tri-spine harness documented; no **why**; Go “optional”; **no TypeScript** in Requirements |
| Spines on disk | Ruby `lib/`, Go `go/`, TypeScript `ts/`; harness [`scripts/verify-spines.sh`](../../../scripts/verify-spines.sh) |
| Methodology | [`tied-bundle/docs/multi-language-client-implementation.md`](../../../tied-bundle/docs/multi-language-client-implementation.md) |
| Vocabulary | [`tied-project/vocab/multi-language-implementation.md`](../../vocab/multi-language-implementation.md) |

**Authority split:** README = experiment summary, deps, spine quickstarts, links. PROJECT_OVERVIEW = maintainer depth. Methodology doc = generic rules.

## Deliverable: README content outline

### Opening bloc (under `## Multi-language experiment`)

- **Fact:** One product behavior on macOS; three native codebases.
- **Observation:** Worked example of multi-language TIED client posture (link REQ + methodology).
- **Verified result:** `./scripts/verify-spines.sh` (cite command; fail-fast Ruby → Go → TS).

### Patterns table

Preferred terms only; one row disambiguating **multi-target CLI** (`--exclude-dirs` plural argv) vs **polyglot repo**.

| Pattern | Reader takeaway |
| --- | --- |
| One intent stack | One REQ per behavior |
| Behavioral ARCH | Spine-neutral; no `_RUBY`/`_GO`/`_TS` on contract tokens |
| Implementation spine | `ARCH_*_{LANG}` → `IMPL_*_{LANG}` → language tests |
| Wave B (`_RUBY`) | Ruby IMPL suffix symmetry; traceability only |
| Parity Class A | Each spine witnesses shared criteria in its own tests |
| Parity Class C | [`testdata/archives/`](../../../testdata/archives/) byte fixtures |
| Harness independence | `verify-spines`; no mixed-language test binary |

### Layout + quickstarts (table + three short code blocks)

| Spine | Roots | Entry |
| --- | --- | --- |
| Ruby (primary) | `lib/cln_zip/`, `cln-zip.rb` | `ruby cln-zip.rb …` |
| Go | `go/` | `go build -o cln-zip-go ./cmd/clnzip` |
| TypeScript | `ts/` | `npm run build` → `cln-zip-ts` |

Embed pointers: `go/clnzip`, `ts/src/clnzip` (paths as in repo today).

### Fig A — Language-independent intent vs spines

```mermaid
flowchart TB
  subgraph shared [LanguageIndependent]
    REQ[REQ_behavior]
    BehARCH[ARCH_behavioral]
  end
  subgraph rubySpine [Ruby_spine]
    IR[IMPL_RUBY]
    TR[minitest]
  end
  subgraph goSpine [Go_spine]
    IG[IMPL_GO]
    TG[go_test]
  end
  subgraph tsSpine [TS_spine]
    IT[IMPL_TS]
    TT[node_test]
  end
  REQ --> BehARCH
  BehARCH --> IR --> TR
  BehARCH --> IG --> TG
  BehARCH --> IT --> TT
```

Prose caption: shared REQ and behavioral ARCH; each spine owns IMPL and tests.

### Fig B — Verification flow

```mermaid
flowchart LR
  devAll[dev-all.sh_test]
  verify[verify-spines.sh]
  rubyTests[Ruby_test_rb]
  goTests[go_test]
  tsTests[npm_test]
  devAll --> verify
  verify --> rubyTests --> goTests --> tsTests
```

Prose caption: `dev-all.sh test` execs `verify-spines.sh`.

### In motion (labeled)

- **Observation:** Deeper TIED IMPL pseudo-code sidecars may still evolve ([CHANGELOG.md](../../../CHANGELOG.md)); no CLI behavior change implied.
- **Fact:** macOS boundary; darwin-gated rewrite tests in Go/TS.

### Deeper reading (links)

- [Project overview](../../../docs/PROJECT_OVERVIEW.md)
- [Multi-language client implementation](../../../tied-bundle/docs/multi-language-client-implementation.md)
- [multi-language-implementation glossary](../../vocab/multi-language-implementation.md)

## Adjacent README edits

| Section | Change |
| --- | --- |
| Requirements | Node **20+** + `ts/`; Go/TS as active spines; `gem install` block unchanged |
| Library | **Ruby only** (no Go subsection) |
| Tests | One line: “why three suites” → link to Multi-language experiment |
| TIED and agents | Optional one line: polyglot terms → glossary |

## Forbidden (`@non-tied-build`)

- `README.md` beyond scope above; **no** `docs/PROJECT_OVERVIEW.md` unless sponsor expands
- Product code, TIED YAML, tests

## Build steps

1. Edit [README.md](../../../README.md) per outline and resolutions.
2. Run checks in [test-strategy.md](./test-strategy.md) (D-01–D-07).
3. Update [evidence/session-handoff.md](./evidence/session-handoff.md) checkboxes and changelog.
4. Sponsor commit when satisfied.

## Recommendations (costly choices)

| Choice | Ladder |
| --- | --- |
| TIED token density in README | Reversible — keep minimal |
| Same-PR PROJECT_OVERVIEW preface fix | Reversible — defer unless sponsor asks |