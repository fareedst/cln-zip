# IMPL-CLN_ZIP_REPORTER_TS

Grammar-Version: v2

// [IMPL-CLN_ZIP_REPORTER_TS] [ARCH-CLN_ZIP_REPORTER_TS] [REQ-CLN_ZIP_OUTPUT_MODES] [REQ-CLN_ZIP_HIDE_UNCHANGED] [REQ-CLN_ZIP_TS_IMPL_PSEUDOCODE_BACKFILL] text and JSONL reporter for prune CLI and library.

## REPORTER_RESULT

// [IMPL-CLN_ZIP_REPORTER_TS] [ARCH-CLN_ZIP_REPORTER_TS] [REQ-CLN_ZIP_OUTPUT_MODES] How: jsonl emit zip_result object or human line with removed kept changed.

INPUT:
  zip string
  removed number
  kept number
  changed boolean

PRE:
  reporter constructed with jsonl and color flags

OUTPUT:
  void

POST:
  jsonl mode means one JSON line on stdout

EFFECTS:
  writes stdout or stderr per method

## REPORTER_SUMMARY

// [IMPL-CLN_ZIP_REPORTER_TS] [ARCH-CLN_ZIP_REPORTER_TS] [REQ-CLN_ZIP_HIDE_UNCHANGED] How: end of run processed failed skippedUnchanged counts.

INPUT:
  processed number
  failures number
  skippedUnchanged number

OUTPUT:
  void

EFFECTS:
  writes summary line or jsonl run_summary when configured