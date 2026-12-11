#!/usr/bin/env ruby
# frozen_string_literal: true

# [REQ-CLN_ZIP_ARCHIVE_QUERY] RED suite — SC-AQ-01..20 (vectors + dedicated cases).

require "json"
require "minitest/autorun"
require "open3"
require "pathname"
require "stringio"
require "tmpdir"
require "fileutils"
require "yaml"

require_relative "../cln-zip"

class ArchiveQueryTest < Minitest::Test
  ROOT = Pathname.new(__dir__).join("..").expand_path
  CLI = ROOT.join("cln-zip.rb")
  ARCHIVES = ROOT.join("fixtures/archives/query")
  VECTORS = JSON.parse(ROOT.join("fixtures/selection/vectors.json").read)

  def run_cli(argv, stdin: nil)
    Open3.capture3("ruby", CLI.to_s, *argv, stdin_data: stdin)
  end

  def archive_path(name)
    ARCHIVES.join(name).to_s
  end

  def argv_with_archive(vector)
    zip = archive_path(vector.fetch("archive"))
    vector.fetch("argv") + [zip]
  end

  def prune_lines_from_text(stdout)
    stdout.lines.map(&:chomp).grep_v(/\A(cln-zip|would remove|removed|run_summary|\{)/)
               .map(&:strip).reject(&:empty?)
  end

  def jsonl_events(stdout)
    stdout.lines.filter_map do |line|
      line = line.strip
      next if line.empty?

      JSON.parse(line)
    rescue JSON::ParserError
      nil
    end
  end

  VECTORS.fetch("vectors").each do |vector|
    define_method(:"test_vector_#{vector.fetch('id')}") do
      sc = vector.fetch("sc", [])
      comment = sc.join(", ")

      case vector.fetch("id")
      when "find_dry_run_parity"
        expected = vector.dig("expect", "prune_set").sort
        find_argv = argv_with_archive(vector) + ["--find"]
        dry_argv = argv_with_archive(vector) + ["--dry-run"]
        find_out, _, find_status = run_cli(find_argv)
        dry_out, _, dry_status = run_cli(dry_argv)
        assert_predicate find_status, :success?, "SC-AQ-02 find: #{comment}"
        assert_predicate dry_status, :success?, "SC-AQ-02 dry-run: #{comment}"
        find_set = prune_lines_from_text(find_out).sort
        dry_set = prune_lines_from_text(dry_out).sort
        assert_equal expected, find_set
        assert_equal expected, dry_set
        return
      when "max_remove_find_vs_write"
        base = argv_with_archive(vector)
        find_argv = base + ["--find"]
        stripped = vector.fetch("argv").dup
        while (idx = stripped.index("--max-remove"))
          stripped.delete_at(idx + 1)
          stripped.delete_at(idx)
        end
        write_argv = stripped + [archive_path(vector.fetch("archive"))]
        find_out, _, find_status = run_cli(find_argv)
        assert_predicate find_status, :success?, "SC-AQ-16 find"
        expected = vector.dig("expect", "find_prune_set").sort
        assert_equal expected, prune_lines_from_text(find_out).sort
        _, _, write_status = run_cli(write_argv + ["--max-remove", "0"])
        assert_equal vector.dig("expect", "write_exit"), write_status.exitstatus, "SC-AQ-16 write"
        return
      end

      argv = argv_with_archive(vector)
      stdout, stderr, status = run_cli(argv, stdin: vector["stdin"])
      exp = vector.fetch("expect")

      if exp.key?("exit")
        assert_equal exp.fetch("exit"), status.exitstatus,
                     "vector #{vector.fetch('id')} (#{comment}) stderr=#{stderr}"
      end

      if exp["list_entries"]
        listed = prune_lines_from_text(stdout).sort
        assert_equal exp.fetch("list_entries").sort, listed, comment
      end

      if exp["prune_set"]
        assert_equal exp.fetch("prune_set").sort, prune_lines_from_text(stdout).sort, comment
      end

      if exp["rule_ids"]
        exp.fetch("rule_ids").each do |entry, rid|
          assert_match(/#{Regexp.escape(entry)}.*#{Regexp.escape(rid)}/, stdout, comment)
        end
      end

      if exp["stdout_must_not_match"]
        exp.fetch("stdout_must_not_match").each do |frag|
          refute_includes stdout, frag, comment
        end
      end

      if exp["must_not_prune"]
        exp.fetch("must_not_prune").each do |entry|
          refute_includes prune_lines_from_text(stdout), entry, comment
        end
      end

      if exp["jsonl"]
        events = jsonl_events(stdout)
        types = events.map { |e| e["event"] }
        exp["jsonl"]["includes_events"]&.each { |t| assert_includes types, t, comment }
        exp["jsonl"]["excludes_events"]&.each { |t| refute_includes types, t, comment }
        if exp["jsonl"]["all_dry_run"]
          assert events.all? { |e| e["dry_run"] == true }, comment
        end
      end

      if exp["csv_header"]
        first = stdout.lines.map(&:chomp).find { |l| !l.empty? }
        assert_equal exp.fetch("csv_header"), first, comment
      end

      if exp["classifier_agrees"]
        engine = ClnZip::SelectionEngine
        opts = ClnZip::CLI.parse_cli(argv)
        zip = archive_path(vector.fetch("archive"))
        engine_prune = engine.evaluate_archive(zip, options: opts).fetch(:prune_set).sort
        cli_prune = prune_lines_from_text(stdout).sort
        assert_equal engine_prune, cli_prune, "SC-AQ-12 classifier parity"
      end
    end
  end

  # SC-AQ-06 — --output-dir requires --apply
  def test_apply_required_with_output_dir
    Dir.mktmpdir do |dir|
      out_dir = File.join(dir, "out")
      argv = [
        "--exclude-dir", "drop",
        "--output-dir", out_dir,
        archive_path("catalog.zip"),
      ]
      _, _, status = run_cli(argv)
      assert_equal 2, status.exitstatus, "SC-AQ-06"
    end
  end

  # SC-AQ-14 — ignore-case does not affect gitignore (companion to invalid_regex vector)
  def test_ignore_case_gitignore_stays_case_sensitive
    require "zip"

    Dir.mktmpdir do |dir|
      gi = File.join(dir, "rules.gitignore")
      File.write(gi, "File.txt\n")
      zip = File.join(dir, "case.zip")
      Zip::File.open(zip, create: true) do |zf|
        zf.get_output_stream("File.txt") { |io| io.write("A") }
        zf.get_output_stream("file.txt") { |io| io.write("a") }
      end
      argv = ["--gitignore", gi, "--ignore-case", "--exclude-dir", "nomatch", "--find", zip]
      stdout, _, status = run_cli(argv)
      assert_predicate status, :success?, "SC-AQ-14"
      refute_includes prune_lines_from_text(stdout), "file.txt"
      assert_includes prune_lines_from_text(stdout), "File.txt"
    end
  end

  # SC-AQ-18 — fail-fast stops batch after first failure
  def test_fail_fast_stops_batch
    good = archive_path("batch-ok.zip")
    missing = File.join(Dir.mktmpdir, "missing.zip")
    argv = ["--exclude-dir", "x", "--find", "--fail-fast", good, missing]
    _, stderr, status = run_cli(argv)
    refute_predicate status, :success?, "SC-AQ-18"
    assert_match(/missing\.zip|No such file|not found/i, stderr + status.to_s)
  end

  # SC-AQ-19 — local YAML config; CLI replaces list; URL rejected
  def test_config_yaml_cli_override_and_url_rejected
    Dir.mktmpdir do |dir|
      cfg = File.join(dir, "cln-zip.yaml")
      File.write(cfg, YAML.dump("version" => 1, "exclude_dirs" => ["meta"]))
      zip = archive_path("catalog.zip")

      argv_file = ["--config", cfg, "--find", zip]
      stdout, _, status = run_cli(argv_file)
      assert_predicate status, :success?, "SC-AQ-19 yaml"
      assert_equal ["meta/nested.txt"], prune_lines_from_text(stdout).sort

      argv_override = ["--config", cfg, "--exclude-dir", "drop", "--find", zip]
      stdout2, _, status2 = run_cli(argv_override)
      assert_predicate status2, :success?, "SC-AQ-19 override"
      assert_equal %w[drop/a.txt drop/b.txt], prune_lines_from_text(stdout2).sort

      _, _, url_status = run_cli(["--config", "https://example.com/x.yaml", "--list", zip])
      assert_equal 2, url_status.exitstatus, "SC-AQ-19 url"
    end
  end
end