# IMPL-CLN_ZIP_ZIP_IO_GO

Grammar-Version: v2

// [IMPL-CLN_ZIP_ZIP_IO_GO] [ARCH-CLN_ZIP_ZIP_IO_GO] [REQ-CLN_ZIP_GO_SPINE] [REQ-CLN_ZIP_SAFE_REPLACE] [REQ-CLN_ZIP_PRUNE_ENTRIES] Go spine copies kept ZIP entries as raw compressed bytes matching Ruby rubyzip copy_raw_entry semantics.

## RAW_COPY_ENTRIES

// [IMPL-CLN_ZIP_ZIP_IO_GO] [ARCH-CLN_ZIP_ZIP_IO_GO] [REQ-CLN_ZIP_SAFE_REPLACE] How: archive/zip OpenReader; for each kept entry CreateRaw plus OpenRaw copy compressed payload without recompression (stdlib CreateRaw/OpenRaw).

INPUT:
  source_path string
  kept_entry_names []string
  dest_writer ZipWriter raw mode

PRE:
  source_path exists and is readable ZIP
  dest_writer supports raw copy API

OUTPUT:
  error or nil
  archive comment preserved from source

POST:
  dest archive entry count equals len(kept_entry_names) plus directory entries policy matches Ruby
  compressed sizes unchanged vs source for each kept name

EFFECTS:
  writes dest_writer only

FAILURE_MODES:
  encrypted entry -> error matching REQ-CLN_ZIP_REJECT_UNSAFE_INPUT semantics
  unsupported compression method -> error

## VALIDATE_RUNTIME_ZIP_STACK

// [IMPL-CLN_ZIP_ZIP_IO_GO] [ARCH-CLN_ZIP_ZIP_IO_GO] [REQ-CLN_ZIP_GO_SPINE] How: error if raw copy API missing at init (Go build tag darwin).

PRE:
  runtime.GOOS == darwin

POST:
  RawCopyAvailable == true