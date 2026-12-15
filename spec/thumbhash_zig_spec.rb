require "thumbhash_zig"
require "zlib"

RSpec.describe ThumbHashZig do
  # From evanw's Rust crate: a 3x7 image of [x * 80, y * 36, 128, 255]
  let(:rgba) { (0...7).flat_map { |y| (0...3).flat_map { |x| [x * 80, y * 36, 128, 255] } }.pack("C*") }
  let(:hash) { ["dac609331a71808888878787818018f878"].pack("H*") }

  it "encodes like the reference" do
    expect(described_class.encode(3, 7, rgba)).to eq(hash)
  end

  it "decodes like the reference" do
    width, height, pixels = described_class.decode(hash)

    expect([width, height]).to eq([14, 32])
    expect(Zlib.crc32(pixels)).to eq(0xdb3a1881)
  end

  it "reads the average colour and aspect ratio" do
    expect(described_class.average_rgba(hash)).to match([0.3095, 0.4206, 0.5079, 1.0].map { |v| be_within(0.001).of(v) })
    expect(described_class.aspect_ratio(hash)).to be_within(0.0001).of(3 / 7.0)
  end

  it "makes a PNG data URL" do
    url = described_class.to_data_url(hash)
    png = url.delete_prefix("data:image/png;base64,").unpack1("m0")

    expect(png).to start_with("\x89PNG\r\n\x1A\n".b)
  end

  it "fits the largest data URL" do
    square = described_class.encode(100, 100, ("\xFF\x00\x80\x40".b * 10_000))
    expect(described_class.to_data_url(square).bytesize).to be < described_class::MAX_DATA_URL_BYTES
  end

  it "rejects bad images" do
    expect { described_class.encode(0, 0, "") }.to raise_error(ArgumentError)
    expect { described_class.encode(101, 1, "\0" * 404) }.to raise_error(ArgumentError)
    expect { described_class.encode(2, 2, "\0" * 15) }.to raise_error(ArgumentError)
  end

  it "rejects bad hashes" do
    ["", "short", hash[0...-1], "#{hash}\0", "\0" * 25, "\xFF" * 25].each do |bad|
      %i[decode to_data_url average_rgba aspect_ratio].each do |name|
        expect { described_class.public_send(name, bad) }.to raise_error(ArgumentError)
      end
    end
  end

  it "survives many threads" do
    results = Array.new(8) { Thread.new { Array.new(500) { described_class.encode(3, 7, rgba) } } }.flat_map(&:value)
    expect(results.uniq).to eq([hash])
  end

  it "finds the library for each platform" do
    {
      %w[x86_64 linux-gnu] => "libthumbhash-x86_64-linux.so",
      %w[aarch64 linux-gnu] => "libthumbhash-aarch64-linux.so",
      %w[x86_64 darwin19] => "libthumbhash-x86_64-macos.dylib",
      %w[arm64 darwin25] => "libthumbhash-aarch64-macos.dylib",
      %w[x64 mingw-ucrt] => "thumbhash-x86_64-windows.dll",
      %w[x86_64 mingw32] => "thumbhash-x86_64-windows.dll",
    }.each { |(cpu, os), name| expect(described_class.library_name(cpu:, os:)).to eq(name) }
  end

  it "says when there is no library for a platform" do
    [%w[aarch64 mingw-ucrt], %w[riscv64 linux-gnu], %w[x86_64 freebsd14]].each do |cpu, os|
      expect { described_class.library_name(cpu:, os:) }.to raise_error(/no build for #{cpu}-#{os}/)
    end
  end
end
