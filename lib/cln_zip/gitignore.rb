# frozen_string_literal: true

module ClnZip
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

  def self.load_gitignore_rules(git_mode:, files:, read_stdin:, stdin: $stdin, stderr: $stderr, reporter: nil)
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
end
