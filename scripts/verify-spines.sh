#!/usr/bin/env bash
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT"
ruby test/cln_zip_test.rb
ruby test/output_modes_test.rb
ruby test/hide_unchanged_test.rb
ruby test/multi_target_options_test.rb
ruby test/library_load_test.rb
ruby test/entry_classifier_test.rb
ruby test/rewrite_plan_test.rb
ruby test/process_hooks_test.rb
ruby test/class_c_fixtures_test.rb
ruby test/archive_query_test.rb
ruby test/help_examples_test.rb
(cd go && go test ./...)
(cd ts && npm test)