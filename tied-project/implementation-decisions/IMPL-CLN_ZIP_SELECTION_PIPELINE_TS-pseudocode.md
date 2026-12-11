# [IMPL-CLN_ZIP_SELECTION_PIPELINE_TS] [ARCH-CLN_ZIP_SELECTION_PIPELINE] [REQ-CLN_ZIP_ARCHIVE_QUERY] — TypeScript pipeline orchestration.

Grammar-Version: v2

## Pipeline (TS)

- [IMPL-CLN_ZIP_SELECTION_PIPELINE_TS] [ARCH-CLN_ZIP_SELECTION_PIPELINE] [REQ-CLN_ZIP_ARCHIVE_QUERY] How: evaluate pipeline stages in ts internal cli + selection modules.
procedure SELECTION_PIPELINE_EVALUATE:
  Contract:
    INPUT: options, zip paths, reporter
    OUTPUT: batch result
    EFFECTS: IO