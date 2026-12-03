# frozen_string_literal: true

require "optparse"

require_relative "palette"
require_relative "reporter"
require_relative "gitignore"
require_relative "pruner"

module ClnZip
  module CLI
    # [IMPL-CLN_ZIP_ARGV_PRESCAN_RUBY] [ARCH-CLN_ZIP_ARGV_PRESCAN] [REQ-CLN_ZIP_MULTI_TARGET_OPTIONS]
    MULTI_TARGET_OPTIONS = %w[--exclude-dirs --exclude-files --gitignore-files --zips].freeze

    module_function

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
      text = build_option_parser(options).help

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

    def build_option_parser(options)
      OptionParser.new do |opts|
        opts.banner =
          "usage: #{File.basename($PROGRAM_NAME)} [OPTIONS] FILE.zip [FILE.zip ...]"

        opts.separator ""
        opts.separator "Removes matching ZIP entries in place."
        opts.separator "Requires at least one exclude source: manual patterns and/or gitignore rules."
        opts.separator "Patterns may be nested (b/c). A leading / anchors to the ZIP root."
        opts.separator "--git-mode reads .gitignore from the current working directory."
        opts.separator "When processing multiple ZIPs, failures are reported per file and remaining files continue."
        opts.separator "By default, archives with nothing to remove are omitted from success output; use --show-unchanged to list them."
        opts.separator ""
        opts.separator "Plural options take one or more targets up to the next option or a bare --:"
        opts.separator "  --exclude-dirs PATTERN...     same as repeated --exclude-dir"
        opts.separator "  --exclude-files PATTERN...    same as repeated --exclude-file"
        opts.separator "  --gitignore-files FILE...     same as repeated --gitignore"
        opts.separator "  --zips FILE.zip...            ZIP paths, kept alongside positional ZIP paths"
        opts.separator ""
        opts.separator "Options:"

        opts.on("--git-mode", "Load .gitignore from the current working directory") do
          options[:git_mode] = true
        end

        opts.on("--gitignore FILE", "Load additional gitignore-format rules from FILE") do |file|
          options[:gitignore_files] << file
        end

        opts.on("--gitignore-stdin", "Load additional gitignore-format rules from stdin") do
          options[:gitignore_stdin] = true
        end

        opts.on(
          "--exclude-dir PATTERN",
          "Exclude ZIP entries containing consecutive path components matching PATTERN (glob)"
        ) do |name|
          options[:exclude_dirs] << name
        end

        opts.on(
          "--exclude-file PATTERN",
          "Exclude non-directory ZIP entries whose path suffix matches PATTERN (glob)"
        ) do |name|
          options[:exclude_files] << name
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

        opts.on(
          "--show-unchanged",
          "List archives that would not change (default: omit them from success output)"
        ) do
          options[:show_unchanged] = true
        end

        opts.on("-h", "--help", "Show this help") do
          help_text($stdout, options)
          exit 0
        end
      end
    end

    def parse_cli(argv, stdin: $stdin, stderr: $stderr)
      options = {
        exclude_dirs: [],
        exclude_files: [],
        git_mode: false,
        gitignore_files: [],
        gitignore_stdin: false,
        dry_run: false,
        jsonl: false,
        no_color: false,
        show_unchanged: false
      }

      remaining_argv, groups = extract_multi_target_options(argv)

      parser = build_option_parser(options)

      zip_paths = parser.parse(remaining_argv)

      options[:exclude_dirs].concat(groups["--exclude-dirs"])
      options[:exclude_files].concat(groups["--exclude-files"])
      options[:gitignore_files].concat(groups["--gitignore-files"])
      zip_paths += groups["--zips"]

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

      has_manual_excludes =
        !options[:exclude_dirs].empty? || !options[:exclude_files].empty?
      has_git_rules = gitignore && !gitignore.empty?

      unless has_manual_excludes || has_git_rules
        raise OptionParser::MissingArgument, "at least one exclude rule is required"
      end

      if zip_paths.empty?
        raise OptionParser::MissingArgument, "at least one ZIP file is required"
      end

      options.merge(zip_paths: zip_paths, gitignore: gitignore, parser: parser)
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
      color = color_enabled?($stdout, no_color: cli[:no_color]) && !cli[:jsonl]
      with_signal_exit_traps do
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
    rescue OptionParser::ParseError => e
      warn e.message
      warn
      warn build_option_parser(exclude_dirs: [], exclude_files: [])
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