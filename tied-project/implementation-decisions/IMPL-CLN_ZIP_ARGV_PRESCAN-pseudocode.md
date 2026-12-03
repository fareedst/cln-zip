# [IMPL-CLN_ZIP_ARGV_PRESCAN] [ARCH-CLN_ZIP_ARGV_PRESCAN] [REQ-CLN_ZIP_MULTI_TARGET_OPTIONS] Pre-scan of plural option groups before OptionParser

Grammar-Version: v2

## extract_multi_target_options (cln-zip.rb)

Source: `cln-zip.rb` (extract_multi_target_options, called from parse_cli)

- [IMPL-CLN_ZIP_ARGV_PRESCAN] [ARCH-CLN_ZIP_ARGV_PRESCAN] [REQ-CLN_ZIP_MULTI_TARGET_OPTIONS] Removes plural option groups from argv and returns their targets, so OptionParser sees only single-value options and positional ZIP paths.
- Contract:
  - INPUT: argv (list of strings)
  - PRE: argv is the raw command line without the program name
  - OUTPUT: remaining argv, and a map from plural option name to its list of targets
  - POST:
    - success means every plural group is removed from remaining argv; each target appears once in the matching list, in command-line order
    - error ZeroTargets means a plural option with no targets raises MissingArgument
  - FAILURE_MODES: ZeroTargets (plural option followed directly by an option or the end of argv)
  - DATA: the four plural option names: --exclude-dirs, --exclude-files, --gitignore-files, --zips
  - DATA_TRANSITION: argv is consumed left to right; remaining argv is built as a new list
  - EFFECTS: pure
  - TERMINATION: total

procedure EXTRACT_PLURAL_GROUPS:
  # [IMPL-CLN_ZIP_ARGV_PRESCAN] [ARCH-CLN_ZIP_ARGV_PRESCAN] [REQ-CLN_ZIP_MULTI_TARGET_OPTIONS] How: scan left to right; a plural name opens a group that ends at the next token starting with - or at a bare --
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
          ii. WHILE index < length(argv) AND argv[index] does not start with "-" AND argv[index] is not "--"
              append argv[index] to targets; index <- index + 1
          iii. IF targets is empty THEN RAISE ZeroTargets for token
          iv. append targets to groups[token]
       c. ELSE IF token is "--" THEN
          append the rest of argv to remaining; BREAK
       d. ELSE append token to remaining; index <- index + 1
    4. RETURN remaining, groups

procedure MERGE_INTO_PARSE_CLI:
  # [IMPL-CLN_ZIP_ARGV_PRESCAN] [ARCH-CLN_ZIP_ARGV_PRESCAN] [REQ-CLN_ZIP_MULTI_TARGET_OPTIONS] How: plural targets join the singular collections; positional ZIP paths follow --zips targets
  Contract:
    INPUT: groups, remaining argv
    PRE: EXTRACT_PLURAL_GROUPS succeeded
    OUTPUT: exclude_dirs, exclude_files, gitignore_files, zip_paths
    POST:
      success means each plural list is appended after the singular entries already collected
    FAILURE_MODES: none
    EFFECTS: pure
    TERMINATION: total
  Steps:
    1. exclude_dirs <- singular collected entries followed by groups["--exclude-dirs"]
    2. exclude_files <- singular collected entries followed by groups["--exclude-files"]
    3. gitignore_files <- singular collected entries followed by groups["--gitignore-files"]
    4. zip_paths <- positional remainder followed by groups["--zips"]
    5. RETURN the four lists
