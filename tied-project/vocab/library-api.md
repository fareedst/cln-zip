# Library API vocabulary

**Ownership:** Client-owned. REQ: `REQ-CLN_ZIP_LIBRARY_API`.

**Visual guide:** [docs/cln-zip-library-api.md](../../docs/cln-zip-library-api.md) (module map, inner/outer, hooks, CLI shim).

## entry classifier

`ClnZip::EntryClassifier` applies manual exclude-dir/file patterns and optional `GitignoreRuleSet` to ZIP entry path strings. Method `#prune?(entry_name)` mirrors the former `prunable_entry?` logic. `#each_decision` opens a ZIP read-only and yields `EntryDecision` values without rewrite safety gates.

## rewrite plan

`ClnZip::RewritePlan.build(path, classifier:)` returns a symbol-key Hash (`:changed`, `:removed`, `:kept`, `:removed_names`, …) after archive safety checks. Same contract as the internal archive probe used for hide-unchanged behavior.

## staging directory

On mutating rewrites, the TypeScript spine creates a co-located temporary **staging directory** (names prefixed `.archive.`) beside each archive for `stage.zip`; the pipeline removes the directory in `finally` after success or failure.

## process hook

Optional block on `ZipTreePruner#prune_files` receives event Hashes (`:type` → `:zip_result`, `:entry_removed`, `:warning`, `:error`, `:run_summary`). Reporter output is separate; pass `reporter: nil` to suppress stdout/stderr reporting.

## harness

CLI (`ClnZip::CLI`), `Reporter`, and `Palette` drive operator-facing behavior. The `cln-zip.rb` shim loads `lib/cln_zip.rb`.

## barrel alias

Top-level constants (`ZipTreePruner`, `parse_cli`, …) are permanent aliases to `ClnZip::*` for scripts and tests.