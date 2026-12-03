# Risk assessment — REQ-CLN_ZIP_TS_SPINE

**depth_tier:** integrated (verification) · **gate_policy:** advisory · **assurance_profile:** baseline-functional · **research_profile:** integrated-agent

## Triggers (§7)

| Trigger | Applies | Notes |
| --- | --- | --- |
| External input | yes | ZIP archives from disk |
| Auth | no | |
| Network | no | |
| Persistence | yes | In-place archive rewrite |
| Strict close-out | no (advisory) | |

## Risks

| ID | Severity | Risk | Mitigation | Tokens |
| --- | --- | --- | --- | --- |
| R-01 | high | Go TIED gap blocks traceability for TS `composed_with` | `go-tied-wave-a-backfill` acceptance gate | REQ-CLN_ZIP_GO_SPINE, REQ-CLN_ZIP_TS_SPINE |
| R-02 | high | Node ZIP library recompresses | ARCH-CLN_ZIP_ZIP_IO_TS + Class C | ARCH-CLN_ZIP_ZIP_IO_TS, REQ-CLN_ZIP_SAFE_REPLACE |
| R-03 | medium | Tri-spine drift | `verify-spines.sh` + metric comments | REQ-CLN_ZIP_TS_SPINE |
| R-04 | medium | Async flock vs sync Ruby | ARCH-CLN_ZIP_MACOS_BOUNDARY_TS + hide-unchanged tests | REQ-CLN_ZIP_HIDE_UNCHANGED |
| R-05 | medium | Repeat Go partial enrollment on TS | Index all `*_TS` before RED | PROC-MULTI_LANGUAGE_CLIENT |

## Costly choices (sponsor defaults)

| Decision | Default | Rung |
| --- | --- | --- |
| Node ZIP stack | yauzl + yazl (pending Class C proof) | costly — deps + manual raw copy |
| Go backfill before TS | required | costly — large YAML/pseudo-code slice |
| Wave B `_RUBY` | defer | reversible |

## Lessons incorporated (from Go spine)

| Lesson | Action in TS initiative |
| --- | --- |
| Comment-only `*_GO` tokens | Backfill indexes first |
| ZIP_IO pseudo-code drift | LEAP Go pseudo-code; TS ARCH after Class C proof |
| `verify-both` naming | `verify-spines.sh` |

## Residual

Accepted under integrated advisory until verification; owner: maintainer; expiry: close_out.