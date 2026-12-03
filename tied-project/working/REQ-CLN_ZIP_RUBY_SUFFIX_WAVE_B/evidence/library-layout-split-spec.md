# LIBRARY_LAYOUT split spec — sponsor sign-off outline

**Authority:** [PLAN.md](../PLAN.md) · [token-rename-manifest.md](token-rename-manifest.md)

## Goal

Mirror Go/TS: **behavioral** layout ARCH (language-agnostic contract) + **per-spine** `ARCH-CLN_ZIP_LIBRARY_LAYOUT_RUBY` for Ruby `lib/cln_zip` load order.

## After split

### `ARCH-CLN_ZIP_LIBRARY_LAYOUT` (behavioral — unsuffixed)

| Field | Target content |
| --- | --- |
| `name` | Library module layout (behavioral) |
| `decision` | Cross-spine embedder contract: each spine exposes a library entry surface satisfying [REQ-CLN_ZIP_LIBRARY_API]; per-language load order and directory mapping live in `ARCH-CLN_ZIP_LIBRARY_LAYOUT_{RUBY,GO,TS}`. |
| `cross_references` | `REQ-CLN_ZIP_LIBRARY_API`, `REQ-TIED_MULTI_LANGUAGE_CLIENT`, `REQ-CLN_ZIP_RUBY_SUFFIX_WAVE_B` |
| `traceability.implementation` | `IMPL-CLN_ZIP_LIBRARY_LOAD_RUBY_RUBY`, `IMPL-CLN_ZIP_LIBRARY_LOAD_GO`, `IMPL-CLN_ZIP_LIBRARY_LOAD_TS` |
| `traceability.requirements` | `REQ-CLN_ZIP_LIBRARY_API` |
| `traceability.tests` | Ruby, Go, TS library load witnesses (unchanged paths) |

**Remove** Ruby-only load-order prose from this record (migrated to `_RUBY`).

### `ARCH-CLN_ZIP_LIBRARY_LAYOUT_RUBY` (new)

| Field | Target content |
| --- | --- |
| `name` | Ruby library layout |
| `decision` | `lib/cln_zip` load order: errors, palette, reporter, exclude, gitignore, entry_signature, rewrite_plan, pruner, cli. Barrel `lib/cln_zip.rb` sets aliases. No gemspec in this REQ. Ruby 3.3+. |
| `cross_references` | `REQ-CLN_ZIP_LIBRARY_API`, `REQ-CLN_ZIP_RUBY_SUFFIX_WAVE_B` |
| `traceability.implementation` | `IMPL-CLN_ZIP_LIBRARY_LOAD_RUBY_RUBY` |
| `traceability.requirements` | `REQ-CLN_ZIP_LIBRARY_API` |
| `traceability.tests` | `test/library_load_test.rb` |
| `status` | Active |

## Alignment references

| Spine | Existing layout ARCH |
| --- | --- |
| Go | `ARCH-CLN_ZIP_LIBRARY_LAYOUT_GO` |
| TypeScript | `ARCH-CLN_ZIP_LIBRARY_LAYOUT_TS` |

## Build order

1. Create `_RUBY` detail + index row.
2. Rewrite behavioral `ARCH-CLN_ZIP_LIBRARY_LAYOUT` body per table above.
3. Rename `IMPL-CLN_ZIP_LIBRARY_LOAD_RUBY` → `IMPL-CLN_ZIP_LIBRARY_LOAD_RUBY_RUBY` in same atomic pass as other IMPL rows.

## Acceptance

Sponsor diff shows behavioral decision with **no** Ruby file path list; `_RUBY` holds the migrated text from current `ARCH-CLN_ZIP_LIBRARY_LAYOUT.yaml`.