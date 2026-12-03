// [IMPL-CLN_ZIP_DRY_RUN_RUBY] [ARCH-CLN_ZIP_REPORTER] [REQ-CLN_ZIP_OUTPUT_MODES] Dry run runs the same checks as a real run and reports the removal list, but never creates a stage file, syncs, validates a rewrite, or renames.

procedure prune_file(source_path, display_path) [dry_run branch]:
  Contract:
    INPUT: source_path (Pathname), display_path (string), dry_run (bool)
    PRE: source_path exists
    OUTPUT: none; reports through Reporter
    POST: when dry_run is true, source_path bytes, mtime, and inode are unchanged
    FAILURE_MODES: SafetyError, ArgumentError (same as real run)
    EFFECTS: reads source; reports through Reporter
    TERMINATION: total

  // [IMPL-CLN_ZIP_DRY_RUN_RUBY] [ARCH-CLN_ZIP_REPORTER] [REQ-CLN_ZIP_OUTPUT_MODES] How: the lock and all pre-checks run first, unchanged; only the write branch is skipped.
  1. WITH locked read-only source (File::RDONLY, flock)
    a. rewrite <- build_pruned_archive(source_path, stage = nil, dry_run)
    b. IF rewrite.changed is false THEN report result(unchanged) and RETURN
    c. FOR each name in rewrite.removed_names: reporter.removed(display_path, name)
    d. reporter.result(display_path, removed, kept, changed: true)
    e. RETURN   // no stage file, no sync, no validate, no install

procedure build_pruned_archive(source_path, stage_file, dry_run) [dry_run branch]:
  Contract:
    INPUT: source_path, stage_file (nil when dry_run), dry_run
    PRE: source_path is a readable ZIP
    OUTPUT: hash with changed, removed, kept, removed_names, signatures, comment
    POST: when dry_run is true, no output stream is opened
    FAILURE_MODES: SafetyError (central directory mismatch, NUL name, encrypted, preamble)
    EFFECTS: reads ZIP
    TERMINATION: total

  // [IMPL-CLN_ZIP_DRY_RUN_RUBY] [ARCH-CLN_ZIP_REPORTER] [REQ-CLN_ZIP_OUTPUT_MODES] How: the same validation as the real path, then return early before ensure_available_space and write_buffer when dry_run.
  1. entries <- open ZIP read-only; check central count, NUL names, encryption, preamble (unchanged)
  2. kept, removed <- partition entries by prunable_entry?
  3. IF removed is empty THEN RETURN unchanged hash
  4. IF dry_run THEN RETURN changed hash with removed_names = names of removed, signatures = [], comment unchanged
  5. ensure_available_space!; write_buffer (real path only)

// [IMPL-CLN_ZIP_DRY_RUN_RUBY] [ARCH-CLN_ZIP_REPORTER] [REQ-CLN_ZIP_OUTPUT_MODES] How: when dry_run is true, install, verify, and fsync are not reached; the source stays untouched.
procedure guard_no_write(dry_run):
  Contract:
    INPUT: dry_run (bool)
    PRE: none
    OUTPUT: none
    POST: when dry_run is true, no stage file, fsync, or rename is requested
    FAILURE_MODES: none
    EFFECTS: none (assertion only)
    TERMINATION: total
    // [IMPL-CLN_ZIP_DRY_RUN_RUBY] [ARCH-CLN_ZIP_REPORTER] [REQ-CLN_ZIP_OUTPUT_MODES] How: a guard that asserts the write path is skipped when dry_run is true.
  IF dry_run THEN assert no stage file, no fsync, no rename was requested
## Behavior statements (tagged; the adversarial inquiry binds tests to these)

- S-16 [IMPL-CLN_ZIP_DRY_RUN_RUBY] [REQ-CLN_ZIP_OUTPUT_MODES] A dry run leaves the archive file bytes unchanged.
- S-17 [IMPL-CLN_ZIP_DRY_RUN_RUBY] [REQ-CLN_ZIP_OUTPUT_MODES] A dry run leaves the archive inode unchanged (no replacement file is installed).
- S-18 [IMPL-CLN_ZIP_DRY_RUN_RUBY] [REQ-CLN_ZIP_OUTPUT_MODES] A dry run leaves the archive mtime unchanged.
- S-19 [IMPL-CLN_ZIP_DRY_RUN_RUBY] [REQ-CLN_ZIP_OUTPUT_MODES] A dry run leaves the archive entry names unchanged.
- S-10 [IMPL-CLN_ZIP_DRY_RUN_RUBY] [REQ-CLN_ZIP_OUTPUT_MODES] A dry run reports the same set of removed entries that a real run removes.
- S-11 [IMPL-CLN_ZIP_DRY_RUN_RUBY] [REQ-CLN_ZIP_OUTPUT_MODES] A dry run rejects a symbolic link with PruneError, and the message names the symbolic-link cause.
