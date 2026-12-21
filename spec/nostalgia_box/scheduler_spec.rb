require "date"
require "nostalgia_box/scheduler"
require "nostalgia_box/episode"
require "nostalgia_box/show"
require "nostalgia_box/channel"

RSpec.describe NostalgiaBox::Scheduler do
  def at(hour, min, sec = 0, day: 14)
    Time.new(2026, 12, day, hour, min, sec)
  end

  def make_episode(number, minutes, show: "Test_Show")
    NostalgiaBox::Episode.new(
      show: show, season: nil, episode_number: number,
      episode_title: "Ep #{number}", duration: minutes * 60,
      path: "media/Test_Show/E00#{number}_Ep.mp4"
    )
  end

  let(:short_show) do
    NostalgiaBox::Show.new(name: "Test_Show", episodes: (1..8).map { |n| make_episode(n, 22) })
  end
  let(:long_show) { NostalgiaBox::Show.new(name: "Long_Show", episodes: [make_episode(1, 200)]) }

  let(:channel1) { NostalgiaBox::Channel.new(number: 1, name: "Short", shows: [short_show]) }
  let(:channel2) { NostalgiaBox::Channel.new(number: 2, name: "Long", shows: [long_show]) }

  let(:epoch) { at(0, 0, day: 12) }
  let(:scheduler) { described_class.new([channel1, channel2], epoch: epoch) }

  describe "#entries_for" do
    let(:entries) { scheduler.entries_for(channel1, from: at(0, 0), to: at(23, 59)) }

    it "never overlaps entries" do
      entries.each_cons(2) do |a, b|
        expect(b.start_time).to be >= a.end_time
      end
    end

    it "starts every entry on :00 or :30" do
      entries.each do |entry|
        expect([0, 30]).to include(entry.start_time.min)
        expect(entry.start_time.sec).to eq(0)
      end
    end

    it "builds the same lineup every time" do
      again = described_class.new([channel1, channel2], epoch: epoch)
      expect(again.entries_for(channel1, from: at(0, 0), to: at(23, 59))).to eq(entries)
    end
  end

  describe "show blocks (short episodes)" do
    let(:toons) do
      NostalgiaBox::Show.new(name: "Toons", episodes: (1..6).map { |n| make_episode(n, 7, show: "Toons") })
    end
    let(:toon_channel) { NostalgiaBox::Channel.new(number: 3, name: "Toons", shows: [toons]) }
    let(:scheduler) { described_class.new([toon_channel], epoch: epoch) }
    let(:entries) { scheduler.entries_for(toon_channel, from: at(10, 0), to: at(10, 30)) }

    it "fills the half hour with as many shorts as fit" do
      expect(entries.map(&:start_time)).to eq([at(10, 0), at(10, 7), at(10, 14), at(10, 21)])
    end

    it "plays the shorts back to back" do
      entries.each_cons(2) { |a, b| expect(b.start_time).to eq(a.end_time) }
    end

    it "doesn't repeat an episode inside one block" do
      expect(entries.map(&:episode).uniq.size).to eq(entries.size)
    end

    it "leaves the leftover minutes as dead air and starts the next block on time" do
      next_block = scheduler.entries_for(toon_channel, from: at(10, 27), to: at(11, 0))
      expect(next_block[0].end_time).to eq(at(10, 28))
      expect(next_block[1].start_time).to eq(at(10, 30))
    end

    it "is still repeatable" do
      again = described_class.new([toon_channel], epoch: epoch)
      expect(again.entries_for(toon_channel, from: at(10, 0), to: at(10, 30))).to eq(entries)
    end

    it "plays the next short in the block when one ends" do
      entry, elapsed = scheduler.now_playing(3, at(10, 8))
      expect(entry.start_time).to eq(at(10, 7))
      expect(elapsed).to eq(60)
    end
  end

  describe "#lineup" do
    it "carries an episode over from the night before" do
      first = scheduler.lineup(Date.new(2026, 12, 14))[channel2].first
      expect(first.start_time).to eq(at(21, 30, day: 13))
      expect(first.end_time).to eq(at(0, 50))
    end

    it "starts the next entry after the carryover ends" do
      second = scheduler.lineup(Date.new(2026, 12, 14))[channel2][1]
      expect(second.start_time).to eq(at(1, 0))
    end
  end

  describe "#now_playing" do
    it "returns the entry and how far in it is" do
      entry, elapsed = scheduler.now_playing(1, at(10, 11))
      expect(entry.start_time).to eq(at(10, 0))
      expect(elapsed).to eq(660)
    end

    it "returns nil during dead air" do
      expect(scheduler.now_playing(1, at(10, 25))).to be_nil
    end

    it "returns nil for a channel that doesn't exist" do
      expect(scheduler.now_playing(99, at(10, 0))).to be_nil
    end
  end

  describe "#up_next" do
    it "returns the next entry to start during dead air" do
      expect(scheduler.up_next(1, at(10, 25)).start_time).to eq(at(10, 30))
    end

    it "skips the entry that's already playing" do
      expect(scheduler.up_next(1, at(10, 5)).start_time).to eq(at(10, 30))
    end

    it "returns nil for a channel that doesn't exist" do
      expect(scheduler.up_next(99, at(10, 0))).to be_nil
    end
  end
end
