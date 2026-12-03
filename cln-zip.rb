#!/usr/bin/env ruby
# frozen_string_literal: true

require "json"
require "open3"
require "optparse"
require "pathname"
require "set"
require "tempfile"
require "zip"

# Usage:
#   ruby cln-zip.rb --exclude-dir PATTERN --exclude-file PATTERN FILE.zip [FILE.zip ...]
#   ruby cln-zip.rb --git-mode FILE.zip [FILE.zip ...]
#   ruby cln-zip.rb --dry-run --jsonl --exclude-dir node_modules FILE.zip
#   ruby cln-zip.rb --exclude-dirs .git --zips backups/*.zip   # unchanged ZIPs are silent by default
#   ruby cln-zip.rb --show-unchanged --exclude-dirs .git backups/*.zip
#
# Example:
#   ruby cln-zip.rb --git-mode --gitignore deploy.ignore dist/app.zip
#   ruby cln-zip.rb --exclude-dir node_modules --exclude-dir 'playwright/.cache' \
#                  --exclude-file '*.map' dist/*.zip
#   ruby cln-zip.rb --exclude-dirs node_modules 'playwright/.cache' \
#                  --exclude-files '*.map' -- dist/*.zip
#
# Plural options (--exclude-dirs, --exclude-files, --gitignore-files, --zips) take one
# or more targets up to the next option or a bare "--". Use --zips to pass ZIP paths
# after a plural option; ZIP paths before any plural option need no marker.

##
# ANSI codes. paint returns text unchanged unless enabled is true.
#
module Palette
  RED = "\e[31m"
  GREEN = "\e[32m"
  CYAN = "\e[36m"
  BOLD = "\e[1m"
  RESET = "\e[0m"

  def self.paint(text, code, enabled)
    enabled ? "#{code}#{text}#{RESET}" : text
  end
end

##
# Owns all user-visible output. Results and events go to stdout; errors and
# warnings go to stderr in text mode. In JSONL mode every line on stdout is one
# JSON object and nothing is colored.
#
class Reporter
  def initialize(stdout:, stderr:, jsonl: false, color: false, dry_run: false)
    @stdout = stdout
    @stderr = stderr
    @jsonl = jsonl
    @color = color
    @dry_run = dry_run
  end

  def result(zip, removed:, kept:, changed:)
    if @jsonl
      emit(event: "zip_result", zip: zip, removed: removed, kept: kept,
           changed: changed, dry_run: @dry_run)
      return
    end

    verb = @dry_run ? "would remove" : "removed"
    text =
      if changed
        "#{zip}: #{verb} #{removed}, kept #{kept}"
      else
        "#{zip}: #{verb} 0, kept #{kept} (unchanged)"
      end
    @stdout.puts(Palette.paint(text, Palette::GREEN, @color))
  end

  def removed(zip, entry)
    if @jsonl
      emit(event: "entry_removed", zip: zip, entry: entry, dry_run: @dry_run)
    elsif @dry_run
      @stdout.puts("  #{entry}")
    end
  end

  def warning(zip, message)
    if @jsonl
      emit(event: "warning", zip: zip, message: message)
    else
      @stderr.puts("WARNING: #{message}")
    end
  end

  def error(zip, message)
    if @jsonl
      emit(event: "error", zip: zip, message: message)
    else
      @stderr.puts(Palette.paint("ERROR: #{zip}: #{message}", Palette::RED, @color))
    end
  end

  def summary(processed:, failed:, skipped_unchanged: 0)
    return unless @jsonl

    emit(
      event: "run_summary",
      processed: processed,
      failed: failed,
      skipped_unchanged: skipped_unchanged,
      dry_run: @dry_run
    )
  end

  private

  def emit(hash)
    @stdout.puts(JSON.generate(hash))
  end
end

##
# Removes selected directory trees and files from ZIP archives.
#
# Retained entries are copied as raw compressed data. A rewritten archive is
# created, synced, reopened, and verified before an atomic rename replaces the
# original file.
#
# The original file's mtime, permission bits, owner, and group are preserved.
# On macOS, /bin/cp -p is used to create the replacement metadata template
# before its contents are overwritten. This also carries forward macOS metadata
# such as ACLs and extended attributes according to cp's filesystem behavior.
#
# This is intended for ordinary ZIP archives, not signed ZIP-derived container
# formats such as APK files or signed JAR files. Rewriting invalidates signatures.
#
# This implementation is macOS-only and requires a rubyzip version with
# count_entries, write_buffer, and copy_raw_entry support.
#
# Exclude values are slash-separated glob patterns. Globs apply per path component.
# A leading / anchors the pattern to the ZIP root; otherwise it may match anywhere
# in the entry path. Directory excludes match consecutive path components.
# File excludes match a consecutive suffix of non-directory entry paths.
#
# --git-mode reads .gitignore from the current working directory. --gitignore and
# --gitignore-stdin add more gitignore-format rules. Git rules merge with manual
# excludes. ZIP entry paths are matched as archive-root-relative paths.
#
# Quote patterns in the shell so wildcards are not expanded before Ruby sees them.
#
# Symbolic links, multiply-linked files, archives with inconsistent central
# directories, and files that change during processing are rejected.
#
class ZipTreePruner
  METADATA_COPY_COMMAND = "/bin/cp"
  EXCLUDE_GLOB_FLAGS = File::FNM_PATHNAME

  ExcludePattern = Struct.new(:anchored, :components, keyword_init: true)

  ##
  # Raised when one or more archives could not be processed.
  #
  class PruneError < StandardError; end

  ##
  # Raised when processing cannot continue without risking the source file.
  #
  class SafetyError < StandardError; end

  def initialize(
    exclude_dirs: [],
    exclude_files: [],
    gitignore: nil,
    stdout: $stdout,
    stderr: $stderr,
    dry_run: false,
    jsonl: false,
    color: false,
    show_unchanged: false
  )
    @show_unchanged = show_unchanged
    @skipped_unchanged = 0
    @exclude_dirs = normalize_exclude_patterns(exclude_dirs, label: "directory")
    @exclude_files = normalize_exclude_patterns(exclude_files, label: "file")
    @gitignore = gitignore
    @stdout = stdout
    @stderr = stderr
    @dry_run = dry_run
    @reporter = Reporter.new(
      stdout: stdout, stderr: stderr, jsonl: jsonl, color: color, dry_run: dry_run
    )

    if exclude_dirs.empty? && exclude_files.empty? && (@gitignore.nil? || gitignore.empty?)
      raise ArgumentError, "at least one exclude rule is required"
    end

    validate_runtime!
  end

  def prune_files(zip_paths)
    raise PruneError, "no ZIP files supplied" if zip_paths.empty?

    failures = []
    seen_paths = Set.new

    zip_paths.each do |argument|
      begin
        source_path = normalize_source_path(argument)
        raise ArgumentError, "duplicate path argument" unless seen_paths.add?(source_path.to_s)

        prune_file(source_path, display_path: argument)
      rescue StandardError => e
        failures << [argument, e]
        reporter.error(argument, "#{e.class}: #{e.message}")
      end
    end

    reporter.summary(
      processed: zip_paths.length,
      failed: failures.length,
      skipped_unchanged: @skipped_unchanged
    )
    return if failures.empty?

    raise PruneError, "#{failures.length} file(s) failed"
  end

  private

  attr_reader :exclude_dirs, :exclude_files, :gitignore, :stdout, :stderr, :reporter

  def validate_runtime!
    raise PruneError, "this implementation requires macOS" unless RUBY_PLATFORM.include?("darwin")

    unless File.executable?(METADATA_COPY_COMMAND)
      raise PruneError, "#{METADATA_COPY_COMMAND} is not executable"
    end

    supported =
      Zip::File.respond_to?(:count_entries) &&
      Zip::OutputStream.respond_to?(:write_buffer) &&
      Zip::OutputStream.instance_methods.include?(:copy_raw_entry)

    return if supported

    raise PruneError, "the loaded rubyzip version lacks the required raw-copy APIs"
  end

  def normalize_exclude_patterns(names, label:)
    Array(names).map { |name| parse_exclude_pattern(name, label: label) }.freeze
  end

  def parse_exclude_pattern(name, label:)
    value = name.to_s

    if value.empty? || value.include?("\0") || value.include?("\\")
      raise ArgumentError, "invalid exclude #{label} pattern: #{name.inspect}"
    end

    anchored = value.start_with?("/")
    path = anchored ? value[1..] : value
    path = path.tr("\\", "/")

    if path.empty?
      raise ArgumentError, "invalid exclude #{label} pattern: #{name.inspect}"
    end

    components = path.split("/")
    components.each do |component|
      if component.empty? || component == "." || component == ".."
        raise ArgumentError, "invalid exclude #{label} pattern: #{name.inspect}"
      end
    end

    ExcludePattern.new(anchored: anchored, components: components.freeze)
  end

  def normalize_source_path(argument)
    value = argument.to_s
    raise ArgumentError, "empty path" if value.empty?
    raise ArgumentError, "path contains a NUL byte" if value.include?("\0")

    expanded = Pathname.new(value).expand_path.cleanpath
    expanded.dirname.realpath.join(expanded.basename)
  rescue Errno::ENOENT
    expanded
  end

  def prune_file(source_path, display_path:)
    rewrite = archive_rewrite_plan(source_path)

    unless rewrite[:changed]
      if !@show_unchanged
        @skipped_unchanged += 1
        return
      end

      report_rewrite(display_path, rewrite)
      return
    end

    with_locked_source(source_path) do |source_io, original_stat|
      if @dry_run
        rewrite = build_pruned_archive(source_path, nil)
        report_rewrite(display_path, rewrite)
        next
      end

      Tempfile.create(
        [".#{source_path.basename}.", ".archive"],
        source_path.dirname.to_s
      ) do |stage_file|
        stage_file.binmode
        rewrite = build_pruned_archive(source_path, stage_file)

        unless rewrite[:changed]
          report_rewrite(display_path, rewrite)
          next
        end

        sync_file(stage_file)
        sync_directory(source_path.dirname)

        validate_rewritten_archive!(
          stage_file.path,
          expected_signatures: rewrite[:signatures],
          expected_comment: rewrite[:comment]
        )

        install_archive!(
          source_path,
          Pathname.new(stage_file.path),
          source_io,
          original_stat
        )

        report_rewrite(display_path, rewrite)
      end
    end
  end

  def report_rewrite(display_path, rewrite)
    if rewrite[:changed]
      rewrite[:removed_names].each { |name| reporter.removed(display_path, name) }
    end
    reporter.result(
      display_path,
      removed: rewrite[:removed],
      kept: rewrite[:kept],
      changed: rewrite[:changed]
    )
  end

  def with_locked_source(source_path)
    path_stat = source_path.lstat

    raise SafetyError, "symbolic links are not rewritten" if path_stat.symlink?
    raise SafetyError, "not a regular file" unless path_stat.file?
    raise SafetyError, "file has #{path_stat.nlink} hard links" unless path_stat.nlink == 1
    raise SafetyError, "not readable" unless source_path.readable?
    raise SafetyError, "not writable" unless source_path.writable?
    raise SafetyError, "parent directory is not writable" unless source_path.dirname.writable?

    validate_parent_directory!(source_path.dirname)

    flags = @dry_run ? File::RDONLY : File::RDWR
    flags |= File::NOFOLLOW if defined?(File::NOFOLLOW)

    File.open(source_path.to_s, flags) do |source_io|
      locked = begin
        source_io.flock(File::LOCK_EX | File::LOCK_NB)
      rescue Errno::EAGAIN
        false
      end

      raise SafetyError, "could not acquire an exclusive file lock" unless locked

      original_stat = source_io.stat

      unless same_inode?(path_stat, original_stat)
        raise SafetyError, "file changed while it was being opened"
      end

      yield source_io, original_stat
    ensure
      source_io.flock(File::LOCK_UN) rescue nil
    end
  rescue Errno::ENOENT
    raise ArgumentError, "not found"
  rescue Errno::ELOOP
    raise SafetyError, "symbolic links are not rewritten"
  end

  def validate_parent_directory!(directory)
    stat = directory.stat
    writable_by_others = (stat.mode & 0o022) != 0
    sticky = (stat.mode & 0o1000) != 0

    return unless writable_by_others && !sticky

    raise SafetyError,
          "parent directory is group- or world-writable without the sticky bit"
  end

  def archive_rewrite_plan(source_path)
    path_stat = source_path.lstat
    raise SafetyError, "symbolic links are not rewritten" if path_stat.symlink?
    raise SafetyError, "not a regular file" unless path_stat.file?

    Zip::File.open(source_path.to_s) do |input_zip|
      entries = input_zip.entries
      declared_count = Zip::File.count_entries(source_path.to_s)

      unless declared_count == entries.length
        raise SafetyError,
              "central directory declares #{declared_count} entries, but " \
              "rubyzip exposed #{entries.length}; duplicate or unreadable " \
              "entries are not rewritten"
      end

      entries.each do |entry|
        if entry.name.include?("\0")
          raise SafetyError, "ZIP entry name contains a NUL byte"
        end

        if entry.respond_to?(:encrypted?) && entry.encrypted?
          raise SafetyError, "encrypted ZIP entries are not rewritten"
        end
      end

      first_offset = entries.filter_map(&:local_header_offset).min

      if first_offset && first_offset.positive?
        raise SafetyError, "ZIP has a leading preamble and is not rewritten"
      end

      kept_entries, removed_entries =
        entries.partition { |entry| !prunable_entry?(entry.name) }

      if removed_entries.empty?
        return {
          changed: false,
          removed: 0,
          kept: kept_entries.length,
          removed_names: [],
          signatures: [],
          comment: input_zip.comment.to_s.b
        }
      end

      {
        changed: true,
        removed: removed_entries.length,
        kept: kept_entries.length,
        removed_names: removed_entries.map(&:name),
        signatures: [],
        comment: input_zip.comment.to_s.b
      }
    end
  end

  def build_pruned_archive(source_path, stage_file)
    rewrite = archive_rewrite_plan(source_path)
    return rewrite unless rewrite[:changed]
    return rewrite if stage_file.nil?

    Zip::File.open(source_path.to_s) do |input_zip|
      kept_entries, _removed_entries =
        input_zip.entries.partition { |entry| !prunable_entry?(entry.name) }

      ensure_available_space!(source_path.dirname, source_path.size * 2)

      begin
        Zip::OutputStream.write_buffer(stage_file) do |output_zip|
          kept_entries.each { |entry| output_zip.copy_raw_entry(entry) }
          output_zip.comment = input_zip.comment
        end
      rescue Zip::Error => e
        raise SafetyError, "encrypted ZIP entries are not rewritten" if e.message =~ /encrypt/i

        raise
      end

      rewrite.merge(
        signatures: kept_entries.map { |entry| entry_signature(entry) }
      )
    end
  end

  def validate_rewritten_archive!(
    archive_path,
    expected_signatures:,
    expected_comment:
  )
    Zip::File.open(archive_path.to_s) do |archive|
      entries = archive.entries
      declared_count = Zip::File.count_entries(archive_path.to_s)

      unless declared_count == entries.length
        raise SafetyError, "rewritten ZIP has an inconsistent central directory"
      end

      actual_signatures = entries.map { |entry| entry_signature(entry) }

      unless actual_signatures == expected_signatures
        raise SafetyError,
              "rewritten ZIP entries do not match the retained source entries"
      end

      unless archive.comment.to_s.b == expected_comment
        raise SafetyError,
              "rewritten ZIP comment does not match the source ZIP comment"
      end
    end
  end

  def entry_signature(entry)
    [
      entry.name.to_s.b,
      entry.crc,
      entry.size,
      entry.compressed_size,
      entry.compression_method,
      entry.comment.to_s.b
    ]
  end

  def install_archive!(source_path, stage_path, source_io, original_stat)
    Tempfile.create(
      [".#{source_path.basename}.", ".replacement"],
      source_path.dirname.to_s
    ) do |file|
      replacement_path = Pathname.new(file.path)
      file.close

      copy_metadata_template!(source_path, replacement_path)
      overwrite_replacement!(replacement_path, stage_path, original_stat)
      verify_replacement!(replacement_path, stage_path.size, original_stat)
      assert_source_unchanged!(source_path, source_io, original_stat)

      File.rename(replacement_path.to_s, source_path.to_s)
      sync_directory(source_path.dirname)
    end
  end

  def copy_metadata_template!(source_path, replacement_path)
    _output, error, status = Open3.capture3(
      METADATA_COPY_COMMAND,
      "-p",
      source_path.to_s,
      replacement_path.to_s
    )

    return if status.success?

    detail = error.to_s.strip
    detail = "exit status #{status.exitstatus}" if detail.empty?

    raise SafetyError, "could not copy filesystem metadata: #{detail}"
  end

  def overwrite_replacement!(replacement_path, stage_path, original_stat)
    flags = File::WRONLY | File::TRUNC
    flags |= File::NOFOLLOW if defined?(File::NOFOLLOW)

    File.open(replacement_path.to_s, flags) do |destination|
      verify_replacement_template!(destination.stat, original_stat)

      File.open(stage_path.to_s, "rb") do |source|
        IO.copy_stream(source, destination)
      end

      destination.flush

      File.utime(
        original_stat.atime,
        original_stat.mtime,
        replacement_path.to_s
      )

      destination.fsync
    end
  rescue Errno::ELOOP
    raise SafetyError,
          "replacement path unexpectedly became a symbolic link"
  end

  def verify_replacement_template!(stat, original_stat)
    unless stat.file?
      raise SafetyError, "replacement template is not a regular file"
    end

    unless permission_bits(stat) == permission_bits(original_stat)
      raise SafetyError, "replacement template mode changed"
    end

    unless stat.uid == original_stat.uid
      raise SafetyError, "replacement template owner changed"
    end

    unless stat.gid == original_stat.gid
      raise SafetyError, "replacement template group changed"
    end
  end

  def verify_replacement!(replacement_path, expected_size, original_stat)
    stat = replacement_path.lstat

    unless stat.file?
      raise SafetyError, "replacement is not a regular file"
    end

    unless stat.nlink == 1
      raise SafetyError, "replacement unexpectedly has multiple hard links"
    end

    unless stat.size == expected_size
      raise SafetyError, "replacement size is incorrect"
    end

    unless permission_bits(stat) == permission_bits(original_stat)
      raise SafetyError, "replacement mode changed"
    end

    unless stat.uid == original_stat.uid
      raise SafetyError, "replacement owner changed"
    end

    unless stat.gid == original_stat.gid
      raise SafetyError, "replacement group changed"
    end

    unless stat.mtime == original_stat.mtime
      raise SafetyError, "replacement modification time changed"
    end
  end

  def assert_source_unchanged!(source_path, source_io, original_stat)
    path_stat = source_path.lstat
    io_stat = source_io.stat

    unless same_inode?(path_stat, original_stat) &&
           same_inode?(io_stat, original_stat)
      raise SafetyError, "source path no longer refers to the opened file"
    end

    unchanged =
      path_stat.nlink == 1 &&
      path_stat.size == original_stat.size &&
      path_stat.mode == original_stat.mode &&
      path_stat.uid == original_stat.uid &&
      path_stat.gid == original_stat.gid &&
      path_stat.mtime == original_stat.mtime &&
      path_stat.ctime == original_stat.ctime

    unless unchanged
      raise SafetyError,
            "source file changed while the archive was being prepared"
    end
  rescue Errno::ENOENT
    raise SafetyError,
          "source file disappeared while the archive was being prepared"
  end

  def sync_file(file)
    file.flush
    file.fsync
  end

  def sync_directory(directory)
    File.open(directory.to_s, File::RDONLY) { |file| file.fsync }
  rescue Errno::EINVAL, Errno::ENOTSUP
    nil
  rescue StandardError => e
    reporter.warning(nil, "could not fsync directory #{directory}: #{e.message}")
  end

  def ensure_available_space!(directory, required_bytes)
    available = available_bytes(directory)
    return unless available && available < required_bytes

    raise SafetyError,
          "insufficient free space in #{directory}: need #{required_bytes} bytes, " \
          "available #{available} bytes"
  end

  def available_bytes(directory)
    output, status = Open3.capture2("df", "-Pk", directory.to_s)
    return nil unless status.success?

    line = output.lines.last
    return nil unless line

    fields = line.split
    return nil unless fields.length >= 4

    Integer(fields[3], 10) * 1024
  rescue ArgumentError
    nil
  end

  def same_inode?(left, right)
    left.dev == right.dev && left.ino == right.ino
  end

  def permission_bits(stat)
    stat.mode & 0o7777
  end

  def prunable_entry?(entry_name)
    components = normalized_components(entry_name)
    manual_dir_match =
      exclude_dirs.any? { |pattern| path_matches_dir_pattern?(components, pattern) }
    manual_file_match =
      !directory_entry?(entry_name) &&
      exclude_files.any? { |pattern| path_matches_file_pattern?(components, pattern) }
    git_match =
      gitignore&.ignored?(entry_name, directory: directory_entry?(entry_name))

    manual_dir_match || manual_file_match || git_match
  end

  def path_matches_dir_pattern?(components, pattern)
    subsequence_match?(components, pattern.components, anchored: pattern.anchored)
  end

  def path_matches_file_pattern?(components, pattern)
    suffix_match?(components, pattern.components, anchored: pattern.anchored)
  end

  def subsequence_match?(components, pattern_components, anchored:)
    length = pattern_components.length
    return false if length.zero? || components.length < length

    start_indices =
      if anchored
        [0]
      else
        (0..components.length - length).to_a
      end

    start_indices.any? do |start|
      components_match_glob?(components[start, length], pattern_components)
    end
  end

  def suffix_match?(components, pattern_components, anchored:)
    length = pattern_components.length
    return false if length.zero? || components.length < length

    start = components.length - length
    return false if anchored && start != 0

    components_match_glob?(components[start, length], pattern_components)
  end

  def components_match_glob?(entry_components, pattern_components)
    pattern_components.each_with_index.all? do |pattern, index|
      File.fnmatch?(pattern, entry_components[index], EXCLUDE_GLOB_FLAGS)
    end
  end

  def normalized_components(entry_name)
    entry_name
      .tr("\\", "/")
      .split("/")
      .reject(&:empty?)
  end

  def directory_entry?(entry_name)
    entry_name.tr("\\", "/").end_with?("/")
  end
end

##
# Git-style path matching for .gitignore patterns.
#
class GitignoreWildmatch
  def self.match?(pattern, path, directory_only:, anchored:, has_slash:)
    return false if path.nil?

    path = path.tr("\\", "/")
    match_pattern = pattern.dup
    match_anchored = anchored

    if !has_slash && !match_anchored
      match_pattern = "**/#{match_pattern}"
    elsif has_slash
      match_anchored = true
    end

    matched = match_glob(match_pattern, path, anchored: match_anchored)
    return false unless matched
    return true unless directory_only

    directory_only
  end

  def self.match_glob(pattern, path, anchored:)
    if pattern.include?("**")
      regex = compile_double_star_pattern(pattern, anchored: anchored)
      return !regex.match(path).nil?
    end

    flags = File::FNM_PATHNAME | File::FNM_EXTGLOB
    return File.fnmatch?(pattern, path, flags) if anchored

    path.split("/").each_index.any? do |start|
      suffix = path.split("/")[start..].join("/")
      File.fnmatch?(pattern, suffix, flags)
    end
  end
  private_class_method :match_glob

  def self.compile_double_star_pattern(pattern, anchored:)
    source = +"\\A"
    index = 0

    while index < pattern.length
      char = pattern[index]

      if char == "\\" && index + 1 < pattern.length
        source << Regexp.escape(pattern[index + 1])
        index += 2
        next
      end

      if pattern[index, 3] == "**/"
        source << "(?:.*/)*"
        index += 3
        next
      end

      if pattern[index, 2] == "**"
        source << ".*"
        index += 2
        source << "/" if pattern[index] == "/"
        index += 1 if pattern[index] == "/"
        next
      end

      case char
      when "*"
        source << "[^/]*"
      when "?"
        source << "[^/]"
      else
        source << Regexp.escape(char)
      end

      index += 1
    end

    source << "\\z"
    Regexp.new(source)
  end
  private_class_method :compile_double_star_pattern
end

##
# Ordered .gitignore rules with last-match-wins semantics.
#
class GitignoreRuleSet
  Rule = Struct.new(:pattern, :negated, :directory_only, :anchored, :has_slash, keyword_init: true)

  def initialize
    @rules = []
  end

  def empty?
    @rules.empty?
  end

  def append_file(path)
    raise ArgumentError, "gitignore file not found: #{path}" unless File.file?(path)

    File.foreach(path) { |line| append_line(line, source: path) }
  end

  def append_io(io)
    io.each_line { |line| append_line(line, source: "stdin") }
  end

  def append_line(line, source: nil)
    rule = parse_line(line)
    return unless rule

    @rules << rule
  end

  def ignored?(entry_name, directory:)
    path = normalize_entry_path(entry_name)
    return false if path.empty?

    checks = paths_to_check(path, directory: directory)
    ignored = false
    checks.each_with_index do |(check_path, check_directory), index|
      @rules.each do |rule|
        next unless rule_matches?(rule, check_path, directory: check_directory)

        ignored = !rule.negated
      end

      # Git semantics: once a parent directory is excluded, no descendant can be re-included.
      return true if ignored && index < checks.length - 1
    end

    ignored
  end

  private

  def parse_line(raw_line)
    line = strip_trailing_spaces(raw_line)
    line = strip_comment(line)
    line = line.strip
    return nil if line.empty?

    negated = false
    if line.start_with?("!")
      negated = true
      line = line[1..].strip
      return nil if line.empty?
    end

    directory_only = line.end_with?("/")
    line = line.chomp("/") if directory_only

    anchored = line.start_with?("/")
    line = line[1..] if anchored
    return nil if line.empty?

    has_slash = line.include?("/")

    Rule.new(
      pattern: unescape_pattern(line),
      negated: negated,
      directory_only: directory_only,
      anchored: anchored,
      has_slash: has_slash
    )
  end

  def strip_trailing_spaces(line)
    chars = line.chars

    while chars.any? && chars.last.match?(/[ \t]/)
      break if chars.length >= 2 && chars[-2] == "\\"

      chars.pop
    end

    chars.join
  end

  def strip_comment(line)
    result = +""
    escaped = false

    line.each_char do |char|
      if escaped
        result << char
        escaped = false
        next
      end

      if char == "\\"
        escaped = true
        result << char
        next
      end

      break if char == "#"

      result << char
    end

    result
  end

  def unescape_pattern(pattern)
    result = +""
    escaped = false

    pattern.each_char do |char|
      if escaped
        result << char
        escaped = false
        next
      end

      if char == "\\"
        escaped = true
        next
      end

      result << char
    end

    result
  end

  def normalize_entry_path(entry_name)
    entry_name.tr("\\", "/").sub(%r{/\z}, "")
  end

  def paths_to_check(path, directory:)
    parts = path.split("/")
    checks = []

    parts.each_index do |index|
      prefix = parts[0..index].join("/")
      prefix_directory = index < parts.length - 1 || directory
      checks << [prefix, prefix_directory]
    end

    checks
  end

  def rule_matches?(rule, path, directory:)
    return false if rule.directory_only && !directory

    GitignoreWildmatch.match?(
      rule.pattern,
      path,
      directory_only: rule.directory_only,
      anchored: rule.anchored,
      has_slash: rule.has_slash
    )
  end
end

def load_gitignore_rules(git_mode:, files:, read_stdin:, stdin: $stdin, stderr: $stderr, reporter: nil)
  rules = GitignoreRuleSet.new

  if git_mode
    path = File.join(Dir.pwd, ".gitignore")
    if File.file?(path)
      rules.append_file(path)
    else
      message = ".gitignore not found in #{Dir.pwd}"
      if reporter
        reporter.warning(nil, message)
      else
        stderr.puts "WARNING: #{message}"
      end
    end
  end

  files.each { |file| rules.append_file(file) }
  rules.append_io(stdin) if read_stdin

  rules
end

# [IMPL-CLN_ZIP_ARGV_PRESCAN] [ARCH-CLN_ZIP_ARGV_PRESCAN] [REQ-CLN_ZIP_MULTI_TARGET_OPTIONS]
MULTI_TARGET_OPTIONS = %w[--exclude-dirs --exclude-files --gitignore-files --zips].freeze

##
# Removes plural option groups from argv before OptionParser runs. A group opens at
# a plural option and takes every following token that does not start with "-".
# A bare "--" ends the scan; everything after it is left for OptionParser.
# Returns [remaining_argv, groups] where groups maps option name to its targets.
#
def extract_multi_target_options(argv)
  remaining = []
  groups = Hash.new { |hash, key| hash[key] = [] }
  index = 0

  while index < argv.length
    token = argv[index]

    if MULTI_TARGET_OPTIONS.include?(token)
      index += 1
      targets = []
      while index < argv.length && !argv[index].start_with?("-")
        targets << argv[index]
        index += 1
      end
      raise OptionParser::MissingArgument, token if targets.empty?

      groups[token].concat(targets)
    elsif token == "--"
      remaining.concat(argv[index..])
      break
    else
      remaining << token
      index += 1
    end
  end

  [remaining, groups]
end

##
# Color applies only when the stream is a TTY, --no-color is absent, and NO_COLOR
# is unset or empty.
#
def color_enabled?(io, no_color:)
  io.respond_to?(:tty?) && io.tty? && !no_color && ENV["NO_COLOR"].to_s.empty?
end

##
# Writes help to io. Under color, the usage line and headings are bold and
# option names are cyan. JSONL output never includes color.
#
def help_text(io, options)
  color = color_enabled?(io, no_color: options[:no_color]) && !options[:jsonl]
  text = build_option_parser(options).help

  if color
    text = text.lines.map do |line|
      if line.start_with?("usage:") || line.match?(/\A[A-Z][^\n]*:\n\z/)
        Palette.paint(line.chomp, Palette::BOLD, true) + "\n"
      else
        line.gsub(/(?<=\s)(--?[A-Za-z][\w-]*)/) do
          Palette.paint(Regexp.last_match(1), Palette::CYAN, true)
        end
      end
    end.join
  end

  io.write(text)
end

def build_option_parser(options)
  OptionParser.new do |opts|
    opts.banner =
      "usage: #{File.basename($PROGRAM_NAME)} [OPTIONS] FILE.zip [FILE.zip ...]"

    opts.separator ""
    opts.separator "Removes matching ZIP entries in place."
    opts.separator "Requires at least one exclude source: manual patterns and/or gitignore rules."
    opts.separator "Patterns may be nested (b/c). A leading / anchors to the ZIP root."
    opts.separator "--git-mode reads .gitignore from the current working directory."
    opts.separator "When processing multiple ZIPs, failures are reported per file and remaining files continue."
    opts.separator "By default, archives with nothing to remove are omitted from success output; use --show-unchanged to list them."
    opts.separator ""
    opts.separator "Plural options take one or more targets up to the next option or a bare --:"
    opts.separator "  --exclude-dirs PATTERN...     same as repeated --exclude-dir"
    opts.separator "  --exclude-files PATTERN...    same as repeated --exclude-file"
    opts.separator "  --gitignore-files FILE...     same as repeated --gitignore"
    opts.separator "  --zips FILE.zip...            ZIP paths, kept alongside positional ZIP paths"
    opts.separator ""
    opts.separator "Options:"

    opts.on("--git-mode", "Load .gitignore from the current working directory") do
      options[:git_mode] = true
    end

    opts.on("--gitignore FILE", "Load additional gitignore-format rules from FILE") do |file|
      options[:gitignore_files] << file
    end

    opts.on("--gitignore-stdin", "Load additional gitignore-format rules from stdin") do
      options[:gitignore_stdin] = true
    end

    opts.on(
      "--exclude-dir PATTERN",
      "Exclude ZIP entries containing consecutive path components matching PATTERN (glob)"
    ) do |name|
      options[:exclude_dirs] << name
    end

    opts.on(
      "--exclude-file PATTERN",
      "Exclude non-directory ZIP entries whose path suffix matches PATTERN (glob)"
    ) do |name|
      options[:exclude_files] << name
    end

    opts.on("--dry-run", "Report entries that would be removed; write nothing") do
      options[:dry_run] = true
    end

    opts.on("--jsonl", "Emit one JSON object per line on stdout; no color") do
      options[:jsonl] = true
    end

    opts.on("--no-color", "Disable color (NO_COLOR also disables color)") do
      options[:no_color] = true
    end

    opts.on(
      "--show-unchanged",
      "List archives that would not change (default: omit them from success output)"
    ) do
      options[:show_unchanged] = true
    end

    opts.on("-h", "--help", "Show this help") do
      help_text($stdout, options)
      exit 0
    end
  end
end

def parse_cli(argv, stdin: $stdin, stderr: $stderr)
  options = {
    exclude_dirs: [],
    exclude_files: [],
    git_mode: false,
    gitignore_files: [],
    gitignore_stdin: false,
    dry_run: false,
    jsonl: false,
    no_color: false,
    show_unchanged: false
  }

  remaining_argv, groups = extract_multi_target_options(argv)

  parser = build_option_parser(options)

  zip_paths = parser.parse(remaining_argv)

  options[:exclude_dirs].concat(groups["--exclude-dirs"])
  options[:exclude_files].concat(groups["--exclude-files"])
  options[:gitignore_files].concat(groups["--gitignore-files"])
  zip_paths += groups["--zips"]

  gitignore =
    if options[:git_mode] || options[:gitignore_files].any? || options[:gitignore_stdin]
      load_gitignore_rules(
        git_mode: options[:git_mode],
        files: options[:gitignore_files],
        read_stdin: options[:gitignore_stdin],
        stdin: stdin,
        stderr: stderr,
        reporter: Reporter.new(
          stdout: $stdout, stderr: stderr, jsonl: options[:jsonl], dry_run: options[:dry_run]
        )
      )
    end

  has_manual_excludes =
    !options[:exclude_dirs].empty? || !options[:exclude_files].empty?
  has_git_rules = gitignore && !gitignore.empty?

  unless has_manual_excludes || has_git_rules
    raise OptionParser::MissingArgument, "at least one exclude rule is required"
  end

  if zip_paths.empty?
    raise OptionParser::MissingArgument, "at least one ZIP file is required"
  end

  options.merge(zip_paths: zip_paths, gitignore: gitignore, parser: parser)
end

def with_signal_exit_traps
  previous_int = Signal.trap("INT") { raise Interrupt }
  previous_term = Signal.trap("TERM") { raise SignalException, "TERM" }

  yield
rescue Interrupt
  warn "Interrupted"
  exit 130
rescue SignalException => e
  raise unless e.signm == "TERM"

  warn "Terminated"
  exit 143
ensure
  Signal.trap("INT", previous_int) if previous_int
  Signal.trap("TERM", previous_term) if previous_term
end

if $PROGRAM_NAME == __FILE__
  begin
    cli = parse_cli(ARGV)
    color = color_enabled?($stdout, no_color: cli[:no_color]) && !cli[:jsonl]
    with_signal_exit_traps do
      ZipTreePruner.new(
        exclude_dirs: cli[:exclude_dirs],
        exclude_files: cli[:exclude_files],
        gitignore: cli[:gitignore],
        dry_run: cli[:dry_run],
        jsonl: cli[:jsonl],
        color: color,
        show_unchanged: cli[:show_unchanged]
      ).prune_files(cli[:zip_paths])
    end
  rescue OptionParser::ParseError => e
    warn e.message
    warn
    warn build_option_parser(exclude_dirs: [], exclude_files: [])
    exit 2
  rescue ZipTreePruner::PruneError => e
    # JSONL mode reports each failure as an error event and a run_summary on stdout.
    warn "FAILED: #{e.message}" unless defined?(cli) && cli && cli[:jsonl]
    exit 1
  rescue ArgumentError => e
    warn e.message
    exit 2
  end
end

# cd ~/.local/bin && ln -s ~/Documents/dev/ruby/cln-zip/cln-zip.rb cln-zip
