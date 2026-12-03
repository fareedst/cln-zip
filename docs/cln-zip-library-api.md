# cln-zip — library API (embedder hub)

**Product:** cln-zip · **Stack:** Ruby ≥ 3.3 (see `.ruby-version`), rubyzip, in-repo `lib/cln_zip/` — no gemspec.

This hub explains how **embedders** load `ClnZip::`, separate **inner** classification from **outer** in-place rewrite, and use **process hooks** without the CLI. Operator shell journeys stay in the [workflow hub](cln-zip-workflows.md). Narrative requirement: `REQ-CLN_ZIP_LIBRARY_API` (prose only; no TIED edits in this doc pass).

---

## Comprehension source

| Field | Value |
| --- | --- |
| Evidence tier | **`source_static`** |
| Inputs read | `lib/cln_zip.rb`, `lib/cln_zip/*.rb`, `cln-zip.rb`, `README.md` § Library, `tied-project/vocab/library-api.md` |
| EDPC | No `tied-project/working/*/evidence/edpc/` for this track |
| Baseline revision | Not pinned (no automatic git) |

**Declared** claims cite files on disk; **Derived** claims are labeled in section intros.

---

## Verification gaps

- No RubyGems packaging; consumers `require_relative` from the checkout.
- `ZipTreePruner` validates **macOS** and rubyzip raw-copy APIs at runtime (`lib/cln_zip/pruner.rb`).
- `#each_decision` opens a ZIP read-only but does **not** run `RewritePlan.build` safety gates — not a substitute before rewrite.
- No production observation window; hook and probe behavior stops at code and tests.

---

## Related links

- [Project overview](PROJECT_OVERVIEW.md) §3 — module map and operator Fig 1–2
- [Workflow hub](cln-zip-workflows.md) — operator and batch flows
- [Library vocabulary](../tied-project/vocab/library-api.md) — glossary terms
- Feature plan and evidence: `tied-project/working/REQ-CLN_ZIP_LIBRARY_API/`
- Docs plan: `tied-project/non-tied-plans/cln-zip-library-api-visualization/PLAN.md`

---

## Module and load order

**Declared:** `lib/cln_zip.rb` is the barrel. It requires children in a fixed order and defines **permanent top-level aliases** for scripts and tests.

| Order | File | Role |
| --- | --- | --- |
| — | `lib/cln_zip.rb` | Barrel + aliases |
| 1 | `errors.rb` | `ClnZip::PruneError`, `ClnZip::SafetyError` |
| 2 | `palette.rb` | ANSI color helpers |
| 3 | `reporter.rb` | Text / JSONL operator output |
| 4 | `exclude.rb` | `Exclude`, `EntryClassifier`, `EntryDecision` |
| 5 | `gitignore.rb` | `GitignoreRuleSet`, `load_gitignore_rules` |
| 6 | `entry_signature.rb` | Entry fingerprint helper |
| 7 | `rewrite_plan.rb` | `ClnZip::RewritePlan.build` |
| 8 | `pruner.rb` | `ClnZip::ZipTreePruner` |
| 9 | `cli.rb` | `ClnZip::CLI` |

`lib/cln_zip/cli_wip.rb` is **not** in the barrel require chain and is omitted here.

**Acyclic rule:** `exclude` and `gitignore` do not require `pruner`; `rewrite_plan` requires `exclude`, `entry_signature`, and rubyzip; `pruner` requires `rewrite_plan` and `reporter`.

### Diagram 1 — barrel topology

```mermaid
flowchart TB
  barrel[lib/cln_zip.rb]
  err[errors]
  pal[palette]
  rep[reporter]
  exc[exclude]
  git[gitignore]
  sig[entry_signature]
  plan[rewrite_plan]
  pru[pruner]
  cli[cli]
  barrel --> err
  barrel --> pal
  barrel --> rep
  barrel --> exc
  barrel --> git
  barrel --> sig
  barrel --> plan
  barrel --> pru
  barrel --> cli
  aliases[TopLevelAliases]
  barrel -.-> aliases
```

---

## Inner vs outer

| Layer | Types | Responsibility |
| --- | --- | --- |
| **Inner** | `EntryClassifier`, `RewritePlan`, `GitignoreRuleSet`, `entry_signature` | Path-string classification; read-only partition of entries; gitignore evaluation |
| **Outer I/O** | `ZipTreePruner` | Lock, stage, validate, install; optional process-hook block |
| **Harness** | `CLI`, `Reporter`, `Palette` | argv, exit codes, stdout/stderr / JSONL |
| **Shim** | `cln-zip.rb` | `require_relative "lib/cln_zip"`; `ClnZip::CLI.run!` when executed as main |

### Diagram 2 — inspect vs rewrite

```mermaid
flowchart LR
  subgraph innerPath [Inner inspect only]
    clf[EntryClassifier]
    each[each_decision]
    probe[RewritePlan.build]
    clf --> each
    clf --> probe
  end
  subgraph outerPath [Outer mutation]
    pruner[ZipTreePruner]
    lock[with_locked_source]
    install[install_archive]
    pruner --> probe
    pruner --> lock
    lock --> install
  end
  embedder[Embedder script]
  embedder --> innerPath
  embedder --> outerPath
```

**Derived:** Use `RewritePlan.build` before any write when you need the same safety checks as hide-unchanged probing. Use `#each_decision` only for lightweight per-entry labels.

---

## Public API quick reference

### Entry classifier (`lib/cln_zip/exclude.rb`)

| Method | Behavior |
| --- | --- |
| `#prune?(entry_name)` | `true` if manual exclude or gitignore matches |
| `#each_decision(zip_path)` | Enumerator; yields `EntryDecision` (`:entry`, `:decision` as `:keep` / `:prune`) |

### Rewrite plan (`lib/cln_zip/rewrite_plan.rb`)

`ClnZip::RewritePlan.build(source_path, classifier:)` returns a Hash:

| Key | Meaning |
| --- | --- |
| `:changed` | Whether any entry would be removed |
| `:removed` | Count removed |
| `:kept` | Count kept |
| `:removed_names` | Array of entry path strings |
| `:signatures` | Reserved; empty in current build |
| `:comment` | ZIP comment bytes |

Raises `ClnZip::SafetyError` on unsupported archives (symlinks, encryption, CD mismatch, preamble, etc.).

### Zip tree pruner (`lib/cln_zip/pruner.rb`)

| Concern | Detail |
| --- | --- |
| `#initialize` | `exclude_dirs`, `exclude_files`, optional `gitignore`; `reporter: :default` or custom / `nil` |
| `#prune_files(paths, &block)` | Batch loop; yields hook events when block given |
| Reporter | Default `Reporter` mirrors CLI; `reporter: nil` suppresses built-in reporting |

### Process hook events

**Declared:** `emit_process_event` in `pruner.rb` yields Hashes with `:type`:

| `:type` | When | Typical keys |
| --- | --- | --- |
| `:entry_removed` | Each removed name on a changed archive | `:zip`, `:entry`, `:dry_run` |
| `:zip_result` | After each archive | `:zip`, `:removed`, `:kept`, `:changed`, `:dry_run` |
| `:warning` | Non-fatal I/O notes | `:zip`, `:message` |
| `:error` | Per-path failure in batch | `:zip`, `:message` |
| `:run_summary` | End of batch | `:processed`, `:failed`, `:skipped_unchanged`, `:dry_run` |

JSONL field names on `Reporter` use string `event` values (`zip_result`, `entry_removed`, …) in `lib/cln_zip/reporter.rb`; hook hashes use symbol `:type` for the same lifecycle.

---

## Embedder paths

### Inspect-only (no write)

```ruby
require_relative "lib/cln_zip"

classifier = ClnZip::EntryClassifier.new(exclude_dirs: ["node_modules"], exclude_files: ["*.map"])
plan = ClnZip::RewritePlan.build("dist/app.zip", classifier: classifier)
# plan[:changed], plan[:removed_names], ...
```

**Declared:** Snippet pattern matches `README.md` § Library.

### Hook-driven prune (suppress reporter)

```ruby
events = []
ClnZip::ZipTreePruner.new(
  exclude_dirs: ["node_modules"],
  exclude_files: ["*.map"],
  reporter: nil
).prune_files(["dist/app.zip"]) { |e| events << e }
```

**Derived:** The block receives events **in addition** to reporter output when both are present; with `reporter: nil`, only the block (and raised errors) drive observability.

### Diagram 3 — embedder sequences

```mermaid
sequenceDiagram
  participant Emb as Embedder
  participant Clf as EntryClassifier
  participant Plan as RewritePlan
  participant Pru as ZipTreePruner
  Emb->>Clf: new excludes gitignore
  alt inspect only
    Emb->>Plan: build path classifier
    Plan-->>Emb: changed removed_names
  else hook driven rewrite
  Emb->>Pru: new reporter nil
    Emb->>Pru: prune_files paths block
    loop each archive
      Pru-->>Emb: type entry_removed zip_result
    end
    Pru-->>Emb: type run_summary
  end
```

---

## CLI shim path

**Declared:** `cln-zip.rb` loads the barrel and delegates to `ClnZip::CLI.run!`. No process hook block; default reporter handles stdout/JSONL.

For the operator journey, see [workflows A4](cln-zip-workflows.md#a4-primary-operator-path).

### Diagram 4 — shim to pruner

```mermaid
sequenceDiagram
  participant Op as Operator
  participant Shim as cln_zip.rb
  participant CLI as ClnZip CLI
  participant Pru as ZipTreePruner
  participant Rep as Reporter
  Op->>Shim: ruby cln_zip.rb args
  Shim->>CLI: run!
  CLI->>CLI: parse_cli
  CLI->>Pru: new default reporter
  CLI->>Pru: prune_files zip_paths
  Pru->>Rep: result summary errors
  CLI-->>Op: exit code
```

---

## Barrel aliases and require paths

**Declared:** After `require_relative "lib/cln_zip"`:

| Top-level | `ClnZip::` target |
| --- | --- |
| `ZipTreePruner` | `ClnZip::ZipTreePruner` |
| `GitignoreRuleSet` | `ClnZip::GitignoreRuleSet` |
| `GitignoreWildmatch` | `ClnZip::GitignoreWildmatch` |
| `Reporter`, `Palette` | Same under namespace |
| `parse_cli`, `load_gitignore_rules`, … | Delegate to `ClnZip::CLI` or loaders |

`require_relative "cln-zip"` (via `cln-zip.rb`) loads the same barrel and is what legacy tests use; new embedder code may require `lib/cln_zip` directly.

---

## Tests

Optional smoke after doc edits:

```bash
ruby test/library_load_test.rb
```

**Inventory count:** 9 files under `lib/cln_zip/` + barrel (`lib/cln_zip.rb`) + shim (`cln-zip.rb`).

**Mermaid count in this file:** 4