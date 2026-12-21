require "sinatra"
require "yaml"
require "time"
require "json"
require_relative "lib/nostalgia_box/library"
require_relative "lib/nostalgia_box/duration_cache"
require_relative "lib/nostalgia_box/scheduler"
require_relative "lib/nostalgia_box/media_url"
require_relative "lib/nostalgia_box/guide"

config_path = File.expand_path("config/channels.yml", __dir__)
cache_path = File.expand_path("cache/durations.json", __dir__)

cache = NostalgiaBox::DurationCache.new(cache_path)
library = NostalgiaBox::Library.new(config_path, cache: cache)
channels = library.channels.sort_by(&:number)

schedule_start = YAML.load_file(config_path)["schedule_start"]
epoch = Time.parse("#{schedule_start} 00:00")
scheduler = NostalgiaBox::Scheduler.new(channels, epoch: epoch)

media_root = File.expand_path(library.media_root)

# Shared by the views and the keyboard JS
set :channels, channels
set :channel_list_json, channels.map { |ch| {number: ch.number, name: ch.name} }.to_json

helpers do
  # The current time. In development you can add ?at=2026-12-21T21:25 to any
  # page to see what the TV looks like at another time.
  def now
    if settings.development? && params["at"]
      Time.parse(params["at"])
    else
      Time.now
    end
  end

  # "9:30 PM"
  def clock(time)
    time.strftime("%-l:%M %p")
  end
end

get "/" do
  redirect "/watch/#{settings.channels.first.number}"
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
  @channel = settings.channels.find { |ch| ch.number == channel_number }
  halt 404 if @channel.nil?

  now = self.now
  @entry, @elapsed = scheduler.now_playing(@channel.number, now)

  if @entry
    @url = NostalgiaBox::MediaUrl.for(@entry.episode.path, media_root)
  else
    # Dead air: tell the page how long until the next show starts
    up_next = scheduler.up_next(@channel.number, now)
    @retry_in = up_next ? (up_next.start_time - now).ceil : 60
  end

  @guide = NostalgiaBox::Guide.new(scheduler, settings.channels, now: now)
  erb :watch
end

# Just the grid, so the page can refresh it without restarting the video
get "/guide" do
  @channel = settings.channels.find { |ch| ch.number == Integer(params["channel"].to_s, exception: false) }
  @guide = NostalgiaBox::Guide.new(scheduler, settings.channels, now: now)
  erb :_guide, layout: false
end
