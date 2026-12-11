# Impact discovery — REQ-CLN_ZIP_ARCHIVE_QUERY

## New tokens

REQ-CLN_ZIP_ARCHIVE_QUERY; ARCH-CLN_ZIP_SELECTION_PIPELINE; ARCH-CLN_ZIP_SELECTION_ENGINE; IMPL selection engine/pipeline/help × RUBY/GO/TS.

## Affected modules

- Ruby: `lib/cln_zip/cli.rb`, new `lib/cln_zip/selection/*`, `lib/cln_zip/reporter.rb`
- Go: `go/internal/clnzip/cli`, new `go/internal/clnzip/selection`
- TS: `ts/src/internal/cli`, new `ts/src/internal/selection`

## Extended REQs

REQ-CLN_ZIP_CLI_CONTRACT (--list exclude exception), REQ-CLN_ZIP_OUTPUT_MODES (JSONL event split), REQ-CLN_ZIP_LIBRARY_API (SelectionEngine facade).