require "nostalgia_box/show"
require "nostalgia_box/episode"

RSpec.describe NostalgiaBox::Show do
  let(:ep1) { NostalgiaBox::Episode.new(show: "Test_Show", season: nil, episode_number: 3, episode_title: "Test", duration: 1350, path: "fake.mp4") }
  let(:ep2) { ep1.with(episode_number: 2) }
  let(:show) { described_class.new(name: "Test_Show", episodes: [ep1, ep2]) }

  it "displays the show name" do 
    expect(show.display_name).to eq("Test Show")
  end

  it "returns one of the episodes" do 
    expect(show.episodes).to include(show.random_episode)
  end
end
