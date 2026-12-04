# IMPL-CLN_ZIP_COLOR_TS

Grammar-Version: v2

// [IMPL-CLN_ZIP_COLOR_TS] [ARCH-CLN_ZIP_REPORTER_TS] [REQ-CLN_ZIP_OUTPUT_MODES] [REQ-CLN_ZIP_TS_IMPL_PSEUDOCODE_BACKFILL] Terminal ANSI helpers and help line flag coloring for TypeScript CLI.

## COLOR_ENABLED

// [IMPL-CLN_ZIP_COLOR_TS] [ARCH-CLN_ZIP_REPORTER_TS] [REQ-CLN_ZIP_OUTPUT_MODES] How: respect noColor flag NO_COLOR env and writer TTY.

INPUT:
  writer Writable
  noColor boolean

OUTPUT:
  boolean

POST:
  false when noColor or NO_COLOR set or non-TTY

EFFECTS:
  pure

## HELP_PAINT_FLAGS

// [IMPL-CLN_ZIP_COLOR_TS] [ARCH-CLN_ZIP_REPORTER_TS] How: split help line; paintCyan on flag tokens.

INPUT:
  line string

OUTPUT:
  string with ANSI sequences

EFFECTS:
  pure