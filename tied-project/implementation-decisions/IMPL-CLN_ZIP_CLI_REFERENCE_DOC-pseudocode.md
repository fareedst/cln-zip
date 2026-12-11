# IMPL-CLN_ZIP_CLI_REFERENCE_DOC — essence pseudo-code

# [REQ-CLN_ZIP_CLI_GRAMMAR_CATALOG] [ARCH-CLN_ZIP_CLI_OPERATOR_REFERENCE] [IMPL-CLN_ZIP_CLI_REFERENCE_DOC]
# Maintain human CLI reference doc and static drift test against Ruby OptionParser; no product argv changes.

MODULE CliReferenceDoc
  CONST DOC_PATH = "docs/cln-zip-cli-reference.md"
  CONST CLI_RB = "lib/cln_zip/cli.rb"
  CONST VECTORS = "fixtures/selection/vectors.json"

  # [SC-CGC-01] [SC-CGC-01b] Extract shipped flags from cli.rb and assert each appears in DOC_PATH.
  PROCEDURE EXTRACT_SHIPPED_FLAGS_FROM_CLI_RB
    PRE: CLI_RB exists and contains build_option_parser
    INPUT: CLI_RB text
    OUTPUT: long_flags set, plural_flags set from MULTI_TARGET_OPTIONS
    EFFECTS: none on disk
    POST: long_flags includes every opts.on("--…") long name and --help
    POST: plural_flags == MULTI_TARGET_OPTIONS members

  # [SC-CGC-02]..[SC-CGC-07] Structure and cross-link asserts on DOC_PATH.
  PROCEDURE ASSERT_DOC_STRUCTURE
    PRE: DOC_PATH readable
    INPUT: doc text, long_flags, plural_flags, vectors ids from VECTORS
    EFFECTS: test failure with diagnostic if assertion fails
    POST: mode lattice mentions list, find, count, dry-run, write, exclude waiver for --list
    POST: appendix heading "Appendix A" and PLAN-only framing present
    POST: every vector:<id> in doc is in vectors meta
    POST: README and PROJECT_OVERVIEW link paths resolve
    POST: responsibility section references --help, --examples, HELP_FULL_CATALOG relationship

  PROCEDURE MAINTAIN_DOC_ON_CLI_CHANGE
    PRE: sponsor or agent changes build_option_parser or MULTI_TARGET_OPTIONS
    INPUT: updated CLI behavior and help text intent from archive-query PLAN
    EFFECTS: update DOC_PATH sections 3–11; keep Declared/Derived/Appendix labels
    POST: EXTRACT_SHIPPED_FLAGS_FROM_CLI_RB and ASSERT_DOC_STRUCTURE pass in CI
    FAILURE_MODES: missing doc section → RED test; semantics drift → LEAP PLAN or doc, not silent product change
END MODULE