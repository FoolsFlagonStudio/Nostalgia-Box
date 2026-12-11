require "nostalgia_box/library"

RSpec.describe NostalgiaBox::Library do
  let(:library) { described_class.new("spec/fixtures/channels.yml") }

  it "finds only video files in a show folder" do
    result = library.send(:find_episodes, "Test-Show")
    expect(result.length).to eq(2)
  end

  it "did not receive the .txt file" do
    result = library.send(:find_episodes, "Test-Show")
    expect(result).to all(match(/\.(avi|mp4)\z/i))
  end
end
