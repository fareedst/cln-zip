# Traceable commit — non-tied-close (dev-all harness)

**prompt_type:** non-tied-close  
**plan:** `PLAN-CLN_ZIP_DEV_ALL_SCRIPT`  
**date:** 2026-12-03

## Staging map (scoped)

- `scripts/dev-all.sh`
- `.gitignore`
- `README.md`
- `tied-project/non-tied-plans/cln-zip-dev-all-script/`

## Excluded unrelated drift

- `.claude/`
- `notes/`
- `working/` (repo-root symlink/scratch)
- Other `tied-project/working/` or plan folders not part of this slice

## Gates

Unified TIED `close_out` not run (non-TIED sequence).

## Verification

S-01–S-06 per `test-strategy.md`; `shellcheck -x scripts/dev-all.sh`; `./scripts/verify-spines.sh` green before commit.

## Commit SHA

`e3e3c22`