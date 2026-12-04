# PLAN: multi-language dev harness (`dev-all.sh`)

plan_phase: post-build

**Track:** Non-TIED — `tied-project/non-tied-plans/cln-zip-dev-all-script/`  
**Linked Cursor plan:** `.cursor/plans/dev-all_bash_harness_46f32e9b.plan.md` (keep in sync conceptually; this file is canonical on disk).

## Request (one sentence)

Add **`scripts/dev-all.sh`** with subcommands **`build`**, **`test`**, and **`clean`** that cover the Ruby, Go, and TypeScript implementation spines in this repository.

## Sponsor resolutions (refine pass)

| Open topic | Resolution | Source |
| --- | --- | --- |
| Script location | **`scripts/dev-all.sh`** `{build\|test\|clean}` | Sponsor choice 2026-12-03 |
| `clean` scope | **Artifacts only** — not `ts/node_modules/` | Sponsor choice 2026-12-03 |
| Extend `verify-spines.sh` vs new script | **New script**; `verify-spines.sh` unchanged; `test` delegates to it | Prior plan + sponsor script-name choice |

## Context

| Item | State |
| --- | --- |
| Test harness today | [`scripts/verify-spines.sh`](../../../scripts/verify-spines.sh) — Ruby `test/*_test.rb`, `(cd go && go test ./...)`, `(cd ts && npm test)` |
| Alias | [`scripts/verify-both.sh`](../../../scripts/verify-both.sh) → `verify-spines.sh` (**keep**; REQ `REQ-CLN_ZIP_GO_SPINE` names `verify-both.sh`) |
| Build today | Go: `go build -o cln-zip-go ./cmd/clnzip` ([`README.md`](../../../README.md)); TS: `npm run build`; Ruby: interpreted |
| Repo artifacts | [`.gitignore`](../../../.gitignore): `/go/bin/`, `/ts/dist/`; `go/cln-zip-go` **untracked**; `ts/tsconfig.tsbuildinfo` **tracked** in git |

```mermaid
flowchart LR
  devAll[scripts/dev-all.sh]
  build[build]
  test[test]
  clean[clean]
  ruby[Ruby syntax]
  goBuild[go build]
  tsBuild[npm run build]
  verify[verify-spines.sh]
  rmArtifacts[rm dist tsbuildinfo binary]
  devAll --> build --> ruby
  devAll --> build --> goBuild
  devAll --> build --> tsBuild
  devAll --> test --> verify
  devAll --> clean --> rmArtifacts
```

## Design decisions (locked)

| Topic | Decision |
| --- | --- |
| `test` | **`exec "$ROOT/scripts/verify-spines.sh"`** — single source of truth for tri-spine tests |
| `clean` | Remove `ts/dist/`, `ts/tsconfig.tsbuildinfo`, `go/cln-zip-go`, `go/bin/` only |
| Ruby `build` | `ruby -c` on `cln-zip.rb` and `lib/cln_zip/**/*.rb` (`find`); no `gem install` in script |
| Ruby `clean` | No filesystem changes; `DEBUG:` line that Ruby uses OS temp dirs |
| TS `build` | If `ts/node_modules` missing → `npm install`, then `npm run build` (not `npm ci` by default) |
| Go `build` | `go build -o cln-zip-go ./cmd/clnzip` and `go build ./...` from `go/` |
| Shell style | `set -euo pipefail`, `ROOT=…`, `DEBUG:`/`TRACE:` logs, `case` dispatch, usage exit **2** |

### Refine note: `tsconfig.tsbuildinfo`

`clean` deletes the working copy of **`ts/tsconfig.tsbuildinfo`** because it is a `tsc -b` artifact. The file is **git-tracked**, so after `clean` the tree may show a deletion until **`build`** regenerates it. **Do not** add `tsbuildinfo` to `.gitignore` in this slice unless the sponsor later untracks the file.

### Refine note: `.gitignore`

Add **`/go/cln-zip-go`** in build (untracked binary). No other `.gitignore` changes required for scope.

## Implementation steps (`@non-tied-build`)

1. **Create** [`scripts/dev-all.sh`](../../../scripts/dev-all.sh) (`chmod +x`):
   - `usage()` for missing/unknown subcommand.
   - **`cmd_build`**: spine banners; Ruby syntax `find`; Go builds; TS install-if-needed + build.
   - **`cmd_test`**: `exec` `verify-spines.sh`.
   - **`cmd_clean`**: fixed-path `rm` only; Ruby DEBUG skip.

2. **README** (small): under **Tests**, **Developer harness** — `scripts/dev-all.sh build|test|clean`; `test` ≡ `verify-spines.sh`.

3. **`.gitignore`**: one line `/go/cln-zip-go`.

4. **Verify** per [`test-strategy.md`](test-strategy.md) (S-01–S-06).

## Out of scope

- Editing `verify-spines.sh` ordering or REQ-linked script names.
- CI, `npm ci`, gem/bundler automation.
- Class C fixture build (`scripts/build-testdata-archives.rb`).

## Handoff

**Do next:** `@non-tied-close` for scoped commit (build complete; S-01–S-06 green 2026-12-03).