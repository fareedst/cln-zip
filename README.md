# cln-zip

Remove matching directory trees and files from ZIP archives **in place** on **macOS**. Uses manual glob excludes and optional gitignore rules; keeps surviving entries as raw compressed data and replaces each archive only after verification.

## Multi-language experiment

**Fact:** One pruning product on macOS is implemented as three native **implementation spines**—Ruby, Go, and TypeScript—not three separate tools. The default operator entry point is `ruby cln-zip.rb`; Go and TypeScript ship **active parity spines** (compiled and Node binaries) that mirror the same behavior.

**Observation:** This repository is a worked example of TIED multi-language client posture ([REQ-TIED_MULTI_LANGUAGE_CLIENT](tied-bundle/docs/multi-language-client-implementation.md)). Patterns and ownership rules are described in [Multi-language client implementation](tied-bundle/docs/multi-language-client-implementation.md); canonical terms live in the [multi-language-implementation glossary](tied-project/vocab/multi-language-implementation.md).

**Verified result:** From the repo root, `./scripts/verify-spines.sh` runs Ruby minitest (including `test/archive_query_test.rb` and `test/help_examples_test.rb`), then `go test ./...` under `go/`, then `npm test` under `ts/`, and fails fast on the first spine that breaks.

### Archive query inspect modes

List or preview a prune set before rewriting: `--list` (all stored paths, no exclude rules required), `--find` (prune set), `--dry-run` (same set with removal-style reporting). Shared `--help` / `--examples` text comes from [`fixtures/cli/help-spec.yaml`](fixtures/cli/help-spec.yaml) (Go and TypeScript embed copies under their `cli/` packages; staleness tests enforce sync). Cross-spine selection parity uses [`fixtures/selection/vectors.json`](fixtures/selection/vectors.json). For grammar, grouped flags, and copy-paste recipes, see the [CLI operator reference](docs/cln-zip-cli-reference.md).

### Patterns developing

| Pattern | Takeaway |
| --- | --- |
| One intent stack | One requirement token per observable behavior; no duplicate REQ per language |
| Behavioral ARCH | Spine-neutral contracts (CLI, I/O, pruning invariants); no `_RUBY` / `_GO` / `_TS` suffix on those tokens |
| Implementation spine | Per language: layout ARCH → `IMPL-*_{LANG}` → that language’s tests and code |
| Wave B (`_RUBY`) | Brownfield Ruby IMPL tokens use a `_RUBY` suffix for symmetry with Go/TS—traceability only, not behavior change |
| Parity Class A | Each active spine witnesses shared criteria in its own test suite |
| Parity Class C | Shared byte fixtures under [`testdata/archives/`](testdata/archives/) for cross-spine ZIP I/O checks |
| Harness independence | No single mixed-language test binary; parity via Class A metrics, Class C fixtures, and `verify-spines` |
| Multi-target CLI (disambiguation) | Plural argv options such as `--exclude-dirs` are **CLI multi-target**, not “polyglot repo”—see [glossary](tied-project/vocab/multi-language-implementation.md) |

**Fig A — shared intent, parallel spines.** Every spine hangs from the same behavioral requirements and spine-neutral architecture decisions; each spine owns its layout IMPL tokens and tests.

```mermaid
flowchart TB
  subgraph shared [LanguageIndependent]
    REQ[REQ_behavior]
    BehARCH[ARCH_behavioral]
  end
  subgraph rubySpine [Ruby_spine]
    IR[IMPL_RUBY]
    TR[minitest]
  end
  subgraph goSpine [Go_spine]
    IG[IMPL_GO]
    TG[go_test]
  end
  subgraph tsSpine [TS_spine]
    IT[IMPL_TS]
    TT[node_test]
  end
  REQ --> BehARCH
  BehARCH --> IR --> TR
  BehARCH --> IG --> TG
  BehARCH --> IT --> TT
```

**Fig B — tri-spine verification.** `scripts/dev-all.sh test` execs the same gate as `scripts/verify-spines.sh`: Ruby tests, then Go, then TypeScript.

```mermaid
flowchart LR
  devAll[dev-all.sh_test]
  verify[verify-spines.sh]
  rubyTests[Ruby_test_rb]
  goTests[go_test]
  tsTests[npm_test]
  devAll --> verify
  verify --> rubyTests --> goTests --> tsTests
```

### Spines at a glance

| Spine | Roots | CLI / library |
| --- | --- | --- |
| Ruby (primary) | `lib/cln_zip/`, `cln-zip.rb` | `ruby cln-zip.rb …` |
| Go | [`go/`](go/) | `cln-zip-go` after build |
| TypeScript | [`ts/`](ts/) | `cln-zip-ts` after build |

Ruby (default CLI):

```bash
ruby cln-zip.rb --exclude-dir node_modules sample.zip
```

Go binary and embedder ([`go/clnzip`](go/clnzip)):

```bash
cd go && go build -o cln-zip-go ./cmd/clnzip
./cln-zip-go --exclude-dir node_modules sample.zip
```

TypeScript binary and embedder ([`ts/src/clnzip`](ts/src/clnzip)):

```bash
cd ts && npm ci && npm run build
npx cln-zip-ts --exclude-dir node_modules ../sample.zip
```

Shared **Class C** ZIP fixtures: [`testdata/archives/`](testdata/archives/).

### Still in motion

**Observation:** TIED IMPL pseudo-code sidecars for some spines may still deepen over time; see [CHANGELOG.md](CHANGELOG.md). That is methodology traceability, not a promise of CLI churn.

**Fact:** The macOS-only boundary applies to all spines; rewrite and locking tests in Go and TypeScript are darwin-gated where the runtime requires it.

Deeper reading: [Project overview](docs/PROJECT_OVERVIEW.md) (modules and runtime path), [multi-language client implementation](tied-bundle/docs/multi-language-client-implementation.md), [glossary](tied-project/vocab/multi-language-implementation.md).

## Requirements

- macOS
- Ruby **3.3+** (`.ruby-version` is **3.3.3**; use [rbenv](https://github.com/rbenv/rbenv) or equivalent)
- Gems: **`rubyzip`** (must support `count_entries`, `write_buffer`, `copy_raw_entry`) and **`minitest`** (for the test suite)
- Go **1.22+** for the Go implementation spine under [`go/`](go/) (module `github.com/fareedst/cln-zip/go`)
- Node **20+** for the TypeScript implementation spine under [`ts/`](ts/)

```bash
gem install rubyzip minitest
```

## Library (`lib/cln_zip`)

Embed classification and in-place pruning without the CLI (Ruby spine):

```ruby
require_relative "lib/cln_zip"

classifier = ClnZip::EntryClassifier.new(exclude_dirs: ["node_modules"], exclude_files: ["*.map"])
plan = ClnZip::RewritePlan.build("dist/app.zip", classifier: classifier)

events = []
ClnZip::ZipTreePruner.new(
  exclude_dirs: ["node_modules"],
  exclude_files: ["*.map"],
  reporter: nil
).prune_files(["dist/app.zip"]) { |e| events << e }
```

Top-level aliases (`ZipTreePruner`, `parse_cli`, …) remain available via `require_relative "cln-zip"` or `cln-zip.rb`. Go and TypeScript embedder APIs are listed under [Multi-language experiment](#multi-language-experiment).

## Usage

```bash
ruby cln-zip.rb --exclude-dir PATTERN --exclude-file PATTERN FILE.zip [FILE.zip ...]
ruby cln-zip.rb --git-mode FILE.zip [FILE.zip ...]
ruby cln-zip.rb --dry-run --jsonl --exclude-dir node_modules FILE.zip
```

Plural options accept one or more values until the next option or a bare `--`:

```bash
ruby cln-zip.rb --exclude-dirs node_modules 'playwright/.cache' \
  --exclude-files '*.map' -- dist/*.zip
ruby cln-zip.rb --zips backups/*.zip --exclude-dirs target
```

Useful flags:

- `--git-mode` — load `.gitignore` from the current working directory
- `--gitignore FILE` / `--gitignore-stdin` — additional gitignore rules
- `--dry-run` — list entries that would be removed; do not write
- `--jsonl` — one JSON object per line on stdout (no color)
- `--no-color` — plain output (`NO_COLOR` also disables color)
- `--show-unchanged` — include archives with nothing to remove (default: omit them from success output)

Quote patterns in the shell so wildcards are not expanded before Ruby sees them.

A leading `/` on a pattern anchors to the ZIP root. By default, archives with nothing to remove produce no success line in text mode.

Optional symlink for PATH:

```bash
ln -s "$PWD/cln-zip.rb" ~/.local/bin/cln-zip
```

## Tests

Why three suites? Each **implementation spine** runs its own tests; cross-spine confidence comes from the harness below, not one mixed binary. See [Multi-language experiment](#multi-language-experiment).

From the repository root:

```bash
ruby test/cln_zip_test.rb
ruby test/output_modes_test.rb
ruby test/hide_unchanged_test.rb
ruby test/multi_target_options_test.rb
ruby test/library_load_test.rb
ruby test/entry_classifier_test.rb
ruby test/rewrite_plan_test.rb
ruby test/process_hooks_test.rb
ruby test/class_c_fixtures_test.rb
```

**Tri-spine harness** (Ruby + Go + TypeScript, recommended before merge on macOS):

```bash
scripts/verify-spines.sh
```

`scripts/verify-both.sh` delegates to `verify-spines.sh` for backward compatibility.

### Developer harness

Build, test, and remove local compile artifacts for all three spines. **`run`** fans one cln-zip argv across Ruby, Go, and TypeScript with labeled stderr banners ([REQ-CLN_ZIP_DEV_ALL_RUN](tied-project/requirements/REQ-CLN_ZIP_DEV_ALL_RUN.yaml)):

```bash
scripts/dev-all.sh build
scripts/dev-all.sh test    # same as scripts/verify-spines.sh
scripts/dev-all.sh clean   # ts/dist, Go binary, etc. (not node_modules)
scripts/dev-all.sh run                                    # each spine: --help
scripts/dev-all.sh run -- --list testdata/archives/mixed-entries.zip
scripts/dev-all.sh run --allow-mutate -- --exclude-dir node_modules /tmp/copy.zip
```

Empty `run` maps to `--help` on every spine. Mutating argv is refused unless `--allow-mutate` (use a zip **copy**). Inspect flags (`--list` / `--find` / `--dry-run` / `--explain` / `--count`) and help/examples are safe without that flag.

## TIED and agents

This repository is a TIED client. Contributors and coding agents follow [AGENTS.md](AGENTS.md). Polyglot naming and harness terms: [multi-language-implementation glossary](tied-project/vocab/multi-language-implementation.md).

## Project overview

For module layout, runtime path, requirement traceability, and how `tied-project/` relates to the script, see the [Project overview](docs/PROJECT_OVERVIEW.md).