# Class C test fixtures (`REQ-CLN_ZIP_GO_SPINE`)

Tracked ZIP archives for **prune** and **raw-copy** parity between Ruby and Go. Golden outputs are Ruby-authored; Go must match byte-for-byte when possible, otherwise **signature-level** raw parity (CRC, sizes, kept entry set) per `ValidateRewrittenArchive`.

| Path | Role |
| --- | --- |
| `archives/*.zip` | Input and Ruby-reference golden outputs |
| `archives/manifest.v1.json` | Scenario ids, exclude rules, SHA-256 digests |

Regenerate after changing entry layout or exclude semantics:

```bash
ruby scripts/build-testdata-archives.rb
```

Tests: `test/class_c_fixtures_test.rb`, `go/internal/clnzip/fixtures` (`TestClassCFixtureParityAfterPrune`).