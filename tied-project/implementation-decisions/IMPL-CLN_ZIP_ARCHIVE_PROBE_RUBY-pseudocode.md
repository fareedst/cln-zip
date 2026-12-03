# [IMPL-CLN_ZIP_ARCHIVE_PROBE_RUBY] [ARCH-CLN_ZIP_ARCHIVE_PROBE] [REQ-CLN_ZIP_HIDE_UNCHANGED] Read-only plan before exclusive lock

Grammar-Version: v2

## archive_rewrite_plan (cln-zip.rb)

Source: `cln-zip.rb` (archive_rewrite_plan, prune_file)

- [IMPL-CLN_ZIP_ARCHIVE_PROBE_RUBY] [ARCH-CLN_ZIP_ARCHIVE_PROBE] [REQ-CLN_ZIP_HIDE_UNCHANGED] Opens the ZIP read-only, runs entry safety checks, partitions by exclude rules, and returns the rewrite hash without writing.
- Contract:
  - INPUT: source_path (Pathname)
  - PRE: source_path refers to a readable regular file on disk
  - OUTPUT: hash with keys changed, removed, kept, removed_names, signatures, comment
  - POST: when removed_entries is empty then changed is false
  - FAILURE_MODES: SafetyError for encryption, NUL names, preamble, central-directory mismatch; ArgumentError when not found
  - EFFECTS: read-only I/O on the archive
  - TERMINATION: total

procedure ARCHIVE_REWRITE_PLAN:
  # [IMPL-CLN_ZIP_ARCHIVE_PROBE_RUBY] [ARCH-CLN_ZIP_ARCHIVE_PROBE] [REQ-CLN_ZIP_HIDE_UNCHANGED] How: same partition step as build_pruned_archive before any stage file write
  Steps:
    1. Open ZIP read-only via Zip::File.open
    2. Validate central directory count, entry names, encryption, preamble
    3. Partition entries into kept and removed via prunable_entry?
    4. IF removed is empty THEN RETURN changed false hash
    5. ELSE RETURN changed true hash with removed_names populated

## prune_file probe branch

procedure PRUNE_FILE:
  # [IMPL-CLN_ZIP_ARCHIVE_PROBE_RUBY] [ARCH-CLN_ZIP_ARCHIVE_PROBE] [REQ-CLN_ZIP_HIDE_UNCHANGED] How: probe first; lock only when changed or when reporting unchanged with show_unchanged
  Contract:
    INPUT: source_path, display_path
    PRE: exclude rules are configured on the pruner
    OUTPUT: none
    POST: unchanged hidden skips output and lock; unchanged visible reports only; changed uses full pipeline
    FAILURE_MODES: SafetyError and ArgumentError from archive_rewrite_plan bubble to prune_files
    EFFECTS: may rewrite the archive when changed
    TERMINATION: total
  Steps:
    1. rewrite gets archive_rewrite_plan(source_path)
    2. IF rewrite.changed is false AND show_unchanged is false THEN increment skipped_unchanged; RETURN
    3. IF rewrite.changed is false AND show_unchanged is true THEN report_rewrite; RETURN
    4. ELSE run with_locked_source and build_pruned_archive as today

## Behavior statements

- S-01 [IMPL-CLN_ZIP_ARCHIVE_PROBE_RUBY] [REQ-CLN_ZIP_HIDE_UNCHANGED] Default run on an unchanged archive produces no text on stdout.
- S-02 [IMPL-CLN_ZIP_ARCHIVE_PROBE_RUBY] [REQ-CLN_ZIP_HIDE_UNCHANGED] With show_unchanged true, an unchanged archive prints a line containing (unchanged).
- S-03 [IMPL-CLN_ZIP_ARCHIVE_PROBE_RUBY] [REQ-CLN_ZIP_HIDE_UNCHANGED] A hidden unchanged archive does not call flock on the source file.
- S-04 [IMPL-CLN_ZIP_ARCHIVE_PROBE_RUBY] [REQ-CLN_ZIP_HIDE_UNCHANGED] A batch with one unchanged and one changed archive lists only the changed archive on default stdout.
- S-05 [IMPL-CLN_ZIP_ARCHIVE_PROBE_RUBY] [REQ-CLN_ZIP_HIDE_UNCHANGED] Probe errors on an unchanged archive are still reported via Reporter error.
- S-06 [IMPL-CLN_ZIP_ARCHIVE_PROBE_RUBY] [REQ-CLN_ZIP_HIDE_UNCHANGED] parse_cli accepts --show-unchanged and passes show_unchanged to ZipTreePruner.