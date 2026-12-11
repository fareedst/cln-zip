# Project overview — cln-zip

This document is the **maintainer and sponsor** view of **cln-zip**: product shape, evidence, and how **TIED** reads the repository.

For install and commands, use the [README](../README.md).

---

## 1. Preface

**Audience:** Maintainers and sponsors who need a whole-repo mental model before changing pruning behavior, CLI output, or TIED records.

**What this is:** A macOS-only CLI (primary **Ruby** implementation, optional **Go** spine in [`go/`](../go/)) that removes matching directory trees and files from ZIP archives **in place**, using manual globs and optional gitignore rules, with safety checks and atomic replacement.

**What this is not:** Not a replacement README; not a substitute for [AGENTS.md](../AGENTS.md) for agent and contributor obligations.

---

## 2. What this project does

Backup and deployment ZIPs often accumulate paths you do not want inside the archive (`.git`, `node_modules`, build caches, `.map` files). **cln-zip** opens each archive, classifies entries against exclude rules, copies kept entries as **raw compressed data** (no recompression), and replaces the original file only after verification. Failures are **per file** in a batch; unsafe inputs are rejected without modifying the source.

Trust boundaries: **macOS only**; requires **rubyzip** with `count_entries`, `write_buffer`, and `copy_raw_entry`. Not for signed JAR/APK-style containers where rewriting invalidates signatures.

---

## 3. Project map

| Unit | Role |
| --- | --- |
| `lib/cln_zip/*` | Library modules under `ClnZip::` (`EntryClassifier`, `RewritePlan`, `ZipTreePruner`, …); embedder diagrams in [`docs/cln-zip-library-api.md`](cln-zip-library-api.md) |
| `lib/cln_zip.rb` | Barrel load + top-level aliases for scripts/tests |
| `ClnZip::CLI` | `extract_multi_target_options`, `parse_cli`, main entry |
| `ClnZip::ZipTreePruner` | Per-archive orchestration: probe, lock, stage, validate, install; optional process hooks |
| `ClnZip::RewritePlan` | Read-only partition of kept vs removed entries |
| `ClnZip::EntryClassifier` | Entry matching (manual + gitignore) |
| `GitignoreRuleSet` / `GitignoreWildmatch` | Gitignore-format rules merged with manual excludes |
| `Reporter` / `Palette` | Text, JSONL, color, dry-run, `run_summary` |
| `cln-zip.rb` | CLI shim (`require lib/cln_zip`) |
| `go/cmd/clnzip` | Go CLI binary (`cln-zip-go` when built locally) |
| `go/clnzip` | Go embedder API (classifier, pruner, hooks) |
| `go/internal/clnzip/*` | Go modules behind the public API |
| `ts/src/clnzip` | TypeScript embedder API (classifier, pruner, hooks) |
| `ts/src/cmd/clnzip` | TypeScript CLI (`cln-zip-ts` when built) |
| `ts/src/internal/*` | TypeScript modules behind the public API |
| `testdata/archives/` | Class C byte fixtures for Ruby, Go, and TypeScript parity |
| `scripts/verify-spines.sh` | Tri-spine harness: Ruby tests, `go test ./...`, `npm test` under `ts/` |
| `scripts/verify-both.sh` | Alias to `verify-spines.sh` |
| `test/*_test.rb` | Minitest evidence mapped to `REQ-CLN_ZIP_*` |

**Fig 1 — modules and data flow**

```mermaid
%% palette: visual-encoding-standards (dom.*)
flowchart TB
  argv[argv]:::domHarnessBench
  parseCli[parse_cli]:::domHarnessBench
  pruner[ZipTreePruner]:::domAgentSurface
  gitignore[GitignoreRuleSet]:::domAgentSurface
  reporter[Reporter]:::domAgentSurface
  probe[archive_rewrite_plan]:::domAgentSurface
  lockPath[with_locked_source]:::domEvidenceAssurance
  rubyzip[rubyzip Zip File]:::domEvidenceAssurance
  argv --> parseCli --> pruner
  pruner --> gitignore
  pruner --> probe
  probe --> lockPath
  lockPath --> rubyzip
  pruner --> reporter
  classDef domHarnessBench fill:#fff3e0,stroke:#e65100
  classDef domAgentSurface fill:#e0f7fa,stroke:#006064
  classDef domEvidenceAssurance fill:#f3e5f5,stroke:#7b1fa2
```

---

## 4. Primary runtime path

**Fig 2 — main journey**

*Visual encoding (sequence):* Operator → `dom.harnessBench`; CLI parser → `dom.harnessBench`; `ZipTreePruner` / `archive_rewrite_plan` → `dom.agentSurface`; lock and rubyzip I/O → `dom.evidenceAssurance`; `Reporter` → `dom.agentSurface`.

```mermaid
sequenceDiagram
  participant Op as Operator
  participant Cli as parse_cli
  participant Pruner as ZipTreePruner
  participant Probe as archive_rewrite_plan
  participant Lock as with_locked_source
  participant Out as Reporter
  Op->>Cli: ruby cln-zip.rb opts archives.zip
  Cli->>Pruner: exclude rules, flags, zip paths
  loop Each ZIP path
    Pruner->>Probe: read-only partition
    alt probe error
      Pruner->>Out: error event
    else unchanged and not show_unchanged
      Note over Pruner: skip lock and success line
    else unchanged and show_unchanged
      Pruner->>Out: result unchanged
    else entries to remove
      Pruner->>Lock: exclusive flock dry-run or rewrite
      Lock->>Out: removed lines and result
    end
  end
  Pruner->>Out: run_summary when jsonl
```

---

## 5. Classification or domain rules

Entry **`prune?`** is implemented as `prunable_entry?`: manual directory globs (consecutive path components), manual file globs (suffix on non-directory entries), or gitignore last-match. Documented under **`REQ-CLN_ZIP_EXCLUDE_PATTERN_SEMANTICS`** and **`REQ-CLN_ZIP_GITIGNORE_RULES`**.

**Fig 3 — decision flow**

```mermaid
%% palette: visual-encoding-standards (dom.*)
flowchart TD
  entry[ZIP entry path]:::domAgentSurface
  dirMatch{exclude-dir match?}:::domAgentSurface
  fileMatch{exclude-file match?}:::domAgentSurface
  gitMatch{gitignore ignored?}:::domAgentSurface
  prune[prune entry]:::domEvidenceAssurance
  keep[keep entry]:::domEvidenceAssurance
  entry --> dirMatch
  dirMatch -->|yes| prune
  dirMatch -->|no| fileMatch
  fileMatch -->|yes| prune
  fileMatch -->|no| gitMatch
  gitMatch -->|yes| prune
  gitMatch -->|no| keep
  classDef domAgentSurface fill:#e0f7fa,stroke:#006064
  classDef domEvidenceAssurance fill:#f3e5f5,stroke:#7b1fa2
```

---

## 6. Product timeline (optional)

**Layer A — brownfield arc**

1. Core in-place pruner pipeline (`ARCH-CLN_ZIP_PRUNER_PIPELINE`).
2. Gitignore engine (`ARCH-CLN_ZIP_GITIGNORE_ENGINE`).
3. Plural argv pre-scan (`ARCH-CLN_ZIP_ARGV_PRESCAN`).
4. Reporter, dry-run, JSONL, color (`ARCH-CLN_ZIP_REPORTER`).
5. Read-only probe and quiet unchanged archives (`ARCH-CLN_ZIP_ARCHIVE_PROBE`; `REQ-CLN_ZIP_HIDE_UNCHANGED`).

---

## 7. Engineering follow-on (optional)

**Fig 4 — structure evolution**

Probe-before-lock reduces lock and rewrite work when an archive has nothing to remove and the operator did not pass `--show-unchanged`.

```mermaid
flowchart LR
  legacy[always flock then report]:::domAdaptivePractice
  current[probe then flock only if changed]:::domAdaptivePractice
  legacy -.->|REQ hide unchanged| current
  classDef domAdaptivePractice fill:#e8f5e9,stroke:#2e7d32
```

**Fig 5 — test pyramid**

| Layer | Count | Where |
| --- | ---: | --- |
| Unit | 46 | `test/` |
| Integration | 0 | — |
| **Total** | **46** | four Minitest files |

```mermaid
flowchart TB
  cln[cln_zip_test.rb x24]:::domEvidenceAssurance
  modes[output_modes_test.rb x7]:::domEvidenceAssurance
  hide[hide_unchanged_test.rb x7]:::domEvidenceAssurance
  multi[multi_target_options_test.rb x8]:::domEvidenceAssurance
  total[46 total]:::domEvidenceAssurance
  cln --> total
  modes --> total
  hide --> total
  multi --> total
  classDef domEvidenceAssurance fill:#f3e5f5,stroke:#7b1fa2
```

---

## 8. TIED mirror

| Mirror layer | Meaning | In this repo |
| --- | --- | --- |
| Intent | Problem and promises | `README.md`, `tied-project/requirements.yaml` (`REQ-CLN_ZIP_*`) |
| Structure | Module boundaries | `cln-zip.rb` classes and top-level CLI helpers |
| Behavior | Commands and I/O | `cln-zip.rb` header, `build_option_parser`, `Reporter` |
| Evidence | Runnable confidence | `test/*.rb` |
| Meta | Tracked follow-on work | `tied-project/working/`, `tied-project/features/`, `tied-project/non-tied-plans/` |

---

## 9. What lives under `tied-project/`

Client-owned **project** YAML and working artifacts. **`tied-bundle/`** is methodology (read-only); refresh via `tied-install.sh --refresh` from the TIED store.

**Fig 6 — TIED layout**

```mermaid
%% palette: visual-encoding-standards (dom.*)
flowchart TB
  product[cln-zip.rb and test]:::domHarnessBench
  tiedProject[tied-project client YAML]:::domTiedCorpus
  tiedBundle[tied-bundle methodology]:::domTiedCorpus
  agents[AGENTS.md]:::domMetaVocab
  product --> tiedProject
  tiedProject --> tiedBundle
  agents --> tiedProject
  classDef domHarnessBench fill:#fff3e0,stroke:#e65100
  classDef domTiedCorpus fill:#e7f0ff,stroke:#003366
  classDef domMetaVocab fill:#f5f5f5,stroke:#616161
```

---

## 10. Verify today

```bash
cd /Users/fareed/Documents/dev/ruby/cln-zip
ruby test/cln_zip_test.rb
ruby test/output_modes_test.rb
ruby test/hide_unchanged_test.rb
ruby test/multi_target_options_test.rb
```

Optional: confirm TIED MCP base path points at this repo’s `tied-project/` (read-only).

---

## 11. Appendix

**File map**

| Path | Notes |
| --- | --- |
| `cln-zip.rb` | Entire product |
| `test/` | Minitest suite |
| `tied-project/requirements.yaml` | Client requirements index |
| `tied-project/vocab/output-modes.md` | Dry-run, JSONL, color, hide unchanged |
| `tied-project/working/REQ-CLN_ZIP_*` | Per-feature plans and evidence |
| `tied-project/non-tied-plans/cln-zip-project-overview/` | This overview authoring plan |
| `docs/cln-zip-workflows.md` | Operator and batch workflow hub |
| `docs/cln-zip-cli-reference.md` | CLI grammar catalog, flags, recipes (`REQ-CLN_ZIP_CLI_GRAMMAR_CATALOG`) |
| `docs/cln-zip-library-api.md` | Embedder library API: load order, hooks, inner vs outer (`source_static`) |

**Glossary:** See [`tied-project/vocab/output-modes.md`](../tied-project/vocab/output-modes.md).

**Workflows:** See [`docs/cln-zip-workflows.md`](cln-zip-workflows.md).

**Library embedders:** See [`docs/cln-zip-library-api.md`](cln-zip-library-api.md).

**Plans (no secrets):** Feature work is tracked under `tied-project/working/` (for example `REQ-CLN_ZIP_HIDE_UNCHANGED/PLAN.md`). Operator shell notes in `notes/` are personal and are not copied into this document.