#!/usr/bin/env ruby
# frozen_string_literal: true

# REQ-CLN_ZIP_HIDE_UNCHANGED
# Assertions carry S-NN tags bound to IMPL-CLN_ZIP_ARCHIVE_PROBE_RUBY behavior statements.

require "json"
require "minitest/autorun"
require "pathname"
require "stringio"
require "tmpdir"
require "zip"

require_relative "../cln-zip"

class HideUnchangedTest < Minitest::Test
  # S-01: default hides unchanged archive text output
  def test_default_hides_unchanged_stdout
    Dir.mktmpdir do |dir|
      zip_path = Pathname.new(dir).join("sample.zip")
      write_zip(zip_path, "keep.txt" => "keep")

      stdout = StringIO.new
      pruner = ZipTreePruner.new(exclude_dirs: ["node_modules"], stdout: stdout)
      pruner.prune_files([zip_path.to_s])

      assert_equal "", stdout.string.strip # S-01
      assert_equal ["keep.txt"], zip_entries(zip_path)
    end
  end

  # S-02: show_unchanged reports (unchanged) line
  def test_show_unchanged_reports_unchanged_line
    Dir.mktmpdir do |dir|
      zip_path = Pathname.new(dir).join("sample.zip")
      write_zip(zip_path, "keep.txt" => "keep")

      stdout = StringIO.new
      pruner = ZipTreePruner.new(
        exclude_dirs: ["node_modules"],
        stdout: stdout,
        show_unchanged: true
      )
      pruner.prune_files([zip_path.to_s])

      assert_includes stdout.string, "(unchanged)" # S-02
    end
  end

  # S-04: batch lists only changed archive on default stdout
  def test_batch_hides_unchanged_lists_changed
    Dir.mktmpdir do |dir|
      unchanged = Pathname.new(dir).join("same.zip")
      changed = Pathname.new(dir).join("trim.zip")
      write_zip(unchanged, "keep.txt" => "k")
      write_zip(changed, "keep.txt" => "k", "drop/x.txt" => "r")

      stdout = StringIO.new
      pruner = ZipTreePruner.new(exclude_dirs: ["drop"], stdout: stdout)
      pruner.prune_files([unchanged.to_s, changed.to_s])

      assert_includes stdout.string, "trim.zip" # S-04
      refute_includes stdout.string, "same.zip"
      assert_equal ["keep.txt"], zip_entries(changed)
    end
  end

  # S-03: hidden unchanged does not enter with_locked_source
  def test_hidden_unchanged_does_not_flock
    Dir.mktmpdir do |dir|
      zip_path = Pathname.new(dir).join("sample.zip")
      write_zip(zip_path, "keep.txt" => "keep")

      lock_seen = false
      stdout = StringIO.new
      pruner = ZipTreePruner.new(exclude_dirs: ["node_modules"], stdout: stdout)
      pruner.define_singleton_method(:with_locked_source) do |*_args, **_kwargs, &_block|
        lock_seen = true
        super(*_args, **_kwargs, &_block)
      end
      pruner.prune_files([zip_path.to_s])

      refute lock_seen # S-03
    end
  end

  # S-05 / S-26: JSONL omits hidden zip_result and sets skipped_unchanged
  def test_jsonl_omits_hidden_zip_result
    Dir.mktmpdir do |dir|
      unchanged = Pathname.new(dir).join("same.zip")
      changed = Pathname.new(dir).join("trim.zip")
      write_zip(unchanged, "keep.txt" => "k")
      write_zip(changed, "keep.txt" => "k", "drop/x.txt" => "r")

      stdout = StringIO.new
      pruner = ZipTreePruner.new(exclude_dirs: ["drop"], jsonl: true, stdout: stdout)
      pruner.prune_files([unchanged.to_s, changed.to_s])

      events = stdout.string.lines.map { |line| JSON.parse(line) }
      hidden_results =
        events.select { |e| e["event"] == "zip_result" && e["changed"] == false }
      assert_empty hidden_results # S-05

      summary = events.last
      assert_equal "run_summary", summary["event"]
      assert_equal 1, summary["skipped_unchanged"] # S-26
      assert_equal 2, summary["processed"]
    end
  end

  # S-05: probe errors still reported when hiding
  def test_hidden_unchanged_still_reports_probe_error
    Dir.mktmpdir do |dir|
      zip_path = Pathname.new(dir).join("link.zip")
      target = Pathname.new(dir).join("real.zip")
      write_zip(target, "keep.txt" => "k")
      File.symlink(target, zip_path)

      stderr = StringIO.new
      pruner = ZipTreePruner.new(exclude_dirs: ["node_modules"], stderr: stderr)
      assert_raises(ZipTreePruner::PruneError) do
        pruner.prune_files([zip_path.to_s])
      end

      assert_match(/SafetyError|symbolic links/i, stderr.string) # S-05
    end
  end

  # S-06: parse_cli accepts --show-unchanged
  def test_parse_cli_show_unchanged_flag
    Dir.mktmpdir do |dir|
      zip_path = Pathname.new(dir).join("sample.zip")
      write_zip(zip_path, "keep.txt" => "keep")

      cli = parse_cli(
        ["--exclude-dir", "node_modules", "--show-unchanged", zip_path.to_s],
        stderr: StringIO.new
      )
      assert cli[:show_unchanged] # S-06
    end
  end

  private

  def write_zip(path, entries)
    Zip::File.open(path.to_s, create: true) do |zip|
      entries.each do |name, contents|
        zip.get_output_stream(name) { |io| io.write(contents) }
      end
    end
  end

  def zip_entries(path)
    Zip::File.open(path.to_s) do |zip|
      zip.entries.map(&:name).sort
    end
  end
end