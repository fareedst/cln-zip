# [IMPL-CLN_ZIP_SELECTION_ENGINE_TS] [ARCH-CLN_ZIP_SELECTION_ENGINE] [REQ-CLN_ZIP_ARCHIVE_QUERY] — TypeScript selection engine; parity class C.

Grammar-Version: v2

## Selection engine (TS)

- [IMPL-CLN_ZIP_SELECTION_ENGINE_TS] [ARCH-CLN_ZIP_SELECTION_ENGINE] [REQ-CLN_ZIP_ARCHIVE_QUERY] How: mirror Ruby COMPILE_RULES and EVALUATE_PRUNE_SET in ts/src/internal/selection.
procedure COMPILE_RULES:
  Contract:
    INPUT: parsed argv options
    OUTPUT: compiled rules
    EFFECTS: pure
procedure EVALUATE_PRUNE_SET:
  Contract:
    INPUT: entries, rules, options
    OUTPUT: prune set, winners
    POST: success => vectors.json parity with Ruby and Go
    EFFECTS: pure