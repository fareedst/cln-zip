// [IMPL-CLN_ZIP_COLOR_RUBY] [ARCH-CLN_ZIP_REPORTER] [REQ-CLN_ZIP_OUTPUT_MODES] One predicate decides whether ANSI color applies. Color requires a TTY stream, no --no-color, and an unset or empty NO_COLOR.

procedure color_enabled?(io, no_color):
  Contract:
    INPUT: io (IO-like), no_color (bool)
    PRE: io responds to tty?
    OUTPUT: bool
    POST: RETURN false when no_color is true or ENV["NO_COLOR"] is non-empty
    FAILURE_MODES: none
    EFFECTS: pure
    TERMINATION: total

  // [IMPL-CLN_ZIP_COLOR_RUBY] [ARCH-CLN_ZIP_REPORTER] [REQ-CLN_ZIP_OUTPUT_MODES] How: a single conjunction, so every rule disables color.
  1. RETURN io.tty? AND NOT no_color AND ENV["NO_COLOR"].to_s is empty

// [IMPL-CLN_ZIP_COLOR_RUBY] [ARCH-CLN_ZIP_REPORTER] [REQ-CLN_ZIP_OUTPUT_MODES] How: parse_cli records the three new flags in the options hash; --jsonl and --no-color are independent of each other.
procedure parse_cli_flags(argv):
  Contract:
    INPUT: argv
    PRE: argv is the command line
    OUTPUT: options with dry_run, jsonl, no_color booleans
    POST: each flag defaults to false
    FAILURE_MODES: none new (unknown options still raise OptionParser::InvalidOption)
    EFFECTS: pure
    TERMINATION: total
  1. options[:dry_run] <- false; options[:jsonl] <- false; options[:no_color] <- false
  2. register --dry-run, --jsonl, --no-color as flags on the OptionParser
  3. RETURN options

// [IMPL-CLN_ZIP_COLOR_RUBY] [ARCH-CLN_ZIP_REPORTER] [REQ-CLN_ZIP_OUTPUT_MODES] How: help is colored only when color_enabled? is true for the output stream; --jsonl always prints plain help.
procedure help_text(io, options):
  Contract:
    INPUT: io, options
    PRE: options parsed or defaults
    OUTPUT: help text written to io
    POST: contains no ANSI when color_enabled?(io) is false or jsonl is true
    FAILURE_MODES: none
    EFFECTS: writes to io
    TERMINATION: total
    // [IMPL-CLN_ZIP_COLOR_RUBY] [ARCH-CLN_ZIP_REPORTER] [REQ-CLN_ZIP_OUTPUT_MODES] How: color is requested only when the stream qualifies and JSONL is off.
  1. color <- color_enabled?(io, no_color: options[:no_color]) AND NOT options[:jsonl]
  2. banner, section headings, and option names painted with Palette when color is true
  3. the three new options listed with one-line descriptions, including the dry-run limit note
## Behavior statements (tagged; the adversarial inquiry binds tests to these)

- S-20 [IMPL-CLN_ZIP_COLOR_RUBY] [REQ-CLN_ZIP_OUTPUT_MODES] color_enabled? is true for a TTY stream with no --no-color and no NO_COLOR override.
- S-21 [IMPL-CLN_ZIP_COLOR_RUBY] [REQ-CLN_ZIP_OUTPUT_MODES] color_enabled? is false for a stream that is not a TTY.
- S-22 [IMPL-CLN_ZIP_COLOR_RUBY] [REQ-CLN_ZIP_OUTPUT_MODES] color_enabled? is false when --no-color is set, even on a TTY.
- S-23 [IMPL-CLN_ZIP_COLOR_RUBY] [REQ-CLN_ZIP_OUTPUT_MODES] color_enabled? is false when NO_COLOR is set to a non-empty value.
- S-24 [IMPL-CLN_ZIP_COLOR_RUBY] [REQ-CLN_ZIP_OUTPUT_MODES] color_enabled? is true on a TTY when NO_COLOR is set to an empty value.
- S-14 [IMPL-CLN_ZIP_COLOR_RUBY] [REQ-CLN_ZIP_OUTPUT_MODES] Help contains ANSI only on a TTY without --no-color or --jsonl.
- S-15 [IMPL-CLN_ZIP_COLOR_RUBY] [REQ-CLN_ZIP_OUTPUT_MODES] Help lists --dry-run, --jsonl, and --no-color.
