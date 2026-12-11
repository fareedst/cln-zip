# [IMPL-CLN_ZIP_CLI_HELP_RUBY] [ARCH-CLN_ZIP_HELP_FULL_CATALOG] [REQ-CLN_ZIP_HELP_FULL_CATALOG] [REQ-CLN_ZIP_ARCHIVE_QUERY]

Grammar-Version: v2

// [IMPL-CLN_ZIP_CLI_HELP_RUBY] [ARCH-CLN_ZIP_HELP_FULL_CATALOG] [REQ-CLN_ZIP_HELP_FULL_CATALOG] How: --help emits OptionParser full catalog; --examples loads help-spec fixture.

## RENDER_HELP_FULL

// [IMPL-CLN_ZIP_CLI_HELP_RUBY] [ARCH-CLN_ZIP_HELP_FULL_CATALOG] [REQ-CLN_ZIP_HELP_FULL_CATALOG] How: OptionParser.help plus plural-options note; not short help-spec.

INPUT:
  io: writable
  options: CLI options hash

OUTPUT:
  full flag catalog text on io

PRE:
  build_option_parser defines all archive-query and legacy flags

POST:
  catalog includes --list --find --keep-path --examples and plural note

EFFECTS:
  IO write

FAILURE_MODES:
  none for help path

TERMINATION:
  total

procedure RENDER_HELP_FULL:
  text = OptionParser.help from build_option_parser
  APPEND plural options note for --exclude-dirs --exclude-files --gitignore-files --zips
  optionally colorize
  WRITE text to io

## RENDER_EXAMPLES_CATALOG

// [IMPL-CLN_ZIP_CLI_HELP_RUBY] [REQ-CLN_ZIP_ARCHIVE_QUERY] How: help-spec examples only.

INPUT:
  help_spec from fixtures/cli/help-spec.yaml

OUTPUT:
  categorized examples on stdout

EFFECTS:
  IO

TERMINATION:
  total
