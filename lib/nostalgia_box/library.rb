require 'yaml'

module NostalgiaBox
  class Library
    def initialize(config_path)
      @config = YAML.load_file(config_path)
      @media_root = @config["media_root"]
    end

    # returns array of Channel objects, each with its shows and each show with its episodes
    def channels

    end

    private

    # finds the episode files for a given show
    def find_episodes(show_name)
      pattern = File.join(@media_root, show_name, "*.{avi,mp4}")
      Dir.glob(pattern)
    end

    # builds show from its folder
    def build_show(show_name)

    end

  end
end