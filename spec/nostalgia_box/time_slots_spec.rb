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
