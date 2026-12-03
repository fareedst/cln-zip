#!/usr/bin/env ruby
# frozen_string_literal: true

require "minitest/autorun"
require "optparse"
require "pathname"
require "stringio"
require "tmpdir"
require "zip"

require_relative "../cln-zip"

class ZipTreePrunerTest < Minitest::Test
  def test_exclude_dir_nested_path_matches_anywhere
    Dir.mktmpdir do |dir|
      zip_path = Pathname.new(dir).join("sample.zip")
      write_zip(
        zip_path,
        "keep.txt" => "keep",
        "a/b/c/d.txt" => "remove",
        "b/c/e.txt" => "remove",
        "a/b/x.txt" => "keep"
      )

      stdout = StringIO.new
      pruner = ZipTreePruner.new(exclude_dirs: ["b/c"], stdout: stdout)
      pruner.prune_files([zip_path.to_s])

      assert_equal(["a/b/x.txt", "keep.txt"], zip_entries(zip_path))
      assert_includes stdout.string, "removed 2, kept 2"
    end
  end

  def test_exclude_dir_nested_path_root_anchor
    Dir.mktmpdir do |dir|
      zip_path = Pathname.new(dir).join("sample.zip")
      write_zip(
        zip_path,
        "a/b/c/d.txt" => "keep",
        "b/c/e.txt" => "remove",
        "keep.txt" => "keep"
      )

      stdout = StringIO.new
      pruner = ZipTreePruner.new(exclude_dirs: ["/b/c"], stdout: stdout)
      pruner.prune_files([zip_path.to_s])

      assert_equal(["a/b/c/d.txt", "keep.txt"], zip_entries(zip_path))
      assert_includes stdout.string, "removed 1, kept 2"
    end
  end

  def test_exclude_file_nested_path_matches_anywhere
    Dir.mktmpdir do |dir|
      zip_path = Pathname.new(dir).join("sample.zip")
      write_zip(
        zip_path,
        "a/foo/bar.txt" => "remove",
        "foo/bar.txt" => "remove",
        "foo/bar/baz.txt" => "keep",
        "keep.txt" => "keep"
      )

      stdout = StringIO.new
      pruner = ZipTreePruner.new(exclude_files: ["foo/bar.txt"], stdout: stdout)
      pruner.prune_files([zip_path.to_s])

      assert_equal(["foo/bar/baz.txt", "keep.txt"], zip_entries(zip_path))
      assert_includes stdout.string, "removed 2, kept 2"
    end
  end

  def test_exclude_file_nested_path_root_anchor
    Dir.mktmpdir do |dir|
      zip_path = Pathname.new(dir).join("sample.zip")
      write_zip(
        zip_path,
        "a/foo/bar.txt" => "keep",
        "foo/bar.txt" => "remove",
        "keep.txt" => "keep"
      )

      stdout = StringIO.new
      pruner = ZipTreePruner.new(exclude_files: ["/foo/bar.txt"], stdout: stdout)
      pruner.prune_files([zip_path.to_s])

      assert_equal(["a/foo/bar.txt", "keep.txt"], zip_entries(zip_path))
      assert_includes stdout.string, "removed 1, kept 2"
    end
  end

  def test_exclude_dir_removes_matching_components
    Dir.mktmpdir do |dir|
      zip_path = Pathname.new(dir).join("sample.zip")
      write_zip(
        zip_path,
        "keep.txt" => "keep",
        "node_modules/pkg/index.js" => "remove",
        "app/node_modules/react/index.js" => "remove",
        "target/classes/Main.class" => "keep"
      )

      stdout = StringIO.new
      pruner = ZipTreePruner.new(exclude_dirs: ["node_modules"], stdout: stdout)
      pruner.prune_files([zip_path.to_s])

      assert_equal(
        ["keep.txt", "target/classes/Main.class"],
        zip_entries(zip_path)
      )
      assert_includes stdout.string, "removed 2, kept 2"
    end
  end

  def test_exclude_dir_glob_removes_matching_components
    Dir.mktmpdir do |dir|
      zip_path = Pathname.new(dir).join("sample.zip")
      write_zip(
        zip_path,
        "keep.txt" => "keep",
        "choreography-split-replace-123/file.txt" => "remove",
        "choreography-split-replace-456/nested/file.txt" => "remove",
        "choreography-keep/file.txt" => "keep"
      )

      stdout = StringIO.new
      pruner = ZipTreePruner.new(
        exclude_dirs: ["choreography-split-replace-*"],
        stdout: stdout
      )
      pruner.prune_files([zip_path.to_s])

      assert_equal(
        ["choreography-keep/file.txt", "keep.txt"],
        zip_entries(zip_path)
      )
      assert_includes stdout.string, "removed 2, kept 2"
    end
  end

  def test_exclude_file_glob_removes_matching_leaf_files_only
    Dir.mktmpdir do |dir|
      zip_path = Pathname.new(dir).join("sample.zip")
      write_zip(
        zip_path,
        "app-123.map" => "remove",
        "nested/app-456.map" => "remove",
        "app-123.map/child.txt" => "keep",
        "nested/app.js" => "keep"
      )

      stdout = StringIO.new
      pruner = ZipTreePruner.new(exclude_files: ["*.map"], stdout: stdout)
      pruner.prune_files([zip_path.to_s])

      assert_equal(
        ["app-123.map/child.txt", "nested/app.js"],
        zip_entries(zip_path)
      )
      assert_includes stdout.string, "removed 2, kept 2"
    end
  end

  def test_exclude_file_removes_leaf_files_only
    Dir.mktmpdir do |dir|
      zip_path = Pathname.new(dir).join("sample.zip")
      write_zip(
        zip_path,
        ".DS_Store" => "remove",
        "nested/.DS_Store" => "remove",
        ".DS_Store/child.txt" => "keep",
        "nested/file.txt" => "keep"
      )

      stdout = StringIO.new
      pruner = ZipTreePruner.new(exclude_files: [".DS_Store"], stdout: stdout)
      pruner.prune_files([zip_path.to_s])

      assert_equal(
        [".DS_Store/child.txt", "nested/file.txt"],
        zip_entries(zip_path)
      )
      assert_includes stdout.string, "removed 2, kept 2"
    end
  end

  def test_parse_cli_requires_excludes
    error = assert_raises(OptionParser::MissingArgument) do
      parse_cli(["sample.zip"])
    end

    assert_match(/at least one exclude rule/, error.message)
  end

  def test_parse_cli_requires_zip_paths
    error = assert_raises(OptionParser::MissingArgument) do
      parse_cli(["--exclude-dir", "node_modules"])
    end

    assert_match(/at least one ZIP file/, error.message)
  end

  def test_unchanged_archive_reports_without_rewrite
    Dir.mktmpdir do |dir|
      zip_path = Pathname.new(dir).join("sample.zip")
      write_zip(zip_path, "keep.txt" => "keep")

      original_mtime = zip_path.mtime
      stdout = StringIO.new
      pruner = ZipTreePruner.new(exclude_dirs: ["node_modules"], stdout: stdout)
      pruner.prune_files([zip_path.to_s])

      assert_equal ["keep.txt"], zip_entries(zip_path)
      assert_equal original_mtime, zip_path.mtime
      assert_includes stdout.string, "removed 0, kept 1 (unchanged)"
    end
  end

  def test_invalid_exclude_patterns_are_rejected
    assert_raises(ArgumentError) do
      ZipTreePruner.new(exclude_dirs: ["."])
    end

    assert_raises(ArgumentError) do
      ZipTreePruner.new(exclude_dirs: [".."])
    end

    assert_raises(ArgumentError) do
      ZipTreePruner.new(exclude_files: ["a//b"])
    end

    assert_raises(ArgumentError) do
      ZipTreePruner.new(exclude_dirs: ["/"])
    end
  end

  def test_nested_exclude_patterns_are_accepted
    assert ZipTreePruner.new(exclude_dirs: ["playwright/.cache"])
    assert ZipTreePruner.new(exclude_files: ["foo/bar.txt"])
  end

  def test_gitignore_map_files
    Dir.mktmpdir do |dir|
      zip_path = Pathname.new(dir).join("sample.zip")
      write_zip(
        zip_path,
        "a/b.map" => "remove",
        "a/b.js" => "keep",
        "keep.txt" => "keep"
      )

      prune_with_gitignore(zip_path, ["*.map"])

      assert_equal(["a/b.js", "keep.txt"], zip_entries(zip_path))
    end
  end

  def test_gitignore_directory_rule
    Dir.mktmpdir do |dir|
      zip_path = Pathname.new(dir).join("sample.zip")
      write_zip(
        zip_path,
        "node_modules/pkg/index.js" => "remove",
        "keep.txt" => "keep"
      )

      prune_with_gitignore(zip_path, ["node_modules/"])

      assert_equal(["keep.txt"], zip_entries(zip_path))
    end
  end

  def test_gitignore_root_anchored_directory
    Dir.mktmpdir do |dir|
      zip_path = Pathname.new(dir).join("sample.zip")
      write_zip(
        zip_path,
        "dist/a.txt" => "remove",
        "app/dist/a.txt" => "keep",
        "keep.txt" => "keep"
      )

      prune_with_gitignore(zip_path, ["/dist/"])

      assert_equal(["app/dist/a.txt", "keep.txt"], zip_entries(zip_path))
    end
  end

  def test_gitignore_negation
    Dir.mktmpdir do |dir|
      zip_path = Pathname.new(dir).join("sample.zip")
      write_zip(
        zip_path,
        "important.log" => "keep",
        "other.log" => "remove",
        "keep.txt" => "keep"
      )

      prune_with_gitignore(zip_path, ["*.log", "!important.log"])

      assert_equal(["important.log", "keep.txt"], zip_entries(zip_path))
    end
  end

  def test_gitignore_negation_cannot_reinclude_under_excluded_directory
    Dir.mktmpdir do |dir|
      zip_path = Pathname.new(dir).join("sample.zip")
      write_zip(
        zip_path,
        "build/keep.txt" => "remove",
        "build/other.txt" => "remove",
        "keep.txt" => "keep"
      )

      prune_with_gitignore(zip_path, ["build/", "!build/keep.txt"])

      assert_equal(["keep.txt"], zip_entries(zip_path))
    end
  end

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

  def test_gitignore_double_star_pattern
    Dir.mktmpdir do |dir|
      zip_path = Pathname.new(dir).join("sample.zip")
      write_zip(
        zip_path,
        "a/cache/file.txt" => "remove",
        "cache/file.txt" => "remove",
        "keep.txt" => "keep"
      )

      prune_with_gitignore(zip_path, ["**/cache/"])

      assert_equal(["keep.txt"], zip_entries(zip_path))
    end
  end

  def test_gitignore_escaped_comment_is_a_pattern
    rules = GitignoreRuleSet.new
    rules.append_line('\#not-a-comment')

    refute rules.ignored?("not-a-comment", directory: false)
    assert rules.ignored?("#not-a-comment", directory: false)
  end

  def test_git_mode_loads_cwd_gitignore
    Dir.mktmpdir do |dir|
      zip_path = Pathname.new(dir).join("sample.zip")
      write_zip(
        zip_path,
        "node_modules/pkg/index.js" => "remove",
        "keep.txt" => "keep"
      )
      File.write(File.join(dir, ".gitignore"), "node_modules/\n")

      Dir.chdir(dir) do
        stdout = StringIO.new
        cli = parse_cli(["--git-mode", zip_path.to_s])
        ZipTreePruner.new(
          exclude_dirs: cli[:exclude_dirs],
          exclude_files: cli[:exclude_files],
          gitignore: cli[:gitignore],
          stdout: stdout
        ).prune_files([zip_path.to_s])

        assert_equal(["keep.txt"], zip_entries(zip_path))
      end
    end
  end

  def test_gitignore_file_flag
    Dir.mktmpdir do |dir|
      zip_path = Pathname.new(dir).join("sample.zip")
      ignore_path = File.join(dir, "extra.ignore")
      write_zip(zip_path, "temp/a.txt" => "remove", "keep.txt" => "keep")
      File.write(ignore_path, "temp/\n")

      cli = parse_cli(["--gitignore", ignore_path, zip_path.to_s])
      ZipTreePruner.new(
        exclude_dirs: cli[:exclude_dirs],
        exclude_files: cli[:exclude_files],
        gitignore: cli[:gitignore]
      ).prune_files([zip_path.to_s])

      assert_equal(["keep.txt"], zip_entries(zip_path))
    end
  end

  def test_gitignore_stdin_flag
    Dir.mktmpdir do |dir|
      zip_path = Pathname.new(dir).join("sample.zip")
      write_zip(zip_path, "temp/a.txt" => "remove", "keep.txt" => "keep")
      stdin = StringIO.new("temp/\n")

      cli = parse_cli(["--gitignore-stdin", zip_path.to_s], stdin: stdin)
      ZipTreePruner.new(
        exclude_dirs: cli[:exclude_dirs],
        exclude_files: cli[:exclude_files],
        gitignore: cli[:gitignore]
      ).prune_files([zip_path.to_s])

      assert_equal(["keep.txt"], zip_entries(zip_path))
    end
  end

  def test_gitignore_merges_with_manual_excludes
    Dir.mktmpdir do |dir|
      zip_path = Pathname.new(dir).join("sample.zip")
      write_zip(
        zip_path,
        "node_modules/a.js" => "remove",
        "temp/a.txt" => "remove",
        "keep.txt" => "keep"
      )

      stdout = StringIO.new
      ZipTreePruner.new(
        exclude_dirs: ["temp"],
        gitignore: build_gitignore("node_modules/"),
        stdout: stdout
      ).prune_files([zip_path.to_s])

      assert_equal(["keep.txt"], zip_entries(zip_path))
      assert_includes stdout.string, "removed 2, kept 1"
    end
  end

  private

  def build_gitignore(*lines)
    rules = GitignoreRuleSet.new
    lines.each { |line| rules.append_line(line) }
    rules
  end

  def prune_with_gitignore(zip_path, gitignore_lines)
    stdout = StringIO.new
    ZipTreePruner.new(
      gitignore: build_gitignore(*gitignore_lines),
      stdout: stdout
    ).prune_files([zip_path.to_s])
    stdout
  end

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
