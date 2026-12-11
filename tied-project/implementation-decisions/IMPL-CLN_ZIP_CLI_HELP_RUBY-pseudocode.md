# [IMPL-CLN_ZIP_CLI_HELP_RUBY] [ARCH-CLN_ZIP_REPORTER] [REQ-CLN_ZIP_ARCHIVE_QUERY] — Load help-spec fixture for --help and --examples.

Grammar-Version: v2

## Help spec loading

- [IMPL-CLN_ZIP_CLI_HELP_RUBY] [ARCH-CLN_ZIP_REPORTER] [REQ-CLN_ZIP_ARCHIVE_QUERY] How: read fixtures/cli/help-spec.yaml at runtime from repo-relative path.
procedure LOAD_HELP_SPEC:
  Contract:
    INPUT: repo_root
    OUTPUT: help_spec document
    PRE: fixture file exists in development and test layouts
    POST: success => sections and example ids available to --help and --examples
    EFFECTS: IO
    TERMINATION: total
  READ yaml fixture
  RETURN help_spec

procedure RENDER_HELP_SHORT:
  Contract:
    INPUT: help_spec
    OUTPUT: stdout text
    EFFECTS: IO
  EMIT USAGE, PATTERN SEMANTICS pointer, EXAMPLES pointer per PLAN section order

procedure RENDER_EXAMPLES_CATALOG:
  Contract:
    INPUT: help_spec
    OUTPUT: full categorized examples on stdout
    EFFECTS: IO
  EMIT all categories from fixture