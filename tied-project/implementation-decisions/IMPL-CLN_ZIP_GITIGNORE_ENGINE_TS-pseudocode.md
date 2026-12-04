# IMPL-CLN_ZIP_GITIGNORE_ENGINE_TS

Grammar-Version: v2

// [IMPL-CLN_ZIP_GITIGNORE_ENGINE_TS] [ARCH-CLN_ZIP_GITIGNORE_ENGINE_TS] [REQ-CLN_ZIP_GITIGNORE_RULES] [REQ-CLN_ZIP_TS_IMPL_PSEUDOCODE_BACKFILL] Node RuleSet loads gitignore lines and evaluates ignored paths like Ruby gitignore engine.

## APPEND_LINE

// [IMPL-CLN_ZIP_GITIGNORE_ENGINE_TS] [ARCH-CLN_ZIP_GITIGNORE_ENGINE_TS] [REQ-CLN_ZIP_GITIGNORE_RULES] How: parseLine; skip blanks and comments; push Rule.

INPUT:
  rawLine string

PRE:
  rules array mutable

OUTPUT:
  void

POST:
  valid pattern lines become Rule with negated directoryOnly anchored hasSlash flags

EFFECTS:
  mutates rules

## APPEND_FILE

// [IMPL-CLN_ZIP_GITIGNORE_ENGINE_TS] [ARCH-CLN_ZIP_GITIGNORE_ENGINE_TS] [REQ-CLN_ZIP_GITIGNORE_RULES] How: stat file; readline stream; APPEND_LINE per row.

INPUT:
  path string

PRE:
  path is a regular file

OUTPUT:
  Promise void

EFFECTS:
  Async: read stream

FAILURE_MODES:
  missing path or directory -> Error gitignore file not found

## IGNORED

// [IMPL-CLN_ZIP_GITIGNORE_ENGINE_TS] [ARCH-CLN_ZIP_GITIGNORE_ENGINE_TS] [REQ-CLN_ZIP_GITIGNORE_RULES] How: pathsToCheck ladder; last matching rule wins negation.

INPUT:
  entryName string
  directory boolean

OUTPUT:
  boolean

POST:
  empty normalized path -> false

EFFECTS:
  pure