# frozen_string_literal: true

# [IMPL-CLN_ZIP_SELECTION_ENGINE_RUBY] [ARCH-CLN_ZIP_SELECTION_ENGINE] [REQ-CLN_ZIP_ARCHIVE_QUERY]

module ClnZip
  module Selection
    module PathMatch
      EXCLUDE_GLOB_FLAGS = File::FNM_PATHNAME
      PATH_GLOB_FLAGS = File::FNM_PATHNAME | File::FNM_EXTGLOB

      module_function

      def normalize_entry_path(entry_name)
        entry_name.tr("\\", "/")
      end

      def directory_entry?(entry_name)
        normalize_entry_path(entry_name).end_with?("/")
      end

      def path_components(entry_name)
        normalize_entry_path(entry_name).split("/").reject(&:empty?)
      end

      def path_doublestar_match?(entry_name, pattern)
        path = normalize_entry_path(entry_name)
        pat = pattern.tr("\\", "/")
        return false unless pat.include?("**")

        File.fnmatch?(pat, path, PATH_GLOB_FLAGS)
      end

      def full_path_match?(entry_name, pattern, regex:, ignore_case:)
        path = normalize_entry_path(entry_name)
        pat = pattern.tr("\\", "/")
        if regex
          re = Regexp.new(pat, ignore_case ? Regexp::IGNORECASE : 0)
          re.match?(path)
        elsif ignore_case
          File.fnmatch?(pat, path, EXCLUDE_GLOB_FLAGS | File::FNM_CASEFOLD)
        else
          path == pat
        end
      end
    end
  end
end