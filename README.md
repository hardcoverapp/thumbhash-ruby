# thumbhash_zig

Ruby bindings for [zivoy/thumbhash](https://github.com/zivoy/thumbhash), a Zig port of [ThumbHash](https://github.com/evanw/thumbhash).

## Usage

```ruby
gem "thumbhash_zig", github: "hardcoverapp/thumbhash-ruby", ref: "<sha>"
```

```ruby
hash = ThumbHashZig.encode(width, height, rgba) # up to 100x100, returns a binary string

ThumbHashZig.to_data_url(hash)  # "data:image/png;base64,..."
ThumbHashZig.decode(hash)       # [width, height, rgba]
ThumbHashZig.average_rgba(hash) # [r, g, b, a], 0.0 to 1.0
ThumbHashZig.aspect_ratio(hash)
```

Installing the gem downloads the library for your platform from the GitHub release and checks it against `SHA256SUMS`. Zig is not needed.
Set `THUMBHASH_ZIG_LIB` to use a library you built yourself.

## Development

```sh
zig build release && cp zig-out/lib/* lib/thumbhash_zig/
bundle exec rspec
```

## Releasing

1. Change `VERSION`, and the thumbhash version in `build.zig.zon` if needed
2. `zig build release`, which also updates `SHA256SUMS`
3. Commit, then tag `vX.Y.Z` and push it. CI rebuilds, checks the checksums, and publishes the release
