# [IMPL-CLN_ZIP_CLI_HELP_GO] [ARCH-CLN_ZIP_REPORTER] [REQ-CLN_ZIP_ARCHIVE_QUERY] — go:embed help-spec copy from fixture.

Grammar-Version: v2

## Help embed (Go)

- [IMPL-CLN_ZIP_CLI_HELP_GO] [ARCH-CLN_ZIP_REPORTER] [REQ-CLN_ZIP_ARCHIVE_QUERY] How: embed fixtures/cli/help-spec.yaml; test compares example ids to fixture.
procedure LOAD_HELP_SPEC:
  Contract:
    INPUT: embedded bytes
    OUTPUT: parsed help spec
    EFFECTS: pure
  PARSE yaml from go:embed