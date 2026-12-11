---
handoff_kind: session
request_token: REQ-CLN_ZIP_HELP_FULL_CATALOG
prompt_type: build-plan
plan_phase: post-build
date: 2026-12-11
---

# Session handoff: REQ-CLN_ZIP_HELP_FULL_CATALOG

## Plan spine

- **PLAN:** [`../PLAN.md`](../PLAN.md) · **`plan_phase: post-build`**
- **Depth:** `minimal` · **`gate_policy: advisory`**

## Authoritative refs

- Tracker: `tied-project/working/REQ-CLN_ZIP_HELP_FULL_CATALOG/tracker.yaml`
- CITDP: `tied-project/citdp/CITDP-REQ-CLN_ZIP_HELP_FULL_CATALOG.yaml`
- Verification gate: `gates/verification-2026-12-11T17-36-40-121Z.json`
- Manifest: `evidence/verification-evidence-manifest.v1.json`
- Phase handoff: `evidence/phase-handoff-build-plan.md`
- Prove: `evidence/prove-s01-s06.txt`, `evidence/prove-s05-verify-spines.txt`, `evidence/quality-manifest/prove-green.stdout.txt`

## Plan execution steps

**Last updated:** 2026-12-11 · **prompt_type:** build-plan · **PLAN:** ../PLAN.md

### Required

- [x] **tied-records** — Mint REQ/ARCH; LEAP IMPL-CLN_ZIP_CLI_HELP_*
- [x] **ruby-help** — Full OptionParser on `--help` + plural note (+ usage-error path)
- [x] **go-help** — Expand helpBody; Help → WriteHelp
- [x] **ts-help** — Expand helpBody; build copies help-spec.yaml
- [x] **prove** — S-01..S-06 + verify-spines

### Optional

- [ ] **help-spec-options-section** — Future single-source YAML catalog (out of scope v1)

### Recommendations

- Prefer flag-presence checks over golden byte files.
- Costly choices: none open.

### Changelog (this REQ)

- 2026-12-11 **build-plan:** Full catalog on Ruby/Go/TS; TS dist packages help-spec; Ruby usage errors use same catalog; `help_spec.rb` requires Pathname; S-01..S-06 green; verification gate allowed; tied_verify promoted REQ + CLI_HELP IMPLs; CITDP persisted. Adjuncts: Jev/process/CSR skipped; assume-and-document applied; program_register N/A.
- 2026-12-11 **refine-plan:** Bootstrapped working folder; locked TS `cp` packaging; LEAP existing CLI_HELP IMPLs; vocab RECORD **full help catalog**.
- 2026-12-11 **add-feature:** Cursor plan authored (`full_help_flag_catalog`).

## Finished this session

- Full `--help` catalogs on Ruby, Go, TypeScript
- `ts/package.json` `build` copies `help-spec.yaml` into `dist/internal/cli/`
- Tokens: `REQ-CLN_ZIP_HELP_FULL_CATALOG`, `ARCH-CLN_ZIP_HELP_FULL_CATALOG`; LEAP `IMPL-CLN_ZIP_CLI_HELP_{RUBY,GO,TS}`

## Completion signals

- **Machine close-out:** not_run — verification gate `allowed: true` (phase verification); envelope/`fail_on_error_gaps` deferred to `@close-out`
- **Process contract:** partial — prove + verification manifest present; close-out sync / dual-write deferred
- **Adherence ledger:** not_run — deferred to `@close-out`
- **Workspace cleanliness (scoped REQ):** partial — build artifacts ready; commit/hygiene in `@close-out`

## Do next

1. Optional **`@close-out`**
2. Do not re-`@build-plan` unless scope reopens

## Constraints

- No `git push` unless sponsor asks
- Close-out **deferred** after verification-only handoff

## Repeatable verification

```bash
ruby cln-zip.rb --help | rg -n 'list|keep-path|Plural'
./go/cln-zip-go --help | rg -n 'list|keep-path'
cd ts && npm run build && test -f dist/internal/cli/help-spec.yaml && node dist/cmd/clnzip/cli.js --help | rg -n 'list|keep-path'
./scripts/verify-spines.sh
./scripts/dev-all.sh run
```
