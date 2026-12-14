require "nostalgia_box/schedule_entry"
require "nostalgia_box/episode"

RSpec.describe NostalgiaBox::ScheduleEntry do
  # builds a Time on a fixed test day
  def at(hour, min, sec = 0)
    Time.new(2026, 12, 14, hour, min, sec)
  end

  let(:episode) { instance_double(NostalgiaBox::Episode) }
  let(:entry) do
    described_class.new(episode: episode, start_time: at(10, 0), end_time: at(10, 22))
  end

  describe "#covers?" do
    it "is true exactly at the start" do
      expect(entry.covers?(at(10, 0))).to be true
    end

    it "is true in the middle" do
      expect(entry.covers?(at(10, 11))).to be true
    end

    it "is false exactly at the end" do
      expect(entry.covers?(at(10, 22))).to be false
    end

    it "is false before the start" do
      expect(entry.covers?(at(9, 59, 59))).to be false
    end
  end

  describe "#elapsed" do
    it "returns seconds since the start" do
      expect(entry.elapsed(at(10, 5))).to eq(300)
    end
  end
end
