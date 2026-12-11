#!/usr/bin/env ruby
# frozen_string_literal: true

# [REQ-CLN_ZIP_ARCHIVE_QUERY] Regenerate fixtures/archives/query/*.zip and fixtures/selection/vectors.json.
# Run from repo root: ruby scripts/build-query-fixtures.rb

require "digest"
require "fileutils"
require "json"
require "pathname"
require "zip"

ROOT = Pathname.new(__dir__).join("..").expand_path
QUERY_DIR = ROOT.join("fixtures/archives/query")
VECTORS_PATH = ROOT.join("fixtures/selection/vectors.json")

def write_zip(path, entries)
  FileUtils.mkdir_p(path.dirname)
  Zip::File.open(path.to_s, create: true) do |zip|
    entries.each do |name, spec|
      if spec.is_a?(Hash) && spec[:dir]
        zip.mkdir(name) unless zip.find_entry(name)
      else
        body = spec.is_a?(Hash) ? spec.fetch(:body) : spec
        zip.get_output_stream(name) { |io| io.write(body) }
      end
    end
  end
end

def sha256_file(path)
  Digest::SHA256.file(path).hexdigest
end

ARCHIVES = {
  "catalog.zip" => {
    "keep.txt" => "keep",
    "drop/a.txt" => "remove-a",
    "drop/b.txt" => "remove-b",
    "meta/nested.txt" => "meta",
  },
  "nested-paths.zip" => {
    "a/x/b/c.txt" => "deep",
    "a/y.txt" => "shallow",
    "z/b/c.txt" => "other",
  },
  "sizes.zip" => {
    "small.txt" => "x" * 10,
    "big.bin" => "y" * 5_000,
    "emptydir/" => { dir: true },
  },
  "batch-ok.zip" => {
    "only.txt" => "ok",
  },
}.freeze

FileUtils.mkdir_p(QUERY_DIR)
checksums = {}
ARCHIVES.each do |name, entries|
  path = QUERY_DIR.join(name)
  write_zip(path, entries)
  checksums[name] = sha256_file(path)
end

vectors_doc = {
  "meta" => {
    "version" => 1,
    "rule_id_sources" => %w[
      exclude_dir
      exclude_file
      exclude_path
      keep_dir
      keep_file
      keep_path
      attr_size_min
      attr_size_max
      attr_date_older
      attr_date_newer
      gitignore
    ],
    "archive_sha256" => checksums,
  },
  "vectors" => [
    {
      "id" => "list_no_excludes",
      "sc" => ["SC-AQ-01"],
      "archive" => "catalog.zip",
      "argv" => ["--list"],
      "expect" => {
        "exit" => 0,
        "list_entries" => %w[drop/a.txt drop/b.txt keep.txt meta/nested.txt],
      },
    },
    {
      "id" => "find_dry_run_parity",
      "sc" => ["SC-AQ-02"],
      "archive" => "catalog.zip",
      "argv" => ["--exclude-dir", "drop"],
      "expect" => {
        "prune_set" => %w[drop/a.txt drop/b.txt],
      },
    },
    {
      "id" => "keep_path_override",
      "sc" => ["SC-AQ-03"],
      "archive" => "catalog.zip",
      "argv" => ["--exclude-dir", "drop", "--keep-path", "drop/a.txt", "--find"],
      "expect" => {
        "exit" => 0,
        "prune_set" => ["drop/b.txt"],
      },
    },
    {
      "id" => "exclude_path_doublestar",
      "sc" => ["SC-AQ-04"],
      "archive" => "nested-paths.zip",
      "argv" => ["--exclude-path", "**/b/**", "--find"],
      "expect" => {
        "exit" => 0,
        "prune_set" => %w[a/x/b/c.txt z/b/c.txt],
      },
    },
    {
      "id" => "explain_winner",
      "sc" => ["SC-AQ-05"],
      "archive" => "catalog.zip",
      "argv" => ["--exclude-dir", "drop", "--exclude-file", "a.txt", "--find", "--explain"],
      "expect" => {
        "exit" => 0,
        "rule_ids" => { "drop/a.txt" => "exclude_dir:1", "drop/b.txt" => "exclude_dir:1" },
      },
    },
    {
      "id" => "explain_compile_order",
      "sc" => ["SC-AQ-05"],
      "archive" => "catalog.zip",
      "argv" => ["--exclude-dir", "drop", "--exclude-dir", "meta", "--find", "--explain"],
      "expect" => {
        "exit" => 0,
        "rule_ids" => { "meta/nested.txt" => "exclude_dir:2" },
      },
    },
    {
      "id" => "list_no_rule_id",
      "sc" => ["SC-AQ-05"],
      "archive" => "catalog.zip",
      "argv" => ["--list", "--explain"],
      "expect" => {
        "exit" => 0,
        "stdout_must_not_match" => ["exclude_dir:", "rule_id"],
      },
    },
    {
      "id" => "jsonl_dry_run",
      "sc" => ["SC-AQ-07"],
      "archive" => "catalog.zip",
      "argv" => ["--exclude-dir", "drop", "--dry-run", "--jsonl"],
      "expect" => {
        "exit" => 0,
        "jsonl" => { "includes_events" => %w[entry_removed run_summary], "all_dry_run" => true },
      },
    },
    {
      "id" => "jsonl_find",
      "sc" => ["SC-AQ-07"],
      "archive" => "catalog.zip",
      "argv" => ["--exclude-dir", "drop", "--find", "--jsonl"],
      "expect" => {
        "exit" => 0,
        "jsonl" => { "includes_events" => %w[entry_matched run_summary], "excludes_events" => ["entry_removed"] },
      },
    },
    {
      "id" => "fail_on_no_match",
      "sc" => ["SC-AQ-09"],
      "archive" => "catalog.zip",
      "argv" => ["--find", "--fail-on-no-match", "--exclude-dir", "nomatch-dir"],
      "expect" => { "exit" => 1 },
    },
    {
      "id" => "stdin_conflict",
      "sc" => ["SC-AQ-10"],
      "archive" => "catalog.zip",
      "argv" => ["--gitignore-stdin", "--zips-stdin", "--exclude-dir", "drop", "--find"],
      "stdin" => "*.map\n",
      "expect" => { "exit" => 2 },
    },
    {
      "id" => "classifier_cli_find",
      "sc" => ["SC-AQ-12"],
      "archive" => "catalog.zip",
      "argv" => ["--exclude-dir", "drop", "--find"],
      "expect" => {
        "exit" => 0,
        "prune_set" => %w[drop/a.txt drop/b.txt],
        "classifier_agrees" => true,
      },
    },
    {
      "id" => "attribute_and_directory",
      "sc" => ["SC-AQ-13"],
      "archive" => "sizes.zip",
      "argv" => ["--min-size", "1000", "--exclude-file", "big.bin", "--find"],
      "expect" => {
        "exit" => 0,
        "prune_set" => ["big.bin"],
        "must_not_prune" => ["emptydir/"],
      },
    },
    {
      "id" => "invalid_regex",
      "sc" => ["SC-AQ-14"],
      "archive" => "catalog.zip",
      "argv" => ["--regex", "--exclude-dir", "[invalid", "--find"],
      "expect" => { "exit" => 2 },
    },
    {
      "id" => "invert_before_protect",
      "sc" => ["SC-AQ-15"],
      "archive" => "catalog.zip",
      "argv" => [
        "--invert-match", "--exclude-dir", "drop", "--keep-path", "drop/a.txt", "--find",
      ],
      "expect" => {
        "exit" => 0,
        "prune_set" => %w[keep.txt meta/nested.txt],
        "must_not_prune" => ["drop/a.txt"],
      },
    },
    {
      "id" => "max_remove_find_vs_write",
      "sc" => ["SC-AQ-16"],
      "archive" => "catalog.zip",
      "argv" => ["--exclude-dir", "drop", "--max-remove", "0"],
      "expect" => {
        "find_exit" => 0,
        "find_prune_set" => %w[drop/a.txt drop/b.txt],
        "write_exit" => 1,
      },
    },
    {
      "id" => "csv_header",
      "sc" => ["SC-AQ-17"],
      "archive" => "catalog.zip",
      "argv" => ["--exclude-dir", "drop", "--find", "--format", "csv"],
      "expect" => {
        "exit" => 0,
        "csv_header" => "path",
      },
    },
    {
      "id" => "quiet_verbose_conflict",
      "sc" => ["SC-AQ-20"],
      "archive" => "catalog.zip",
      "argv" => ["--quiet", "--verbose", "--list"],
      "expect" => { "exit" => 2 },
    },
  ],
}

FileUtils.mkdir_p(VECTORS_PATH.dirname)
VECTORS_PATH.write(JSON.pretty_generate(vectors_doc))
puts "DEBUG: wrote #{VECTORS_PATH} and #{ARCHIVES.size} archives under #{QUERY_DIR}"