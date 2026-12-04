# Adversarial inquiry — pre-implementation N/A

**Request:** `REQ-CLN_ZIP_TS_IMPL_PSEUDOCODE_BACKFILL`  
**depth_tier:** minimal  
**gate_policy:** advisory

Integrated Mode B (`sub-adversarial-inquiry-pass` on `ts/src/`) is **not applicable** at pre-implementation: no executable contract change; work is pseudo-code and comment alignment against green tests.

**Falsification** instead uses:

- `pseudocode_validate` / `pseudocode_analyze` vs sidecar files
- `scripts/verify-spines.sh` regression
- Three-way block-lead audit per `test-strategy.md`

Sponsor may optionally run integrated inquiry post-close-out; not a gate for this REQ at minimal depth.