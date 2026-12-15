require_relative "lib/thumbhash_zig/version"

Gem::Specification.new do |spec|
  spec.name = "thumbhash_zig"
  spec.version = ThumbHashZig::VERSION
  spec.authors = ["Hardcover"]
  spec.summary = "ThumbHash image placeholders, wrapping a Zig port of the reference"
  spec.homepage = "https://github.com/hardcoverapp/thumbhash-ruby"
  spec.license = "MIT"
  spec.required_ruby_version = ">= 3.3.0"

  spec.files = Dir["lib/**/*.rb", "ext/Rakefile", "SHA256SUMS", "LICENSE", "NOTICE", "README.md"]
  spec.extensions = ["ext/Rakefile"]
  spec.require_paths = ["lib"]
  spec.metadata["rubygems_mfa_required"] = "true"

  spec.add_dependency "ffi", "~> 1.15"
  spec.add_dependency "rake"
end
