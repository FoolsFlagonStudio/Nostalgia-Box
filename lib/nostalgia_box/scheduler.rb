require_relative "schedule_entry"
require_relative "time_slots"

module NostalgiaBox
  class Scheduler
    def initialize(channels, epoch:)
      @channels = channels
      @epoch = epoch
    end

    def entries_for(channel, from:, to:)
      rng = rng_for(channel)
      current = @epoch
      results = []
      shows = channel.shows.reject { |show| show.episodes.empty? }
      return [] if shows.empty?
      while current < to
        # pick a show
        show = shows.sample(random: rng)
        # pick an episode
        episode = show.random_episode(random: rng)
        # work out end_time
        end_time = current + episode.duration
        # push ScheduleEntry if end_time > from
        if end_time > from
          results << ScheduleEntry.new(episode: episode, start_time: current, end_time: end_time)
        end
        # set current
        current = TimeSlots.next_slot(end_time)
      end

      results
    end

    def lineup(date)
      day_start = Time.new(date.year, date.month, date.day)
      day_end = day_start + (24 * 60 * 60)
      @channels.to_h { |ch| [ch, entries_for(ch, from: day_start, to: day_end)] }
    end

    def now_playing(channel_number, now)
      channel = @channels.find { |ch| ch.number == channel_number }

      return nil unless channel

      entries = entries_for(channel, from: now, to: now + 1)

      entry = entries.find { |e| e.covers?(now) }

      return nil unless entry

      [entry, entry.elapsed(now)]
    end

    private

    def rng_for(channel)
      Random.new(channel.number)
    end
  end
end
