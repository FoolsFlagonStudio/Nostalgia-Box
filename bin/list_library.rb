require_relative "../lib/nostalgia_box/library"
require_relative "../lib/nostalgia_box/duration_cache"

library = NostalgiaBox::Library.new("config/channels.yml", cache: cache)

library.channels.each do |channel|
  puts "CH #{channel.number} - #{channel.name}"
  channel.shows.each do |show|
    puts "  #{show.display_name} (#{show.episodes.length} episodes)"
    show.episodes.each do |episode|
      puts "    #{episode.formatted_title}  [#{episode.formatted_duration}]"
    end
  end
end