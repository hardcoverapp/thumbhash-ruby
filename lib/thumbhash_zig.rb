require "ffi"
require_relative "thumbhash_zig/version"
require_relative "thumbhash_zig/platform"

module ThumbHashZig
  MAX_DIMENSION = 100
  MAX_HASH_BYTES = 25
  MAX_DECODED_BYTES = 32 * 32 * 4
  MAX_DATA_URL_BYTES = 8192

  # The library has one static buffer for its memory, and the GVL keeps calls to it one at a time.
  # Don't attach these with `blocking: true`, which releases the GVL.
  module Native
    extend FFI::Library
    ffi_lib ENV.fetch("THUMBHASH_ZIG_LIB") { File.join(__dir__, "thumbhash_zig", ThumbHashZig.library_name) }

    attach_function :thumbhash_encode, %i[uint32 uint32 buffer_in size_t buffer_out size_t], :size_t
    attach_function :thumbhash_decode, %i[buffer_in size_t buffer_out size_t buffer_out buffer_out], :size_t
    attach_function :thumbhash_to_data_url, %i[buffer_in size_t buffer_out size_t], :size_t
    attach_function :thumbhash_average_rgba, %i[buffer_in size_t buffer_out], :bool
    attach_function :thumbhash_aspect_ratio, %i[buffer_in size_t], :float
  end
  private_constant :Native

  # rgba: 4 bytes per pixel, row by row, not alphamul'd. Returns the hash as a binary string
  def self.encode(width, height, rgba)
    unless width.between?(1, MAX_DIMENSION) && height.between?(1, MAX_DIMENSION)
      raise ArgumentError, "image must be 1 to #{MAX_DIMENSION}px per side, got #{width}x#{height}"
    end
    raise ArgumentError, "expected #{width * height * 4} bytes of RGBA, got #{rgba.bytesize}" if rgba.bytesize != width * height * 4

    read_bytes(MAX_HASH_BYTES) { |out| Native.thumbhash_encode(width, height, rgba, rgba.bytesize, out, out.size) }
  end

  # Returns [width, height, rgba]
  def self.decode(hash)
    width = FFI::Buffer.new(:uint32)
    height = FFI::Buffer.new(:uint32)
    rgba = read_bytes(MAX_DECODED_BYTES) do |out|
      Native.thumbhash_decode(hash, hash.bytesize, out, out.size, width, height)
    end
    [width.read_uint32, height.read_uint32, rgba]
  end

  def self.to_data_url(hash)
    read_bytes(MAX_DATA_URL_BYTES) { |out| Native.thumbhash_to_data_url(hash, hash.bytesize, out, out.size) }
      .force_encoding(Encoding::US_ASCII)
  end

  # Returns [r, g, b, a], each 0.0 to 1.0
  def self.average_rgba(hash)
    out = FFI::Buffer.new(:float, 4)
    raise ArgumentError, "invalid thumbhash" unless Native.thumbhash_average_rgba(hash, hash.bytesize, out)

    out.read_array_of_float(4)
  end

  def self.aspect_ratio(hash)
    ratio = Native.thumbhash_aspect_ratio(hash, hash.bytesize)
    raise ArgumentError, "invalid thumbhash" if ratio.zero?

    ratio
  end

  def self.read_bytes(size)
    out = FFI::Buffer.new(:uint8, size)
    length = yield out
    raise ArgumentError, "invalid thumbhash" if length.zero?

    out.get_bytes(0, length)
  end
  private_class_method :read_bytes
end
