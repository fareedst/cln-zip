# Risk assessment — REQ-CLN_ZIP_TS_IMPL_PSEUDOCODE_BACKFILL

**depth_tier:** minimal · **gate_policy:** advisory · **async_in_scope:** true

| id | severity | risk | mitigation |
| --- | --- | --- | --- |
| R-01 | high | Pseudo-code documents behavior not in shipped `ts/src` | LEAP from code + green tests as authority |
| R-02 | medium | Stale `traceability.tests` paths block three-way | `repair-ts-traceability-paths` slice first |
| R-03 | medium | Async catalog rows omitted on Node modules | `async_in_scope: true`; catalog in `gate-pseudocode` |
| R-04 | low | Scope creep into product refactors | PLAN non-goals; harness regression |

**Costly choice (locked):** full behavioral pseudo-code depth vs thin GO stubs — **full behavioral** (see PLAN pass 1).

**Reversible choices:** comment-only three-way edits; path repair in IMPL YAML.

**Eligibility triggers:** none matched (`eligibility_triggers_matched: []` in CITDP); integrated inquiry N/A at pre-implementation.