#!/usr/bin/env ruby
# Converts .avi/.mkv episodes to browser-friendly .mp4 (H.264/AAC).
# Usage: ruby bin/convert_videos.rb D:/Nostalgia-Box [--dry-run]

require "fileutils"

root = ARGV.reject { |a| a.start_with?("--") }.first or abort "Usage: convert_videos.rb MEDIA_ROOT [--dry-run]"
dry_run = ARGV.include?("--dry-run")
root = File.expand_path(root)
originals_root = "#{root}_originals"

sources = Dir.glob(File.join(root, "**", "*.{avi,mkv}")).sort
failures = []

sources.each.with_index(1) do |src, i|
  dir = File.dirname(src)
  base = File.basename(src, ".*")
  dest = File.join(dir, "#{base}.mp4")
  temp = File.join(dir, ".tmp_#{base}.mp4") # leading dot keeps the parser from matching it
  original_dest = File.join(originals_root, src.delete_prefix(root))

  puts "[#{i}/#{sources.size}] #{src.delete_prefix(root)}"

  if File.exist?(dest)
    puts "  mp4 already exists, skipping"
    next
  end

  if dry_run
    puts "  would convert -> #{dest}\n  would move original -> #{original_dest}"
    next
  end

  ok = system(
    "ffmpeg", "-hide_banner", "-loglevel", "error", "-stats", "-y",
    "-i", src,
    "-c:v", "libx264", "-crf", "20", "-preset", "medium",
    "-c:a", "aac", "-b:a", "160k",
    "-movflags", "+faststart",
    temp
  )

  if ok
    File.rename(temp, dest)
    FileUtils.mkdir_p(File.dirname(original_dest))
    FileUtils.mv(src, original_dest)
    puts "  done"
  else
    FileUtils.rm_f(temp)
    failures << src
    puts "  FAILED"
  end
end

puts "\nFinished: #{sources.size - failures.size} ok, #{failures.size} failed."
failures.each { |f| puts "  #{f}" }