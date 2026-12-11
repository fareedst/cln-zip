# cln-zip — workflow hub

**Product:** cln-zip · **Stack:** Ruby CLI on macOS, rubyzip, local filesystem only (`hub_only`).

This hub lists **operator and batch workflows** inferred from static product sources. For module layout and TIED layout, see [Project overview](PROJECT_OVERVIEW.md).

---

## Comprehension source

| Field | Value |
| --- | --- |
| Evidence tier | **`source_static`** |
| Inputs read | `cln-zip.rb`, `README.md`, `docs/PROJECT_OVERVIEW.md`, `tied-project/requirements.yaml` (read-only) |
| EDPC | No `tied-project/working/*/evidence/edpc/` artifacts for this repo |
| Baseline revision | Not pinned (no automatic git) |

**Derived** content is labeled in section intros; **Declared** citations point at files or requirement tokens on disk.

---

## Verification gaps

- No production or observation-window capture; behavior claims stop at code and tests.
- No CI workflow file documents operator schedules; shell wrappers are out of repo scope.
- Backup ZIP layout on disk is operator-specific; docs use generic “glob of archives + exclude rules” only.
- External APIs, databases, UI channels, and EDPC comprehension meta (D*, E*, H*, I*) are **not evidenced** for this product.

---

## Related links

- [CLI operator reference](cln-zip-cli-reference.md) — grammar, flags, and task recipes
- [Project overview](PROJECT_OVERVIEW.md)
- [README](../README.md) — install and daily commands
- Machine evidence: `tied-project/working/REQ-CLN_ZIP_*/` (plans, envelopes)
- Plan for this hub: `tied-project/non-tied-plans/cln-zip-workflow-visualization/PLAN.md`
- [Library API hub](cln-zip-library-api.md) — `ClnZip::`, process hooks, barrel load order (embedders)

---

## Library embedders

This hub documents **operator** shell and batch flows through `cln-zip.rb`. For programmatic use (`EntryClassifier`, `RewritePlan.build`, `ZipTreePruner` hooks, top-level aliases), see [Library API hub](cln-zip-library-api.md). The CLI shim and `ClnZip::CLI.run!` share the same pruner stack; embedders typically pass `reporter: nil` and a `prune_files` block instead of duplicating A4 here.

---

## Workflow inventory

| Name | Class | Evidence tier | Citation | Section |
| --- | --- | --- | --- | --- |
| ShellOperatorRun | operator | source_static | `README.md`, `cln-zip.rb` `if $PROGRAM_NAME == __FILE__` | [A4](#a4-primary-operator-path) |
| BatchZipPrune | batch/ops | source_static | CLI help; `REQ-CLN_ZIP_CLI_CONTRACT` | [BatchZipPrune](#batchzipprune) |
| InPlaceRewrite | critical domain | source_static | `ZipTreePruner#prune_file` | [InPlaceRewrite](#inplacerewrite) |

**Inventory count:** 3

---

## A1 — System context

**Declared:** The operator runs a Ruby script from a shell with exclude patterns and one or more `.zip` paths. **Derived:** Typical use is pruning paths inside **backup or deployment ZIPs** before storage or handoff; exclude rules often mirror `.gitignore` from the current working directory when `--git-mode` is set.

```mermaid
flowchart LR
  operator[Operator shell]
  cli[cln-zip.rb]
  zips[ZIP files on disk]
  gitignore[Optional .gitignore in cwd]
  operator --> cli
  cli --> zips
  gitignore -.->|"Declared: --git-mode"| cli
```

---

## A2 — Solution topology

**Declared:** A single executable script (`cln-zip.rb`) contains CLI parsing, pruning logic, gitignore evaluation, and reporting. There is no long-running service, container, or network listener. **Derived:** Invocations are synchronous; the process exits with a documented status code when the batch completes or usage fails.

---

## A3 — Layer dependencies

**Declared:** argv is pre-scanned for plural options, then `OptionParser` builds options; `ZipTreePruner` owns archive I/O via rubyzip and uses `/bin/cp -p` for metadata-preserving replacement on macOS.

```mermaid
flowchart TB
  argv[argv]
  prescan[extract_multi_target_options]
  parser[parse_cli]
  pruner[ZipTreePruner]
  gitignore[GitignoreRuleSet]
  rubyzip[rubyzip]
  fs[Local filesystem]
  argv --> prescan --> parser --> pruner
  pruner --> gitignore
  pruner --> rubyzip --> fs
```

---

## A4 — Primary operator path

**Declared:** `ruby cln-zip.rb [OPTIONS] FILE.zip ...` (see `README.md`). Per-archive failures do not stop later paths in the same invocation (`REQ-CLN_ZIP_CLI_CONTRACT`).

```mermaid
sequenceDiagram
  participant Op as Operator
  participant Cli as parse_cli
  participant Pr as ZipTreePruner
  participant Rp as Reporter
  Op->>Cli: argv excludes zip paths flags
  Cli->>Pr: options and zip_paths
  loop Each zip path
    Pr->>Pr: prune_file
    alt failure
      Pr->>Rp: error
    else success hidden unchanged
      Note over Pr: no success line default
    else success with output
      Pr->>Rp: result and optional removed lines
    end
  end
  opt jsonl mode
    Pr->>Rp: run_summary
  end
```

---

## BatchZipPrune

**Declared:** Multiple ZIP arguments may be positional and/or passed via `--zips`. Failures are isolated per file; exit **1** when any prune fails, **2** on usage errors, **130** / **143** on INT/TERM (`REQ-CLN_ZIP_CLI_CONTRACT`). **Derived:** Operators often pass shell globs expanding to many backup archives with the same exclude set.

```mermaid
flowchart TD
  start[Start batch] --> parse[parse_cli]
  parse --> loop{More zip paths?}
  loop -->|yes| one[prune_file path]
  one --> ok{Error?}
  ok -->|yes| record[Record failure continue]
  ok -->|no| loop
  record --> loop
  loop -->|no| exit[Exit code from failures count]
```

---

## InPlaceRewrite

**Declared:** Each archive is opened read-only for `archive_rewrite_plan`. If nothing would be removed and `--show-unchanged` is off, the tool returns without exclusive lock. If entries would be removed (or unchanged must be shown), `with_locked_source` runs staging, validation, and atomic install (`REQ-CLN_ZIP_SAFE_REPLACE`, `REQ-CLN_ZIP_HIDE_UNCHANGED`). Unsafe inputs are rejected without modifying the source (`REQ-CLN_ZIP_REJECT_UNSAFE_INPUT`).

```mermaid
flowchart TD
  open[archive_rewrite_plan read-only]
  open --> safe{Probe safe?}
  safe -->|no| err[Reporter error]
  safe -->|yes| changed{Entries to remove?}
  changed -->|no| hide{show_unchanged?}
  hide -->|no| quiet[skipped_unchanged silent]
  hide -->|yes| reportU[Reporter unchanged line]
  changed -->|yes| lock[with_locked_source]
  lock --> dry{dry_run?}
  dry -->|yes| reportD[Reporter dry-run entries]
  dry -->|no| stage[Stage validate install_archive]
  stage --> reportC[Reporter changed result]
```

---

## Optional index

No satellite workflow files (`hub_only`). Future EDPC comprehension could add sections I1–I3 with machine paths under `tied-project/working/{REQ}/evidence/edpc/`.