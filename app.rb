require "sinatra"
require "yaml"
require "time"
require_relative "lib/nostalgia_box/library"
require_relative "lib/nostalgia_box/duration_cache"
require_relative "lib/nostalgia_box/scheduler"
require_relative "lib/nostalgia_box/media_url"

config_path = File.expand_path("config/channels.yml", __dir__)
cache_path = File.expand_path("cache/durations.json", __dir__)

cache = NostalgiaBox::DurationCache.new(cache_path)
library = NostalgiaBox::Library.new(config_path, cache: cache)
channels = library.channels

schedule_start = YAML.load_file(config_path)["schedule_start"]
epoch = Time.parse("#{schedule_start} 00:00")
scheduler = NostalgiaBox::Scheduler.new(channels, epoch: epoch)

media_root = File.expand_path(library.media_root)

get "/" do
  "#{channels.size}"
end

get "/media/*" do 
  # grab params
  relative = params["splat"].first
  # fiel expand
  full_path = File.expand_path(relative, media_root)
  # guard
  halt 404 unless File.file?(full_path) && full_path.start_with?(media_root + "/")
  # send
  send_file full_path, type: "video/mp4"
end

get "/watch/:channel" do
  channel_number = Integer(params["channel"], exception: false)
  halt 404 if channel_number.nil?
  now = Time.now
  entry, @elapsed = scheduler.now_playing(channel_number, now)
  if entry.nil?
    halt erb :dead_air
  end
  @url = NostalgiaBox::MediaUrl.for(entry.episode.path, media_root)

  erb :watch
end