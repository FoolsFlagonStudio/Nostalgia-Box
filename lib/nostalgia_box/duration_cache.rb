# lib/nostalgia_box/duration_cache.rb
require "json"
require "fileutils"

module NostalgiaBox
  class DurationCache
    def initialize(cache_path)
      @cache_path = cache_path
      @entries = load_entries
    end

    # Hit: return the saved value. Miss: run the block, store, return it.
    def fetch(file)
      key = File.expand_path(file)
      stamp = stamp_for(file)
      entry = @entries[key]
      return entry["duration"] if entry && entry["stamp"] == stamp

      duration = yield
      @entries[key] = {"duration" => duration, "stamp" => stamp}
      duration
    end

    def save
      FileUtils.mkdir_p(File.dirname(@cache_path))
      File.write(@cache_path, JSON.pretty_generate(@entries))
    end

    private

    def load_entries
      return {} unless File.exist?(@cache_path)
      JSON.parse(File.read(@cache_path))
    rescue JSON::ParserError
      {} # a corrupt cache just means "start over"
    end

    # Changes whenever the file is replaced or re-encoded
    def stamp_for(file)
      "#{File.size(file)}-#{File.mtime(file).to_i}"
    end
  end
end
