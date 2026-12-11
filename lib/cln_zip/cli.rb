# frozen_string_literal: true

require "optparse"
require "stringio"

require_relative "palette"
require_relative "reporter"
require_relative "gitignore"
require_relative "pruner"
require_relative "config_loader"
require_relative "help_spec"
require_relative "selection/pipeline"
require_relative "selection/parse"

module ClnZip
  module CLI
    # [IMPL-CLN_ZIP_ARGV_PRESCAN_RUBY] [ARCH-CLN_ZIP_ARGV_PRESCAN] [REQ-CLN_ZIP_MULTI_TARGET_OPTIONS]
    MULTI_TARGET_OPTIONS = %w[--exclude-dirs --exclude-files --gitignore-files --zips].freeze

    INSPECT_ONLY_FLAGS = %i[list find count dry_run summary].freeze

    DEFAULT_OPTIONS = {
      exclude_dirs: [],
      exclude_files: [],
      exclude_paths: [],
      keep_dirs: [],
      keep_files: [],
      keep_paths: [],
      git_mode: false,
      gitignore_files: [],
      gitignore_stdin: false,
      zips_stdin: false,
      dry_run: false,
      jsonl: false,
      no_color: false,
      show_unchanged: false,
      list: false,
      find: false,
      count: false,
      explain: false,
      apply: false,
      output_dir: nil,
      config_path: nil,
      max_remove: nil,
      fail_on_no_match: false,
      fail_fast: false,
      invert_match: false,
      match_all: false,
      regex: false,
      ignore_case: false,
      min_size_raw: nil,
      max_size_raw: nil,
      quiet: false,
      verbose: false,
      format: "text",
      cli_exclude_dirs: false,
      cli_exclude_files: false,
      cli_exclude_paths: false,
      cli_keep_dirs: false,
      cli_keep_files: false,
      cli_keep_paths: false
    }.freeze

    module_function

    def fresh_options
      DEFAULT_OPTIONS.transform_values { |value| value.is_a?(Array) ? value.dup : value }
    end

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

    def color_enabled?(io, no_color:)
      io.respond_to?(:tty?) && io.tty? && !no_color && ENV["NO_COLOR"].to_s.empty?
    end

    def help_text(io, options)
      color = color_enabled?(io, no_color: options[:no_color]) && !options[:jsonl]
      if archive_query_help?
        buffer = StringIO.new
        HelpSpec.render_short(buffer)
        buffer.puts "Common options include --dry-run, --jsonl, --no-color, --find, and --list."
        text = buffer.string
      else
        text = build_option_parser(options).help
      end

      if color
        text = text.lines.map do |line|
          if line.start_with?("usage:") || line.match?(/\A[A-Z][^\n]*:\n\z/)
            ClnZip::Palette.paint(line.chomp, ClnZip::Palette::BOLD, true) + "\n"
          else
            line.gsub(/(?<=\s)(--?[A-Za-z][\w-]*)/) do
              ClnZip::Palette.paint(Regexp.last_match(1), ClnZip::Palette::CYAN, true)
            end
          end
        end.join
      end

      io.write(text)
    end

    def archive_query_help?
      HelpSpec.spec_path.file?
    end

    def build_option_parser(options)
      OptionParser.new do |opts|
        opts.banner =
          "usage: #{File.basename($PROGRAM_NAME)} [OPTIONS] FILE.zip [FILE.zip ...]"

        opts.separator ""
        opts.separator "Removes matching ZIP entries in place."
        opts.separator "Use --list to inspect all entries without exclude rules."
        opts.separator "Other modes require at least one exclude source unless only listing."
        opts.separator ""
        opts.separator "Options:"

        opts.on("--list", "List all stored entries (no exclude rules required)") { options[:list] = true }
        opts.on("--find", "List entries selected for removal (prune set)") { options[:find] = true }
        opts.on("--count", "Print prune-set count only (find semantics)") { options[:count] = true }
        opts.on("--explain", "Include winning rule id on prune-set output") { options[:explain] = true }
        opts.on("--apply", "Authorize mutation with safety envelope flags") { options[:apply] = true }
        opts.on("--output-dir DIR", "Write rewritten archives to DIR (requires --apply)") { |d| options[:output_dir] = d }
        opts.on("--config FILE", "Load YAML v1 config (local file only)") { |f| options[:config_path] = f }
        opts.on("--max-remove N", Integer, "Refuse write when prune count exceeds N") { |n| options[:max_remove] = n }
        opts.on("--fail-on-no-match", "Exit 1 when every archive prune set is empty") { options[:fail_on_no_match] = true }
        opts.on("--fail-fast", "Stop batch on first archive failure") { options[:fail_fast] = true }
        opts.on("--invert-match", "Invert manual+attribute candidates before protect") { options[:invert_match] = true }
        opts.on("--match-all", "AND manual patterns; AND gitignore with manual") { options[:match_all] = true }
        opts.on("--regex", "Treat manual/path patterns as regular expressions") { options[:regex] = true }
        opts.on("--ignore-case", "Case-insensitive manual/path patterns") { options[:ignore_case] = true }
        opts.on("--min-size SIZE", "Minimum uncompressed size (bytes or SI suffix)") { |v| options[:min_size_raw] = v }
        opts.on("--max-size SIZE", "Maximum uncompressed size") { |v| options[:max_size_raw] = v }
        opts.on("--quiet", "Suppress per-entry lines") { options[:quiet] = true }
        opts.on("--verbose", "Also list protected entries") { options[:verbose] = true }
        opts.on("--format FMT", "text, csv, or tsv (find/list)") { |f| options[:format] = f }
        opts.on("--zips-stdin", "Read ZIP paths from stdin (one per line)") { options[:zips_stdin] = true }

        opts.on("--git-mode", "Load .gitignore from the current working directory") do
          options[:git_mode] = true
        end

        opts.on("--gitignore FILE", "Load additional gitignore-format rules from FILE") do |file|
          options[:gitignore_files] << file
        end

        opts.on("--gitignore-stdin", "Load additional gitignore-format rules from stdin") do
          options[:gitignore_stdin] = true
        end

        opts.on("--exclude-dir PATTERN", "Exclude entries matching dir subsequence PATTERN") do |name|
          options[:exclude_dirs] << name
          options[:cli_exclude_dirs] = true
        end

        opts.on("--exclude-file PATTERN", "Exclude file entries matching suffix PATTERN") do |name|
          options[:exclude_files] << name
          options[:cli_exclude_files] = true
        end

        opts.on("--exclude-path PATH", "Exclude full entry paths (** allowed)") do |name|
          options[:exclude_paths] << name
          options[:cli_exclude_paths] = true
        end

        opts.on("--keep-dir PATTERN", "Protect entries matching dir PATTERN") do |name|
          options[:keep_dirs] << name
          options[:cli_keep_dirs] = true
        end

        opts.on("--keep-file PATTERN", "Protect file entries matching suffix PATTERN") do |name|
          options[:keep_files] << name
          options[:cli_keep_files] = true
        end

        opts.on("--keep-path PATH", "Protect exact entry paths (** allowed)") do |name|
          options[:keep_paths] << name
          options[:cli_keep_paths] = true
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

        opts.on("--show-unchanged", "List archives that would not change") do
          options[:show_unchanged] = true
        end

        opts.on("--examples", "Show categorized examples from help-spec") do
          HelpSpec.render_examples($stdout)
          exit 0
        end

        opts.on("-h", "--help", "Show this help") do
          if archive_query_help?
            HelpSpec.render_short($stdout)
            $stdout.puts "Common options include --dry-run, --jsonl, --find, and --list."
            $stdout.puts "Run --examples for the full categorized example catalog."
          else
            help_text($stdout, options)
          end
          exit 0
        end
      end
    end

    def parse_cli(argv, stdin: $stdin, stderr: $stderr)
      options = fresh_options
      remaining_argv, groups = extract_multi_target_options(argv)
      parser = build_option_parser(options)
      zip_paths = parser.parse(remaining_argv)

      options[:exclude_dirs].concat(groups["--exclude-dirs"])
      options[:cli_exclude_dirs] = true if groups["--exclude-dirs"].any?
      options[:exclude_files].concat(groups["--exclude-files"])
      options[:cli_exclude_files] = true if groups["--exclude-files"].any?
      options[:gitignore_files].concat(groups["--gitignore-files"])
      zip_paths += groups["--zips"]

      if options[:gitignore_stdin] && options[:zips_stdin]
        raise OptionParser::InvalidOption, "only one stdin consumer is allowed"
      end

      if options[:config_path]
        config = ConfigLoader.load!(options[:config_path])
        options = ConfigLoader.merge_into_options!(options, config)
        zip_paths.concat(config[:zips]) if config[:zips].any? && zip_paths.empty?
      end

      if options[:zips_stdin]
        stdin_lines = stdin.read.lines.map(&:strip).reject { |l| l.empty? || l.start_with?("#") }
        zip_paths.concat(stdin_lines)
      end

      options[:min_size] = Selection::Parse.byte_size!(options[:min_size_raw]) if options[:min_size_raw]
      options[:max_size] = Selection::Parse.byte_size!(options[:max_size_raw]) if options[:max_size_raw]

      gitignore =
        if options[:git_mode] || options[:gitignore_files].any? || options[:gitignore_stdin]
          ClnZip.load_gitignore_rules(
            git_mode: options[:git_mode],
            files: options[:gitignore_files],
            read_stdin: options[:gitignore_stdin],
            stdin: stdin,
            stderr: stderr,
            reporter: ClnZip::Reporter.new(
              stdout: $stdout, stderr: stderr, jsonl: options[:jsonl], dry_run: options[:dry_run]
            )
          )
        end
      options[:gitignore] = gitignore

      has_manual =
        options[:exclude_dirs].any? || options[:exclude_files].any? || options[:exclude_paths].any? ||
        options[:keep_dirs].any? || options[:keep_files].any? || options[:keep_paths].any?
      has_git = gitignore && !gitignore.empty?
      has_attr = options[:min_size] || options[:max_size]

      unless options[:list]
        unless has_manual || has_git || has_attr
          raise OptionParser::MissingArgument, "at least one exclude rule is required"
        end
      end

      if zip_paths.empty?
        raise OptionParser::MissingArgument, "at least one ZIP file is required"
      end

      options.merge(zip_paths: zip_paths, parser: parser)
    end

    def selection_pipeline?(cli)
      return true if cli[:list] || cli[:find] || cli[:count] || cli[:dry_run] || cli[:explain]
      return true if cli[:apply] || cli[:output_dir] || cli[:config_path]
      return true if cli[:max_remove] || cli[:fail_on_no_match] || cli[:fail_fast]
      return true if cli[:invert_match] || cli[:match_all] || cli[:regex] || cli[:ignore_case]
      return true if cli[:min_size] || cli[:max_size] || cli[:quiet] || cli[:verbose]
      return true if cli[:format] != "text"
      return true if cli[:exclude_paths].any? || cli[:keep_dirs].any? || cli[:keep_files].any? || cli[:keep_paths].any?
      return true if cli[:gitignore_stdin] && cli[:zips_stdin]

      false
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

    def run!(argv = ARGV)
      cli = parse_cli(argv)
      with_signal_exit_traps do
        if selection_pipeline?(cli)
          SelectionPipeline.run!(cli)
        else
          color = color_enabled?($stdout, no_color: cli[:no_color]) && !cli[:jsonl]
          ClnZip::ZipTreePruner.new(
            exclude_dirs: cli[:exclude_dirs],
            exclude_files: cli[:exclude_files],
            gitignore: cli[:gitignore],
            dry_run: cli[:dry_run],
            jsonl: cli[:jsonl],
            color: color,
            show_unchanged: cli[:show_unchanged]
          ).prune_files(cli[:zip_paths])
        end
      end
    rescue OptionParser::ParseError => e
      warn e.message
      warn
      warn build_option_parser(fresh_options).help
      exit 2
    rescue ClnZip::ZipTreePruner::PruneError => e
      warn "FAILED: #{e.message}" unless defined?(cli) && cli && cli[:jsonl]
      exit 1
    rescue ArgumentError => e
      warn e.message
      exit 2
    end
  end
end