#!/usr/bin/env ruby
# frozen_string_literal: true

# Usage:
#   ruby cln-zip.rb --exclude-dir PATTERN --exclude-file PATTERN FILE.zip [FILE.zip ...]
#   ruby cln-zip.rb --git-mode FILE.zip [FILE.zip ...]
#   ruby cln-zip.rb --dry-run --jsonl --exclude-dir node_modules FILE.zip
#   ruby cln-zip.rb --exclude-dirs .git --zips backups/*.zip   # unchanged ZIPs are silent by default
#   ruby cln-zip.rb --show-unchanged --exclude-dirs .git backups/*.zip
#
# Library: require_relative "lib/cln_zip" for ClnZip::EntryClassifier, RewritePlan, and hooks.

require_relative "lib/cln_zip"

ClnZip::CLI.run! if $PROGRAM_NAME == __FILE__

# cd ~/.local/bin && ln -s ~/Documents/dev/ruby/cln-zip/cln-zip.rb cln-zip