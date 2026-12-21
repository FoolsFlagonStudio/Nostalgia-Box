module NostalgiaBox
  module TimeSlots
    SLOT_LENGTH = 30 * 60

    # Rounds up to the next :00 or :30 (a time already on one is left alone)
    def self.next_slot(time)
      seconds_past = seconds_into_slot(time)

      return time if seconds_past == 0

      time + (SLOT_LENGTH - seconds_past)
    end

    # Rounds down to the :00 or :30 we're currently in
    def self.slot_start(time)
      time - seconds_into_slot(time) - time.subsec
    end

    # Every :00 and :30 from `start` up to (not including) `finish`
    def self.slots_between(start, finish)
      slots = []
      current = next_slot(start)
      while current < finish
        slots << current
        current += SLOT_LENGTH
      end
      slots
    end

    def self.seconds_into_slot(time)
      ((time.min % 30) * 60) + time.sec
    end
    private_class_method :seconds_into_slot
  end
end
