# IMPL-CLN_ZIP_ARGV_PRESCAN_TS

Grammar-Version: v2

// [IMPL-CLN_ZIP_ARGV_PRESCAN_TS] [ARCH-CLN_ZIP_ARGV_PRESCAN_TS] [REQ-CLN_ZIP_MULTI_TARGET_OPTIONS] [REQ-CLN_ZIP_TS_IMPL_PSEUDOCODE_BACKFILL] extractMultiTargetOptions removes plural CLI groups before main parse (parity with IMPL-CLN_ZIP_ARGV_PRESCAN_RUBY).

## EXTRACT_MULTI_TARGET_OPTIONS

// [IMPL-CLN_ZIP_ARGV_PRESCAN_TS] [ARCH-CLN_ZIP_ARGV_PRESCAN_TS] [REQ-CLN_ZIP_MULTI_TARGET_OPTIONS] How: scan argv; plural flag consumes targets until next option or --.

INPUT:
  argv string[]

PRE:
  argv excludes program name

OUTPUT:
  remaining argv
  PluralGroups map

POST:
  success means no plural opener remains in remaining; targets preserved in order per group

EFFECTS:
  pure

FAILURE_MODES:
  equals in long option -> UsageError
  plural flag with zero targets -> MissingArgError

DATA:
  plural names --exclude-dirs --exclude-files --gitignore-files --zips

TERMINATION:
  total left-to-right scan