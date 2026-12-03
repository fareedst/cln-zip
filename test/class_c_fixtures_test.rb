#!/usr/bin/env ruby
# frozen_string_literal: true

require "minitest/autorun"
require "json"
require "pathname"
require "stringio"
require "fileutils"

require_relative "../cln-zip"

class ClassCFixturesTest < Minitest::Test
  MANIFEST = Pathname.new(__dir__).join("../testdata/archives/manifest.v1.json").expand_path
  ARCHIVES = MANIFEST.dirname

  def test_class_c_fixture_parity_after_prune
    skip "run ruby scripts/build-testdata-archives.rb" unless MANIFEST.file?

    manifest = JSON.parse(MANIFEST.read)
    manifest.fetch("fixtures").each do |fx|
      input_src = ARCHIVES.join(fx.fetch("input"))
      golden_path = ARCHIVES.join(fx.fetch("golden"))
      exclude_dirs = fx.dig("prune", "exclude_dirs") || []

      Dir.mktmpdir do |dir|
        zip_path = File.join(dir, fx.fetch("input"))
        FileUtils.cp(input_src, zip_path)

        stdout = StringIO.new
        ZipTreePruner.new(exclude_dirs: exclude_dirs, stdout: stdout).prune_files([zip_path])

        assert_equal File.binread(golden_path), File.binread(zip_path),
                     "Class C parity for #{fx.fetch('id')}"
      end
    end
  end
end