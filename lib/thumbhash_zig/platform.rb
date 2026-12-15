require "rbconfig"

module ThumbHashZig
  # Library name => SHA256. `zig build release` writes it, so build.zig has the only list of platforms.
  CHECKSUMS = File.readlines(File.expand_path("../../SHA256SUMS", __dir__)).to_h { |line| line.split.reverse }.freeze

  CPU_NAMES = { "arm64" => "aarch64", "x64" => "x86_64" }.freeze
  OS_NAMES = { "linux" => "linux", "darwin" => "macos", "mingw" => "windows" }.freeze
  private_constant :CPU_NAMES, :OS_NAMES

  def self.library_name(cpu: RbConfig::CONFIG["host_cpu"], os: RbConfig::CONFIG["host_os"])
    platform = "#{CPU_NAMES.fetch(cpu, cpu)}-#{OS_NAMES[os[/linux|darwin|mingw/]]}"

    CHECKSUMS.keys.find { |name| name.include?("-#{platform}.") } or
      raise "thumbhash_zig has no build for #{cpu}-#{os}"
  end
end
