# [IMPL-CLN_ZIP_SELECTION_PIPELINE_GO] [ARCH-CLN_ZIP_SELECTION_PIPELINE] [REQ-CLN_ZIP_ARCHIVE_QUERY] — Go pipeline orchestration matching Ruby modes.

Grammar-Version: v2

## Pipeline (Go)

- [IMPL-CLN_ZIP_SELECTION_PIPELINE_GO] [ARCH-CLN_ZIP_SELECTION_PIPELINE] [REQ-CLN_ZIP_ARCHIVE_QUERY] How: SELECTION_PIPELINE_EVALUATE and RESOLVE_OPERATION_MODE same contracts as Ruby.
procedure SELECTION_PIPELINE_EVALUATE:
  Contract:
    INPUT: args, zip paths
    OUTPUT: exit status and reporter events
    EFFECTS: IO
    TERMINATION: total
  Delegate stages to go/internal/clnzip/selection and cli packages