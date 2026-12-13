require "nostalgia_box/library"
require "nostalgia_box/duration_cache"

RSpec.describe NostalgiaBox::Library do

  let(:cache) {instance_double(NostalgiaBox::DurationCache)}
  let(:library) { described_class.new("spec/fixtures/channels.yml", cache: cache) }

  it "finds only video files in a show folder" do

    result = library.send(:find_episodes, "Test_Show")
    expect(result.length).to eq(2)
  end

  it "did not receive the .txt file" do
    result = library.send(:find_episodes, "Test_Show")
    expect(result).to all(match(/\.(avi|mp4)\z/i))
  end
end
