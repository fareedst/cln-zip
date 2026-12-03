# Test strategy — REQ-CLN_ZIP_RUBY_SUFFIX_WAVE_B

**depth_tier:** minimal · **gate_policy:** advisory

## Nature of change

TIED token migration and comment/doc traceability only. **No new assertions**; proof is regression + static stale-token gate.

## Active spines (unchanged harness)

| Language | Harness | Mode B path (optional) |
| --- | --- | --- |
| Ruby | `scripts/verify-spines.sh` (Ruby leg) | `test/` |
| Go | same script | `go/...` |
| TypeScript | same script | `ts/src/` |

## Parity classes

| Class | Wave B use |
| --- | --- |
| A | Existing metrics must stay green — no witness changes |
| B | N/A |
| C | N/A |

## Verification commands (build + close-out)

```bash
scripts/verify-spines.sh
# optional after grep-stale-tokens slice:
# scripts/check-token-refs.sh
```

## Satisfaction audit (REQ criteria draft)

| id | metric | check |
| --- | --- | --- |
| S-WB-01 | `verify_spines_unchanged` | `scripts/verify-spines.sh` exit 0 |
| S-WB-02 | `ruby_impl_ruby_suffix` | 11 `IMPL-*_RUBY` in index + detail |
| S-WB-03 | `stale_unsuffixed_refs_zero` | manifest deny-list `rg` clean |
| S-WB-04 | `tied_validate_consistency_project` | project indexes valid |

## Refine-plan pass 4

- Deny lists: [token-rename-manifest.md](evidence/token-rename-manifest.md), [composed-with-retarget-manifest.md](evidence/composed-with-retarget-manifest.md).
- Six pseudo-code sidecars rename with IMPL (`PLAN.md` §16).

## Refine-plan pass 5

- REQ criteria source of truth: [req-enrollment-draft.yaml](evidence/req-enrollment-draft.yaml) (enroll at build).
- Stale-token script contract: [check-token-refs-script-spec.md](evidence/check-token-refs-script-spec.md).