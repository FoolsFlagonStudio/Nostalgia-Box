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
        # pick a show, then fill its half-hour block with one or more episodes
        show = shows.sample(random: rng)
        block_for(show, current, rng).each do |episode|
          end_time = current + episode.duration
          # only keep entries that are still on the air at `from`
          if end_time > from
            results << ScheduleEntry.new(episode: episode, start_time: current, end_time: end_time)
          end
          current = end_time
        end
        # the next block starts on the next :00 or :30 (any gap is dead air)
        current = TimeSlots.next_slot(current)
      end

      results
    end

    def lineup(date)
      day_start = Time.new(date.year, date.month, date.day)
      day_end = day_start + (24 * 60 * 60)
      @channels.to_h { |ch| [ch, entries_for(ch, from: day_start, to: day_end)] }
    end

    def now_playing(channel_number, now)
      channel = find_channel(channel_number)

      return nil unless channel

      entries = entries_for(channel, from: now, to: now + 1)

      entry = entries.find { |e| e.covers?(now) }

      return nil unless entry

      [entry, entry.elapsed(now)]
    end

    # The first entry that starts at or after `now` (used to wait out dead air)
    def up_next(channel_number, now, within: 3 * 60 * 60)
      channel = find_channel(channel_number)
      return nil unless channel

      entries_for(channel, from: now, to: now + within).find { |e| e.start_time >= now }
    end

    private

    def find_channel(channel_number)
      @channels.find { |ch| ch.number == channel_number }
    end

    # Looney Tunes style block: start with one random episode, then keep adding
    # other episodes of the same show while they still fit before the block's
    # :00/:30 boundary. Whatever is left over stays as dead air.
    def block_for(show, start, rng)
      first = show.random_episode(random: rng)
      block = [first]
      finish = start + first.duration
      block_end = TimeSlots.next_slot(finish)

      loop do
        remaining = block_end - finish
        fits = show.episodes.select { |ep| ep.duration <= remaining && !block.include?(ep) }
        break if fits.empty?

        episode = fits.sample(random: rng)
        block << episode
        finish += episode.duration
      end

      block
    end

    def rng_for(channel)
      Random.new(channel.number)
    end
  end
end
