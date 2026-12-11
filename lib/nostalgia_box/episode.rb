module NostalgiaBox
  class Episode < Data.define(:show, :season, :episode_number, :episode_title, :duration, :path)

    def formatted_duration
      minutes, seconds = duration.divmod(60)
      format("%02d:%02d", minutes, seconds)
    end

    def formatted_title
      if season.nil?
        "#{format("E%02d", episode_number)} - #{episode_title}"
      else
        "#{format("S%02dE%02d", season, episode_number)} - #{episode_title}"
    end
    end
    
  end
end
