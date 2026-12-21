require "nostalgia_box/guide"
require "nostalgia_box/schedule_entry"
require "nostalgia_box/episode"
require "nostalgia_box/channel"
require "nostalgia_box/scheduler"

RSpec.describe NostalgiaBox::Guide do
  def at(hour, min, sec = 0)
    Time.new(2026, 12, 14, hour, min, sec)
  end

  def episode(number, show: "Test_Show")
    NostalgiaBox::Episode.new(
      show: show, season: nil, episode_number: number, episode_title: "Ep #{number}",
      duration: 0, path: "media/#{show}/E00#{number}_Ep.mp4"
    )
  end

  def entry(ep, from, to)
    NostalgiaBox::ScheduleEntry.new(episode: ep, start_time: from, end_time: to)
  end

  let(:channel1) { NostalgiaBox::Channel.new(number: 1, name: "One", shows: []) }
  let(:channel2) { NostalgiaBox::Channel.new(number: 2, name: "Two", shows: []) }
  let(:scheduler) { instance_double(NostalgiaBox::Scheduler) }

  # the window is 10:00 -> 11:30 because "now" is 10:12
  let(:guide) { described_class.new(scheduler, [channel2, channel1], now: at(10, 12)) }

  before do
    allow(scheduler).to receive(:entries_for).and_return([])
  end

  describe "window" do
    it "starts at the half hour we're in" do
      expect(guide.start_time).to eq(at(10, 0))
    end

    it "is 90 minutes long" do
      expect(guide.end_time).to eq(at(11, 30))
    end

    it "labels each half hour" do
      expect(guide.time_labels).to eq([at(10, 0), at(10, 30), at(11, 0)])
    end

    it "asks the scheduler only for the window" do
      guide.rows
      expect(scheduler).to have_received(:entries_for).with(channel1, from: at(10, 0), to: at(11, 30))
    end
  end

  describe "#rows" do
    it "has one row per channel, in channel-number order" do
      expect(guide.rows.map { |row| row.channel.number }).to eq([1, 2])
    end

    context "with a normal episode" do
      before do
        allow(scheduler).to receive(:entries_for).with(channel1, anything)
          .and_return([entry(episode(1), at(10, 30), at(10, 52))])
      end

      let(:cell) { guide.rows.first.cells.first }

      it "positions it by start time" do
        expect(cell.left).to eq(33.333)
      end

      it "sizes it by duration" do
        expect(cell.width).to eq(24.444)
      end

      it "shows the show name and episode" do
        expect(cell.title).to eq("Test Show")
        expect(cell.subtitle).to eq("E01 - Ep 1")
      end

      it "isn't on now" do
        expect(cell.on_now).to be false
      end
    end

    context "with an episode that started before the window" do
      before do
        allow(scheduler).to receive(:entries_for).with(channel1, anything)
          .and_return([entry(episode(1), at(9, 30), at(10, 20))])
      end

      let(:cell) { guide.rows.first.cells.first }

      it "clips it to the left edge" do
        expect(cell.left).to eq(0.0)
        expect(cell.width).to eq(22.222)
        expect(cell.starts_early).to be true
      end

      it "keeps the real start time" do
        expect(cell.start_time).to eq(at(9, 30))
      end

      it "is on now" do
        expect(cell.on_now).to be true
      end
    end

    context "with an episode that runs past the window" do
      before do
        allow(scheduler).to receive(:entries_for).with(channel1, anything)
          .and_return([entry(episode(1), at(11, 0), at(12, 0))])
      end

      it "clips it to the right edge" do
        cell = guide.rows.first.cells.first
        expect(cell.left + cell.width).to eq(100.0)
        expect(cell.runs_late).to be true
      end
    end

    context "with a block of shorts" do
      before do
        allow(scheduler).to receive(:entries_for).with(channel1, anything).and_return([
          entry(episode(1, show: "Toons"), at(10, 0), at(10, 7)),
          entry(episode(2, show: "Toons"), at(10, 7), at(10, 14)),
          entry(episode(3, show: "Toons"), at(10, 14), at(10, 21)),
          entry(episode(4, show: "Toons"), at(10, 30), at(10, 37))
        ])
      end

      let(:cells) { guide.rows.first.cells }

      it "merges the shorts in one half hour into one cell" do
        expect(cells.size).to eq(2)
        expect(cells.first.episodes.size).to eq(3)
        expect(cells.first.subtitle).to eq("3 back-to-back episodes")
      end

      it "spans the whole block" do
        expect(cells.first.start_time).to eq(at(10, 0))
        expect(cells.first.end_time).to eq(at(10, 21))
      end
    end
  end
end
