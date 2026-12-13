require "tmpdir"
require "nostalgia_box/duration_cache"

RSpec.describe NostalgiaBox::DurationCache do
  around { |ex|
    Dir.mktmpdir { |dir|
      @dir = dir
      ex.run
    }
  }

  let(:video) { File.join(@dir, "E001_Test.mp4").tap { |f| File.write(f, "abc") } }
  let(:cache_path) { File.join(@dir, "cache", "durations.json") }
  subject(:cache) { described_class.new(cache_path) }

  it "runs the block on a miss" do
    expect(cache.fetch(video) { 42 }).to eq(42)
  end

  it "skips the block on a hit" do
    cache.fetch(video) { 42 }
    expect(cache.fetch(video) { raise "should not run" }).to eq(42)
  end

  it "survives a save and reload" do
    cache.fetch(video) { 42 }
    cache.save
    reloaded = described_class.new(cache_path)
    expect(reloaded.fetch(video) { raise "should not run" }).to eq(42)
  end

  it "treats a changed file as a miss" do
    cache.fetch(video) { 42 }
    File.write(video, "different length")
    expect(cache.fetch(video) { 99 }).to eq(99)
  end

  it "starts empty when the cache file is missing" do
    expect(cache.fetch(video) { 7 }).to eq(7)
  end
end
