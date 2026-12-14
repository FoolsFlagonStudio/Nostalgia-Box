require "yaml"
require "time"
require "date"
require_relative "../lib/nostalgia_box/library"
require_relative "../lib/nostalgia_box/duration_cache"
require_relative "../lib/nostalgia_box/scheduler"

config_path = File.expand_path("../config/channels.yml", __dir__)
cache_path = File.expand_path("../cache/durations.json", __dir__)

cache = NostalgiaBox::DurationCache.new(cache_path)
library = NostalgiaBox::Library.new(config_path, cache: cache)
channels = library.channels

schedule_start = YAML.load_file(config_path)["schedule_start"]
epoch = Time.parse("#{schedule_start} 00:00")
scheduler = NostalgiaBox::Scheduler.new(channels, epoch: epoch)

def clock(seconds)
  format("%d:%02d", seconds / 60, seconds % 60)
end

puts "=== Lineup for #{Date.today} ==="
scheduler.lineup(Date.today).each do |channel, entries|
  puts "CH #{channel.number} - #{channel.name}"
  entries.each do |entry|
    puts "  #{entry.start_time.strftime("%H:%M")}  #{entry.episode.formatted_title}"
  end
end

now = Time.now
channel_number = 1
puts
puts "=== Right now (#{now.strftime("%H:%M:%S")}) ==="
entry, elapsed = scheduler.now_playing(channel_number, now)
if entry
  puts "CH #{channel_number}: #{entry.episode.formatted_title}, #{clock(elapsed)} in"
else
  puts "CH #{channel_number}: dead air"
end