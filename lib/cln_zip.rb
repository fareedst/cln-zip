# frozen_string_literal: true

# [IMPL-CLN_ZIP_LIBRARY_LOAD_RUBY] [ARCH-CLN_ZIP_LIBRARY_LAYOUT] [REQ-CLN_ZIP_LIBRARY_API]
module ClnZip
end

require_relative "cln_zip/errors"
require_relative "cln_zip/palette"
require_relative "cln_zip/reporter"
require_relative "cln_zip/exclude"
require_relative "cln_zip/gitignore"
require_relative "cln_zip/entry_signature"
require_relative "cln_zip/rewrite_plan"
require_relative "cln_zip/pruner"
require_relative "cln_zip/config_loader"
require_relative "cln_zip/help_spec"
require_relative "cln_zip/selection/path_match"
require_relative "cln_zip/selection/parse"
require_relative "cln_zip/selection/engine"
require_relative "cln_zip/selection/pipeline"
require_relative "cln_zip/cli"

ZipTreePruner = ClnZip::ZipTreePruner
GitignoreRuleSet = ClnZip::GitignoreRuleSet
GitignoreWildmatch = ClnZip::GitignoreWildmatch
Reporter = ClnZip::Reporter
Palette = ClnZip::Palette

def load_gitignore_rules(...)
  ClnZip.load_gitignore_rules(...)
end

def extract_multi_target_options(argv)
  ClnZip::CLI.extract_multi_target_options(argv)
end

def color_enabled?(...)
  ClnZip::CLI.color_enabled?(...)
end

def help_text(...)
  ClnZip::CLI.help_text(...)
end

def build_option_parser(options)
  ClnZip::CLI.build_option_parser(options)
end

def parse_cli(...)
  ClnZip::CLI.parse_cli(...)
end

def with_signal_exit_traps(&block)
  ClnZip::CLI.with_signal_exit_traps(&block)
end

MULTI_TARGET_OPTIONS = ClnZip::CLI::MULTI_TARGET_OPTIONS