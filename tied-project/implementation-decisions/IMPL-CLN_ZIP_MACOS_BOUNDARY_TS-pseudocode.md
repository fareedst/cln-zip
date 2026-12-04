# IMPL-CLN_ZIP_MACOS_BOUNDARY_TS

Grammar-Version: v2

// [IMPL-CLN_ZIP_MACOS_BOUNDARY_TS] [ARCH-CLN_ZIP_MACOS_BOUNDARY_TS] [REQ-CLN_ZIP_SAFE_REPLACE] [REQ-CLN_ZIP_TS_IMPL_PSEUDOCODE_BACKFILL] darwin exclusive flock and writability probes before in-place ZIP replace.

## WITH_EXCLUSIVE_LOCK

// [IMPL-CLN_ZIP_MACOS_BOUNDARY_TS] [ARCH-CLN_ZIP_MACOS_BOUNDARY_TS] [REQ-CLN_ZIP_SAFE_REPLACE] How: lstat file; validate writable; open r+; flock exnb; verify same inode; run fn; unlock.

INPUT:
  filePath string
  fn callback FileHandle

PRE:
  filePath regular writable file not symlink
  parent directory writable when present

OUTPUT:
  Promise T from fn

EFFECTS:
  Async: flock and file handle lifecycle

FAILURE_MODES:
  ENOENT -> not found
  symlink or not file -> SafetyError
  not writable -> SafetyError
  flock EAGAIN -> lock contention error
  inode changed after open -> SafetyError file changed while opening

TERMINATION:
  fn completes then lock released