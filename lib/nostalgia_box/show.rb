module NostalgiaBox
  class Show < Data.define(:name, :episodes)
    def display_name
      name.tr("_", " ")
    end

    def random_episode(random: Random.new)
      episodes.sample(random: random)
    end
  end
end
