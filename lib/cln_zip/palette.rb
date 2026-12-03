# frozen_string_literal: true

# [IMPL-CLN_ZIP_LIBRARY_LOAD_RUBY] [ARCH-CLN_ZIP_LIBRARY_LAYOUT] [REQ-CLN_ZIP_LIBRARY_API]
module ClnZip
  module Palette
    RED = "\e[31m"
    GREEN = "\e[32m"
    CYAN = "\e[36m"
    BOLD = "\e[1m"
    RESET = "\e[0m"

    def self.paint(text, code, enabled)
      enabled ? "#{code}#{text}#{RESET}" : text
    end
  end
end