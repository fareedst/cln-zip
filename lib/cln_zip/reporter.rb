# frozen_string_literal: true

require "json"

require_relative "palette"

# [IMPL-CLN_ZIP_REPORTER_RUBY] [ARCH-CLN_ZIP_REPORTER] [REQ-CLN_ZIP_OUTPUT_MODES]
module ClnZip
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

    def removed(zip, entry, rule_id: nil)
      if @jsonl
        payload = { event: "entry_removed", zip: zip, entry: entry, dry_run: @dry_run }
        payload[:rule_id] = rule_id if rule_id
        emit(payload)
      elsif @dry_run
        line = rule_id ? "  #{entry} #{rule_id}" : "  #{entry}"
        @stdout.puts(line)
      end
    end

    def matched(zip, entry, find_mode:, rule_id: nil, list_mode: false)
      if @jsonl
        payload = { event: "entry_matched", zip: zip, entry: entry, dry_run: @dry_run }
        payload[:rule_id] = rule_id if rule_id && !list_mode
        emit(payload)
      elsif find_mode
        line = rule_id ? "#{entry} #{rule_id}" : entry.to_s
        @stdout.puts(line)
      elsif list_mode
        @stdout.puts(entry)
      end
    end

    def csv_row(columns)
      @stdout.puts(columns.join(","))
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
end