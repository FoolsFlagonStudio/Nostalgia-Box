require "nostalgia_box/show"
require "nostalgia_box/episode"

RSpec.describe NostalgiaBox::Show do
  let(:ep1) { NostalgiaBox::Episode.new(show: "Test_Show", season: nil, episode_number: 3, episode_title: "Test", duration: 1350, path: "fake.mp4") }
  let(:ep2) { ep1.with(episode_number: 2) }
    let(:ep3) { ep1.with(episode_number: 3) }
      let(:ep4) { ep1.with(episode_number: 4) }
        let(:ep5) { ep1.with(episode_number: 5) }
          let(:ep6) { ep1.with(episode_number: 6) }
            let(:ep7) { ep1.with(episode_number: 7) }
              let(:ep8) { ep1.with(episode_number: 8) }
  let(:show) { described_class.new(name: "Test_Show", episodes: [ep1, ep2]) }

  it "displays the show name" do
    expect(show.display_name).to eq("Test Show")
  end

  it "returns one of the episodes" do
    expect(show.episodes).to include(show.random_episode)
  end

  it "should return the same episode when passing in the same seed" do
    random1 = Random.new(42)
    random2 = Random.new(42)
    expect(show.random_episode(random: random1)).to eq(show.random_episode(random: random2))
  end

end
