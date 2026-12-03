# frozen_string_literal: true

# [IMPL-CLN_ZIP_LIBRARY_LOAD_RUBY] [ARCH-CLN_ZIP_LIBRARY_LAYOUT] [REQ-CLN_ZIP_LIBRARY_API]
module ClnZip
  module EntrySignature
    module_function

    def call(entry)
      [
        entry.name.to_s.b,
        entry.crc,
        entry.size,
        entry.compressed_size,
        entry.compression_method,
        entry.comment.to_s.b
      ]
    end
  end
end