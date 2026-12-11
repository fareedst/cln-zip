# [IMPL-CLN_ZIP_SELECTION_PIPELINE_RUBY] [ARCH-CLN_ZIP_SELECTION_PIPELINE] [REQ-CLN_ZIP_ARCHIVE_QUERY] — Orchestrate discover through verify for CLI and batch runs.

Grammar-Version: v2

## SelectionPipeline.evaluate

- [IMPL-CLN_ZIP_SELECTION_PIPELINE_RUBY] [ARCH-CLN_ZIP_SELECTION_PIPELINE] [REQ-CLN_ZIP_ARCHIVE_QUERY] How: single code path for inspect and write; execute gated by mode and safety envelope.
procedure SELECTION_PIPELINE_EVALUATE:
  Contract:
    INPUT: argv_options, zip_paths[], reporter
    OUTPUT: batch_result
    PRE: stdin consumers at most one; apply conflicts with inspect-only flags => usage error
    POST: success => find and dry-run enumerate identical prune sets per archive
    FAILURE_MODES: usage_error, prune_failure, signal_exit
    EFFECTS: IO
    TERMINATION: total
  STAGE discover: resolve paths from positional, --zips, --zips-from, --zips-stdin
  STAGE select+protect: CALL EVALUATE_PRUNE_SET per archive
  STAGE inspect: reporter emits list/find/count/summary per PLAN; --explain adds rule_id on prune-set lines only
  IF write_mode_authorized AND safety_apply_ok AND max_remove_ok
    STAGE execute: pruner rewrite in place or output-dir with optional backup
    IF verify THEN STAGE verify: reopened names equal kept set
  ELSE IF inspect_only
    SKIP execute
  RETURN batch_result

## Mode resolution

- [IMPL-CLN_ZIP_SELECTION_PIPELINE_RUBY] [ARCH-CLN_ZIP_SELECTION_PIPELINE] [REQ-CLN_ZIP_ARCHIVE_QUERY] How: classify list, find, dry-run, write per PLAN operation modes table.
procedure RESOLVE_OPERATION_MODE:
  Contract:
    INPUT: flags
    OUTPUT: mode enum
    POST: success => list never requires exclude rules; other modes require exclude source unless --show-unmatched only
    EFFECTS: pure
  RETURN mode