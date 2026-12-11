# PLAN: Full `--help` flag catalog (tri-spine)

plan_phase: close-out-complete  
**prompt_type:** close-out (executed)  
**REQ token:** `REQ-CLN_ZIP_HELP_FULL_CATALOG`  
**Working root:** `tied-project/working/REQ-CLN_ZIP_HELP_FULL_CATALOG/`  
**Linked Cursor plan:** `.cursor/plans/full_help_flag_catalog_86dd537b.plan.md`

## Request (one sentence)

Make `--help` on Ruby, Go, and TypeScript print a **full flag catalog** (archive-query + legacy options), matching the completeness of Ruby’s `OptionParser` list—not the short help-spec USAGE block.

## Sponsor resolutions

| Topic | Resolution | Source |
| --- | --- | --- |
| Completeness target | **Full flag catalog** (not “match accidental TS legacy long help”) | Sponsor 2026-12-11 |
| Observed gap | Ruby/Go → short help-spec; TS → legacy `helpBody` because `ts/dist/.../help-spec.yaml` missing after `tsc -b` | Diagnosis |

## Diagnosis

```mermaid
flowchart LR
  helpFlag["--help"]
  rubyPath["Ruby: HelpSpec.render_short"]
  goPath["Go: WriteShortHelp"]
  tsPath["TS: loadHelpSpec ENOENT → helpBody"]
  short["Short USAGE only"]
  longLegacy["Legacy Options without list/find/keep"]
  helpFlag --> rubyPath --> short
  helpFlag --> goPath --> short
  helpFlag --> tsPath --> longLegacy
```

## Locked design

### Behavior

- **`--help` / `-h`:** emit **full catalog** on stdout (exit 0) on all three spines.
- **`--examples`:** unchanged — categorized catalog from [`fixtures/cli/help-spec.yaml`](../../../fixtures/cli/help-spec.yaml) (Go embed / TS packaged copy).
- **Usage/error paths** that print help: emit the **same full catalog** (typically stderr, exit 2).

### Catalog authority

- **Checklist authority:** flags in [`lib/cln_zip/cli.rb`](../../../lib/cln_zip/cli.rb) `build_option_parser`.
- **Go/TS:** expand `helpBody()` in [`go/internal/clnzip/cli/help.go`](../../../go/internal/clnzip/cli/help.go) and [`ts/src/internal/cli/help.ts`](../../../ts/src/internal/cli/help.ts) to the same flag set (aligned one-line descriptions).
- **Plural options:** Go/TS keep a Plural options section; Ruby appends a short separator/note after OptionParser help listing `--exclude-dirs` / `--exclude-files` / `--gitignore-files` / `--zips`.
- **`--help` is not driven by short help-spec sections.**
- Full-catalog YAML in help-spec is **out of scope** for v1; **flag-presence parity** is the contract (not byte-identical text).

### Required flag tokens (minimum parity set)

`--list` `--find` `--count` `--explain` `--apply` `--exclude-path` `--keep-path` `--exclude-dir` `--exclude-file` `--git-mode` `--dry-run` `--jsonl` `--examples` `--help` (or `-h`)

Plus remaining OptionParser flags on Ruby (and mirrored on Go/TS): `--output-dir` `--config` `--max-remove` `--fail-on-no-match` `--fail-fast` `--invert-match` `--match-all` `--regex` `--ignore-case` `--min-size` `--max-size` `--quiet` `--verbose` `--format` `--zips-stdin` `--gitignore` `--gitignore-stdin` `--keep-dir` `--keep-file` `--no-color` `--show-unchanged`.

### Per-spine changes (`@build-plan`)

1. **Ruby** — [`lib/cln_zip/cli.rb`](../../../lib/cln_zip/cli.rb): `--help` always uses OptionParser help via `help_text` (remove short-help branch). Keep `--examples` → `HelpSpec.render_examples`. Add plural-options note after catalog.
2. **Go** — [`run.go`](../../../go/internal/clnzip/cli/run.go): `cfg.Help` → `WriteHelp` (not `WriteShortHelp`). Expand `helpBody()` to full catalog.
3. **TS** — [`help.ts`](../../../ts/src/internal/cli/help.ts) / [`run.ts`](../../../ts/src/internal/cli/run.ts): `--help` always uses expanded `helpBody()`. **Packaging lock:** change `ts/package.json` `build` to `tsc -b && cp src/internal/cli/help-spec.yaml dist/internal/cli/` so `--examples` and embed tests work after build.
4. **TIED** — Mint `REQ-CLN_ZIP_HELP_FULL_CATALOG` + `ARCH-CLN_ZIP_HELP_FULL_CATALOG`. LEAP update existing `IMPL-CLN_ZIP_CLI_HELP_{RUBY,GO,TS}` (no new language IMPL tokens).

### Depth / gates

- **`depth_tier`:** `minimal` · **`gate_policy`:** `advisory`

### Adjuncts

- Jev plan-skills: skipped — unused
- Plan process tools: skipped — unused
- CSR four-phase checklist: skipped — observational only
- Assume-and-document: applied

## Documented defaults

| decision | default_chosen | rationale | alternate_path | psi_label | reversibility |
| --- | --- | --- | --- | --- | --- |
| Catalog authority | Ruby OptionParser flag set | Complete post archive-query | help-spec OPTIONS section later | Defaulted | reversible |
| Short help on `--help` | Removed | Sponsor full catalog | Restore short + pointer | Specified | reversible |
| TS help-spec packaging | `cp` into `dist/internal/cli/` in npm `build` | Fixes ENOENT; keeps path next to helpspec.js | Fixture path walk-up | Defaulted | reversible |
| Byte-identical help | Not required | OptionParser vs string formatting | Golden files later | Defaulted | reversible |
| New IMPL tokens | LEAP existing `CLI_HELP_*` | Already enrolled | Mint `IMPL-…_FULL_CATALOG_*` | Defaulted | reversible |

## Success criteria

| ID | Criterion |
| --- | --- |
| SC-HELP-01 | Ruby `--help` includes minimum + extended flag tokens |
| SC-HELP-02 | Go `--help` includes the same tokens |
| SC-HELP-03 | TS dist CLI `--help` includes the same tokens (not short USAGE-only) |
| SC-HELP-04 | `--examples` works on all three after build |
| SC-HELP-05 | verify-spines + help-spec embed staleness green |
| SC-HELP-06 | `dev-all.sh run` shows three full catalogs with `--list` each |

## Implementation steps (`@build-plan`)

1. **tied-records** — Mint REQ/ARCH; LEAP `IMPL-CLN_ZIP_CLI_HELP_*` pseudocode  
2. **ruby-help** — Full OptionParser on `--help` + plural note  
3. **go-help** — Expand `helpBody`; Help → `WriteHelp`  
4. **ts-help** — Expand `helpBody`; `build` copies help-spec.yaml  
5. **prove** — S-01..S-06 + verify-spines  

## Out of scope

- Auto-generating Go/TS help from Ruby at build time  
- Moving full catalog into `help-spec.yaml`  
- Changing flag semantics / parsers  
- Closing out `REQ-CLN_ZIP_DEV_ALL_RUN`  

## Costly choices

None — catalog target locked by sponsor.
