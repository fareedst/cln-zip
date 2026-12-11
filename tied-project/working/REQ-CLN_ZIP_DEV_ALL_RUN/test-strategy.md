# Test strategy: `REQ-CLN_ZIP_DEV_ALL_RUN` (`dev-all.sh run`)

**Scope:** Validate the `run` subcommand on the existing harness script. No new product unit tests in Ruby/Go/TS. No RED product files in plan mode.

## Proof boundaries

| Check | Method | Pass criterion |
| --- | --- | --- |
| S-01 Script shell | `bash -n scripts/dev-all.sh`; `shellcheck -x scripts/dev-all.sh` if installed | No syntax/shellcheck errors |
| S-02 Usage | `./scripts/dev-all.sh` (no args); `./scripts/dev-all.sh foo`; usage text | Non-zero exit; usage lists `run` alongside `build\|test\|clean` |
| S-03 Empty help | `./scripts/dev-all.sh build` then `./scripts/dev-all.sh run` | Three stderr banners (RUBY/GO/TYPESCRIPT); each spine help; process exit **0** |
| S-04 Safe inspect | `./scripts/dev-all.sh run -- --list testdata/archives/mixed-entries.zip` | Three labeled runs; exit **0** |
| S-05 Mutate refuse | `./scripts/dev-all.sh run -- --exclude-dir node_modules testdata/archives/mixed-entries.zip` | Exit **2**; no spine banners / no binary invocation |
| S-06 Allow-mutate | Copy zip to OS temp; `run --allow-mutate -- --exclude-dir node_modules "$COPY"` | Three runs complete; summary shows exits (destructive OK on copy only) |
| S-07 Missing binary | Temporarily rename `go/cln-zip-go` (or ensure absent after clean of Go artifact only) | Exit **2**; message mentions `dev-all.sh build` |
| S-08 Regression | `./scripts/dev-all.sh build`; `./scripts/dev-all.sh test` (or `verify-spines.sh`); `clean` still works | Unchanged harness commands exit as before |

## Environment

- macOS (product target); Ruby 3.3+; Go 1.22+; Node 20+ for `ts/`.
- Prefer repo-root cwd for relative `testdata/` paths.

## Security

- Default path refuses in-place rewrite across three spines.
- S-06 must use a **copy** under OS temp, never mutate committed `testdata/archives/*.zip`.
- `clean` / `run` must not `rm` under `testdata/` or `$HOME` beyond the fixed clean paths already in `dev-all.sh`.

## Mapping to success criteria

| SC | Checks |
| --- | --- |
| SC-RUN-01 | S-03 |
| SC-RUN-02 | S-04 |
| SC-RUN-03 | S-05 |
| SC-RUN-04 | S-06 |
| SC-RUN-05 | S-07 |
| SC-RUN-06 | S-08 |
