# IMPL-CLN_ZIP_ENTRY_CLASSIFIER_TS

Grammar-Version: v2

// [IMPL-CLN_ZIP_ENTRY_CLASSIFIER_TS] [ARCH-CLN_ZIP_ARCHIVE_PROBE_TS] [REQ-CLN_ZIP_EXCLUDE_PATTERN_SEMANTICS] [REQ-CLN_ZIP_LIBRARY_API] [REQ-CLN_ZIP_TS_IMPL_PSEUDOCODE_BACKFILL] TypeScript entry classifier mirrors Ruby/Go exclude + gitignore evaluation per ZIP entry name.

## CLASSIFIER_PRUNE

// [IMPL-CLN_ZIP_ENTRY_CLASSIFIER_TS] [ARCH-CLN_ZIP_ARCHIVE_PROBE_TS] [REQ-CLN_ZIP_EXCLUDE_PATTERN_SEMANTICS] How: manual exclude-dirs subsequence, exclude-files suffix, then gitignore evaluator.

INPUT:
  entryName string

PRE:
  excludeDirs and excludeFiles normalized at construct time

OUTPUT:
  boolean pruneDecision

POST:
  true when any manual dir, manual file, or gitignore match marks entry removable

EFFECTS:
  pure

FAILURE_MODES:
  none

## EACH_DECISION

// [IMPL-CLN_ZIP_ENTRY_CLASSIFIER_TS] [ARCH-CLN_ZIP_ARCHIVE_PROBE_TS] [REQ-CLN_ZIP_LIBRARY_API] How: yauzl open; enumerate names; map prune to decision keep or prune.

INPUT:
  zipPath string

PRE:
  zipPath readable archive on darwin

OUTPUT:
  Promise EntryDecision list

POST:
  one row per central directory name; decision keep when CLASSIFIER_PRUNE false

EFFECTS:
  Async: opens and closes zip handle

FAILURE_MODES:
  open failure -> reject Promise

TERMINATION:
  total over entry list