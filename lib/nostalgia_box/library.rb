require "yaml"
require_relative "episode_parser"
require_relative "show"
require_relative "channel"

module NostalgiaBox
  class Library
    attr_reader :media_root
    def initialize(config_path, cache:)
      @config = YAML.load_file(config_path)
      @media_root = @config["media_root"]
      @cache = cache
      @parser = EpisodeParser.new(cache: @cache)
    end

    # returns array of Channel objects, each with its shows and each show with its episodes
    def channels
      # loop over channels in @config calling build show for each, wrap shows in new Channel Obj
      result = @config["channels"].map do |channel|
        shows = channel["shows"].map do |show|
          build_show(show)
        end
        Channel.new(number: channel["number"], name: channel["name"], shows: shows)
      end

      @cache.save

      result
    end

    private

    # finds the episode files for a given show
    def find_episodes(show_name)
      pattern = File.join(@media_root, show_name, "*.{avi,mp4}")
      Dir.glob(pattern)
    end

    # builds show from its folder
    def build_show(show_name)
      episodes = find_episodes(show_name)

      parsed_eps = episodes.map do |episode_path|
        @parser.parse(episode_path)
      rescue ParseError => e
        warn e.message
        nil
      end.compact.sort_by { |episode| episode.episode_number }

      Show.new(name: show_name, episodes: parsed_eps)
    end
  end
end
