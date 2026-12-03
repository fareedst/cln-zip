// [IMPL-CLN_ZIP_REPORTER_RUBY] [ARCH-CLN_ZIP_REPORTER] [REQ-CLN_ZIP_OUTPUT_MODES] Reporter owns all user-visible output: results and events go to stdout, errors and warnings go to stderr, and color is applied only through one predicate.

class Reporter
  Contract:
    INPUT: stdout, stderr (IO-like), jsonl (bool), color (bool), dry_run (bool)
    PRE: stdout and stderr respond to puts
    OUTPUT: none (side effects on streams)
    POST: when jsonl is false, plain text is byte-identical to the pre-feature output
    EFFECTS: writes to stdout and stderr
    TERMINATION: total

  // [IMPL-CLN_ZIP_REPORTER_RUBY] [ARCH-CLN_ZIP_REPORTER] [REQ-CLN_ZIP_OUTPUT_MODES] How: each method either prints a text line or emits one JSON event, never both.
  procedure result(zip, removed, kept, changed):
    IF jsonl THEN emit {event: "zip_result", zip, removed, kept, changed, dry_run}
    ELSE print "zip: removed N, kept M" (or "(unchanged)" when changed is false) with dry-run prefix when dry_run

  // [IMPL-CLN_ZIP_REPORTER_RUBY] [ARCH-CLN_ZIP_REPORTER] [REQ-CLN_ZIP_OUTPUT_MODES] How: one entry_removed event per removed entry; text mode prints the name indented.
  procedure removed(zip, entry):
    IF jsonl THEN emit {event: "entry_removed", zip, entry, dry_run}
    ELSE print "  entry" (dry-run wording when dry_run)

  // [IMPL-CLN_ZIP_REPORTER_RUBY] [ARCH-CLN_ZIP_REPORTER] [REQ-CLN_ZIP_OUTPUT_MODES] How: warnings go to stderr in text mode and to stdout as events in JSON mode.
  procedure warning(zip, message):
    Contract:
      INPUT: zip, message
      PRE: message is a string
      OUTPUT: none
      POST: exactly one line is written, to stdout as an event or to stderr as text
      FAILURE_MODES: none (stream write errors propagate)
      EFFECTS: writes to stdout or stderr
      TERMINATION: total
    IF jsonl THEN emit {event: "warning", zip, message} on stdout
    ELSE write "WARNING: message" to stderr

  // [IMPL-CLN_ZIP_REPORTER_RUBY] [ARCH-CLN_ZIP_REPORTER] [REQ-CLN_ZIP_OUTPUT_MODES] How: errors go to stderr in text mode and to stdout as events in JSON mode.
  procedure error(zip, message):
    Contract:
      INPUT: zip, message
      PRE: message is a string
      OUTPUT: none
      POST: exactly one line is written, to stdout as an event or to stderr as text
      FAILURE_MODES: none (stream write errors propagate)
      EFFECTS: writes to stdout or stderr
      TERMINATION: total
    IF jsonl THEN emit {event: "error", zip, message} on stdout
    ELSE write "ERROR: zip: message" to stderr

  // [IMPL-CLN_ZIP_REPORTER_RUBY] [ARCH-CLN_ZIP_REPORTER] [REQ-CLN_ZIP_OUTPUT_MODES] [REQ-CLN_ZIP_HIDE_UNCHANGED] How: the final event carries processed, failed, and skipped_unchanged; text mode prints nothing extra.
  procedure summary(processed, failed, skipped_unchanged):
    IF jsonl THEN emit {event: "run_summary", processed, failed, skipped_unchanged, dry_run}

// [IMPL-CLN_ZIP_REPORTER_RUBY] [ARCH-CLN_ZIP_REPORTER] [REQ-CLN_ZIP_OUTPUT_MODES] How: emit serializes one hash per line with JSON.generate and a trailing newline.
procedure emit(hash):
  write JSON.generate(hash) + "\n" to stdout

// [IMPL-CLN_ZIP_REPORTER_RUBY] [ARCH-CLN_ZIP_REPORTER] [REQ-CLN_ZIP_OUTPUT_MODES] How: Palette holds ANSI codes; paint applies them only when the caller's color flag is true, and color_enabled? decides that flag.
module Palette
  RED, GREEN, YELLOW, CYAN, BOLD: ANSI escape constants
  procedure paint(text, code, enabled):
    // [IMPL-CLN_ZIP_REPORTER_RUBY] [ARCH-CLN_ZIP_REPORTER] [REQ-CLN_ZIP_OUTPUT_MODES] How: returns the text unchanged unless enabled is true.
    IF enabled THEN RETURN code + text + RESET ELSE RETURN text
## Behavior statements (tagged; the adversarial inquiry binds tests to these)

- S-01 [IMPL-CLN_ZIP_REPORTER_RUBY] [REQ-CLN_ZIP_OUTPUT_MODES] In dry-run text mode, a changed ZIP reports "zip: would remove N, kept M".
- S-02 [IMPL-CLN_ZIP_REPORTER_RUBY] [REQ-CLN_ZIP_OUTPUT_MODES] In dry-run text mode, each entry that would be removed is printed on its own indented line.
- S-03 [IMPL-CLN_ZIP_REPORTER_RUBY] [REQ-CLN_ZIP_OUTPUT_MODES] In JSONL mode, every line on stdout parses as one JSON object.
- S-04 [IMPL-CLN_ZIP_REPORTER_RUBY] [REQ-CLN_ZIP_OUTPUT_MODES] In JSONL mode, entry_removed and zip_result events are emitted; entry_removed carries the entry name.
- S-05 [IMPL-CLN_ZIP_REPORTER_RUBY] [REQ-CLN_ZIP_OUTPUT_MODES] In JSONL mode, the last event is run_summary.
- S-06 [IMPL-CLN_ZIP_REPORTER_RUBY] [REQ-CLN_ZIP_OUTPUT_MODES] In a dry run, every JSONL event carries dry_run true.
- S-07 [IMPL-CLN_ZIP_REPORTER_RUBY] [REQ-CLN_ZIP_OUTPUT_MODES] In JSONL mode, an error event carries zip and a string message.
- S-08 [IMPL-CLN_ZIP_REPORTER_RUBY] [REQ-CLN_ZIP_OUTPUT_MODES] JSONL output on stdout and stderr contains no ANSI sequences.
- S-25 [IMPL-CLN_ZIP_REPORTER_RUBY] [REQ-CLN_ZIP_HIDE_UNCHANGED] When hiding unchanged archives, the caller does not invoke result for unchanged zip_result in text or JSONL.
- S-26 [IMPL-CLN_ZIP_REPORTER_RUBY] [REQ-CLN_ZIP_HIDE_UNCHANGED] JSONL run_summary includes skipped_unchanged equal to the number of silently skipped unchanged archives.
