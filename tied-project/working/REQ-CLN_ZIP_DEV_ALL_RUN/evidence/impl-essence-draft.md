# IMPL-CLN_ZIP_DEV_ALL_RUN

Grammar-Version: v2

// [IMPL-CLN_ZIP_DEV_ALL_RUN] [ARCH-CLN_ZIP_DEV_ALL_RUN] [REQ-CLN_ZIP_DEV_ALL_RUN] How: bash `cmd_run` fans one product argv to three spines with mutate gate and labeled stderr banners.

## CMD_RUN

// [IMPL-CLN_ZIP_DEV_ALL_RUN] [ARCH-CLN_ZIP_DEV_ALL_RUN] [REQ-CLN_ZIP_DEV_ALL_RUN] How: parse harness flags, refuse mutating argv unless allow-mutate, map empty to --help, invoke Ruby then Go then TypeScript, summarize exits.

INPUT:
  argv_after_run: list of strings (harness flags and optional product argv)
  ROOT: absolute repo root
  allow_mutate: boolean (default false)
  product_argv: list of strings

OUTPUT:
  process_exit: integer (0 iff all spines exit 0; else first non-zero; fallback 1)
  stderr banners and SUMMARY
  each spine stdout/stderr unmodified

PRE:
  scripts/dev-all.sh invoked as `run` subcommand
  Go binary and TS dist entry exist, else exit 2 with build hint before any spine

POST:
  if mutate refused: no spine process started; exit 2
  else all three spines invoked in order Ruby, Go, TypeScript
  SUMMARY lists per-spine exit codes on stderr

EFFECTS:
  may rewrite zip files when allow_mutate and product argv mutates archives
  otherwise inspect/help only

FAILURE_MODES:
  missing_go_or_ts_artifact → exit 2
  mutating_without_allow → exit 2, no invocation
  spine_nonzero → aggregate first non-zero after all three run

DATA_TRANSITION:
  product_argv empty → product_argv becomes ["--help"]
  --allow-mutate before optional -- is stripped from product_argv

TERMINATION:
  always exits after SUMMARY when fan-out runs; may_diverge false

## IS_SAFE_ARGV

// [IMPL-CLN_ZIP_DEV_ALL_RUN] How: safe if empty or contains help/examples or inspect flags list/find/dry-run/explain/count.

INPUT:
  product_argv: list of strings

OUTPUT:
  safe: boolean

PRE:
  product_argv is post-harness-parse (after empty→help mapping for gate? gate uses pre-map empty as safe)

POST:
  safe true when any allowlisted token present or argv empty before help map

EFFECTS:
  none

FAILURE_MODES:
  none
