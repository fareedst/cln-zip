# `scripts/check-token-refs.sh` — build-time contract (optional slice)

**Satisfies:** `S-WB-03` · **PLAN** refine pass 11 · slice `grep-stale-tokens`

## Purpose

Fail closed when forbidden brownfield IMPL keys (pre-`_RUBY` names) appear outside documented allowlists.

## Interface

```text
scripts/check-token-refs.sh [MANIFEST] [COMPOSED_MANIFEST]
```

| Arg | Default | Role |
| --- | --- | --- |
| `MANIFEST` | `tied-project/working/REQ-CLN_ZIP_RUBY_SUFFIX_WAVE_B/evidence/token-rename-manifest.md` | Parses `## IMPL — rename` table **From** column |
| `COMPOSED_MANIFEST` | `.../composed-with-retarget-manifest.md` | Optional second pass for stale `composed_with` brownfield names (build may inline one file) |

## Behavior

1. Extract **From** tokens from manifest markdown tables (11 IMPL keys).
2. For each token, run `rg -F --count` with fixed globs:

   ```text
   --glob '!tied-project/working/**'
   --glob '!tied-bundle/**'
   --glob '!**/leap-proposals/**'
   ```

3. **Exit 0** — zero matches across all tokens (or only matches in allowlisted paths listed in manifest § Forbidden).
4. **Exit 1** — print `token:path:line` for each hit to stderr.
5. **Exit 2** — usage / manifest parse error.

## Non-goals

- Does not replace `tied_validate_consistency` (`S-WB-04`).
- Does not scan for suffixed `_RUBY` tokens.
- Not required if build slice uses raw `rg` one-liners from PLAN; script is normative wrapper for close-out evidence.

## Harness coupling

Run **after** `retarget-comments-docs`, **before** `verify-spines-regression`:

```bash
scripts/check-token-refs.sh   # optional until slice lands
scripts/verify-spines.sh
```