#!/usr/bin/env ruby
# frozen_string_literal: true

# [REQ-CLN_ZIP_GO_SPINE] Regenerate Class C byte fixtures under testdata/archives/ using Ruby as reference.
# Run from repo root: ruby scripts/build-testdata-archives.rb

require "digest"
require "fileutils"
require "json"
require "pathname"
require "stringio"
require "tmpdir"
require "zip"

require_relative "../cln-zip"

ROOT = Pathname.new(__dir__).join("..").expand_path
ARCHIVES = ROOT.join("testdata/archives")

SCENARIOS = [
  {
    id: "mixed-entries-exclude-node-modules",
    input_entries: {
      "keep.txt" => "alpha",
      "node_modules/pkg/index.js" => "remove-me",
      "src/main.rb" => "beta",
    },
    exclude_dirs: ["node_modules"],
    golden: "mixed-entries-after-exclude-node_modules.zip",
    input: "mixed-entries.zip",
  },
  {
    id: "nested-dir-prune-raw-bytes",
    input_entries: {
      "drop/me.txt" => "x" * 40,
      "keep.txt" => "y" * 8,
      "drop/other.dat" => "z" * 120,
    },
    exclude_dirs: ["drop"],
    golden: "nested-dir-after-exclude-drop.zip",
    input: "nested-dir-mixed.zip",
  },
].freeze

def sha256_file(path)
  Digest::SHA256.file(path).hexdigest
end

def write_zip(path, entries)
  Zip::File.open(path.to_s, create: true) do |zip|
    entries.each do |name, contents|
      zip.get_output_stream(name) { |io| io.write(contents) }
    end
  end
end

def prune_to_golden(input_path, golden_path, exclude_dirs:)
  FileUtils.cp(input_path, golden_path)
  stdout = StringIO.new
  ZipTreePruner.new(exclude_dirs: exclude_dirs, stdout: stdout).prune_files([golden_path.to_s])
end

FileUtils.mkdir_p(ARCHIVES)

fixtures = SCENARIOS.map do |scenario|
  input_path = ARCHIVES.join(scenario[:input])
  golden_path = ARCHIVES.join(scenario[:golden])

  write_zip(input_path, scenario[:input_entries])
  prune_to_golden(input_path, golden_path, exclude_dirs: scenario[:exclude_dirs])

  {
    id: scenario[:id],
    input: scenario[:input],
    golden: scenario[:golden],
    prune: { exclude_dirs: scenario[:exclude_dirs] },
    sha256: {
      input: sha256_file(input_path),
      golden: sha256_file(golden_path),
    },
  }
end

manifest = {
  version: 1,
  request_token: "REQ-CLN_ZIP_GO_SPINE",
  generated_by: "scripts/build-testdata-archives.rb",
  fixtures: fixtures,
}

ARCHIVES.join("manifest.v1.json").write(JSON.pretty_generate(manifest) + "\n")
puts "DEBUG: wrote #{fixtures.size} Class C fixtures under #{ARCHIVES}"