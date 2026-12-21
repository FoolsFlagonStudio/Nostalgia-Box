require "nostalgia_box/media_url"

RSpec.describe NostalgiaBox::MediaUrl do
  let(:root) { File.expand_path("media") }

  it "turns a full path into a /media URL" do
    path = File.join(root, "Tom_and_Jerry", "E001_Puss_Gets_the_Boot.mp4")
    expect(described_class.for(path, root)).to eq("/media/Tom_and_Jerry/E001_Puss_Gets_the_Boot.mp4")
  end

  it "handles Windows backslashes" do
    path = root + "\\Tom_and_Jerry\\E001_Puss_Gets_the_Boot.mp4"
    expect(described_class.for(path, root)).to eq("/media/Tom_and_Jerry/E001_Puss_Gets_the_Boot.mp4")
  end

  it "encodes awkward characters" do
    path = File.join(root, "Rugrats", "E001_Tommy's_Birthday.mp4")
    expect(described_class.for(path, root)).to eq("/media/Rugrats/E001_Tommy%27s_Birthday.mp4")
  end

  it "refuses paths outside the media root" do
    expect { described_class.for(File.expand_path("elsewhere/x.mp4"), root) }
      .to raise_error(ArgumentError)
  end
end
