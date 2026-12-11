# frozen_string_literal: true

require "zip"

require_relative "../exclude"
require_relative "path_match"

module ClnZip
  # [IMPL-CLN_ZIP_SELECTION_ENGINE_RUBY] [ARCH-CLN_ZIP_SELECTION_ENGINE] [REQ-CLN_ZIP_ARCHIVE_QUERY]
  class SelectionEngine
    CompiledRule = Struct.new(:source, :kind, :pattern, :id, :payload, keyword_init: true)

    ENTRY_META = Struct.new(:name, :size, :mtime, :directory, keyword_init: true)

    PM = ClnZip::Selection::PathMatch

    def self.evaluate_archive(zip_path, options:)
      new(options).evaluate_archive(zip_path)
    end

    def initialize(options)
      @options = options
      @regex = options[:regex]
      @ignore_case = options[:ignore_case]
      @match_all = options[:match_all]
      @invert_match = options[:invert_match]
      @gitignore = options[:gitignore]
      @rules = compile_rules
    end

    def evaluate_archive(zip_path)
      entries = load_entries(zip_path)
      result = evaluate_entries(entries)
      result.merge(zip_path: zip_path, all_entries: entries.map(&:name).sort)
    end

    def prune?(entry_name, entries: nil)
      list = entries || [ENTRY_META.new(name: entry_name, size: 0, mtime: nil, directory: PM.directory_entry?(entry_name))]
      evaluate_entries(list)[:prune_set].include?(normalize_entry(entry_name))
    end

    def explain(entry_name, zip_path: nil)
      entries =
        if zip_path
          load_entries(zip_path)
        else
          [ENTRY_META.new(name: entry_name, size: 0, mtime: nil, directory: PM.directory_entry?(entry_name))]
        end
      evaluate_entries(entries)[:winner_map][normalize_entry(entry_name)]
    end

    private

    def normalize_entry(name)
      PM.normalize_entry_path(name)
    end

    def compile_rules
      rules = []
      ordinal = Hash.new(0)
      add = lambda do |source, kind, pattern, payload = nil|
        ordinal[source] += 1
        rules << CompiledRule.new(
          source: source,
          kind: kind,
          pattern: pattern,
          id: "#{source}:#{ordinal[source]}",
          payload: payload
        )
      end

      @options.fetch(:exclude_dirs, []).each { |p| add.call("exclude_dir", :exclude_dir, p) }
      @options.fetch(:exclude_files, []).each { |p| add.call("exclude_file", :exclude_file, p) }
      @options.fetch(:exclude_paths, []).each { |p| add.call("exclude_path", :exclude_path, p) }
      @options.fetch(:keep_dirs, []).each { |p| add.call("keep_dir", :keep_dir, p) }
      @options.fetch(:keep_files, []).each { |p| add.call("keep_file", :keep_file, p) }
      @options.fetch(:keep_paths, []).each { |p| add.call("keep_path", :keep_path, p) }

      add.call("attr_size_min", :attr_min, @options[:min_size]) if @options[:min_size]
      add.call("attr_size_max", :attr_max, @options[:max_size]) if @options[:max_size]
      add.call("attr_date_older", :attr_older, @options[:older_than]) if @options[:older_than]
      add.call("attr_date_newer", :attr_newer, @options[:newer_than]) if @options[:newer_than]

      @rules_list = rules
      rules
    end

    def load_entries(zip_path)
      Zip::File.open(zip_path.to_s) do |zip|
        zip.entries.map do |entry|
          ENTRY_META.new(
            name: entry.name,
            size: entry.size,
            mtime: entry.time,
            directory: entry.directory? || PM.directory_entry?(entry.name)
          )
        end
      end
    end

    def evaluate_entries(entries)
      prune_set = []
      winner_map = {}
      entries.each do |meta|
        name = normalize_entry(meta.name)
        protected = keep_match?(meta)
        candidate = compose_candidate(meta)
        candidate = !candidate if @invert_match
        next if protected
        next unless candidate

        prune_set << name
        winner_map[name] = winning_exclude_id(meta)
      end
      { prune_set: prune_set.sort, winner_map: winner_map, kept_set: entries.map { |e| normalize_entry(e.name) }.sort - prune_set }
    end

    def compose_candidate(meta)
      manual = manual_pattern_hit?(meta)
      git = gitignore_match?(meta)
      pattern_hit =
        if @match_all
          manual && (git || @gitignore.nil? || @gitignore.empty?)
        else
          manual || git
        end
      return false unless pattern_hit

      if attribute_filters_active?
        return false if meta.directory
        return false unless manual || git

        return attribute_ok?(meta)
      end

      pattern_hit
    end

    def attribute_filters_active?
      @options[:min_size] || @options[:max_size] || @options[:older_than] || @options[:newer_than]
    end

    def manual_pattern_hit?(meta)
      exclude_rules = @rules.select { |r| exclude_kind?(r) }
      return false if exclude_rules.empty?

      hits = exclude_rules.map { |r| rule_matches_entry?(r, meta) }
      @match_all ? hits.all? : hits.any?
    end

    def gitignore_match?(meta)
      return false unless @gitignore

      @gitignore.ignored?(meta.name, directory: meta.directory)
    end

    def keep_match?(meta)
      @rules.any? { |r| r.kind.to_s.start_with?("keep_") && rule_matches_entry?(r, meta) }
    end

    def winning_exclude_id(meta)
      @rules.each do |rule|
        next unless exclude_kind?(rule)
        next unless rule_matches_entry?(rule, meta)

        return rule.id
      end
      gitignore_match?(meta) ? "gitignore:1" : nil
    end

    def exclude_kind?(rule)
      %i[exclude_dir exclude_file exclude_path].include?(rule.kind)
    end

    def rule_matches_entry?(rule, meta)
      case rule.kind
      when :exclude_dir, :keep_dir
        dir_pattern_match?(meta, rule.pattern)
      when :exclude_file, :keep_file
        return false if meta.directory

        file_pattern_match?(meta, rule.pattern)
      when :exclude_path, :keep_path
        path_rule_match?(meta, rule.pattern)
      when :attr_min, :attr_max, :attr_older, :attr_newer
        false
      else
        false
      end
    end

    def dir_pattern_match?(meta, pattern)
      components = PM.path_components(meta.name)
      pat = parse_dir_pattern(pattern)
      anchored = pat.anchored
      length = pat.components.length
      return false if length.zero? || components.length < length

      starts =
        if anchored
          [0]
        else
          (0..components.length - length).to_a
        end
      starts.any? do |start|
        slice = components[start, length]
        slice.each_with_index.all? do |comp, idx|
          fnmatch_component(pat.components[idx], comp, rule_is_path: false)
        end
      end
    end

    def file_pattern_match?(meta, pattern)
      components = PM.path_components(meta.name)
      pat = parse_file_pattern(pattern)
      length = pat.components.length
      return false if length.zero? || components.length < length

      start = components.length - length
      return false if pat.anchored && start != 0

      slice = components[start, length]
      slice.each_with_index.all? do |comp, idx|
        fnmatch_component(pat.components[idx], comp, rule_is_path: false)
      end
    end

    def path_rule_match?(meta, pattern)
      if pattern.include?("**")
        PM.path_doublestar_match?(meta.name, pattern)
      else
        PM.full_path_match?(meta.name, pattern, regex: @regex, ignore_case: @ignore_case)
      end
    end

    def fnmatch_component(pattern, component, rule_is_path:)
      if @regex
        Regexp.new(pattern, @ignore_case ? Regexp::IGNORECASE : 0).match?(component)
      elsif @ignore_case
        File.fnmatch?(pattern, component, PM::EXCLUDE_GLOB_FLAGS | File::FNM_CASEFOLD)
      else
        File.fnmatch?(pattern, component, PM::EXCLUDE_GLOB_FLAGS)
      end
    rescue RegexpError => e
      raise ArgumentError, "invalid regex pattern: #{e.message}"
    end

    def parse_dir_pattern(pattern)
      Exclude.parse_pattern(pattern, label: "directory")
    rescue ArgumentError
      raise
    end

    def parse_file_pattern(pattern)
      Exclude.parse_pattern(pattern, label: "file")
    end

    def attribute_ok?(meta)
      return false if meta.directory && attribute_filters_active? && !manual_dir_or_file_or_path_hit?(meta)

      ok = true
      ok &&= meta.size >= @options[:min_size] if @options[:min_size]
      ok &&= meta.size <= @options[:max_size] if @options[:max_size]
      ok
    end
  end
end