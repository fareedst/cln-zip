# Test strategy — README multi-language experiment

**Scope:** Documentation-only change to [README.md](../../../README.md). No new product tests.

## Checks

| Id | Check | Pass criteria |
| --- | --- | --- |
| D-01 | Terminology | Matches [multi-language-implementation.md](../../vocab/multi-language-implementation.md): implementation spine, tri-spine, verify-spines, Class C, multi-target disambiguation |
| D-02 | Commands | Scripts and snippets match repo: `scripts/verify-spines.sh`, `scripts/dev-all.sh`, `scripts/verify-both.sh`, Go build path, `ts/package.json` scripts |
| D-03 | Links | Relative links from README resolve |
| D-04 | Visuals | Two Mermaid blocks; each essential claim restated in prose (documentation-principles §4) |
| D-05 | Time perspective | In-flight TIED work labeled Observation; harness green labeled Verified with command |
| D-06 | Duplication | No PROJECT_OVERVIEW sequence diagrams or IMPL/ARCH token tables copied |
| D-07 | Regression | `./scripts/verify-spines.sh` exit 0 (sanity; README-only should not affect) |

## Manual review

- Section order matches PLAN: experiment → Requirements → Library (Ruby) → …
- Heading depth ≤ 2 levels under new section
- **Fact** vs **Observation** vs **Verified** labels present where PLAN requires

## Evidence

Record D-01–D-07 outcomes in [evidence/session-handoff.md](./evidence/session-handoff.md) at build time.