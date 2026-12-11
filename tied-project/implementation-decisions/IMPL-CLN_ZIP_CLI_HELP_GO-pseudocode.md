# [IMPL-CLN_ZIP_CLI_HELP_GO] [ARCH-CLN_ZIP_HELP_FULL_CATALOG] [REQ-CLN_ZIP_HELP_FULL_CATALOG] [REQ-CLN_ZIP_ARCHIVE_QUERY]

Grammar-Version: v2

// [IMPL-CLN_ZIP_CLI_HELP_GO] [ARCH-CLN_ZIP_HELP_FULL_CATALOG] [REQ-CLN_ZIP_HELP_FULL_CATALOG] How: --help uses WriteHelp full helpBody; --examples uses embedded help-spec.

## WRITE_HELP_FULL

// [IMPL-CLN_ZIP_CLI_HELP_GO] [ARCH-CLN_ZIP_HELP_FULL_CATALOG] [REQ-CLN_ZIP_HELP_FULL_CATALOG] How: helpBody lists OptionParser-aligned flags; cfg.Help calls WriteHelp not WriteShortHelp.

INPUT:
  w: io.Writer
  jsonl, noColor: bool

OUTPUT:
  full catalog on w

PRE:
  helpBody includes archive-query and legacy flags plus plural section

POST:
  --help path does not emit short USAGE-only text

EFFECTS:
  IO

TERMINATION:
  total

## WRITE_EXAMPLES

// [IMPL-CLN_ZIP_CLI_HELP_GO] [REQ-CLN_ZIP_ARCHIVE_QUERY] How: go:embed help-spec.yaml examples catalog.

INPUT:
  embedded help-spec

OUTPUT:
  categorized examples

EFFECTS:
  IO
