# Git hygiene receipt: REQ-CLN_ZIP_GO_SPINE

- **Date:** 2026-12-03
- **Tool:** `tied_git_hygiene` (`context_mode: plan_close_out`, `apply: false`)
- **Scoped REQ paths (this commit):**
  - `go/` (`go.mod`, `go.sum`, `cmd/clnzip`, `internal/clnzip/...`)
  - `scripts/verify-both.sh`
  - `.gitignore` (`/go/bin/`)
  - `tied-project/requirements.yaml`, `requirements/REQ-CLN_ZIP_GO_SPINE.yaml`
  - `tied-project/architecture-decisions.yaml`, `architecture-decisions/ARCH-CLN_ZIP_ZIP_IO_GO.yaml`
  - `tied-project/implementation-decisions.yaml`, `implementation-decisions/IMPL-CLN_ZIP_ZIP_IO_GO.yaml`, `IMPL-CLN_ZIP_ZIP_IO_GO-pseudocode.md`
  - `tied-project/semantic-tokens.yaml`
  - `tied-project/vocab/multi-language-implementation.md`, `tied-project/vocab/routing.md`
  - `tied-project/working/REQ-CLN_ZIP_GO_SPINE/`
- **Exclude:** `.claude/`, `notes/`, root `working/` alias, `tied-project/working/REQ-CLN_ZIP_MULTI_TARGET_OPTIONS/*` (unrelated drift)