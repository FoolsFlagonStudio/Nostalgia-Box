module NostalgiaBox
  class ScheduleEntry < Data.define(:episode, :start_time, :end_time)
    def covers?(time)
      start_time <= time && time < end_time
    end

    def elapsed(time)
      (time - start_time).to_i
    end
  end
end
