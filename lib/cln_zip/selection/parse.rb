# frozen_string_literal: true

module ClnZip
  module Selection
    module Parse
      module_function

      def byte_size!(value)
        str = value.to_s.strip
        m = /\A(\d+)([kmg])?\z/i.match(str)
        raise ArgumentError, "invalid size: #{value.inspect}" unless m

        n = Integer(m[1])
        mult =
          case m[2]&.downcase
          when nil then 1
          when "k" then 1_000
          when "m" then 1_000_000
          when "g" then 1_000_000_000
          else raise ArgumentError, "invalid size: #{value.inspect}"
          end
        n * mult
      end
    end
  end
end