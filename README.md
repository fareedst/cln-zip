# cln-zip

Remove matching directory trees and files from ZIP archives **in place** on **macOS**. Uses manual glob excludes and optional gitignore rules; keeps surviving entries as raw compressed data and replaces each archive only after verification.

## Requirements

- macOS
- Ruby **3.3+** (`.ruby-version` is **3.3.3**; use [rbenv](https://github.com/rbenv/rbenv) or equivalent)
- Gems: **`rubyzip`** (must support `count_entries`, `write_buffer`, `copy_raw_entry`) and **`minitest`** (for the test suite)
- Go **1.22+** (optional **Go implementation spine** under [`go/`](go/); module `github.com/fareedst/cln-zip/go`)

```bash
gem install rubyzip minitest
```

## Library (`lib/cln_zip`)

Embed classification and in-place pruning without the CLI:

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

Top-level aliases (`ZipTreePruner`, `parse_cli`, …) remain available via `require_relative "cln-zip"` or `cln-zip.rb`.

### Go spine (parity implementation)

The Go CLI and embedder API mirror the Ruby behavior for operators who prefer a compiled binary:

```bash
cd go && go build -o cln-zip-go ./cmd/clnzip
./cln-zip-go --exclude-dir node_modules sample.zip
```

Embed from package [`go/clnzip`](go/clnzip) (`import "github.com/fareedst/cln-zip/go/clnzip"`). Shared **Class C** ZIP fixtures live under [`testdata/archives/`](testdata/archives/).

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

Build, test, and remove local compile artifacts for all three spines:

```bash
scripts/dev-all.sh build
scripts/dev-all.sh test    # same as scripts/verify-spines.sh
scripts/dev-all.sh clean   # ts/dist, Go binary, etc. (not node_modules)
```

## TIED and agents

This repository is a TIED client. Contributors and coding agents follow [AGENTS.md](AGENTS.md).

## Project overview

For module layout, runtime path, requirement traceability, and how `tied-project/` relates to the script, see the [Project overview](docs/PROJECT_OVERVIEW.md).