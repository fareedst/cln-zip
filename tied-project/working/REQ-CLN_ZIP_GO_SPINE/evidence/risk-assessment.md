# Risk assessment — REQ-CLN_ZIP_GO_SPINE

**depth_tier:** integrated · **gate_policy:** advisory · **assurance_profile:** baseline-functional · **research_profile:** integrated-agent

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
| R-01 | high | Go ZIP rewrite recompresses; parity breaks | ARCH-CLN_ZIP_ZIP_IO_GO + yeka/zip + Class C byte fixtures | ARCH-CLN_ZIP_ZIP_IO_GO, REQ-CLN_ZIP_SAFE_REPLACE |
| R-02 | medium | Dual-spine drift | Shared `// metric:` comments; verify-both.sh | REQ-CLN_ZIP_GO_SPINE |
| R-03 | medium | Token index churn | Wave A `_GO` only | PROC-MULTI_LANGUAGE_CLIENT |

## Costly choices (sponsor defaults)

| Decision | Default | Rung |
| --- | --- | --- |
| Go ZIP library | github.com/yeka/zip | costly — third-party dep |
| Wave B `_RUBY` rename | defer | reversible |

## Residual

Accepted under integrated advisory until verification gate; owner: maintainer; expiry: close_out.