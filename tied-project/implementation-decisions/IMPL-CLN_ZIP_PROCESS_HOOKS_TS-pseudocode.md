# IMPL-CLN_ZIP_PROCESS_HOOKS_TS

Grammar-Version: v2

// [IMPL-CLN_ZIP_PROCESS_HOOKS_TS] [ARCH-CLN_ZIP_PROCESS_HOOKS_TS] [REQ-CLN_ZIP_LIBRARY_API] [REQ-CLN_ZIP_TS_IMPL_PSEUDOCODE_BACKFILL] onEvent callback surfaces ProcessEvent stream matching Go hook parity.

## EMIT_PROCESS_EVENT

// [IMPL-CLN_ZIP_PROCESS_HOOKS_TS] [ARCH-CLN_ZIP_PROCESS_HOOKS_TS] [REQ-CLN_ZIP_LIBRARY_API] How: ZipTreePruner emit calls optional onEvent with typed payload.

INPUT:
  event ProcessEvent

PRE:
  onEvent registered on pruner config

OUTPUT:
  void

POST:
  event types include entry_removed zip_result error run_summary with dryRun flag

EFFECTS:
  synchronous callback invocation

FAILURE_MODES:
  caller callback throw propagates to prune caller

DATA_TRANSITION:
  event fan-out from reporter paths and error paths