# PLAN: REQ-CLN_ZIP_LIBRARY_API

plan_phase: post-build

## Context

**cln-zip** ships as a single [`cln-zip.rb`](../../../cln-zip.rb) script (~1,300 lines). Tests [`require_relative "../cln-zip"`](../../../test/cln_zip_test.rb) and reference **top-level** constants (`ZipTreePruner`, `GitignoreRuleSet`, `parse_cli`, `extract_multi_target_options`). The sponsor asked to **package high-level behavior as an in-repo library** (no gemspec), expose **classification and probe algorithms** in Ruby-friendly form, and separate **inner** (pure/decision) logic from **outer** (I/O, CLI, reporting) with **yield / process hooks**.

Prior features ([`REQ-CLN_ZIP_HIDE_UNCHANGED`](../../requirements/REQ-CLN_ZIP_HIDE_UNCHANGED.yaml)) already named **`archive_rewrite_plan`** as the read-only probe seam ([`ARCH-CLN_ZIP_ARCHIVE_PROBE`](../../architecture-decisions/ARCH-CLN_ZIP_ARCHIVE_PROBE.yaml)). This change **extracts modules** and **formalizes** that seam as public API without changing CLI semantics.

## Decisions (confirmed with sponsor)

| Topic | Decision |
| --- | --- |
| Distribution | `lib/cln_zip/` tree + thin `cln-zip.rb`; **no** gemspec / RubyGems |
| API scope | **Full stack**: classifier, rewrite plan, `ZipTreePruner`, hooks + existing `Reporter` |
| Namespace | Types live under `ClnZip::`; **permanent top-level aliases** in barrel for tests and one-liner scripts (`ZipTreePruner = ClnZip::ZipTreePruner`, etc.) |
| Ruby version | **3.3.3** via rbenv (verified 2026-12-03); project floor **>= 3.3** for library work |
| Value types | **`Data.define`** for small library types (`EntryDecision`, optional `ProcessEvent`); **`RewritePlan.build` returns a Hash** with symbol keys so embedders and existing probe logic keep `plan[:changed]` |
| Tooling | Add repo **`.ruby-version`** with `3.3.3`; mention rbenv in README prerequisites |
| CLI / exit / JSONL | **Unchanged**; only load path and file layout change |
| Hooks vs reporter | **Default**: reporter only (current behavior). **Block/hooks**: receive events **in addition** when given; pass `reporter: nil` (or document equivalent) to suppress built-in stdout when embedder handles all output |

## Architecture

```mermaid
flowchart TB
  subgraph harness [Harness outer]
    CLI[ClnZip CLI module]
    Rep[Reporter Palette]
  end
  subgraph core [Core inner]
    Exc[Exclude EntryClassifier]
    Git[GitignoreRuleSet]
    Plan[RewritePlan]
    Sig[entry_signature]
  end
  subgraph io [I/O outer]
    Pruner[ZipTreePruner]
  end
  CLI --> Pruner
  CLI --> Git
  Pruner --> Plan
  Pruner --> Exc
  Pruner --> Git
  Pruner --> Rep
  Plan --> Exc
  Plan --> Sig
```

### Module files (load order)

```text
lib/cln_zip.rb              # module ClnZip; requires children; top-level aliases
lib/cln_zip/palette.rb
lib/cln_zip/reporter.rb
lib/cln_zip/exclude.rb      # ExcludePattern, ClnZip::EntryClassifier
lib/cln_zip/gitignore.rb
lib/cln_zip/entry_signature.rb
lib/cln_zip/rewrite_plan.rb # ClnZip::RewritePlan.build
lib/cln_zip/pruner.rb       # ZipTreePruner
lib/cln_zip/cli.rb
cln-zip.rb                  # require lib/cln_zip; ClnZip::CLI.run if $PROGRAM_NAME
```

**Require acyclic rule:** `exclude` and `gitignore` must not require `pruner`. `rewrite_plan` requires `exclude`, `entry_signature`, `zip`. `pruner` requires `rewrite_plan`, `reporter`.

### Inner vs outer contracts

| Layer | Type | Responsibility |
| --- | --- | --- |
| Inner | `ClnZip::EntryClassifier` | ` #prune?(entry_name)` — same semantics as today’s `prunable_entry?` |
| Inner | `ClnZip::RewritePlan.build(path, classifier:)` | Read-only open, **safety pre-checks** + partition → `changed`, `removed`, `kept`, `removed_names`, … |
| Inner | `ClnZip::GitignoreRuleSet` | Unchanged public surface; optional `ClnZip::Exclude.parse_pattern` as `module_function` helpers |
| Outer | `ClnZip::ZipTreePruner` | Lock, stage, validate, install; delegates classification to classifier |
| Outer | Process hook | Yields event `Hash`es with `:type` in `:entry_removed`, `:zip_result`, `:warning`, `:error`, `:run_summary` (align keys with JSONL where practical) |
| Harness | `ClnZip::CLI` / `parse_cli` | argv prescan, OptionParser, exit codes |

**`EntryClassifier#each_decision(zip_path)`** (Enumerator): yields `|name, decision|` with `decision` `:keep` or `:prune` **without** full ZIP safety gate (no substitute for `RewritePlan.build` before rewrite). Document in REQ and vocab.

### Refinements from refine-plan review

1. **Phase 1 is mechanical only** — no behavior edits; green 46 tests before classifier/hooks.
2. **Do not rename `archive_rewrite_plan` internally in phase 1** — rename to `RewritePlan.build` in phase 2 with delegate wrapper to avoid dual logic.
3. **Tests may keep `require_relative "../cln-zip"`** if shim re-exports barrel (preferred: shim stays, tests optionally migrate to `lib/cln_zip` in a later step).
4. **Event precedence:** implementation must not double-print when block mirrors reporter; pseudo-code will specify single dispatch fan-out to reporter then block (or block only when `reporter` nil).
5. **Inherited REQ:** library API must not weaken [`REQ-CLN_ZIP_HIDE_UNCHANGED`](../../requirements/REQ-CLN_ZIP_HIDE_UNCHANGED.yaml) probe-before-lock behavior.
6. **Ruby 3.3** — `each_decision` may yield `ClnZip::EntryDecision` (`Data.define(:entry, :decision)`); hooks may yield `ProcessEvent` **or** symbol-key `Hash` (pick one in IMPL pseudo-code; tests accept either via `event[:type]` duck typing).
7. **Pattern matching** — hook examples and embedder docs may use `case/in` on event hashes (3.3); not required in library internals.

## TIED tokens (to author at build)

| Layer | Token |
| --- | --- |
| REQ | `REQ-CLN_ZIP_LIBRARY_API` |
| ARCH | `ARCH-CLN_ZIP_LIBRARY_LAYOUT`, `ARCH-CLN_ZIP_PROCESS_HOOKS` |
| IMPL | `IMPL-CLN_ZIP_LIBRARY_LOAD_RUBY`, `IMPL-CLN_ZIP_ENTRY_CLASSIFIER_RUBY`, `IMPL-CLN_ZIP_PROCESS_HOOKS_RUBY` |

Vocab: [`tied-project/vocab/library-api.md`](../../vocab/library-api.md) — entry classifier, rewrite plan, process hook, harness, barrel alias.

## Adversarial inquiry and gates

| Field | Value |
| --- | --- |
| `depth_tier` | `minimal` |
| `gate_policy` | `advisory` |
| `assurance_profile` | `baseline-functional` |
| `research_profile` | `integrated-agent` |
| Rationale | Refactor + new embedder API; hooks run caller code but do not expand filesystem trust boundary beyond existing pruner |

Counterexamples for tests:

- Top-level `ZipTreePruner` constant resolves after `require "cln-zip"`.
- `RewritePlan.build` on unchanged fixture matches hidden-unchanged probe counts.
- Hooks block receives `:zip_result` once per processed path; CLI JSONL unchanged when no block.
- Classifier-only path never opens file for write.

## Steps

1. **tied-records** — `feature_create`, REQ/ARCH/IMPL details, `semantic-tokens.yaml`, vocab `library-api.md` + routing row; **`.ruby-version` 3.3.3**. Status: pending.
2. **impl-pseudocode** — sidecars for classifier, rewrite plan, hooks, library load; `pseudocode_validate`. Status: pending.
3. **lib-extract** — mechanical split; green suite. Status: pending.
4. **classifier-rewrite-plan** — extract `EntryClassifier`, `RewritePlan.build`; delegate pruner. Status: pending.
5. **hooks-api** — block/hooks + precedence rules; new tests. Status: pending.
6. **leap-docs** — README library section, `docs/PROJECT_OVERVIEW.md`, persist `tied-project/citdp/CITDP-REQ-CLN_ZIP_LIBRARY_API.yaml`, verify. Status: pending.

## Test strategy

See [`test-strategy.md`](test-strategy.md).

## Runtime verification

```bash
ruby --version   # expect 3.3.3 (rbenv)
gem install rubyzip   # required per-Ruby gem set after rbenv upgrade (LoadError on require "zip" until installed)
```

Verification battery assumes this runtime; no CI matrix below 3.3 for new library tests. **Brownfield note (2026-12-03):** existing four test files did not run on 3.3.3 until `rubyzip` is installed for that Ruby.

## Out of scope

- Supporting Ruby below 3.2 (no `Data.define` fallback path)
- Gemspec / Bundler gem / RubyGems publish
- Non-macOS rewrite pipeline
- CLI flag or exit-code changes
- Refinements, middleware stacks
- Removing top-level aliases

## Optional adjuncts

- **Jev plan-skills:** skipped (not requested).
- **Plan process tools (DAE/BBCE):** skipped; no BBCE slice declared.

## Risks

| Risk | Mitigation |
| --- | --- |
| Circular `require` | Enforced load order above; smoke `library_load_test` |
| Hook/reporter double output | Single fan-out in IMPL pseudo-code; S-HOOK tests |
| Probe regression | Run `hide_unchanged_test.rb` in every verification battery |
| Large diff obscures bugs | Strict phase 1 no-logic-edit rule; separate commits optional at sponsor discretion |

## Verification

```bash
ruby test/library_load_test.rb
ruby test/entry_classifier_test.rb
ruby test/rewrite_plan_test.rb
ruby test/process_hooks_test.rb
ruby test/cln_zip_test.rb
ruby test/output_modes_test.rb
ruby test/hide_unchanged_test.rb
ruby test/multi_target_options_test.rb
```

## Example (target)

```ruby
require_relative "lib/cln_zip"

classifier = ClnZip::EntryClassifier.new(
  exclude_dirs: ["node_modules"],
  exclude_files: ["*.map"]
)
plan = ClnZip::RewritePlan.build("dist/app.zip", classifier: classifier)

events = []
ClnZip::ZipTreePruner.new(
  exclude_dirs: ["node_modules"],
  exclude_files: ["*.map"],
  reporter: nil
).prune_files(["dist/app.zip"]) { |e| events << e }
```