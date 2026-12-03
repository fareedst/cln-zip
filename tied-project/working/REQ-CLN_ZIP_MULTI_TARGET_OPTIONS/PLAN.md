# PLAN: REQ-CLN_ZIP_MULTI_TARGET_OPTIONS

plan_phase: post-build

## Scope

Plural options --exclude-dirs, --exclude-files, --gitignore-files, --zips accept one or more targets, ending at the next option or a bare --. Singular options are unchanged.

## Steps

1. Pre-scan argv for plural groups (extract_multi_target_options, cln-zip.rb). Status: done.
2. Merge plural targets into the existing collections in parse_cli. Status: done.
3. Document plural options in help text and the usage comment. Status: done.
4. RED tests for each SC-MULTI criterion (test/cln_zip_test.rb). Status: done, written before step 1.

## Deviations

- RED tests and product code were written before the pre_implementation gate ran. Recorded in the CITDP leap_feedback.
- Two RED test inputs were wrong (ZIP path swallowed by a plural group) and were corrected before implementation.

## Verification

- `ruby test/cln_zip_test.rb`: 32 runs, 0 failures.
- Manual CLI run: `ruby cln-zip.rb app.zip --exclude-dirs node_modules dir1 --exclude-files '*.log'` removed 3 entries, kept 1.
- `--exclude-dirs=a` rejected, exit 2.
