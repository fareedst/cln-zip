# Test strategy: cln-zip project overview (docs-only)

**Scope:** Verify documentation accuracy and skill self-check — **not** new product tests. Plan mode; no RED files.

## Proof boundaries

| Layer | What it proves |
| --- | --- |
| Fig 5 / §10 counts | **46** `def test_` methods across four files (re-count before publish) |
| Mirror table | Named paths exist on disk at authoring time |
| Mermaid | Renders on GitHub (manual preview or sponsor review) |
| README commands | Copy-paste from verified `ruby test/...` invocations |

## Self-check (from store client-project-overview-writing.md)

1. README **Project overview** subsection exists; no fabricated install steps.
2. Figures 1–6 present or omissions listed in preservation report.
3. TIED mirror maps all five rows to real paths.
4. No secrets (e.g. backup paths in `notes/` are not copied into docs).

## Commands (regression guard while authoring)

Run after doc edits to ensure Fig 5 claims remain true:

```bash
cd /Users/fareed/Documents/dev/ruby/cln-zip
ruby test/cln_zip_test.rb
ruby test/output_modes_test.rb
ruby test/hide_unchanged_test.rb
ruby test/multi_target_options_test.rb
```

Optional count audit:

```bash
rg -c '^\s*def test_' test/
```

## Out of scope

- New Minitest files
- `tied_verify` status updates
- Composition/E2E