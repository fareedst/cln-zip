# IMPL-CLN_ZIP_ZIP_IO_TS

Grammar-Version: v2

// [IMPL-CLN_ZIP_ZIP_IO_TS] [ARCH-CLN_ZIP_ZIP_IO_TS] [REQ-CLN_ZIP_TS_SPINE] [REQ-CLN_ZIP_SAFE_REPLACE] [REQ-CLN_ZIP_PRUNE_ENTRIES] TypeScript spine copies kept ZIP entries as raw compressed bytes matching Ruby rubyzip copy_raw_entry and Go CreateRaw/OpenRaw semantics via yauzl read and yazl stored entry write.

## RAW_COPY_ENTRIES

// [IMPL-CLN_ZIP_ZIP_IO_TS] [ARCH-CLN_ZIP_ZIP_IO_TS] [REQ-CLN_ZIP_SAFE_REPLACE] How: yauzl openRead; for each kept entry yazl addReadStream with same compressed size and CRC; no deflate recompression.

INPUT:
  source_path string
  kept_entry_names string[]
  dest_yazl YazlWriter

PRE:
  source_path exists and is readable ZIP
  dest_yazl accepts addReadStream with store (method 0) or raw metadata from source

OUTPUT:
  error or undefined
  archive comment preserved from source central directory

POST:
  dest archive entry count matches kept_entry_names plus directory policy matches Ruby
  compressed sizes unchanged vs source for each kept name

EFFECTS:
  writes dest_yazl only

FAILURE_MODES:
  encrypted entry -> error matching REQ-CLN_ZIP_REJECT_UNSAFE_INPUT semantics
  unsupported compression method -> error
  yazl cannot represent raw local header -> error before partial write

## VALIDATE_NODE_ZIP_STACK

// [IMPL-CLN_ZIP_ZIP_IO_TS] [ARCH-CLN_ZIP_ZIP_IO_TS] [REQ-CLN_ZIP_TS_SPINE] How: module init verifies yauzl and yazl support stored/raw copy path on darwin.

PRE:
  process.platform === 'darwin'

POST:
  RawCopyAvailable === true