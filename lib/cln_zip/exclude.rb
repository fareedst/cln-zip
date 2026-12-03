# frozen_string_literal: true

require "zip"

# [IMPL-CLN_ZIP_ENTRY_CLASSIFIER_RUBY] [ARCH-CLN_ZIP_LIBRARY_LAYOUT] [REQ-CLN_ZIP_LIBRARY_API]
module ClnZip
  EntryDecision = Data.define(:entry, :decision)

  ExcludePattern = Struct.new(:anchored, :components, keyword_init: true)

  module Exclude
    EXCLUDE_GLOB_FLAGS = File::FNM_PATHNAME

    module_function

    def normalize_patterns(names, label:)
      Array(names).map { |name| parse_pattern(name, label: label) }.freeze
    end

    def parse_pattern(name, label:)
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
  end

  class EntryClassifier
    def initialize(exclude_dirs: [], exclude_files: [], gitignore: nil)
      @exclude_dirs = Exclude.normalize_patterns(exclude_dirs, label: "directory")
      @exclude_files = Exclude.normalize_patterns(exclude_files, label: "file")
      @gitignore = gitignore
    end

  public

    def prune?(entry_name)
      components = normalized_components(entry_name)
      manual_dir_match =
        @exclude_dirs.any? { |pattern| path_matches_dir_pattern?(components, pattern) }
      manual_file_match =
        !directory_entry?(entry_name) &&
        @exclude_files.any? { |pattern| path_matches_file_pattern?(components, pattern) }
      git_match =
        @gitignore&.ignored?(entry_name, directory: directory_entry?(entry_name))

      manual_dir_match || manual_file_match || git_match
    end

    def each_decision(zip_path, &block)
      return enum_for(:each_decision, zip_path) unless block

      Zip::File.open(zip_path.to_s) do |input_zip|
        input_zip.entries.each do |entry|
          decision = prune?(entry.name) ? :prune : :keep
          yield EntryDecision.new(entry: entry.name, decision: decision)
        end
      end
    end

  private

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
        File.fnmatch?(pattern, entry_components[index], Exclude::EXCLUDE_GLOB_FLAGS)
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
end