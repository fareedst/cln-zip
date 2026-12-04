# Impact discovery — REQ-CLN_ZIP_TS_IMPL_PSEUDOCODE_BACKFILL

## TIED tokens

| Action | Tokens |
| --- | --- |
| **New** | `REQ-CLN_ZIP_TS_IMPL_PSEUDOCODE_BACKFILL` |
| **Mutate** | 12× `IMPL-CLN_ZIP_*_TS` detail YAML (path, status, traceability.tests repair) |
| **New files** | 10× `IMPL-*_TS-pseudocode.md` (ZIP_IO exists; refresh LEAP) |
| **Unchanged indexes** | `ARCH-*_TS`, product `REQ-*` (no new behavioral REQ) |

## Code touch

| Area | Change |
| --- | --- |
| `ts/**/*.test.ts` | Comment block-leads only (three-way) |
| `ts/src/**/*.ts` | Optional comment block-leads for production loci |
| `lib/`, `go/` | **None** |

## Vocab

RECORD in `tied-project/vocab/multi-language-implementation.md` if needed: **TS pseudo-code backfill** as post-spine LEAP pattern (optional one-line; not blocking plan).

## Checklist emphasis

Pseudo-code owner path dominates: `catalog-pseudocode-contracts` → `resolve-pseudocode` → `gate-pseudocode-validation` → `persist-implementation-records` → `three-way-alignment-*` → verification. Skip unit RED/GREEN for product logic.