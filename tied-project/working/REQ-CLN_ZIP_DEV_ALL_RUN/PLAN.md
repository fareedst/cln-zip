# PLAN: `dev-all.sh run` tri-spine CLI fan-out

plan_phase: post-build  
**prompt_type:** build-plan  
**REQ token:** `REQ-CLN_ZIP_DEV_ALL_RUN`  
**Working root:** `tied-project/working/REQ-CLN_ZIP_DEV_ALL_RUN/`  
**Linked Cursor plan:** `.cursor/plans/dev-all_run_subcommand_05b6dc3c.plan.md` (keep conceptually synced; this file is canonical on disk)

## Request (one sentence)

Extend [`scripts/dev-all.sh`](../../../scripts/dev-all.sh) with a **`run`** subcommand that executes one cln-zip argv across the three **implementation spines**, marks each spine’s output clearly, treats empty argv as help on all three, and **refuses mutating runs** unless **`--allow-mutate`**.

## Sponsor resolutions (refine)

| Topic | Resolution | Source |
| --- | --- | --- |
| Surface | **Subcommand** of `dev-all.sh` (not a sibling script) | Sponsor 2026-12-11 |
| Mutating zips | **Refuse** unless harness flag `--allow-mutate` | Sponsor 2026-12-11 |

## Context

| Item | State |
| --- | --- |
| Existing harness | [`scripts/dev-all.sh`](../../../scripts/dev-all.sh) — `build` / `test` / `clean`; `main` currently requires **exactly one** argv |
| Tri-spine verify | [`scripts/verify-spines.sh`](../../../scripts/verify-spines.sh) — tests only; unchanged |
| Product entry points | Ruby `cln-zip.rb`; Go `go/cln-zip-go`; TS `ts/dist/cmd/clnzip/cli.js` (`package.json` bin) |
| Inspect modes | Archive-query flags: `--list` / `--find` / `--dry-run` / `--explain` / `--count` (and help/examples) |

```mermaid
flowchart TD
  inv["dev-all.sh run args"]
  parse[Parse harness flags before dashdash]
  mutate{Mutating argv?}
  allow{allow-mutate?}
  refuse[Exit 2 + message]
  helpMap["Empty product argv → --help"]
  ruby["RUBY banner + ruby cln-zip.rb"]
  goSpine["GO banner + go/cln-zip-go"]
  tsSpine["TS banner + node ts dist cli"]
  summary[Summary exit codes on stderr]
  inv --> parse --> mutate
  mutate -->|yes| allow
  allow -->|no| refuse
  allow -->|yes| helpMap
  mutate -->|no| helpMap
  helpMap --> ruby --> goSpine --> tsSpine --> summary
```

## Locked design

### CLI shape

```bash
./scripts/dev-all.sh run [--allow-mutate] [--] [cln-zip-args...]
./scripts/dev-all.sh run                                    # each spine: --help
./scripts/dev-all.sh run -- --list testdata/archives/mixed-entries.zip
./scripts/dev-all.sh run --allow-mutate -- --exclude-dir node_modules /tmp/copy.zip
```

- Keep `build` / `test` / `clean` behavior unchanged.
- **`main` dispatch change:** `build|test|clean` remain single-token commands; **`run`** consumes the rest of argv (`shift` after recognizing `run`).
- Harness-only flag: `--allow-mutate` — recognized **only before** an optional `--`; stripped before forwarding. Anything after `--` is product argv (including a literal `--allow-mutate`, which product CLIs will reject).
- **Empty product argv** → invoke each spine with `--help` (not the MissingArg path).
- **Spine order:** Ruby → Go → TypeScript.
- **Always run all three** when the mutate gate allows; do not fail-fast mid-fan-out.
- **Banners** on stderr only: `===== RUBY =====`, `===== GO =====`, `===== TYPESCRIPT =====`; then a short `===== SUMMARY =====` with per-spine exit codes. Do **not** line-prefix product stdout/stderr.
- **Aggregate exit:** `0` iff all three exited `0`; else the first non-zero exit code among the three (fallback `1` if somehow unset).
- **Entry points:** `ruby "$ROOT/cln-zip.rb"`; `"$ROOT/go/cln-zip-go"`; `node "$ROOT/ts/dist/cmd/clnzip/cli.js"`.
- **Missing Go binary or TS dist entry:** exit `2` with message to run `./scripts/dev-all.sh build` (no auto-build). Ruby needs no compile artifact.

### Mutate detection (harness)

Forwarded product argv is **safe** (no `--allow-mutate` required) when **any** of:

- empty (mapped to `--help`), or
- contains `-h` / `--help` / `--examples`, or
- contains an inspect / non-write mode flag: `--list` / `--find` / `--dry-run` / `--explain` / `--count`

Otherwise treat as **mutating** → refuse on stderr (exit **2**); **invoke no spine** unless `--allow-mutate` was set.

**Refine note:** `--show-rules` / `--show-unmatched*` / `--summary` are also inspect-oriented in archive-query PLAN, but are **not** on the v1 allowlist (avoid chasing optional flags). Operators can pass `--dry-run` or `--find` alongside them, or use `--allow-mutate` only when intentionally writing. Broaden allowlist via PLAN edit if needed.

## Depth and gates

- **`depth_tier`:** `minimal` (bash harness; no product CLI logic change)
- **`gate_policy`:** `advisory`
- Mode B paths if later raised: `scripts/`, `README.md`

## Adjuncts

- Jev plan-skills: skipped — local bridge unused for this harness REQ
- Plan process tools: skipped — no DAE/BBCE compose required
- CSR four-phase checklist: skipped — observational only; no representation edits authorized
- Assume-and-document: applied (Documented defaults)

## Documented defaults

| decision | default_chosen | rationale | alternate_path | psi_label | reversibility |
| --- | --- | --- | --- | --- | --- |
| Subcommand name | `run` | Short; distinct from `test`/`build` | PLAN edit before build | Defaulted | reversible |
| Empty argv | Forward `--help` | Explicit help on stdout | PLAN → forward empty argv | Defaulted | reversible |
| Missing binaries | Refuse + point to `build` | Predictable operator step | PLAN → auto-`build` | Defaulted | reversible |
| Aggregate exit | Run all three; nonzero if any fail | Full comparison for validation | PLAN → fail-fast | Defaulted | reversible |
| Mutate allowlist | help/examples + list/find/dry-run/explain/count | Core inspect/safety envelope | PLAN → add show-* flags | Assumed | reversible |
| Banner stream | stderr | Keeps product stdout clean for piping/diff | PLAN → stdout banners | Defaulted | reversible |
| Token names | `REQ`/`ARCH`/`IMPL-CLN_ZIP_DEV_ALL_RUN` | Single harness feature; no language suffixes | LEAP rename | Defaulted | reversible |

## TIED enrollment (at `@build-plan`)

- Mint project YAML: `REQ-CLN_ZIP_DEV_ALL_RUN`, `ARCH-CLN_ZIP_DEV_ALL_RUN`, `IMPL-CLN_ZIP_DEV_ALL_RUN` (thin; IMPL essence_pseudocode for `cmd_run` mutate gate + fan-out).
- Vocab: term **dev-all run** / **tri-spine CLI fan-out** recorded in [`tied-project/vocab/multi-language-implementation.md`](../../vocab/multi-language-implementation.md) (refine pass).
- README: Developer harness bullet for `run`, empty→help, `--allow-mutate`, inspect allowlist.

## Out of scope

- Changing product CLI parsers or `fixtures/cli/help-spec.yaml`
- Auto-diffing spine outputs
- Extending `verify-spines.sh`
- Auto-build inside `run`
- Committed automated shell test file (manual S-01–S-08 unless sponsor asks later)

## Success criteria

| ID | Criterion |
| --- | --- |
| SC-RUN-01 | `dev-all.sh run` with no product args prints three labeled help menus and exits 0 when artifacts exist |
| SC-RUN-02 | Safe inspect argv (e.g. `--list` on Class C zip) runs all three spines with banners |
| SC-RUN-03 | Mutating argv without `--allow-mutate` exits 2 and invokes no spine |
| SC-RUN-04 | `--allow-mutate` forwards mutating argv; all three run (operator uses a zip **copy**) |
| SC-RUN-05 | Missing `go/cln-zip-go` or TS dist entry exits 2 with build hint |
| SC-RUN-06 | `build` / `test` / `clean` still behave as today |

## Implementation steps (`@build-plan`)

1. **tied-records** — Mint REQ/ARCH/IMPL via tied-yaml; IMPL pseudocode for mutate gate + fan-out; `tied_validate_consistency`.
2. **cmd-run** — Extend `usage()` + `main` in `scripts/dev-all.sh`; implement `cmd_run`.
3. **readme** — Document `run` under Developer harness.
4. **prove** — Execute test-strategy S-01–S-08; capture notes under `evidence/` as needed.

## Costly choices

None remaining — surface and mutate gate locked by sponsor.
