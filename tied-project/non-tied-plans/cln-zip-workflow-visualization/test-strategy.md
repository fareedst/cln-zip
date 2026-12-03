# Test strategy: cln-zip workflow visualization (docs-only)

**Scope:** Validate workflow doc accuracy against static product reads — not new tests.

## Proof boundaries

| Check | Method |
| --- | --- |
| Flow names match code | Manual map: inventory rows → `parse_cli`, `prune_files`, `prune_file` |
| No secret leakage | Grep new `docs/*` for `bkpdir`, home paths, host literals |
| Mermaid syntax | camelCase IDs; no spaces in node IDs |
| Product unchanged | Four Minitest files GREEN after doc pass |

## Self-check (workflow skill)

1. Hub includes verification gaps and evidence tier `source_static`.
2. Inventory table has three rows; hub_only respected (no satellite files).
3. Every **solid** edge in diagrams has prose citation (Declared/static).
4. D/E/H/I perspectives omitted with honest “not evidenced” lines.

## Commands

```bash
cd /Users/fareed/Documents/dev/ruby/cln-zip
ruby test/cln_zip_test.rb
ruby test/output_modes_test.rb
ruby test/hide_unchanged_test.rb
ruby test/multi_target_options_test.rb
```

Optional hygiene:

```bash
rg -i 'bkpdir|/Users/' docs/
```