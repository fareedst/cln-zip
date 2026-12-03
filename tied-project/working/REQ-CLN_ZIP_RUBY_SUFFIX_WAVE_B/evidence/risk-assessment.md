# Risk assessment — REQ-CLN_ZIP_RUBY_SUFFIX_WAVE_B

**depth_tier:** minimal · **gate_policy:** advisory

| id | severity | risk | mitigation |
| --- | --- | --- | --- |
| R-01 | high | Partial `tied_token_rename` | Manifest + atomic commit; LEAP proposal if tool limits batch |
| R-02 | medium | LIBRARY_LAYOUT split wrong | Split slice first; behavioral vs `*_RUBY` review |
| R-03 | low | Stale refs in lib/test comments | grep-stale-tokens slice |
| R-04 | low | Scope creep into Ruby refactor | PLAN non-goals; verify-spines regression |

**Costly choice:** none (reversible taxonomy).

**Wave B:** accepted as optional hygiene post tri-spine; owner: maintainer.