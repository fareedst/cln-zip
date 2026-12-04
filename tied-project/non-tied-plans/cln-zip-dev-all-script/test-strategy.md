# Test strategy: `scripts/dev-all.sh`

**Scope:** Validate the new dev harness script; no new product unit tests in Ruby/Go/TS.

## Proof boundaries

| Check | Method | Pass criterion |
| --- | --- | --- |
| S-01 Script shell | `bash -n scripts/dev-all.sh`; `shellcheck -x scripts/dev-all.sh` if installed | No syntax/shellcheck errors |
| S-02 Usage | `./scripts/dev-all.sh` and `./scripts/dev-all.sh foo` | Non-zero exit; usage on stderr |
| S-03 Build | `./scripts/dev-all.sh build` | Exit 0; `go/cln-zip-go` present; `ts/dist/cmd/clnzip/cli.js` present |
| S-04 Test | `./scripts/dev-all.sh test` | Exit 0; same outcome as `./scripts/verify-spines.sh` |
| S-05 Clean cycle | `build` → `clean` → `build` | Artifacts removed between steps; second build exits 0 |
| S-06 Regression | `./scripts/verify-spines.sh` without using `dev-all` first | Exit 0 |

## Environment

- macOS (product target); Ruby 3.3+ with gems per [`README.md`](../../../README.md).
- Go 1.22+; Node 20+ for `ts/`.

## Security

`clean` deletes only fixed paths under repo root (no `find`/`rm` over `testdata/` or `$HOME`).

## Post-clean git hygiene (informational)

After **S-05**, `git status` may show **`ts/tsconfig.tsbuildinfo` deleted** until rebuild — expected while that file remains tracked.