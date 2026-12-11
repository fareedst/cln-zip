# Test strategy: `REQ-CLN_ZIP_HELP_FULL_CATALOG`

**Scope:** `--help` full flag catalog parity across Ruby/Go/TS; `--examples` regression. No product parser changes.

## Required flag tokens

Minimum set (all must appear in each spine’s `--help` stdout):

```
--list --find --count --explain --apply --exclude-path --keep-path
--exclude-dir --exclude-file --git-mode --dry-run --jsonl --examples
```

And either `--help` or `-h` documented in the catalog text.

Extended set (also required for SC-HELP-01..03):

```
--output-dir --config --max-remove --fail-on-no-match --fail-fast
--invert-match --match-all --regex --ignore-case --min-size --max-size
--quiet --verbose --format --zips-stdin --gitignore --gitignore-stdin
--keep-dir --keep-file --no-color --show-unchanged
```

## Proof boundaries

| Check | Method | Pass criterion |
| --- | --- | --- |
| S-01 Ruby | `ruby cln-zip.rb --help` | All required tokens present; body is not short USAGE-only (must include Options / flag lines) |
| S-02 Go | `./go/cln-zip-go --help` (after build) | Same tokens |
| S-03 TS | `cd ts && npm run build && node dist/cmd/clnzip/cli.js --help` | Same tokens; `dist/internal/cli/help-spec.yaml` exists |
| S-04 examples | each spine `--examples` | Exit 0; categorized example lines |
| S-05 embed | existing Go/TS help_spec tests via verify-spines | Green |
| S-06 harness | `./scripts/dev-all.sh run` | Three banners; each output contains `--list` |

## Environment

macOS; Ruby 3.3+; Go 1.22+; Node 20+.

## Security

Help-only; no archive mutation in these checks.
