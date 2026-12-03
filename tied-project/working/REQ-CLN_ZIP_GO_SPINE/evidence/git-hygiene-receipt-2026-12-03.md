# Git hygiene receipt: REQ-CLN_ZIP_GO_SPINE

- **Date:** 2026-12-03
- **Tool:** `tied_git_hygiene` (`context_mode: plan_close_out`, `apply: false`)
- **Scoped REQ paths (this commit):**
  - `CHANGELOG.md`, `README.md`, `docs/PROJECT_OVERVIEW.md`
  - `go/` (`go.mod`, `go.sum`, `cmd/clnzip`, `clnzip/`, `internal/clnzip/...`; exclude `go/bin/`)
  - `scripts/verify-both.sh`, `scripts/build-testdata-archives.rb`
  - `test/class_c_fixtures_test.rb`, `testdata/`
  - `tied-project/working/REQ-CLN_ZIP_GO_SPINE/` (envelope, gates, manifest, handoff)
- **Exclude:** `.claude/`, `notes/`, root `working/` alias, `tied-project/working/REQ-CLN_ZIP_MULTI_TARGET_OPTIONS/*` (unrelated drift)