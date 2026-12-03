# Git hygiene receipt: REQ-CLN_ZIP_TS_SPINE

- **Date:** 2026-12-03
- **Tool:** `tied_git_hygiene` (`context_mode: plan_close_out`, `apply: false`)
- **Scoped REQ paths (this commit):**
  - `CHANGELOG.md`, `README.md`, `docs/PROJECT_OVERVIEW.md`
  - `scripts/verify-spines.sh`, `scripts/verify-both.sh` (delegate alias)
  - `ts/` (`package.json`, `package-lock.json`, `src/**`; exclude `node_modules/`, `dist/`)
  - `go/internal/clnzip/plan/rewrite.go` (LEAP line only if still in diff)
  - `tied-project/` indexes and detail for `*_GO` backfill, `*_TS`, `REQ-CLN_ZIP_TS_SPINE`
  - `tied-project/vocab/multi-language-implementation.md`, `routing.md`
  - `tied-project/working/REQ-CLN_ZIP_TS_SPINE/` (PLAN, gates, envelope, manifest, handoff)
- **Exclude:** `.claude/`, `notes/`, root `working/` alias, unrelated `REQ-CLN_ZIP_MULTI_TARGET_OPTIONS` drift, incidental `REQ-CLN_ZIP_GO_SPINE` evidence touch unless bundling tri-spine doc commit