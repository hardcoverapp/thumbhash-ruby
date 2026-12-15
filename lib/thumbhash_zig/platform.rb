require "rbconfig"

module ThumbHashZig
  # Library name => SHA256. `zig build release` writes it, so build.zig has the only list of platforms.
  CHECKSUMS = File.readlines(File.expand_path("../../SHA256SUMS", __dir__)).to_h { |line| line.split.reverse }.freeze

  def self.library_name(cpu: RbConfig::CONFIG["host_cpu"], os: RbConfig::CONFIG["host_os"])
    platform = "#{cpu.sub("arm64", "aarch64")}-#{os[/linux|darwin/]&.sub("darwin", "macos")}"

    CHECKSUMS.keys.find { |name| name.include?("-#{platform}.") } or
      raise "thumbhash_zig has no build for #{cpu}-#{os}"
  end
end
