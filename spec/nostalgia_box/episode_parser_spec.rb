require "nostalgia_box/episode_parser"
require "nostalgia_box/episode"
require "nostalgia_box/errors"
require "nostalgia_box/duration_cache"

RSpec.describe NostalgiaBox::EpisodeParser do
  before do
    allow(cache).to receive(:fetch) { |_path, &block| block.call }
  end

  let(:parser) { described_class.new(cache: cache) }
  let(:cache) { instance_double(NostalgiaBox::DurationCache) }

  it "parses the file and builds an episode object" do
    allow(parser).to receive(:duration_for).and_return(1350)
    result = parser.parse("media/Tom_and_Jerry/E002_The_Midnight_Snack.mp4")
    expect(result.show).to eq("Tom_and_Jerry")
    expect(result.episode_number).to eq(2)
    expect(result.episode_title).to eq("The Midnight Snack")
    expect(result.season).to be_nil
    expect(result.duration).to eq(1350)
  end

  it "raises a ParserError if file cannot be read" do
    expect { parser.parse("media/Fake_Show/E001_Missing.mp4") }.to raise_error(NostalgiaBox::ParseError)
  end
end
