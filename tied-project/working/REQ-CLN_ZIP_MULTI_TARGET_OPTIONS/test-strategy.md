# Test strategy: REQ-CLN_ZIP_MULTI_TARGET_OPTIONS

| Criterion | Test |
| --- | --- |
| SC-MULTI-01 plural expands to singular, ends at next option | test_plural_exclude_dirs_expands_to_singular, test_plural_group_ends_at_next_option |
| SC-MULTI-02 --zips collects ZIPs with positional ZIPs | test_zips_option_collects_archives, test_plural_options_end_to_end_prune |
| SC-MULTI-03 plural with no targets raises | test_plural_option_without_targets_raises |
| SC-MULTI-04 --opt=value rejected | test_equals_form_is_rejected |
| Bare -- ends group | test_bare_double_dash_ends_plural_group |
| --gitignore-files loads each file | test_gitignore_files_plural_loads_each_file |

Regression: the 24 pre-existing tests run unchanged.
Manual: CLI run on a temp ZIP, plus the `=` form and `--help`.
Proof boundary: unit and CLI runs cover one ZIP per invocation for the ZIP-list tests.
