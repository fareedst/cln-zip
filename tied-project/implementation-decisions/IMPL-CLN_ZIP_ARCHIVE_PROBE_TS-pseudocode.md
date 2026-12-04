# IMPL-CLN_ZIP_ARCHIVE_PROBE_TS

Grammar-Version: v2

// [IMPL-CLN_ZIP_ARCHIVE_PROBE_TS] [ARCH-CLN_ZIP_ARCHIVE_PROBE_TS] [REQ-CLN_ZIP_HIDE_UNCHANGED] [REQ-CLN_ZIP_REJECT_UNSAFE_INPUT] [REQ-CLN_ZIP_TS_IMPL_PSEUDOCODE_BACKFILL] plan/rewrite build probes ZIP safety and partitions kept vs removed before rewrite.

## BUILD_REWRITE_PLAN

// [IMPL-CLN_ZIP_ARCHIVE_PROBE_TS] [ARCH-CLN_ZIP_ARCHIVE_PROBE_TS] [REQ-CLN_ZIP_HIDE_UNCHANGED] How: lstat source; readZipMetadata; classifier.prune per name; changed false when removed count zero.

INPUT:
  sourcePath string
  classifier Pruner interface

PRE:
  sourcePath not symlink; regular file

OUTPUT:
  Promise PlanResult

POST:
  changed false means removed zero kept total entries; changed true means removedNames list

EFFECTS:
  Async: metadata read only until rewrite slice

FAILURE_MODES:
  symlink -> SafetyError symbolic links are not rewritten
  not file -> SafetyError not a regular file
  NUL in name -> SafetyError
  encrypted entry -> SafetyError encrypted ZIP entries are not rewritten

DATA_TRANSITION:
  entries partitioned into kept and removed arrays

TERMINATION:
  total over ZIP entry names