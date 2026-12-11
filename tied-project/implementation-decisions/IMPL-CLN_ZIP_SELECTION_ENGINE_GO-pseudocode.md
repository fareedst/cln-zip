# [IMPL-CLN_ZIP_SELECTION_ENGINE_GO] [ARCH-CLN_ZIP_SELECTION_ENGINE] [REQ-CLN_ZIP_ARCHIVE_QUERY] — Go selection engine; parity class C with Ruby via vectors.json.

Grammar-Version: v2

## Selection engine (Go)

- [IMPL-CLN_ZIP_SELECTION_ENGINE_GO] [ARCH-CLN_ZIP_SELECTION_ENGINE] [REQ-CLN_ZIP_ARCHIVE_QUERY] How: mirror COMPILE_RULES and EVALUATE_PRUNE_SET contracts from IMPL-CLN_ZIP_SELECTION_ENGINE_RUBY.
procedure COMPILE_RULES:
  Contract:
    INPUT: cli options
    OUTPUT: compiled rules with ids {source}:{ordinal}
    EFFECTS: pure
    TERMINATION: total
  Same compile order and sources as Ruby sidecar

procedure EVALUATE_PRUNE_SET:
  Contract:
    INPUT: entry names, rules, options
    OUTPUT: prune set and winner map
    POST: success => identical prune sets as Ruby for same vectors
    EFFECTS: pure
  CALL shared vector test harness for parity class C