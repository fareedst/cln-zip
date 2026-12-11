# [IMPL-CLN_ZIP_CLI_HELP_TS] [ARCH-CLN_ZIP_REPORTER] [REQ-CLN_ZIP_ARCHIVE_QUERY] — TS help-spec import or generated module from fixture.

Grammar-Version: v2

## Help spec (TS)

- [IMPL-CLN_ZIP_CLI_HELP_TS] [ARCH-CLN_ZIP_REPORTER] [REQ-CLN_ZIP_ARCHIVE_QUERY] How: import YAML or generated help-spec.ts; staleness test vs fixture hash.
procedure LOAD_HELP_SPEC:
  Contract:
    INPUT: module or yaml import
    OUTPUT: help spec object
    EFFECTS: pure