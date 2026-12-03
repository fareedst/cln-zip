# Test strategy: cln-zip library API visualization (docs-only)

**Scope:** Validate embedder API doc accuracy against static `lib/` reads — not new tests.

## Proof boundaries

| Check | Method |
| --- | --- |
| Module inventory | Every row in PLAN source table exists; `cli_wip.rb` absent from doc |
| Hook event types | Doc `:type` set equals `pruner.rb` `emit_process_event` payloads (`:entry_removed`, `:zip_result`, `:warning`, `:error`, `:run_summary`) |
| RewritePlan keys | Doc keys match `rewrite_plan.rb` return Hash (`:changed`, `:removed`, `:kept`, `:removed_names`, …) |
| Barrel aliases | Listed names match `lib/cln_zip.rb` and `test/library_load_test.rb` expectations |
| No secret leakage | `rg` new doc for home paths, operator note literals |
| Mermaid syntax | camelCase IDs; no spaces in node IDs; no `classDef` in new hub |
| Product unchanged | Optional: `ruby test/library_load_test.rb` GREEN (library surface smoke) |

## Self-check (workflow skill, adapted)

1. Hub includes comprehension source, verification gaps, evidence tier `source_static`.
2. **≥ 4** Mermaid blocks: topology, inner/outer, embedder, CLI.
3. Every solid diagram edge has Declared citation (`lib/…` or README snippet).
4. Inner vs outer clearly states `each_decision` is **not** a substitute for `RewritePlan.build` before rewrite.
5. Workflows hub cross-link present; operator A4 not duplicated wholesale.

## Commands

```bash
cd /Users/fareed/Documents/dev/ruby/cln-zip
ruby test/library_load_test.rb
```

Full suite optional (parent REQ hygiene, unchanged by docs):

```bash
ruby test/cln_zip_test.rb
ruby test/output_modes_test.rb
ruby test/hide_unchanged_test.rb
ruby test/multi_target_options_test.rb
```

Hygiene:

```bash
rg -i 'bkpdir|/Users/' docs/cln-zip-library-api.md
```