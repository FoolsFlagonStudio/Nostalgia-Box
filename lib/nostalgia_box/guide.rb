require_relative "time_slots"

module NostalgiaBox
  # Everything the TV guide grid needs, worked out in Ruby so the view stays dumb.
  #
  #   guide = Guide.new(scheduler, channels, now: Time.now)
  #   guide.time_labels  # => [9:00, 9:30, 10:00]
  #   guide.rows         # => one Row per channel, each with its Cells
  class Guide
    DEFAULT_LENGTH = 90 * 60

    Row = Data.define(:channel, :cells)

    # One box in the grid. `left` and `width` are percentages of the window,
    # `starts_early`/`runs_late` say whether the show was clipped at an edge.
    class Cell < Data.define(:show, :episodes, :start_time, :end_time,
      :left, :width, :starts_early, :runs_late, :on_now)
      def title
        show.tr("_", " ")
      end

      def subtitle
        if episodes.size == 1
          episodes.first.formatted_title
        else
          "#{episodes.size} back-to-back episodes"
        end
      end
    end

    attr_reader :start_time, :end_time, :now

    def initialize(scheduler, channels, now:, length: DEFAULT_LENGTH)
      @scheduler = scheduler
      @channels = channels.sort_by(&:number)
      @now = now
      @length = length
      @start_time = TimeSlots.slot_start(now)
      @end_time = @start_time + length
    end

    def time_labels
      TimeSlots.slots_between(start_time, end_time)
    end

    def rows
      @channels.map do |channel|
        entries = @scheduler.entries_for(channel, from: start_time, to: end_time)
        Row.new(channel: channel, cells: cells_for(entries))
      end
    end

    private

    def cells_for(entries)
      blocks(entries).map { |block| build_cell(block) }
    end

    # Episodes in the same Looney Tunes block show up as one cell, the way a
    # real guide would just say "Looney Tunes" for the half hour.
    def blocks(entries)
      entries.slice_when do |a, b|
        a.episode.show != b.episode.show ||
          b.start_time != a.end_time ||
          TimeSlots.next_slot(b.start_time) == b.start_time
      end.to_a
    end

    def build_cell(block)
      first_start = block.first.start_time
      last_end = block.last.end_time
      clipped_start = [first_start, start_time].max
      clipped_end = [last_end, end_time].min

      Cell.new(
        show: block.first.episode.show,
        episodes: block.map(&:episode),
        start_time: first_start,
        end_time: last_end,
        left: percent_of_window(clipped_start - start_time),
        width: percent_of_window(clipped_end - clipped_start),
        starts_early: first_start < start_time,
        runs_late: last_end > end_time,
        on_now: first_start <= now && now < last_end
      )
    end

    def percent_of_window(seconds)
      (seconds * 100.0 / @length).round(3)
    end
  end
end
