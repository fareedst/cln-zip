# [IMPL-CLN_ZIP_SELECTION_ENGINE_RUBY] [ARCH-CLN_ZIP_SELECTION_ENGINE] [REQ-CLN_ZIP_ARCHIVE_QUERY] [REQ-CLN_ZIP_EXCLUDE_PATTERN_SEMANTICS] — Compile rules, evaluate prune set, explain winning rule id.

Grammar-Version: v2

## Rule compilation

- [IMPL-CLN_ZIP_SELECTION_ENGINE_RUBY] [ARCH-CLN_ZIP_SELECTION_ENGINE] [REQ-CLN_ZIP_ARCHIVE_QUERY] How: assign stable rule ids in compile order for explain and summary-by-rule-id.
procedure COMPILE_RULES:
  Contract:
    INPUT: argv_options, config_lists
    OUTPUT: compiled_rules[]
    PRE: pattern strings satisfy existing exclude validation
    POST: on success each rule has source, kind, pattern, precedence, id of form source colon ordinal
    EFFECTS: pure
    TERMINATION: total
  # Order: exclude_dir, exclude_file, exclude_path, keep_*, attr_*, gitignore lines
  ASSIGN ordinals starting at 1 per source bucket frozen in vectors meta
  RETURN compiled_rules

## Prune set evaluation

- [IMPL-CLN_ZIP_SELECTION_ENGINE_RUBY] [ARCH-CLN_ZIP_SELECTION_ENGINE] [REQ-CLN_ZIP_ARCHIVE_QUERY] How: manual OR/AND, attributes AND pattern hit, invert before protect, keep wins.
procedure EVALUATE_PRUNE_SET:
  # [IMPL-CLN_ZIP_SELECTION_ENGINE_RUBY] [ARCH-CLN_ZIP_SELECTION_ENGINE] [REQ-CLN_ZIP_ARCHIVE_QUERY] How: build prune_set and winner_map.
  Contract:
    INPUT: entry_names[], compiled_rules, options
    OUTPUT: prune_set, kept_set, winner_map from entry_name to rule_id
    PRE: compiled_rules non-empty OR list_mode allows empty excludes
    POST: on success protect removed entries never in prune_set
    EFFECTS: pure
    TERMINATION: total
  FOR each entry_name
    COMPUTE manual_and_gitignore candidate per PLAN boolean table
    APPLY attribute predicates AND candidate when filters present
    IF invert_match THEN negate manual+attribute candidate set
    IF any keep_* matches THEN mark protected
    IF protected THEN skip prune else IF candidate THEN add to prune_set with winning exclude rule id
  RETURN prune_set, kept_set, winner_map

procedure EXPLAIN_ENTRY:
  Contract:
    INPUT: entry_name, winner_map
    OUTPUT: rule_id or nil
    POST: on success nil when entry not in prune_set
    EFFECTS: pure
  RETURN winner_map[entry_name]

## EntryClassifier facade

- [IMPL-CLN_ZIP_SELECTION_ENGINE_RUBY] [ARCH-CLN_ZIP_SELECTION_ENGINE] [REQ-CLN_ZIP_LIBRARY_API] How: EntryClassifier delegates prune? and each_decision to SelectionEngine.
procedure ENTRY_CLASSIFIER_PRUNE:
  # [IMPL-CLN_ZIP_SELECTION_ENGINE_RUBY] [ARCH-CLN_ZIP_SELECTION_ENGINE] [REQ-CLN_ZIP_LIBRARY_API] How: facade agrees with CLI find.
  Contract:
    INPUT: entry_name
    OUTPUT: boolean
    POST: on success agrees with CLI find on same options
    EFFECTS: pure
  CALL EVALUATE_PRUNE_SET for single entry context
  RETURN entry in prune_set