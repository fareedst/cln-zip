# [IMPL-CLN_ZIP_CLI_HELP_TS] [ARCH-CLN_ZIP_HELP_FULL_CATALOG] [REQ-CLN_ZIP_HELP_FULL_CATALOG] [REQ-CLN_ZIP_ARCHIVE_QUERY]

Grammar-Version: v2

// [IMPL-CLN_ZIP_CLI_HELP_TS] [ARCH-CLN_ZIP_HELP_FULL_CATALOG] [REQ-CLN_ZIP_HELP_FULL_CATALOG] How: --help uses expanded helpBody; --examples loads packaged help-spec.yaml next to helpspec.js.

## WRITE_HELP_FULL

// [IMPL-CLN_ZIP_CLI_HELP_TS] [ARCH-CLN_ZIP_HELP_FULL_CATALOG] [REQ-CLN_ZIP_HELP_FULL_CATALOG] How: always emit helpBody full catalog on --help; do not prefer short help-spec for --help.

INPUT:
  w: Writable
  jsonl, noColor: boolean

OUTPUT:
  full catalog on w

PRE:
  helpBody lists OptionParser-aligned flags

POST:
  --help is not short USAGE-only

EFFECTS:
  IO

TERMINATION:
  total

## PACKAGE_HELP_SPEC

// [IMPL-CLN_ZIP_CLI_HELP_TS] [REQ-CLN_ZIP_ARCHIVE_QUERY] How: npm build copies src/internal/cli/help-spec.yaml to dist/internal/cli/ for --examples and embed tests.

INPUT:
  src help-spec.yaml

OUTPUT:
  dist/internal/cli/help-spec.yaml present after build

EFFECTS:
  filesystem copy

TERMINATION:
  total
