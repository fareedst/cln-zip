# frozen_string_literal: true

require "yaml"

# [IMPL-CLN_ZIP_SELECTION_PIPELINE_RUBY] [REQ-CLN_ZIP_ARCHIVE_QUERY]
module ClnZip
  module ConfigLoader
    ALLOWED_KEYS = %w[
      exclude_dirs exclude_files exclude_paths keep_dirs keep_files keep_paths zips
    ].freeze

    CLI_FLAG_FOR = {
      exclude_dirs: :cli_exclude_dirs,
      exclude_files: :cli_exclude_files,
      exclude_paths: :cli_exclude_paths,
      keep_dirs: :cli_keep_dirs,
      keep_files: :cli_keep_files,
      keep_paths: :cli_keep_paths
    }.freeze

    module_function

    def load!(path)
      value = path.to_s
      if value.match?(%r{\A[a-zA-Z][a-zA-Z0-9+.-]*://})
        raise ArgumentError, "config must be a local file path"
      end

      unless File.file?(value)
        raise ArgumentError, "config file not found: #{value}"
      end

      doc = YAML.safe_load(File.read(value), permitted_classes: [], aliases: false)
      raise ArgumentError, "invalid config document" unless doc.is_a?(Hash)
      raise ArgumentError, "config version must be 1" unless doc["version"].to_i == 1

      unknown = doc.keys - (ALLOWED_KEYS + ["version"])
      raise ArgumentError, "unknown config keys: #{unknown.join(', ')}" unless unknown.empty?

      ALLOWED_KEYS.to_h { |k| [k.to_sym, Array(doc[k]).map(&:to_s)] }
    end

    def merge_into_options!(options, config)
      return options unless config

      merged = options.dup
      CLI_FLAG_FOR.each do |list_key, flag_key|
        file_vals = config[list_key] || []
        next if file_vals.empty?

        merged[list_key] = options[flag_key] ? options[list_key] : file_vals
      end
      merged[:config_zips] = config[:zips] if config[:zips]&.any?
      merged
    end
  end
end