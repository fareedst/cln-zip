#!/usr/bin/env ruby
# frozen_string_literal: true

# [REQ-CLN_ZIP_CLI_GRAMMAR_CATALOG] SC-CGC-01..07 — operator CLI reference doc drift gate.

require "json"
require "minitest/autorun"
require "pathname"

class CliReferenceDocTest < Minitest::Test
  ROOT = Pathname.new(__dir__).join("..").expand_path
  DOC = ROOT.join("docs/cln-zip-cli-reference.md")
  CLI_RB = ROOT.join("lib/cln_zip/cli.rb")
  VECTORS = ROOT.join("fixtures/selection/vectors.json")
  README = ROOT.join("README.md")
  OVERVIEW = ROOT.join("docs/PROJECT_OVERVIEW.md")

  PLURAL_FLAGS = %w[
    --exclude-dirs
    --exclude-files
    --gitignore-files
    --zips
  ].freeze

  APPENDIX_ONLY = %w[
    --backup
    --verify
    --older-than
    --newer-than
    --show-rules
    --summary
    --sort
    --fields
    --max-remove-percent
  ].freeze

  RECIPE_GROUP_MARKERS = %w[
    recipe-group:inspect
    recipe-group:select
    recipe-group:protect
    recipe-group:jsonl
    recipe-group:apply-output-dir
    recipe-group:batch-plural
    recipe-group:git-mode
    recipe-group:config
    recipe-group:limits
    recipe-group:failure-modes
    recipe-group:explain
    recipe-group:attributes
    recipe-group:invert-match-all-regex
  ].freeze

  def doc_text
    assert_path_exists DOC, "SC-CGC: docs/cln-zip-cli-reference.md must exist"
    @doc_text ||= DOC.read(encoding: Encoding::UTF_8)
  end

  def extract_long_flags_from_cli_rb
    source = CLI_RB.read(encoding: Encoding::UTF_8)
    flags = source.scan(/opts\.on\("(--[^"]+)"/).flatten.map { |f| f.split.first }
    flags << "--help" unless flags.include?("--help")
    flags.uniq.sort
  end

  def section_between(doc, heading, next_heading_prefix)
    start = doc.index(heading)
    flunk "missing #{heading}" unless start
    rest = doc[start + heading.length..]
    stop = rest.lines.find_index { |ln| ln.start_with?(next_heading_prefix) }
    body = stop ? rest.lines.take(stop).join : rest
    body
  end

  # SC-CGC-01
  def test_shipped_opts_on_flags_appear_in_flag_reference
    flags = extract_long_flags_from_cli_rb
    refute_empty flags
    section = section_between(doc_text, "## 6. Flag reference", "## 7.")
    flags.each do |flag|
      assert_includes section, flag, "SC-CGC-01 missing #{flag} in §6"
    end
  end

  # SC-CGC-01b
  def test_plural_prescan_flags_documented
    PLURAL_FLAGS.each do |flag|
      assert_includes doc_text, flag, "SC-CGC-01b missing #{flag}"
    end
    assert_match(/prescan|Plural options/i, doc_text, "SC-CGC-01b prescan semantics")
  end

  # SC-CGC-02
  def test_mode_lattice_covers_modes_and_list_waiver
    section = section_between(doc_text, "## 4. Operation modes", "## 5.")
    %w[list find count dry-run write].each do |mode|
      assert_match(/#{Regexp.escape(mode)}/i, section, "SC-CGC-02 mode #{mode}")
    end
    assert_match(/--list.*exclude|exclude.*--list|waiver/i, section, "SC-CGC-02 --list exclude waiver")
  end

  # SC-CGC-03
  def test_recipe_groups_present
    RECIPE_GROUP_MARKERS.each do |marker|
      assert_includes doc_text, marker, "SC-CGC-03 missing #{marker}"
    end
    ids = doc_text.scan(/vector:([a-z0-9_]+)/).flatten.uniq
    assert_operator ids.size, :>=, 15, "SC-CGC-03 need >=15 vector/recipe backed examples"
  end

  # SC-CGC-04
  def test_appendix_a_framing_and_not_shipped_in_section_six
    assert_match(/Appendix A/i, doc_text)
    assert_match(/Specified, not on `--help`/i, doc_text, "SC-CGC-04 appendix framing")
    section = section_between(doc_text, "## 6. Flag reference", "## 7.")
    APPENDIX_ONLY.each do |flag|
      refute_includes section, flag, "SC-CGC-04 #{flag} must not appear in shipped §6"
    end
  end

  # SC-CGC-05
  def test_hub_links_resolve
    assert_includes README.read, "docs/cln-zip-cli-reference.md", "SC-CGC-05 README link"
    assert_includes OVERVIEW.read, "docs/cln-zip-cli-reference.md", "SC-CGC-05 OVERVIEW link"
    assert_path_exists DOC, "SC-CGC-05 doc path"
  end

  # SC-CGC-06
  def test_vector_ids_in_doc_exist_in_vectors_json
    ids = doc_text.scan(/vector:([a-z0-9_]+)/).flatten.uniq
    refute_empty ids
    known = JSON.parse(VECTORS.read).fetch("vectors").map { |v| v.fetch("id") }
    ids.each do |id|
      assert_includes known, id, "SC-CGC-06 unknown vector:#{id}"
    end
  end

  # SC-CGC-07
  def test_doc_explains_help_and_examples_relationship
    intro = section_between(doc_text, "## 2. How to read", "## 3.")
    assert_match(/--help/i, intro, "SC-CGC-07 --help")
    assert_match(/--examples/i, intro, "SC-CGC-07 --examples")
    assert_match(/REQ-CLN_ZIP_HELP_FULL_CATALOG|full catalog|human guide/i, intro, "SC-CGC-07 help catalog relationship")
  end
end