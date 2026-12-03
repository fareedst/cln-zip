# PLAN: REQ-CLN_ZIP_GO_SPINE

plan_phase: pre-implementation

## Context

**cln-zip** is a macOS Ruby CLI and in-repo library ([`lib/cln_zip/`](../../../lib/cln_zip/)) with a green minitest suite (~55 tests after [`REQ-CLN_ZIP_LIBRARY_API`](../../requirements/REQ-CLN_ZIP_LIBRARY_API.yaml)). The sponsor approved **full behavioral parity** in a second **Go implementation spine** under [`go/`](../../../go/) per [`tied-bundle/docs/multi-language-client-implementation.md`](../../../tied-bundle/docs/multi-language-client-implementation.md) ([PROC-MULTI_LANGUAGE_CLIENT]).

This REQ is the **umbrella** for polyglot posture and Go delivery. It does **not** duplicate per-behavior REQs; existing `REQ-CLN_ZIP_*` remain the shared intent stack.

**Disambiguation:** [`REQ-CLN_ZIP_MULTI_TARGET_OPTIONS`](../../requirements/REQ-CLN_ZIP_MULTI_TARGET_OPTIONS.yaml) is plural **CLI argv**, not polyglot layout.

## Refine summary (confirmed)

| Topic | Decision |
| --- | --- |
| Parity | **Class A** — every active product REQ must have witnesses in **Ruby** and **Go** |
| Go layout | **`go/` subtree**, module [`github.com/fareedst/cln-zip/go`](https://github.com/fareedst/cln-zip) |
| Go version | **≥ 1.22** (record in PLAN + README at build; `toolchain` optional) |
| CLI binary | `go/cmd/clnzip`; operator doc name **`cln-zip-go`** until sponsor renames |
| Ruby default | README keeps Ruby as primary install path until **dual-verify-docs** slice |
| Working token | `REQ-CLN_ZIP_GO_SPINE` |
| Methodology | Inherit `[REQ-TIED_MULTI_LANGUAGE_CLIENT]` via client guide; enroll vocab after refresh |

## Refinements (refine-plan)

1. **Module path is fixed** — `go.mod` first line `module github.com/fareedst/cln-zip/go`; no nested duplicate module at repo root.
2. **ZIP I/O is a first-class ARCH** — **`ARCH-CLN_ZIP_ZIP_IO_GO`** documents raw compressed byte preservation before **`spine-prune-replace`** RED tests (Go `archive/zip` default recompression is a parity risk).
3. **Metric alignment** — Go tests use `// metric: <name>` where `<name>` is the Ruby `def test_<name>` suffix only (no `test_` prefix), paired with `Test` + CamelCase (`parse_cli_requires_excludes` → `TestParseCliRequiresExcludes`).
4. **Wave A (build)** — add all `*_GO` ARCH/IMPL; extend REQ criteria with `criterion_id` only where missing; **do not** bulk-rename unsuffixed Ruby tokens in the same slice as Go scaffold.
5. **Wave B (optional LEAP)** — rename layout ARCH/IMPL → `*_RUBY`; split [`ARCH-CLN_ZIP_LIBRARY_LAYOUT`](../../architecture-decisions/ARCH-CLN_ZIP_LIBRARY_LAYOUT.yaml) into behavioral + `_RUBY` + `_GO`; queue in `leap-proposals/` if sponsor wants atomic rename.
6. **Library parity** — Go exported API lives in `go/clnzip` (package name `clnzip`); mirrors Ruby embedder surface from [`REQ-CLN_ZIP_LIBRARY_API`](../../requirements/REQ-CLN_ZIP_LIBRARY_API.yaml) (classifier, plan, pruner hooks), not Ruby top-level aliases.
7. **Harness independence** — no single test binary spanning Ruby+Go; parity via Class A metrics + optional Class C `testdata/` bytes.
8. **Ruby spine frozen** — Go work must not weaken existing green tests except mechanical fixture path adoption.

## Refinements (refine-plan pass 2)

9. **Parity surface** — “Full parity” means every **product test method** in `test/*_test.rb` (~55 today) has a Go witness with the same `// metric:` name as the Ruby `def test_*` (minus `test_` prefix → `Test` + CamelCase). REQ `satisfaction_criteria` metrics are the **audit subset**, not the full list.
10. **Go ZIP stack (costly choice)** — stdlib `archive/zip` **recompresses** on write; Ruby uses rubyzip `copy_raw_entry`. **Default at build:** add **`github.com/yeka/zip`** (or successor chosen in `ARCH-CLN_ZIP_ZIP_IO_GO`) to copy local headers + compressed payloads unchanged. Reject stdlib-only pruner unless a Class C byte-identical fixture proves parity.
11. **macOS metadata** — Go spine uses `exec.Command("/bin/cp", "-p", ...)` for template copy where Ruby does, wrapped in `IMPL-CLN_ZIP_MACOS_BOUNDARY_GO`; document in behavioral ARCH that semantics match, not the syscall surface.
12. **Dual harness script** — add `scripts/verify-both.sh` in **go-scaffold** (Ruby battery then `cd go && go test ./...`); cite in `dual-verify-docs`.
13. **Integrated inquiry pairing** — `assurance_profile: baseline-functional` + `research_profile: integrated-agent` satisfies integrated tier pairing at build; Mode B runs **twice** (`test/`, `go/`) before `close_out`.
14. **Umbrella REQ acceptance (draft)** — `REQ-CLN_ZIP_GO_SPINE` satisfies when: (a) dual script exits 0, (b) every row in test-strategy manifest has a green Go test with matching metric comment, (c) `tied_validate_consistency` clean.

## Refinements (refine-plan pass 3)

15. **Import firewall** — `go/cmd/clnzip` and `go/clnzip` may import `internal/clnzip/...` only; no internal package imports another’s tests; cross-package APIs via narrow interfaces (mirror Ruby acyclic require rule).
16. **CLI exit parity (Class B)** — [`REQ-CLN_ZIP_CLI_CONTRACT`](../../requirements/REQ-CLN_ZIP_CLI_CONTRACT.yaml) documents exits **0, 1, 2, 130, 143**; Ruby has **no signal unit tests**. Go implements `signal.Notify` + same exits in `cmd/clnzip`; witness with **one composition test** per exit family (usage=2, failure=1) during **spine-reporter-cli**; 130/143 documented + manual spot-check unless sponsor adds Ruby tests later.
17. **Repo hygiene** — commit `go/go.sum`; add `/go/bin/` to `.gitignore` at **go-scaffold**; `testdata/` is **tracked** (Class C).
18. **`scripts/verify-both.sh` contract** — exit non-zero on first failure; run Ruby files in PLAN verification order; then `(cd go && go test ./...)`; no args; suitable for local + CI macOS job.

### Build-slice dependency (no parallel slices across rows)

```mermaid
flowchart LR
  vocab[polyglot_vocab] --> tied[tied_records_go_spine]
  tied --> zipio[zip_io_arch_pseudocode]
  zipio --> scaffold[go_scaffold]
  scaffold --> classify[spine_classify_plan]
  classify --> prune[spine_prune_replace]
  prune --> reporter[spine_reporter_cli]
  reporter --> lib[spine_library_api]
  lib --> fixtures[testdata_class_c]
  fixtures --> docs[dual_verify_docs]
  docs --> waveb[leap_ruby_suffix_wave_b]
```

### Go token manifest (Wave A)

| Ruby ARCH | Go layout ARCH | Ruby IMPL | Go IMPL |
| --- | --- | --- | --- |
| `ARCH-CLN_ZIP_ARCHIVE_PROBE` | `ARCH-CLN_ZIP_ARCHIVE_PROBE_GO` | `IMPL-CLN_ZIP_ARCHIVE_PROBE_RUBY` | `IMPL-CLN_ZIP_ARCHIVE_PROBE_RUBY_GO` |
| `ARCH-CLN_ZIP_ARGV_PRESCAN` | `ARCH-CLN_ZIP_ARGV_PRESCAN_GO` | `IMPL-CLN_ZIP_ARGV_PRESCAN_RUBY` | `IMPL-CLN_ZIP_ARGV_PRESCAN_GO` |
| `ARCH-CLN_ZIP_GITIGNORE_ENGINE` | `ARCH-CLN_ZIP_GITIGNORE_ENGINE_GO` | `IMPL-CLN_ZIP_GITIGNORE_ENGINE_RUBY` | `IMPL-CLN_ZIP_GITIGNORE_ENGINE_GO` |
| `ARCH-CLN_ZIP_LIBRARY_LAYOUT` | `ARCH-CLN_ZIP_LIBRARY_LAYOUT_GO` | `IMPL-CLN_ZIP_LIBRARY_LOAD_RUBY` | `IMPL-CLN_ZIP_LIBRARY_LOAD_GO` |
| `ARCH-CLN_ZIP_MACOS_BOUNDARY` | `ARCH-CLN_ZIP_MACOS_BOUNDARY_GO` | `IMPL-CLN_ZIP_MACOS_BOUNDARY_RUBY` | `IMPL-CLN_ZIP_MACOS_BOUNDARY_GO` |
| `ARCH-CLN_ZIP_PROCESS_HOOKS` | `ARCH-CLN_ZIP_PROCESS_HOOKS_GO` | `IMPL-CLN_ZIP_PROCESS_HOOKS_RUBY` | `IMPL-CLN_ZIP_PROCESS_HOOKS_GO` |
| `ARCH-CLN_ZIP_PRUNER_PIPELINE` | `ARCH-CLN_ZIP_PRUNER_PIPELINE_GO` | `IMPL-CLN_ZIP_PRUNER_PIPELINE_RUBY` | `IMPL-CLN_ZIP_PRUNER_PIPELINE_GO` |
| `ARCH-CLN_ZIP_REPORTER` | `ARCH-CLN_ZIP_REPORTER_GO` | `IMPL-CLN_ZIP_REPORTER_RUBY` | `IMPL-CLN_ZIP_REPORTER_GO` |
| — | **`ARCH-CLN_ZIP_ZIP_IO_GO`** | — | (covered by pruner + boundary IMPL Go) |
| (via classifier) | — | `IMPL-CLN_ZIP_ENTRY_CLASSIFIER_RUBY` | `IMPL-CLN_ZIP_ENTRY_CLASSIFIER_GO` |
| (via reporter) | — | `IMPL-CLN_ZIP_COLOR_RUBY`, `IMPL-CLN_ZIP_DRY_RUN_RUBY` | `IMPL-CLN_ZIP_COLOR_GO`, `IMPL-CLN_ZIP_DRY_RUN_GO` |

## Architecture

```mermaid
flowchart TB
  subgraph shared [LanguageIndependent]
    Vocab[tied_project_vocab]
    REQs[REQ_CLN_ZIP_star]
    BehArch[Behavioral_ARCH]
  end
  subgraph rubySpine [Ruby_spine]
    IR[IMPL_star_or_RUBY]
    TR[test]
  end
  subgraph goSpine [Go_spine]
    IG[IMPL_star_GO]
    TG[go_test]
  end
  Vocab --> REQs --> BehArch
  BehArch --> IR --> TR
  BehArch --> IG --> TG
```

### Go package graph (target)

```text
go/
  go.mod
  cmd/clnzip/main.go
  clnzip/          # embedder exports (library load)
  internal/
    clnzip/
      platform/    # macOS boundary, locks, metadata
      gitignore/
      classify/
      plan/
      prune/
      report/
      cli/
```

### TIED tokens (author at build)

| Layer | New / extended |
| --- | --- |
| REQ | **`REQ-CLN_ZIP_GO_SPINE`** (`depends_on` all product REQs below) |
| ARCH | `ARCH-CLN_ZIP_ZIP_IO_GO` + `ARCH-CLN_ZIP_*_GO` per ruby layout token (9 pairs) |
| IMPL | `IMPL-CLN_ZIP_*_GO` with `composed_with` → matching Ruby IMPL |
| Vocab | Materialize [`multi-language-implementation.md`](../../vocab/multi-language-implementation.md), routing row; RECORD Go terms in client glossary only |

**Product REQs in parity scope:** `REQ-CLN_ZIP_CLI_CONTRACT`, `REQ-CLN_ZIP_EXCLUDE_PATTERN_SEMANTICS`, `REQ-CLN_ZIP_GITIGNORE_RULES`, `REQ-CLN_ZIP_HIDE_UNCHANGED`, `REQ-CLN_ZIP_LIBRARY_API`, `REQ-CLN_ZIP_MULTI_TARGET_OPTIONS`, `REQ-CLN_ZIP_OUTPUT_MODES`, `REQ-CLN_ZIP_PRUNE_ENTRIES`, `REQ-CLN_ZIP_REJECT_UNSAFE_INPUT`, `REQ-CLN_ZIP_SAFE_REPLACE`.

## Adversarial inquiry and gates

| Field | Value |
| --- | --- |
| `depth_tier` | `integrated` |
| `gate_policy` | `advisory` |
| `assurance_profile` | `baseline-functional` |
| `research_profile` | `integrated-agent` |
| Rationale | Cross-language parity on ZIP rewrite and CLI contracts; high blast radius if raw-entry semantics drift |

**Counterexamples / falsification targets for tests:**

- Go rewrite changes compression method or sizes while Ruby leaves raw bytes intact.
- Plural argv prescan differs between `parse_cli` Ruby and Go on `--exclude-dirs a -- b.zip`.
- `hide unchanged` skips flock on Go but not Ruby (or inverse).
- JSONL event order or key set differs.
- Gitignore negation under excluded directory diverges.
- Go library exports miss hook `:zip_result` parity.

**Mode B:** one adversarial pass per spine — `test/` and `go/...` (see [`test-strategy.md`](test-strategy.md)).

## Plan execution steps

| Slug | Summary |
| --- | --- |
| **polyglot-vocab** | Refresh install if stub; client `multi-language-implementation.md` + `routing.md` row |
| **tied-records-go-spine** | `REQ-CLN_ZIP_GO_SPINE`, `*_GO` indexes, `semantic-tokens.yaml`, Wave A links |
| **zip-io-arch-pseudocode** | `ARCH-CLN_ZIP_ZIP_IO_GO` + pruner IMPL Go pseudo-code; `pseudocode_validate` |
| **go-scaffold** | `go.mod`, packages, empty `main`, **`scripts/verify-both.sh`** |
| **spine-classify-plan** | gitignore + classifier + rewrite plan (read-only) |
| **spine-prune-replace** | pruner, safe replace, macOS lock, unsafe input |
| **spine-reporter-cli** | reporter, output modes, CLI + multi-target prescan |
| **spine-library-api** | `go/clnzip` exports + process hooks |
| **testdata-class-c** | Shared `testdata/`; wire CITDP + optional Ruby adoption |
| **dual-verify-docs** | README, `docs/PROJECT_OVERVIEW.md`, `tied_verify` manifest, `tied_validate_consistency` |
| **leap-ruby-suffix-wave-b** | (Optional) `_RUBY` renames + behavioral ARCH split |

## Build sequencing (@build-plan)

Strict TDD **[PROC-TIED_DEV_CYCLE]** on **Go spine only** for new code; Ruby stays green. Order matches dependency edges in § Go package graph.

## Optional adjuncts

- **Jev plan-skills:** skipped (no credential/MCP enrollment change in scope).
- **Plan process tools (DAE/BBCE):** skipped; no BBCE slice declared.

## Risks

| Risk | Mitigation |
| --- | --- |
| Raw ZIP parity | `ARCH-CLN_ZIP_ZIP_IO_GO` + fixture byte-compare Class C |
| Dual maintenance drift | Shared metrics; `tied_verify` dual manifest; integrated inquiry |
| Token churn | Wave A adds `_GO` only; Wave B optional |
| Go stdlib limitations | Document explicit unsupported cases matching `REQ-CLN_ZIP_REJECT_UNSAFE_INPUT` |

## Out of scope

- Non-macOS Go port
- Removing Ruby CLI
- RubyGems / module proxy publish
- Changing shared REQ semantics per language

## Verification (target battery)

```bash
# Ruby (existing)
ruby test/cln_zip_test.rb
ruby test/output_modes_test.rb
ruby test/hide_unchanged_test.rb
ruby test/multi_target_options_test.rb
ruby test/library_load_test.rb
ruby test/entry_classifier_test.rb
ruby test/rewrite_plan_test.rb
ruby test/process_hooks_test.rb

# Go (after build)
cd go && go test ./...
```

## Appendix: `REQ-CLN_ZIP_GO_SPINE` (author at tied-records)

```yaml
# Index + detail sketch — build via TIED MCP
name: "Go implementation spine"
description: "Active Go implementation spine under go/ with Class A parity to Ruby product tests and shared REQ stack."
depends_on:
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
  - id: S-GO-01
    metric: verify_both_script
    text: "scripts/verify-both.sh exits 0 on macOS"
  - id: S-GO-02
    metric: go_test_all_packages
    text: "go test ./... under go/ passes"
  - id: S-GO-03
    metric: tied_validate_consistency_clean
    text: "Project TIED consistency validation passes after enrollment"
```

## Do next

**`@build-plan`** on `REQ-CLN_ZIP_GO_SPINE` starting **`polyglot-vocab`** and **`tied-records-go-spine`**.