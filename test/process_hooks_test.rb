#!/usr/bin/env ruby
# frozen_string_literal: true

require "minitest/autorun"
require "pathname"
require "stringio"
require "tmpdir"
require "zip"

require_relative "../cln-zip"

class ProcessHooksTest < Minitest::Test
  def test_hooks_receive_zip_result_without_reporter
    Dir.mktmpdir do |dir|
      zip_path = Pathname.new(dir).join("sample.zip")
      Zip::File.open(zip_path.to_s, create: true) do |zip|
        zip.get_output_stream("drop/x.txt") { |io| io.write("x") }
        zip.get_output_stream("keep.txt") { |io| io.write("y") }
      end

      events = []
      ClnZip::ZipTreePruner.new(
        exclude_dirs: ["drop"],
        reporter: nil
      ).prune_files([zip_path.to_s]) do |event|
        events << event
      end

      results = events.select { |e| e[:type] == :zip_result }
      assert_equal 1, results.length
      assert results.first[:changed]
    end
  end

  def test_hooks_entry_removed_dry_run
    Dir.mktmpdir do |dir|
      zip_path = Pathname.new(dir).join("sample.zip")
      Zip::File.open(zip_path.to_s, create: true) do |zip|
        zip.get_output_stream("a/b/c/d.txt") { |io| io.write("x") }
        zip.get_output_stream("keep.txt") { |io| io.write("y") }
      end

      removed = []
      stdout = StringIO.new
      ClnZip::ZipTreePruner.new(
        exclude_dirs: ["b/c"],
        dry_run: true,
        stdout: stdout
      ).prune_files([zip_path.to_s]) do |event|
        removed << event[:entry] if event[:type] == :entry_removed
      end

      assert_includes removed, "a/b/c/d.txt"
      assert_includes stdout.string, "would remove"
    end
  end
end