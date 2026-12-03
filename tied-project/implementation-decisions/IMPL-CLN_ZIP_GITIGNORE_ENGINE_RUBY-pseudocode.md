# [IMPL-CLN_ZIP_GITIGNORE_ENGINE_RUBY] [ARCH-CLN_ZIP_GITIGNORE_ENGINE] [REQ-CLN_ZIP_GITIGNORE_RULES] Gitignore ignored? evaluation with git parent-exclusion semantics

Grammar-Version: v2

## GitignoreRuleSet#ignored? (cln-zip.rb)

Source: `cln-zip.rb` (GitignoreRuleSet#ignored?)

- [IMPL-CLN_ZIP_GITIGNORE_ENGINE_RUBY] [ARCH-CLN_ZIP_GITIGNORE_ENGINE] [REQ-CLN_ZIP_GITIGNORE_RULES] Decides whether one ZIP entry is excluded; a matched ancestor directory excludes all descendants.
- Contract:
  - INPUT: entry_name (string), directory (bool)
  - PRE: rules were loaded by append_line, append_file, or append_io
  - OUTPUT: ignored (bool)
  - POST:
    - success => ignored is true iff the entry is excluded under git semantics
  - DATA: ordered rule list (last match wins within a path prefix)
  - EFFECTS: pure
  - TERMINATION: total

procedure IGNORED_CHECK:
  # [IMPL-CLN_ZIP_GITIGNORE_ENGINE_RUBY] [ARCH-CLN_ZIP_GITIGNORE_ENGINE] [REQ-CLN_ZIP_GITIGNORE_RULES] How: check prefixes outermost first; return early when an ancestor is excluded
  Contract:
    INPUT: entry_name, directory
    PRE: rules loaded
    OUTPUT: ignored
    POST:
      success => ignored reflects the last matching rule for the final path, unless an excluded ancestor forces true
    EFFECTS: pure
    TERMINATION: total
  Steps:
    1. path <- normalize(entry_name) with backslashes converted and trailing slash removed
    2. IF path is empty THEN RETURN false
    3. checks <- ordered prefixes of path, each paired with a directory flag; the final entry is last
    4. ignored <- false
    5. FOR each check in checks, with its index:
       a. FOR each rule: IF rule matches the check THEN ignored <- NOT rule.negated
       b. IF ignored AND the check is not the final entry THEN RETURN true
    6. RETURN ignored
