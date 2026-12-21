require "erb"

module NostalgiaBox
  module MediaUrl
    PREFIX = "/media"

    # "D:/Nostalgia-Box/Tom_and_Jerry/E001_X.mp4" -> "/media/Tom_and_Jerry/E001_X.mp4"
    def self.for(path, media_root)
      root = normalize(media_root)
      full = normalize(path)

      unless full.start_with?(root + "/")
        raise ArgumentError, "#{path} is not inside #{media_root}"
      end

      relative = full.delete_prefix(root + "/")
      encoded = relative.split("/").map { |part| ERB::Util.url_encode(part) }

      "#{PREFIX}/#{encoded.join("/")}"
    end

    def self.normalize(path)
      File.expand_path(path.tr("\\", "/"))
    end
    private_class_method :normalize
  end
end
