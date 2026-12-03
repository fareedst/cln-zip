# frozen_string_literal: true

require "zip"

require_relative "entry_signature"

# [IMPL-CLN_ZIP_ENTRY_CLASSIFIER_RUBY] [ARCH-CLN_ZIP_ARCHIVE_PROBE] [REQ-CLN_ZIP_LIBRARY_API]
module ClnZip
  module RewritePlan
    module_function

    def build(source_path, classifier:)
      path = source_path.is_a?(Pathname) ? source_path : Pathname.new(source_path)
      path_stat = path.lstat
      raise ClnZip::SafetyError, "symbolic links are not rewritten" if path_stat.symlink?
      raise ClnZip::SafetyError, "not a regular file" unless path_stat.file?

      Zip::File.open(path.to_s) do |input_zip|
        entries = input_zip.entries
        declared_count = Zip::File.count_entries(path.to_s)

        unless declared_count == entries.length
          raise ClnZip::SafetyError,
                "central directory declares #{declared_count} entries, but " \
                "rubyzip exposed #{entries.length}; duplicate or unreadable " \
                "entries are not rewritten"
        end

        entries.each do |entry|
          if entry.name.include?("\0")
            raise ClnZip::SafetyError, "ZIP entry name contains a NUL byte"
          end

          if entry.respond_to?(:encrypted?) && entry.encrypted?
            raise ClnZip::SafetyError, "encrypted ZIP entries are not rewritten"
          end
        end

        first_offset = entries.filter_map(&:local_header_offset).min

        if first_offset && first_offset.positive?
          raise ClnZip::SafetyError, "ZIP has a leading preamble and is not rewritten"
        end

        kept_entries, removed_entries =
          entries.partition { |entry| !classifier.prune?(entry.name) }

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
  end
end