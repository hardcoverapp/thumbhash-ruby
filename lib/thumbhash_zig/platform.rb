require "rbconfig"

module ThumbHashZig
  # Names the library the way `zig build release` does.
  def self.library_name(cpu: RbConfig::CONFIG["host_cpu"], os: RbConfig::CONFIG["host_os"])
    arch = { "x86_64" => "x86_64", "aarch64" => "aarch64", "arm64" => "aarch64" }[cpu]
    system, extension = case os
                        when /linux/ then %w[linux so]
                        when /darwin/ then %w[macos dylib]
                        end
    raise "thumbhash_zig has no build for #{cpu}-#{os}" unless arch && system

    "libthumbhash-#{arch}-#{system}.#{extension}"
  end
end
