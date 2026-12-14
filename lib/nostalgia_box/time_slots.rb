module NostalgiaBox
  module TimeSlots
    def self.next_slot(time)
      seconds_past = ((time.min % 30) * 60) + time.sec

      return time if seconds_past == 0

      time + (1800 - seconds_past)
    end
  end
end
