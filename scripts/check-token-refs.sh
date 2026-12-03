#!/usr/bin/env bash
# [REQ-CLN_ZIP_RUBY_SUFFIX_WAVE_B] stale unsuffixed IMPL deny-list gate (S-WB-03).
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd -P)"
REPO_ROOT="$(cd "${SCRIPT_DIR}/.." && pwd -P)"

MANIFEST="${1:-${REPO_ROOT}/tied-project/working/REQ-CLN_ZIP_RUBY_SUFFIX_WAVE_B/evidence/token-rename-manifest.md}"
if [[ ! -f "${MANIFEST}" ]]; then
  echo "DIAGNOSTIC: manifest not found: ${MANIFEST}" >&2
  exit 2
fi

TOKENS=(
  IMPL-CLN_ZIP_ARCHIVE_PROBE
  IMPL-CLN_ZIP_ARGV_PRESCAN
  IMPL-CLN_ZIP_COLOR
  IMPL-CLN_ZIP_DRY_RUN
  IMPL-CLN_ZIP_ENTRY_CLASSIFIER
  IMPL-CLN_ZIP_GITIGNORE_ENGINE
  IMPL-CLN_ZIP_LIBRARY_LOAD
  IMPL-CLN_ZIP_MACOS_BOUNDARY
  IMPL-CLN_ZIP_PROCESS_HOOKS
  IMPL-CLN_ZIP_PRUNER_PIPELINE
  IMPL-CLN_ZIP_REPORTER
)

RG_GLOBS=(
  --glob '!tied-project/working/**'
  --glob '!tied-bundle/**'
  --glob '!**/leap-proposals/**'
  --glob '!tied-project/citdp/**'
)

cd "${REPO_ROOT}"
failures=0
for token in "${TOKENS[@]}"; do
  # Fixed-string match would hit suffixed tokens (e.g. *_RUBY); require token boundary.
  pattern="${token}(?!_)"
  if rg -P --no-heading "${RG_GLOBS[@]}" --glob '!scripts/check-token-refs.sh' "${pattern}" . >/tmp/check-token-refs-hits.txt 2>/dev/null; then
    while IFS= read -r line; do
      [[ -z "${line}" ]] && continue
      echo "${token}:${line}" >&2
      failures=1
    done </tmp/check-token-refs-hits.txt
  fi
done
rm -f /tmp/check-token-refs-hits.txt

if [[ "${failures}" -ne 0 ]]; then
  exit 1
fi
echo "DEBUG: stale unsuffixed IMPL deny-list clean"
exit 0