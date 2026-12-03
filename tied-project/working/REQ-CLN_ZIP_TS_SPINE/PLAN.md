# PLAN: REQ-CLN_ZIP_TS_SPINE

plan_phase: pre-implementation

## Context

**cln-zip** hosts a green **Ruby** spine (`lib/cln_zip/`, minitest) and a delivered **Go** spine (`go/`, closed under [`REQ-CLN_ZIP_GO_SPINE`](../REQ-CLN_ZIP_GO_SPINE/PLAN.md)). The sponsor applies [`tied-bundle/docs/multi-language-client-implementation.md`](../../../tied-bundle/docs/multi-language-client-implementation.md) ([PROC-MULTI_LANGUAGE_CLIENT]) again to add a third **TypeScript** spine on **Node.js LTS**, with **combined** Wave A **Go TIED backfill** before any TypeScript RED.

This REQ is the **umbrella** for the TypeScript spine and Go index hygiene. It does **not** duplicate per-behavior REQs.

**Disambiguation:** [`REQ-CLN_ZIP_MULTI_TARGET_OPTIONS`](../../requirements/REQ-CLN_ZIP_MULTI_TARGET_OPTIONS.yaml) is plural **CLI argv**, not polyglot layout.

## Lessons from Ruby → Go (apply to TypeScript)

| Outcome | Go spine evidence | TypeScript rule |
| --- | --- | --- |
| Worked | Slice order: vocab → ZIP I/O ARCH → scaffold → domain → Class C → docs | Same slugs with `-ts` suffix where needed |
| Worked | `// metric: <ruby_suffix>` parity manifest | `// metric:` in TS test files + `test()` name derived from Ruby `test_*` |
| Worked | `testdata/archives/` Class C + harness script | **`scripts/verify-spines.sh`** (Ruby → Go → TS) |
| Worked | Early `ARCH-CLN_ZIP_ZIP_IO_GO` before pruner | **`ARCH-CLN_ZIP_ZIP_IO_TS`** before `spine-prune-replace-ts` |
| Partial | Only `ARCH/IMPL-CLN_ZIP_ZIP_IO_GO` in TIED indexes; other `*_GO` in code comments only | **`go-tied-wave-a-backfill`** blocks `ts-scaffold` |
| Partial | Pseudo-code cited `yeka/zip`; code uses `archive/zip` `CreateRaw` | Pick Node ZIP stack after Class C proof; LEAP pseudo-code in same slice as GREEN |
| Deferred | Wave B `*_RUBY` rename | Still optional; do not block TS |

## Refine summary (confirmed)

| Topic | Decision |
| --- | --- |
| Runtime | **Node.js LTS** (≥ **20** in `ts/package.json` `engines`) |
| Test harness | **`node:test`** + **`tsx`** runner (no Vitest — avoids second assertion stack) |
| Module system | **ESM** (`"type": "module"` in `ts/package.json`; `moduleResolution` Node16+) |
| Parity | **Class A** — every Ruby `test_*` in [Go test-strategy manifest](../REQ-CLN_ZIP_GO_SPINE/test-strategy.md) gains a TS witness |
| Layout | **`ts/`** subtree; CLI bin **`cln-zip-ts`**; embedder package **`ts/src/clnzip`** |
| Language suffix | **`_TS`** on per-language ARCH/IMPL |
| Combined scope | **Go Wave A TIED backfill** is **blocking** before `ts-scaffold` |
| Go spine | Frozen except TIED YAML/pseudo-code backfill and LEAP for ZIP_IO_GO |
| Working token | `REQ-CLN_ZIP_TS_SPINE` |

## Refinements (refine-plan pass 1)

1. **Test runner locked** — `npm test` runs `tsx --test` over `ts/src/**/*.test.ts` (or explicit file list mirroring Ruby order).
2. **ZIP I/O is first-class** — **`ARCH-CLN_ZIP_ZIP_IO_TS`** before pruner RED; shortlist **yauzl + yazl** (or equivalent raw copier); reject high-level writers until Class C passes.
3. **Metric alignment** — Ruby `test_foo_bar` → `// metric: foo_bar` → `test('foo_bar', ...)` (same suffix as Go `TestFooBar` metric comment).
4. **Wave A (build)** — add all `*_TS` ARCH/IMPL; backfill all planned `*_GO` indexes + pseudo-code; do not start Wave B `*_RUBY` in the same slice.
5. **Library parity** — TS exports mirror Go [`go/clnzip`](../../../go/clnzip/clnzip.go) surface, not Ruby top-level aliases ([`REQ-CLN_ZIP_LIBRARY_API`](../../requirements/REQ-CLN_ZIP_LIBRARY_API.yaml)).
6. **Harness independence** — three harnesses; parity via Class A + Class C; rename **`verify-both.sh`** → **`verify-spines.sh`** with `verify-both.sh` delegating for backward compatibility.
7. **Flock** — use **`fs-ext`** (or `proper-lockfile`) with semantics documented in **`ARCH-CLN_ZIP_MACOS_BOUNDARY_TS`**; match Go probe-before-lock for hide-unchanged.
8. **Import firewall** — `ts/src/cmd/clnzip` and `ts/src/clnzip` import `ts/src/internal/*` only; acyclic graph like Go.

## Refinements (refine-plan pass 2)

9. **Go backfill acceptance** — `go-tied-wave-a-backfill` completes when: every row in § Go token manifest has index + detail YAML; each `IMPL-*_GO` has pseudo-code sidecar with token comments; `composed_with` links Ruby IMPL; **`IMPL-CLN_ZIP_ZIP_IO_GO-pseudocode.md`** LEAP’d to `CreateRaw`/`OpenRaw`; **`tied_validate_consistency`** clean.
10. **REQ-CLN_ZIP_GO_SPINE** — unchanged status; backfill does not re-open Go product code unless LEAP requires it.
11. **Triple Mode B** — adversarial inquiry at verification: `test/`, `go/`, `ts/` (integrated tier at verify; minimal pre-RED with waiver pattern from Go spine).
12. **`scripts/verify-spines.sh` contract** — fail-fast; same Ruby file order as today; then `go test ./...`; then `(cd ts && npm test)`; then optional `npx tsc -b ts`.

## Refinements (refine-plan pass 3)

13. **Parity surface** — Full parity means every **product test method** in `test/*_test.rb` (~55 + Class C) has **Go and TypeScript** witnesses sharing the same **`metric`** suffix ([`REQ-CLN_ZIP_GO_SPINE` test-strategy](../REQ-CLN_ZIP_GO_SPINE/test-strategy.md)). REQ `satisfaction_criteria` on **`REQ-CLN_ZIP_TS_SPINE`** are the **audit subset** (`verify_spines_script`, `node_test_all_packages`, `tied_validate_consistency_clean`), not the full manifest.
14. **Node ZIP stack (costly choice)** — Default **yauzl** (read) + **yazl** (write with stored/raw entries) until Class C proves parity; document final choice in **`ARCH-CLN_ZIP_ZIP_IO_TS`**. Reject JSZip-style high-level rewrite unless byte-identical on `testdata/archives/`.
15. **macOS metadata** — TS uses `child_process.spawn('/bin/cp', ['-p', ...])` per **`IMPL-CLN_ZIP_MACOS_BOUNDARY_TS`**; behavioral semantics match Ruby/Go, not syscall parity in REQ text.
16. **Go backfill inventory** — authoritative token/file list: [`evidence/go-wave-a-backfill-checklist.md`](evidence/go-wave-a-backfill-checklist.md).
17. **Umbrella acceptance** — `REQ-CLN_ZIP_TS_SPINE` satisfies when: (a) `scripts/verify-spines.sh` exits 0, (b) every manifest row has green TS tests with `// metric:` comments, (c) Go backfill checklist complete, (d) `tied_validate_consistency` clean.
18. **CLI exit parity (Class B)** — exits **0, 1, 2, 130, 143** per [`REQ-CLN_ZIP_CLI_CONTRACT`](../../requirements/REQ-CLN_ZIP_CLI_CONTRACT.yaml); TS uses `process.on('SIGINT'|'SIGTERM')`; composition tests for usage=2 and failure=1 during **spine-reporter-cli-ts**; 130/143 documented + manual spot-check if flake-prone.
19. **Repo hygiene** — commit **`ts/package-lock.json`**; `.gitignore` adds `ts/node_modules/`, `ts/dist/`; track `testdata/`; no root-level `node_modules`.
20. **Porting order** — TypeScript slices **mirror Go package boundaries** (`internal/*` first, then `clnzip`, then `cmd/clnzip`); do not port Ruby module order literally.

## Refinements (refine-plan pass 4)

21. **`ts/package.json` contract (scaffold)** — `"name": "@fareedst/cln-zip-ts"`, `"type": "module"`, `"engines": { "node": ">=20" }`, scripts: `"test": "tsx --test src/**/*.test.ts"`, `"typecheck": "tsc -b"`, `"bin": { "cln-zip-ts": "./dist/cmd/clnzip/cli.js" }` (build to `dist/` in **ts-scaffold** or compile-on-the-fly via `tsx` for CLI dev).
22. **`composed_with` triad** — every new `IMPL-*_TS` lists Ruby brownfield IMPL **and** matching `IMPL-*_GO` in `related_decisions.composed_with` (lesson: Go-only comments broke verification manifest).
23. **`async_in_scope: true`** on tracker — Node async/fs; PRELOAD async methodology at build when authoring MACOS_BOUNDARY_TS and pruner IMPL pseudo-code ([impact-discovery-notes](evidence/impact-discovery-notes.md)).
24. **`verify-spines.sh` Ruby order** — identical to [`verify-both.sh`](../../../scripts/verify-both.sh) today, then `go test ./...`, then `npm test` under `ts/`; no CLI args.
25. **Build sequencing** — strict `[PROC-TIED_DEV_CYCLE]` on **TypeScript only** for new product code; **Go backfill slice** is TIED/pseudo-code only; Ruby frozen.
26. **Polyglot vocab** — apply [`evidence/polyglot-vocab-delta.md`](evidence/polyglot-vocab-delta.md) in **`polyglot-vocab-ts`** (can run parallel with backfill start, before `tied-records-ts-spine`).

**Product REQs in parity scope:** `REQ-CLN_ZIP_CLI_CONTRACT`, `REQ-CLN_ZIP_EXCLUDE_PATTERN_SEMANTICS`, `REQ-CLN_ZIP_GITIGNORE_RULES`, `REQ-CLN_ZIP_HIDE_UNCHANGED`, `REQ-CLN_ZIP_LIBRARY_API`, `REQ-CLN_ZIP_MULTI_TARGET_OPTIONS`, `REQ-CLN_ZIP_OUTPUT_MODES`, `REQ-CLN_ZIP_PRUNE_ENTRIES`, `REQ-CLN_ZIP_REJECT_UNSAFE_INPUT`, `REQ-CLN_ZIP_SAFE_REPLACE` (plus umbrella `REQ-CLN_ZIP_GO_SPINE`, `REQ-TIED_MULTI_LANGUAGE_CLIENT`).

### Build-slice dependency

```mermaid
flowchart LR
  vocab[polyglot_vocab_ts] --> goback[go_tied_wave_a_backfill]
  goback --> tied[tied_records_ts_spine]
  tied --> zipio[zip_io_ts_arch_pseudocode]
  zipio --> scaffold[ts_scaffold]
  scaffold --> classify[spine_classify_plan_ts]
  classify --> prune[spine_prune_replace_ts]
  prune --> reporter[spine_reporter_cli_ts]
  reporter --> lib[spine_library_api_ts]
  lib --> fixtures[testdata_class_c_ts]
  fixtures --> docs[triple_verify_docs]
  docs --> waveb[leap_ruby_suffix_wave_b]
```

### Token manifest (Go backfill + TypeScript Wave A)

| Ruby ARCH | Go layout ARCH | TS layout ARCH | Ruby IMPL | Go IMPL | TS IMPL |
| --- | --- | --- | --- | --- | --- |
| `ARCH-CLN_ZIP_ARCHIVE_PROBE` | `ARCH-CLN_ZIP_ARCHIVE_PROBE_GO` | `ARCH-CLN_ZIP_ARCHIVE_PROBE_TS` | `IMPL-CLN_ZIP_ARCHIVE_PROBE_RUBY` | `IMPL-CLN_ZIP_ARCHIVE_PROBE_RUBY_GO` | `IMPL-CLN_ZIP_ARCHIVE_PROBE_TS` |
| `ARCH-CLN_ZIP_ARGV_PRESCAN` | `ARCH-CLN_ZIP_ARGV_PRESCAN_GO` | `ARCH-CLN_ZIP_ARGV_PRESCAN_TS` | `IMPL-CLN_ZIP_ARGV_PRESCAN_RUBY` | `IMPL-CLN_ZIP_ARGV_PRESCAN_GO` | `IMPL-CLN_ZIP_ARGV_PRESCAN_TS` |
| `ARCH-CLN_ZIP_GITIGNORE_ENGINE` | `ARCH-CLN_ZIP_GITIGNORE_ENGINE_GO` | `ARCH-CLN_ZIP_GITIGNORE_ENGINE_TS` | `IMPL-CLN_ZIP_GITIGNORE_ENGINE_RUBY` | `IMPL-CLN_ZIP_GITIGNORE_ENGINE_GO` | `IMPL-CLN_ZIP_GITIGNORE_ENGINE_TS` |
| `ARCH-CLN_ZIP_LIBRARY_LAYOUT` | `ARCH-CLN_ZIP_LIBRARY_LAYOUT_GO` | `ARCH-CLN_ZIP_LIBRARY_LAYOUT_TS` | `IMPL-CLN_ZIP_LIBRARY_LOAD_RUBY` | `IMPL-CLN_ZIP_LIBRARY_LOAD_GO` | `IMPL-CLN_ZIP_LIBRARY_LOAD_TS` |
| `ARCH-CLN_ZIP_MACOS_BOUNDARY` | `ARCH-CLN_ZIP_MACOS_BOUNDARY_GO` | `ARCH-CLN_ZIP_MACOS_BOUNDARY_TS` | `IMPL-CLN_ZIP_MACOS_BOUNDARY_RUBY` | `IMPL-CLN_ZIP_MACOS_BOUNDARY_GO` | `IMPL-CLN_ZIP_MACOS_BOUNDARY_TS` |
| `ARCH-CLN_ZIP_PROCESS_HOOKS` | `ARCH-CLN_ZIP_PROCESS_HOOKS_GO` | `ARCH-CLN_ZIP_PROCESS_HOOKS_TS` | `IMPL-CLN_ZIP_PROCESS_HOOKS_RUBY` | `IMPL-CLN_ZIP_PROCESS_HOOKS_GO` | `IMPL-CLN_ZIP_PROCESS_HOOKS_TS` |
| `ARCH-CLN_ZIP_PRUNER_PIPELINE` | `ARCH-CLN_ZIP_PRUNER_PIPELINE_GO` | `ARCH-CLN_ZIP_PRUNER_PIPELINE_TS` | `IMPL-CLN_ZIP_PRUNER_PIPELINE_RUBY` | `IMPL-CLN_ZIP_PRUNER_PIPELINE_GO` | `IMPL-CLN_ZIP_PRUNER_PIPELINE_TS` |
| `ARCH-CLN_ZIP_REPORTER` | `ARCH-CLN_ZIP_REPORTER_GO` | `ARCH-CLN_ZIP_REPORTER_TS` | `IMPL-CLN_ZIP_REPORTER_RUBY` | `IMPL-CLN_ZIP_REPORTER_GO` | `IMPL-CLN_ZIP_REPORTER_TS` |
| — | `ARCH-CLN_ZIP_ZIP_IO_GO` | `ARCH-CLN_ZIP_ZIP_IO_TS` | — | `IMPL-CLN_ZIP_ZIP_IO_GO` | `IMPL-CLN_ZIP_ZIP_IO_TS` |
| (classifier) | — | — | `IMPL-CLN_ZIP_ENTRY_CLASSIFIER_RUBY` | `IMPL-CLN_ZIP_ENTRY_CLASSIFIER_GO` | `IMPL-CLN_ZIP_ENTRY_CLASSIFIER_TS` |
| (reporter) | — | — | `IMPL-CLN_ZIP_COLOR_RUBY`, `IMPL-CLN_ZIP_DRY_RUN_RUBY` | `IMPL-CLN_ZIP_COLOR_GO`, `IMPL-CLN_ZIP_DRY_RUN_GO` | `IMPL-CLN_ZIP_COLOR_TS`, `IMPL-CLN_ZIP_DRY_RUN_TS` |

## Architecture

```mermaid
flowchart TB
  subgraph shared [LanguageIndependent]
    Vocab[tied_project_vocab]
    REQs[REQ_CLN_ZIP_star]
    BehArch[Behavioral_ARCH]
  end
  subgraph rubySpine [Ruby_spine]
    IR[IMPL_star]
    TR[minitest]
  end
  subgraph goSpine [Go_spine]
    IG[IMPL_star_GO]
    TG[go_test]
  end
  subgraph tsSpine [TypeScript_spine]
    IT[IMPL_star_TS]
    TT[node_test]
  end
  Vocab --> REQs --> BehArch
  BehArch --> IR --> TR
  BehArch --> IG --> TG
  BehArch --> IT --> TT
```

### TypeScript package graph (target)

```text
ts/
  package.json
  tsconfig.json
  src/
    cmd/clnzip/          # CLI entry
    clnzip/                # embedder exports
    internal/
      classify/
      gitignore/
      plan/
      prune/
      zipio/
      platform/
      cli/
      report/
```

## Adversarial inquiry and gates

| Field | Value |
| --- | --- |
| `depth_tier` | `integrated` at verification; `minimal` pre-RED (waiver documented in CITDP) |
| `gate_policy` | `advisory` |
| `assurance_profile` | `baseline-functional` |
| `research_profile` | `integrated-agent` |

**Counterexamples / falsification targets:**

- TS ZIP rewrite changes compression or headers vs Ruby/Go on Class C fixtures.
- Async flock/lock ordering diverges from Ruby synchronous contract.
- ESM export surface misses Go library hooks (`zip_result`, dry-run events).
- Plural argv prescan differs on boundary tokens.

**Mode B:** `test/`, `go/`, `ts/`.

## Plan execution steps

| Slug | Summary |
| --- | --- |
| **polyglot-vocab-ts** | RECORD `_TS`, `verify-spines`; routing row |
| **go-tied-wave-a-backfill** | **Blocking** — full `*_GO` TIED + ZIP_IO GO LEAP |
| **tied-records-ts-spine** | `REQ-CLN_ZIP_TS_SPINE`, `*_TS` indexes |
| **zip-io-ts-arch-pseudocode** | `ARCH-CLN_ZIP_ZIP_IO_TS` + pseudo-code; `pseudocode_validate` |
| **ts-scaffold** | `ts/` package, `verify-spines.sh`, `verify-both.sh` alias |
| **spine-classify-plan-ts** | classifier, gitignore, plan |
| **spine-prune-replace-ts** | pruner, platform, zipio |
| **spine-reporter-cli-ts** | reporter, CLI, multi-target |
| **spine-library-api-ts** | `src/clnzip` + hooks |
| **testdata-class-c-ts** | TS tests on existing `testdata/archives/` |
| **triple-verify-docs** | README, PROJECT_OVERVIEW, manifest, consistency |
| **leap-ruby-suffix-wave-b** | (Optional) |

## Optional adjuncts

- **Jev plan-skills:** skipped (no credential/MCP enrollment change).
- **Plan process tools (DAE/BBCE):** skipped.

## Risks

| Risk | Mitigation |
| --- | --- |
| Go TIED drift blocks TS | Dedicated backfill slice with acceptance checklist § refine pass 2 item 9 |
| Node ZIP recompression | ARCH-CLN_ZIP_ZIP_IO_TS + Class C |
| Tri-spine maintenance | Shared metrics; `verify-spines.sh` |
| Partial TIED repeat | Index all `*_TS` before RED, not comments-only |

## Out of scope

- Non-macOS TypeScript port
- Removing Ruby or Go
- npm publish
- Wave B `*_RUBY` unless activated
- Methodology edits under `tied-bundle/` (LEAP proposal optional)

## Verification (target battery)

```bash
# scripts/verify-spines.sh runs:
ruby test/cln_zip_test.rb
ruby test/output_modes_test.rb
ruby test/hide_unchanged_test.rb
ruby test/multi_target_options_test.rb
ruby test/library_load_test.rb
ruby test/entry_classifier_test.rb
ruby test/rewrite_plan_test.rb
ruby test/process_hooks_test.rb
ruby test/class_c_fixtures_test.rb
(cd go && go test ./...)
(cd ts && npm test)

# typecheck (CI or post-build)
npx tsc -b ts/
```

## Build sequencing (@build-plan)

Strict TDD on **TypeScript spine** for new `ts/` code. **Go backfill** and **Ruby** changes limited to plan §9 / §25.

## Appendix: `REQ-CLN_ZIP_TS_SPINE` (author at tied-records-ts-spine)

```yaml
name: "TypeScript implementation spine"
description: "Active Node.js/TypeScript spine under ts/ with Class A parity to Ruby product tests and Go witnesses."
depends_on:
  - REQ-CLN_ZIP_GO_SPINE
  - REQ-TIED_MULTI_LANGUAGE_CLIENT
  - REQ-CLN_ZIP_CLI_CONTRACT
  - REQ-CLN_ZIP_EXCLUDE_PATTERN_SEMANTICS
  - REQ-CLN_ZIP_GITIGNORE_RULES
  - REQ-CLN_ZIP_HIDE_UNCHANGED
  - REQ-CLN_ZIP_LIBRARY_API
  - REQ-CLN_ZIP_MULTI_TARGET_OPTIONS
  - REQ-CLN_ZIP_OUTPUT_MODES
  - REQ-CLN_ZIP_PRUNE_ENTRIES
  - REQ-CLN_ZIP_REJECT_UNSAFE_INPUT
  - REQ-CLN_ZIP_SAFE_REPLACE
satisfaction_criteria:
  - id: S-TS-01
    metric: verify_spines_script
    text: "scripts/verify-spines.sh exits 0 on macOS"
  - id: S-TS-02
    metric: node_test_all_packages
    text: "npm test under ts/ passes"
  - id: S-TS-03
    metric: tied_validate_consistency_clean
    text: "TIED consistency validation passes after Go backfill and TS enrollment"
```

## Do next

**`@build-plan`** on `REQ-CLN_ZIP_TS_SPINE` starting **`go-tied-wave-a-backfill`** (then **`polyglot-vocab-ts`**).