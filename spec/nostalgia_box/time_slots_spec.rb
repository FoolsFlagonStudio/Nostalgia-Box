require "nostalgia_box/time_slots"

RSpec.describe NostalgiaBox::TimeSlots do
  it "provides the correct next time slot" do
    t = Time.new(2026, 12, 14, 10, 1, 0)

    expect(described_class.next_slot(t)).to eq(Time.new(2026, 12, 14, 10, 30, 0))
  end

  it "leaves a time already on the hour alone" do
    t = Time.new(2026, 12, 14, 10, 0, 0)
    expect(described_class.next_slot(t)).to eq(t)
  end

  it "leaves a time already on the half hour alone" do
    t = Time.new(2026, 12, 14, 10, 30, 0)
    expect(described_class.next_slot(t)).to eq(t)
  end

  it "rounds just past the half hour up to the next hour" do
    t = Time.new(2026, 12, 14, 10, 31, 0)
    expect(described_class.next_slot(t)).to eq(Time.new(2026, 12, 14, 11, 0, 0))
  end

  it "rounds one second before the hour up to the hour" do
    t = Time.new(2026, 12, 14, 10, 59, 59)
    expect(described_class.next_slot(t)).to eq(Time.new(2026, 12, 14, 11, 0, 0))
  end

  it "rolls over to midnight of the next day" do
    t = Time.new(2026, 12, 14, 23, 45, 0)
    expect(described_class.next_slot(t)).to eq(Time.new(2026, 12, 15, 0, 0, 0))
  end
end

RSpec.describe NostalgiaBox::TimeSlots, ".slot_start" do
  it "rounds down to the half hour we're in" do
    t = Time.new(2026, 12, 14, 10, 44, 12)
    expect(described_class.slot_start(t)).to eq(Time.new(2026, 12, 14, 10, 30, 0))
  end

  it "rounds down to the hour" do
    t = Time.new(2026, 12, 14, 10, 29, 59)
    expect(described_class.slot_start(t)).to eq(Time.new(2026, 12, 14, 10, 0, 0))
  end

  it "drops fractions of a second" do
    t = Time.new(2026, 12, 14, 10, 30, 0) + 0.25
    expect(described_class.slot_start(t)).to eq(Time.new(2026, 12, 14, 10, 30, 0))
  end
end

RSpec.describe NostalgiaBox::TimeSlots, ".slots_between" do
  def at(hour, min) = Time.new(2026, 12, 14, hour, min, 0)

  it "lists every :00 and :30 in the window, excluding the end" do
    expect(described_class.slots_between(at(9, 0), at(10, 30))).to eq([at(9, 0), at(9, 30), at(10, 0)])
  end

  it "starts from the next slot when the start is mid-slot" do
    expect(described_class.slots_between(at(9, 10), at(10, 30))).to eq([at(9, 30), at(10, 0)])
  end
end
