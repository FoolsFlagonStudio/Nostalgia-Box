require "nostalgia_box/channel"
require "nostalgia_box/show"
require "nostalgia_box/episode"

RSpec.describe NostalgiaBox::Channel do
  let(:ep1) { NostalgiaBox::Episode.new(show: "Test_Show", season: nil, episode_number: 3, episode_title: "Test", duration: 1350, path: "fake.mp4") }
  let(:ep2) { ep1.with(episode_number: 2) }
  let(:show) { NostalgiaBox::Show.new(name: "Test_Show", episodes: [ep1, ep2]) }
  let(:channel) { described_class.new(number: 1, name: "Test Channel", shows: [show]) }

  it "creates a new channel and stores data properly" do
    expect(channel.number).to eq(1)
    expect(channel.name).to eq("Test Channel")
    expect(channel.shows).to eq([show])
  end
end
