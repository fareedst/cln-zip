#!/usr/bin/env ruby
# frozen_string_literal: true

# REQ-CLN_ZIP_OUTPUT_MODES
# Assertions carry S-NN tags that bind them to the behavior statements in the
# IMPL-CLN_ZIP_REPORTER_RUBY, IMPL-CLN_ZIP_DRY_RUN_RUBY, and IMPL-CLN_ZIP_COLOR_RUBY sidecars.

require "json"
require "minitest/autorun"
require "pathname"
require "stringio"
require "tmpdir"
require "zip"

require_relative "../cln-zip"

class OutputModesTest < Minitest::Test
  # A StringIO that reports itself as a terminal.
  class TtyIO < StringIO
    def tty?
      true
    end
  end

  # S-09: dry run leaves archive bytes, inode, and mtime unchanged.
  def test_dry_run_does_not_modify_archive
    Dir.mktmpdir do |dir|
      zip_path = Pathname.new(dir).join("sample.zip")
      write_zip(zip_path, "keep.txt" => "keep", "b/x.txt" => "remove")

      before_bytes = File.binread(zip_path.to_s)
      before_stat = File.stat(zip_path.to_s)

      pruner = ZipTreePruner.new(exclude_dirs: ["b"], dry_run: true, stdout: StringIO.new)
      pruner.prune_files([zip_path.to_s])

      after_stat = File.stat(zip_path.to_s)
      assert_equal before_bytes, File.binread(zip_path.to_s) # S-16
      assert_equal before_stat.ino, after_stat.ino # S-17
      assert_equal before_stat.mtime, after_stat.mtime # S-18
      assert_equal ["b/x.txt", "keep.txt"], zip_entries(zip_path) # S-19
    end
  end

  # S-10: dry run reports the same removal set as a real run.
  # S-01: dry run text result line. S-02: dry run text lists each entry.
  def test_dry_run_matches_real_run
    Dir.mktmpdir do |dir|
      dry_path = Pathname.new(dir).join("dry.zip")
      real_path = Pathname.new(dir).join("real.zip")
      entries = { "keep.txt" => "keep", "b/x.txt" => "remove", "b/y.txt" => "remove" }
      write_zip(dry_path, entries)
      write_zip(real_path, entries)

      dry_out = StringIO.new
      ZipTreePruner.new(exclude_dirs: ["b"], dry_run: true, stdout: dry_out)
                   .prune_files([dry_path.to_s])

      ZipTreePruner.new(exclude_dirs: ["b"], stdout: StringIO.new)
                   .prune_files([real_path.to_s])

      removed_by_real = entries.keys - zip_entries(real_path)
      dry_lines = dry_out.string.lines.map(&:chomp)
      dry_names = dry_lines.grep(/\A  /).map(&:strip)
      assert_equal removed_by_real.sort, dry_names.sort # S-10
      assert_equal removed_by_real.length, dry_names.length # S-02
      assert_equal "would remove 2, kept 1", dry_lines.last.split(": ").last # S-01
    end
  end

  # S-11: dry run rejects a symbolic link with SafetyError, naming the cause.
  def test_dry_run_reports_safety_failures
    Dir.mktmpdir do |dir|
      target = Pathname.new(dir).join("target.zip")
      link = Pathname.new(dir).join("link.zip")
      write_zip(target, "keep.txt" => "keep", "b/x.txt" => "remove")
      File.symlink(target.to_s, link.to_s)

      stderr = StringIO.new
      pruner = ZipTreePruner.new(exclude_dirs: ["b"], dry_run: true,
                                 stdout: StringIO.new, stderr: stderr)

      assert_raises ZipTreePruner::PruneError do # S-11
        pruner.prune_files([link.to_s])
      end
      assert_includes stderr.string, "symbolic links are not rewritten" # S-11
    end
  end

  # S-03: every stdout line parses as a JSON object.
  # S-04: entry_removed and zip_result events carry their fields.
  # S-05: run_summary is the last event.
  # S-06: every dry-run event carries dry_run true.
  def test_jsonl_events_parse
    Dir.mktmpdir do |dir|
      zip_path = Pathname.new(dir).join("sample.zip")
      write_zip(zip_path, "keep.txt" => "keep", "b/x.txt" => "remove")

      stdout = StringIO.new
      ZipTreePruner.new(exclude_dirs: ["b"], dry_run: true, jsonl: true, stdout: stdout)
                   .prune_files([zip_path.to_s])

      events = stdout.string.lines.map { |line| JSON.parse(line) } # S-03
      types = events.map { |event| event["event"] }

      assert_includes types, "entry_removed" # S-04
      assert_includes types, "zip_result" # S-04
      entry = events.find { |event| event["event"] == "entry_removed" }
      assert_equal "b/x.txt", entry["entry"] # S-04
      assert_equal "run_summary", types.last # S-05
      assert events.all? { |event| event["dry_run"] == true }, "every event carries dry_run: true" # S-06
    end
  end

  # S-07: an error event has zip and message. S-08: JSONL output has no ANSI.
  def test_jsonl_has_no_color_and_json_errors
    Dir.mktmpdir do |dir|
      missing = Pathname.new(dir).join("missing.zip")
      stdout = StringIO.new
      stderr = StringIO.new

      assert_raises ZipTreePruner::PruneError do
        ZipTreePruner.new(exclude_dirs: ["b"], jsonl: true, stdout: stdout, stderr: stderr)
                     .prune_files([missing.to_s])
      end

      refute_includes stdout.string, "\e[" # S-08
      refute_includes stderr.string, "\e[" # S-08
      error_event = stdout.string.lines.map { |line| JSON.parse(line) }
                          .find { |event| event["event"] == "error" }
      refute_nil error_event, "expected an error event on stdout" # S-07
      assert_equal missing.to_s, error_event["zip"] # S-07
      assert_kind_of String, error_event["message"] # S-07
    end
  end

  # S-12: color only on a TTY with no overrides.
  # S-13: --no-color and a non-empty NO_COLOR disable it; an empty NO_COLOR does not.
  def test_color_tty_gating
    original = ENV["NO_COLOR"]
    ENV.delete("NO_COLOR")

    assert_equal true, color_enabled?(TtyIO.new, no_color: false) # S-20
    assert_equal false, color_enabled?(StringIO.new, no_color: false) # S-21
    assert_equal false, color_enabled?(TtyIO.new, no_color: true) # S-22

    ENV["NO_COLOR"] = "1"
    assert_equal false, color_enabled?(TtyIO.new, no_color: false) # S-23

    ENV["NO_COLOR"] = ""
    assert_equal true, color_enabled?(TtyIO.new, no_color: false) # S-24
  ensure
    original.nil? ? ENV.delete("NO_COLOR") : ENV["NO_COLOR"] = original
  end

  # S-14: help has ANSI only on a TTY without --no-color or --jsonl.
  # S-15: help lists the three new flags.
  def test_help_color
    original_no_color = ENV["NO_COLOR"]
    ENV.delete("NO_COLOR")

    options = { no_color: false, jsonl: false }

    tty_out = TtyIO.new
    help_text(tty_out, options)
    assert_includes tty_out.string, "\e[" # S-14

    plain_out = StringIO.new
    help_text(plain_out, options)
    refute_includes plain_out.string, "\e[" # S-14

    forced_plain = TtyIO.new
    help_text(forced_plain, { no_color: true, jsonl: false })
    refute_includes forced_plain.string, "\e[" # S-14

    jsonl_plain = TtyIO.new
    help_text(jsonl_plain, { no_color: false, jsonl: true })
    refute_includes jsonl_plain.string, "\e[" # S-14

    assert_includes plain_out.string, "--dry-run" # S-15
    assert_includes plain_out.string, "--jsonl" # S-15
    assert_includes plain_out.string, "--no-color" # S-15
  ensure
    original_no_color.nil? ? ENV.delete("NO_COLOR") : ENV["NO_COLOR"] = original_no_color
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
