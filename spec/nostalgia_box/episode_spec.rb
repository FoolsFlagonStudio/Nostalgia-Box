require "nostalgia_box/episode"

RSpec.describe NostalgiaBox::Episode do
  let(:episode) { described_class.new(show: "Tom-and-Jerry", season: nil, episode_number: 3, episode_title: "Test", duration: 1350, path: "fake.mp4") }
  let(:episode_with_season) { episode.with(season: 1, episode_number: 4) }

  it "formats seconds as minutes and seconds (mm:ss)" do
    expect(episode.formatted_duration).to eq("22:30")
  end

  it "shows only the episode number when there's no season" do
    expect(episode.formatted_title).to eq("E03 - Test")
  end

  it "shows both season and episode number" do
    expect(episode_with_season.formatted_title).to eq("S01E04 - Test")
  end
end
