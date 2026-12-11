# frozen_string_literal: true

require "pathname"
require "optparse"

require_relative "engine"
require_relative "parse"
require_relative "../pruner"

module ClnZip
  # [IMPL-CLN_ZIP_SELECTION_PIPELINE_RUBY] [ARCH-CLN_ZIP_SELECTION_PIPELINE] [REQ-CLN_ZIP_ARCHIVE_QUERY]
  class SelectionPipeline
    def self.run!(cli, stdout: $stdout, stderr: $stderr)
      new(cli, stdout: stdout, stderr: stderr).run!
    end

    def initialize(cli, stdout:, stderr:)
      @cli = cli
      @stdout = stdout
      @stderr = stderr
      @color = CLI.color_enabled?(stdout, no_color: cli[:no_color]) && !cli[:jsonl]
      @reporter = SelectionReporter.new(
        stdout: stdout,
        stderr: stderr,
        jsonl: cli[:jsonl],
        color: @color,
        dry_run: cli[:dry_run] || cli[:find] || cli[:list],
        format: cli[:format]
      )
    end

    def run!
      validate_conflicts!
      mode = resolve_mode
      failures = []
      any_match = false
      zip_paths = @cli.fetch(:zip_paths)

      zip_paths.each_with_index do |zip, index|
        begin
          result = process_archive(zip, mode: mode)
          any_match ||= !result[:prune_set].empty?
        rescue ArgumentError => e
          raise e
        rescue StandardError => e
          failures << [zip, e]
          @reporter.error(zip, "#{e.class}: #{e.message}")
          if @cli[:fail_fast]
            @reporter.summary(processed: index + 1, failed: failures.length)
            @reporter.run_summary(processed: index + 1, failed: failures.length)
            exit 1
          end

          next
        end
      end

      if @cli[:fail_on_no_match] && !any_match
        @reporter.batch_no_match
        exit 1
      end

      @reporter.summary(processed: zip_paths.length, failed: failures.length)
      @reporter.run_summary(processed: zip_paths.length, failed: failures.length)

      exit 1 unless failures.empty?
    end

    private

    def validate_conflicts!
      if @cli[:quiet] && @cli[:verbose]
        raise OptionParser::InvalidOption, "--quiet and --verbose cannot be used together"
      end

      if @cli[:gitignore_stdin] && @cli[:zips_stdin]
        raise OptionParser::InvalidOption, "only one stdin consumer is allowed"
      end

      inspect = @cli[:list] || @cli[:find] || @cli[:count] || @cli[:dry_run] || @cli[:summary]
      if @cli[:apply] && inspect
        raise OptionParser::InvalidOption, "--apply cannot be used with inspect-only modes"
      end

      if @cli[:output_dir] && !@cli[:apply]
        raise OptionParser::InvalidOption, "--output-dir requires --apply"
      end
    end

    def resolve_mode
      return :list if @cli[:list]
      return :find if @cli[:find] || @cli[:count]
      return :dry_run if @cli[:dry_run]

      :write
    end

    def process_archive(zip_path, mode:)
      raise ArgumentError, "ZIP not found: #{zip_path}" unless File.file?(zip_path)

      engine_result = SelectionEngine.evaluate_archive(zip_path, options: @cli)
      prune_set = engine_result[:prune_set]
      winner_map = engine_result[:winner_map]
      all_entries = engine_result[:all_entries]
      explain = @cli[:explain]

      case mode
      when :list
        emit_entries(zip_path, all_entries, list_mode: true, explain: explain, winner_map: winner_map)
      when :find
        emit_prune_set(zip_path, prune_set, winner_map: winner_map, explain: explain, event: :matched)
      when :dry_run
        emit_prune_set(zip_path, prune_set, winner_map: winner_map, explain: explain, event: :removed)
      when :write
        enforce_max_remove!(prune_set, all_entries.length)
        if prune_set.empty?
          @reporter.result(zip_path, removed: 0, kept: all_entries.length, changed: false)
        else
          run_write(zip_path, prune_set)
        end
      end

      engine_result
    end

    def enforce_max_remove!(prune_set, entry_count)
      max = @cli[:max_remove]
      return unless max

      return if prune_set.length <= max

      raise ClnZip::ZipTreePruner::PruneError, "prune count #{prune_set.length} exceeds --max-remove #{max}"
    end

    def run_write(zip_path)
      pruner = ZipTreePruner.new(
        exclude_dirs: @cli[:exclude_dirs],
        exclude_files: @cli[:exclude_files],
        gitignore: @cli[:gitignore],
        dry_run: false,
        jsonl: @cli[:jsonl],
        color: @color,
        show_unchanged: @cli[:show_unchanged],
        stdout: @stdout,
        stderr: @stderr
      )
      pruner.prune_files([zip_path])
    end

    def emit_entries(zip_path, names, list_mode:, explain:, winner_map:)
      names.each do |entry|
        rid = explain && !list_mode ? winner_map[entry] : nil
        @reporter.matched(zip_path, entry, find_mode: false, list_mode: true, rule_id: rid)
      end
    end

    def emit_prune_set(zip_path, prune_set, winner_map:, explain:, event:)
      if @cli[:format] == "csv" && event == :matched
        @reporter.csv_row(["path"])
      end
      prune_set.each do |entry|
        rid = explain ? winner_map[entry] : nil
        if event == :removed
          @reporter.removed(zip_path, entry, rule_id: rid)
        else
          @reporter.matched(zip_path, entry, find_mode: true, rule_id: rid, list_mode: false)
        end
      end
    end

    # Reporter wrapper for pipeline modes
    class SelectionReporter < Reporter
      def initialize(stdout:, stderr:, jsonl:, color:, dry_run:, format: "text")
        super(stdout: stdout, stderr: stderr, jsonl: jsonl, color: color, dry_run: dry_run)
        @format = format
      end

      def batch_no_match
        if @jsonl
          emit(event: "error", zip: nil, message: "no_match", code: "no_match")
        end
      end

      def run_summary(processed:, failed:)
        summary(processed: processed, failed: failed, skipped_unchanged: 0)
      end
    end
  end
end