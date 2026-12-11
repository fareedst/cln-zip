# frozen_string_literal: true

require "pathname"
require "yaml"

# [IMPL-CLN_ZIP_CLI_HELP_RUBY] [ARCH-CLN_ZIP_REPORTER] [REQ-CLN_ZIP_ARCHIVE_QUERY]
module ClnZip
  module HelpSpec
    module_function

    def spec_path
      Pathname.new(__dir__).join("../../fixtures/cli/help-spec.yaml").expand_path
    end

    def load
      YAML.load_file(spec_path)
    end

    def render_short(io)
      doc = load
      doc.fetch("sections", []).each do |section|
        io.puts "#{section.fetch('title')}"
        io.puts section.fetch("body")
        io.puts
      end
      io.puts "Run --examples for the full categorized example catalog."
    end

    def render_examples(io)
      doc = load
      doc.fetch("examples", []).group_by { |ex| ex.fetch("category") }.each do |category, items|
        io.puts category
        items.each do |ex|
          io.puts "  #{ex.fetch('id')}: #{ex.fetch('summary')}"
          io.puts "    #{format_argv(ex.fetch('argv'))}"
        end
        io.puts
      end
    end

    def format_argv(argv)
      argv.join(" ")
    end
  end
end