# Risk assessment — REQ-CLN_ZIP_ARCHIVE_QUERY

depth_tier: integrated  
gate_policy: advisory  
assurance_profile: baseline-functional  
research_profile: integrated-agent  

## Risks

| Risk | Mitigation | Owner |
| --- | --- | --- |
| Matcher drift across Ruby/Go/TS | fixtures/selection/vectors.json parity class C | implementer |
| Large single REQ scope | executable help-spec ci examples; incremental spine GREEN | sponsor |
| ZIP mtime edge cases | synthetic fixture entries with fixed mtime | implementer |

Residual risk accepted per citdp-draft.yaml through 2027-12-31 (Fareed Stevenson).