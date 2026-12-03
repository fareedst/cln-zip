#!/usr/bin/env ruby
# frozen_string_literal: true

require "minitest/autorun"
require "optparse"
require "pathname"
require "stringio"
require "tmpdir"
require "zip"

require_relative "../cln-zip"

class MultiTargetOptionsTest < Minitest::Test
  def test_plural_exclude_dirs_expands_to_singular
    cli = parse_cli(["x.zip", "--exclude-dirs", "a", "b", "c"])
    assert_equal ["a", "b", "c"], cli[:exclude_dirs] # S-05
    assert_equal(["x.zip"], cli[:zip_paths])
  end

  def test_plural_group_ends_at_next_option
    cli = parse_cli(["x.zip", "--exclude-dirs", "a", "b", "--exclude-files", "f"])
    assert_equal ["a", "b"], cli[:exclude_dirs] # S-01
    assert_equal ["f"], cli[:exclude_files] # S-01
    assert_equal(["x.zip"], cli[:zip_paths])
  end

  def test_zips_option_collects_archives
    cli = parse_cli(["x.zip", "--exclude-files", "f", "--zips", "a.zip", "b.zip"])
    assert_equal ["x.zip", "a.zip", "b.zip"], cli[:zip_paths] # S-04
  end

  def test_plural_option_without_targets_raises
    assert_raises(OptionParser::MissingArgument) do # S-02
      parse_cli(["--exclude-dirs", "--exclude-files", "f", "x.zip"])
    end
    assert_raises(OptionParser::MissingArgument) do # S-02
      parse_cli(["x.zip", "--exclude-files", "f", "--exclude-dirs"])
    end
  end

  def test_equals_form_is_rejected
    assert_raises(OptionParser::InvalidOption) do # S-06
      parse_cli(["--exclude-dirs=a", "x.zip"])
    end
  end

  def test_bare_double_dash_ends_plural_group
    cli = parse_cli(["--exclude-dirs", "a", "--", "x.zip"])
    assert_equal ["a"], cli[:exclude_dirs] # S-03
    assert_equal ["x.zip"], cli[:zip_paths] # S-03
  end

  def test_gitignore_files_plural_loads_each_file
    Dir.mktmpdir do |dir|
      g1 = File.join(dir, "g1")
      g2 = File.join(dir, "g2")
      File.write(g1, "*.map\n")
      File.write(g2, "*.log\n")
      cli = parse_cli(["x.zip", "--gitignore-files", g1, g2])
      assert cli[:gitignore].ignored?("a/b.map", directory: false) # S-05
      assert cli[:gitignore].ignored?("c.log", directory: false) # S-05
    end
  end

  def test_plural_options_end_to_end_prune
    Dir.mktmpdir do |dir|
      zip_path = Pathname.new(dir).join("sample.zip")
      write_zip(
        zip_path,
        "node_modules/pkg/index.js" => "remove",
        "keep.txt" => "keep"
      )
      cli = parse_cli(["--exclude-dirs", "node_modules", "--zips", zip_path.to_s])
      ZipTreePruner.new(
        exclude_dirs: cli[:exclude_dirs],
        exclude_files: cli[:exclude_files],
        gitignore: cli[:gitignore],
        stdout: StringIO.new
      ).prune_files(cli[:zip_paths])

      assert_equal ["keep.txt"], zip_entries(zip_path) # S-05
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
