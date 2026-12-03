# frozen_string_literal: true

require "open3"
require "pathname"
require "set"
require "tempfile"
require "zip"

require_relative "errors"
require_relative "exclude"
require_relative "entry_signature"
require_relative "rewrite_plan"
require_relative "reporter"

module ClnZip
  class ZipTreePruner
    METADATA_COPY_COMMAND = "/bin/cp"

  ##
  # Raised when one or more archives could not be processed.
  #
  class PruneError < ClnZip::PruneError; end

  ##
  # Raised when processing cannot continue without risking the source file.
  #
  class SafetyError < ClnZip::SafetyError; end

  # [IMPL-CLN_ZIP_PROCESS_HOOKS_RUBY] [ARCH-CLN_ZIP_PROCESS_HOOKS] [REQ-CLN_ZIP_LIBRARY_API]
  def initialize(
    exclude_dirs: [],
    exclude_files: [],
    gitignore: nil,
    stdout: $stdout,
    stderr: $stderr,
    dry_run: false,
    jsonl: false,
    color: false,
    show_unchanged: false,
    reporter: :default
  )
    @show_unchanged = show_unchanged
    @skipped_unchanged = 0
    @gitignore = gitignore
    @stdout = stdout
    @stderr = stderr
    @dry_run = dry_run
  @jsonl = jsonl
    @classifier = EntryClassifier.new(
      exclude_dirs: exclude_dirs,
      exclude_files: exclude_files,
      gitignore: gitignore
    )
    @reporter =
      case reporter
      when :default
        Reporter.new(
          stdout: stdout, stderr: stderr, jsonl: jsonl, color: color, dry_run: dry_run
        )
      else
        reporter
      end

    if exclude_dirs.empty? && exclude_files.empty? && (@gitignore.nil? || gitignore.empty?)
      raise ArgumentError, "at least one exclude rule is required"
    end

    validate_runtime!
  end

  attr_reader :classifier

  def prune_files(zip_paths, &block)
    @event_block = block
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
        reporter&.error(argument, "#{e.class}: #{e.message}")
        emit_process_event(
          type: :error,
          zip: argument,
          message: "#{e.class}: #{e.message}"
        )
      end
    end

    reporter&.summary(
      processed: zip_paths.length,
      failed: failures.length,
      skipped_unchanged: @skipped_unchanged
    )
    emit_process_event(
      type: :run_summary,
      processed: zip_paths.length,
      failed: failures.length,
      skipped_unchanged: @skipped_unchanged,
      dry_run: @dry_run
    )
    return if failures.empty?

    raise PruneError, "#{failures.length} file(s) failed"
  ensure
    @event_block = nil
  end

  private

  attr_reader :gitignore, :stdout, :stderr, :reporter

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

  def emit_process_event(payload)
    return unless @event_block

    @event_block.call(payload)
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
      rewrite[:removed_names].each do |name|
        reporter&.removed(display_path, name)
        emit_process_event(
          type: :entry_removed,
          zip: display_path,
          entry: name,
          dry_run: @dry_run
        )
      end
    end
    reporter&.result(
      display_path,
      removed: rewrite[:removed],
      kept: rewrite[:kept],
      changed: rewrite[:changed]
    )
    emit_process_event(
      type: :zip_result,
      zip: display_path,
      removed: rewrite[:removed],
      kept: rewrite[:kept],
      changed: rewrite[:changed],
      dry_run: @dry_run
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
    RewritePlan.build(source_path, classifier: @classifier)
  end

  def build_pruned_archive(source_path, stage_file)
    rewrite = archive_rewrite_plan(source_path)
    return rewrite unless rewrite[:changed]
    return rewrite if stage_file.nil?

    Zip::File.open(source_path.to_s) do |input_zip|
      kept_entries, _removed_entries =
        input_zip.entries.partition { |entry| !@classifier.prune?(entry.name) }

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
        signatures: kept_entries.map { |entry| EntrySignature.call(entry) }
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

      actual_signatures = entries.map { |entry| EntrySignature.call(entry) }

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
    reporter&.warning(nil, "could not fsync directory #{directory}: #{e.message}")
    emit_process_event(type: :warning, zip: nil, message: "could not fsync directory #{directory}: #{e.message}")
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

  end
end
