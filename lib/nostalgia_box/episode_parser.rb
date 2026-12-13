require_relative "episode"
require_relative "errors"
require "open3"
require_relative "duration_cache"

module NostalgiaBox
  class EpisodeParser
    PATTERN = /\A(?:S(?<season>\d+))?E(?<episode>\d+)_(?<title>.+)\.\w+\z/i

    def initialize(cache:)
      @cache = cache
    end

    def parse(path)
      filename = File.basename(path)
      match = filename.match(PATTERN)
      return nil unless match
      show = File.basename(File.dirname(path))
      Episode.new(show: show, season: match[:season]&.to_i, episode_number: match[:episode].to_i, episode_title: match[:title].tr("_", " "), duration: @cache.fetch(path) { duration_for(path) }, path: path)
    end

    def duration_for(path)
      output, status = Open3.capture2("ffprobe", "-v", "error", "-show_entries", "format=duration", "-of", "csv=p=0", path)

      raise ParseError, "ffprobe couldn't read #{path}" unless status.success?

      output.to_f.round
    end
  end
end
