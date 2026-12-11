# Git hygiene receipt — REQ-CLN_ZIP_ARCHIVE_QUERY

**Date:** 2026-12-11  
**Tool:** `tied_git_hygiene`  
**context_mode:** `plan_close_out`  
**apply:** `false`

## Preview summary

- Tracked dirty product/TIED paths include selection CLI wiring (Go/TS/Ruby), indexes, README, `scripts/verify-spines.sh`.
- Untracked REQ-scoped deliverables: `lib/cln_zip/selection/`, `go/internal/clnzip/selection/`, `ts/src/internal/selection/`, help-spec embeds, fixtures, archive-query tests, TIED REQ/ARCH/IMPL details, `tied-project/working/REQ-CLN_ZIP_ARCHIVE_QUERY/`.
- Excluded from staging: `.claude/`, regenerable `tied-bundle/working/` gate/inquiry JSON (gitignored via `tied-bundle/`).

## Decision

Preview only — no `apply: true`. Staging map in `proposed-commit-message.txt`.
