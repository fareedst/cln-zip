# [IMPL-CLN_ZIP_ARGV_PRESCAN_RUBY] [ARCH-CLN_ZIP_ARGV_PRESCAN] [REQ-CLN_ZIP_MULTI_TARGET_OPTIONS] Pre-scan of plural option groups before OptionParser

Grammar-Version: v2

## extract_multi_target_options (cln-zip.rb)

Source: `cln-zip.rb` (extract_multi_target_options, called from parse_cli)

- [IMPL-CLN_ZIP_ARGV_PRESCAN_RUBY] [ARCH-CLN_ZIP_ARGV_PRESCAN] [REQ-CLN_ZIP_MULTI_TARGET_OPTIONS] Removes plural option groups from argv and returns their targets, so OptionParser sees only single-value options and positional ZIP paths.
- Contract:
  - INPUT: argv (list of strings)
  - PRE: argv is the raw command line without the program name
  - OUTPUT: remaining argv, and a map from plural option name to its list of targets
  - POST:
    - success => every plural group is removed from remaining argv; each target appears once in the matching list, in command-line order
    - error ZeroTargets => a plural option with no targets raises MissingArgument
  - FAILURE_MODES: ZeroTargets (plural option followed directly by an option or the end of argv)
  - DATA: the four plural option names: --exclude-dirs, --exclude-files, --gitignore-files, --zips
  - DATA_TRANSITION: argv is consumed left to right; remaining argv is built as a new list
  - EFFECTS: pure
  - TERMINATION: total

procedure EXTRACT_PLURAL_GROUPS:
  # [IMPL-CLN_ZIP_ARGV_PRESCAN_RUBY] [ARCH-CLN_ZIP_ARGV_PRESCAN] [REQ-CLN_ZIP_MULTI_TARGET_OPTIONS] How: scan left to right; a plural name opens a group that ends at the next token starting with - or at a bare --
  Contract:
    INPUT: argv
    PRE: argv is a list of strings
    OUTPUT: remaining argv, groups map
    POST:
      success means no plural name remains in remaining argv as a group opener
    FAILURE_MODES: ZeroTargets
    EFFECTS: pure
    TERMINATION: total
  Steps:
    1. remaining <- empty list; groups <- empty map keyed by plural option names
    2. index <- 0
    3. WHILE index < length(argv)
       a. token <- argv[index]
       b. IF token is a plural option name THEN
          i. targets <- empty list; index <- index + 1
          ii. WHILE index < length(argv) AND argv[index] does not start with "-"
              append argv[index] to targets; index <- index + 1
          iii. IF targets is empty THEN RAISE ZeroTargets for token
          iv. append targets to groups[token]
       c. ELSE IF token is "--" THEN
          append the rest of argv to remaining; BREAK
       d. ELSE append token to remaining; index <- index + 1
    4. RETURN remaining, groups

## Behavior statements (tagged; the adversarial inquiry binds tests to these)

- S-01 [IMPL-CLN_ZIP_ARGV_PRESCAN_RUBY] [REQ-CLN_ZIP_MULTI_TARGET_OPTIONS] A plural option takes every following token that does not start with "-" as one target, and the group ends there.
- S-02 [IMPL-CLN_ZIP_ARGV_PRESCAN_RUBY] [REQ-CLN_ZIP_MULTI_TARGET_OPTIONS] A plural option with no targets raises MissingArgument.
- S-03 [IMPL-CLN_ZIP_ARGV_PRESCAN_RUBY] [REQ-CLN_ZIP_MULTI_TARGET_OPTIONS] A bare "--" ends the scan; the rest of argv is passed to OptionParser.
- S-04 [IMPL-CLN_ZIP_ARGV_PRESCAN_RUBY] [REQ-CLN_ZIP_MULTI_TARGET_OPTIONS] --zips targets are appended after positional ZIP paths.
- S-05 [IMPL-CLN_ZIP_ARGV_PRESCAN_RUBY] [REQ-CLN_ZIP_MULTI_TARGET_OPTIONS] Plural targets are merged into the existing singular collections, so a plural group behaves as repeated singular options.
- S-06 [IMPL-CLN_ZIP_ARGV_PRESCAN_RUBY] [REQ-CLN_ZIP_MULTI_TARGET_OPTIONS] The = form of a plural option is not recognized by the pre-scan and is rejected by OptionParser.
