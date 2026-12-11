#!/usr/bin/env ruby
# frozen_string_literal: true

# [REQ-CLN_ZIP_ARCHIVE_QUERY] SC-AQ-08 — help-spec CI examples and example id presence.

require "minitest/autorun"
require "open3"
require "pathname"
require "yaml"

class HelpExamplesTest < Minitest::Test
  ROOT = Pathname.new(__dir__).join("..").expand_path
  SPEC_PATH = ROOT.join("fixtures/cli/help-spec.yaml")
  CLI = ROOT.join("cln-zip.rb")

  def spec
    @spec ||= YAML.load_file(SPEC_PATH)
  end

  def run_cli(argv)
    expanded = argv.map { |a| a.gsub("{repo}", ROOT.to_s) }
    Open3.capture3("ruby", CLI.to_s, *expanded)
  end

  # SC-AQ-08
  def test_help_includes_ci_example_ids
    examples = spec.fetch("examples")
    ci_ids = examples.select { |ex| ex["ci"] }.map { |ex| ex.fetch("id") }
    refute_empty ci_ids, "help-spec must flag ci examples"

    stdout, = run_cli(["--examples"])
    ci_ids.each do |id|
      assert_includes stdout, id, "SC-AQ-08 --examples lists #{id}"
    end

    ci_ids.each do |id|
      ex = examples.find { |e| e.fetch("id") == id }
      argv = ex.fetch("argv")
      out, err, status = run_cli(argv)
      assert_predicate status, :success?, "SC-AQ-08 #{id} stderr=#{err}"
      refute_empty out.strip, "SC-AQ-08 #{id} produces stdout"
    end
  end
end