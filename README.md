# Nostalgia Box

A Ruby app that turns a folder of ripped DVD episodes into always-on TV channels, with a TV guide screen and keyboard control. It runs on a computer first, then moves to a Raspberry Pi wired to an Emerson CRT through composite.

- **Learning goal (done when):** it runs locally, looks styled, and channels and the guide can be controlled with the keyboard.
- **Device goal (later):** the same app on a Pi, booting straight into the guide, controlled by a remote or buttons.
- **Why Ruby:** this project is a way to learn Ruby properly. The core is written by hand, test-first.

## Architecture

The app is a small local Sinatra site shown in a full-screen browser, with every scheduling decision made in plain Ruby. Because the browser only plays and draws what Ruby tells it, the playback layer can be swapped for mpv later without touching the core.

```mermaid
flowchart TD
    files["<b>Your files</b><br/>channels.yml lists each channel and its shows<br/>media folder holds the converted MP4 episodes"]
    core["<b>Ruby core</b> (plain Ruby, fully tested)<br/>Library loads config and episodes, DurationProbe asks ffprobe<br/>Scheduler builds each channel's day of Slots from a seed<br/>Tuner tracks the current channel and whether the guide is open"]
    web["<b>Sinatra web app</b><br/>GET / serves the TV guide page<br/>GET /lineup returns current and next slots as JSON<br/>GET /video/:id streams an episode file"]
    browser["<b>Browser in kiosk mode</b><br/>Plays the episode from the right second in the top panel<br/>Draws the scrolling channel grid and catches key presses"]
    mpv["<b>Fallback: mpv</b><br/>If the Pi stutters, mpv plays the video full screen<br/>while the guide stays in the browser"]
    screen["<b>Screen</b><br/>Computer for now, later the Emerson CRT via composite"]

    files -->|loaded at startup| core
    core -->|lineup and offsets| web
    web -->|HTML, JSON and video| browser
    browser -.->|or| mpv
    browser -->|on screen| screen
```

- **Why a browser:** it plays MP4 video and lays out a styled guide in one place, and the same setup runs in kiosk mode on a Pi.
- **Pi choice:** a Pi 4 or Pi 5 can serve Sinatra and play 480p H.264 in Chromium. The Pi 4 has a ready-made composite jack, which makes it the simpler pick for a CRT. Test one converted episode on the Pi before buying extras.
- **Fallback:** if browser playback stutters on the Pi, mpv takes over full-screen playback and the browser keeps the guide. Only the browser layer changes.

## Core objects

The heart of the app is plain Ruby with no web or video code in it, so it can be fully tested. A channel's schedule is tied to the clock: tuning in at 7:14 drops you 14 minutes into whatever started at 7:00, just like real broadcast TV.

| Object | Responsibility | Ruby ideas to look up |
| --- | --- | --- |
| Episode | One video file: its show, season and episode number, path and length in seconds | `Struct` or `Data.define`, comparing objects |
| Show | A named series and its list of episodes | `Enumerable`, `each`, `sample` |
| Channel | A number, a name like "WKID 4", and the shows it airs | attr readers, keyword arguments |
| Library | Reads the config, scans the media folders and builds shows and episodes | `YAML.load_file`, `Dir.glob`, `File.basename` |
| DurationProbe | Asks `ffprobe` how long a video is, and caches the answer | `Open3.capture3`, `JSON.parse`, memoization with `\|\|=` |
| Slot | One scheduled airing: channel, episode, start and end time. Answers "how many seconds in are we at time T?" | `Time` arithmetic, `Range#cover?` |
| Scheduler | Fills a time window for a channel with random slots, back to back | `Random.new(seed)`, loops building arrays, `find` |
| Tuner | The viewer's state: current channel, guide open or closed. Turns actions like `channel_up` into new state | `case` / `when`, wrapping with `%` |
| Web app | Sinatra routes that serve the guide page, the current lineup as JSON, and the video files | Sinatra routes, `json`, `send_file` |

Two design choices make testing much easier. Give the Scheduler a seed so the same day always produces the same lineup, and pass the current time in rather than calling `Time.now` inside the classes.

## Library config and video prep

One YAML file describes the channels, and the media folder holds one subfolder per show. A starting shape for the config:

```yaml
media_root: ~/NostalgiaBox/media
channels:
  - number: 3
    name: WKID
    shows: ["Show A", "Show B"]
  - number: 7
    name: Toon Time
    shows: ["Show C"]
```

- **Folder layout:** `media/Show A/S01E01.mp4`, `media/Show A/S01E02.mp4` and so on. A consistent filename pattern lets the Library pull season and episode numbers out with a regular expression.
- **Format:** convert the DVD rips to H.264 video with AAC audio in an MP4, at their original 480p and 4:3 size. Browsers play this everywhere, and a Pi 4 or 5 handles it. HandBrake can batch convert a whole folder.
- **Durations:** read once with `ffprobe` (part of FFmpeg) and cached in a small JSON file, so startup stays fast.

## Gems and tools

The gem list is deliberately short. Most of the core uses Ruby's standard library.

| Gem or tool | Used for | Notes |
| --- | --- | --- |
| sinatra | Web routes for the guide page, lineup JSON and video files | The only web framework needed |
| puma, rackup | The web server Sinatra runs on | Recent Sinatra versions need both added explicitly |
| rspec | Tests for the core objects | Test-first for every core class |
| rack-test | Tests for the Sinatra routes | Lets specs call routes without a browser |
| standard (optional) | Style checker and auto-formatter | Teaches idiomatic Ruby along the way |
| yaml, json, open3, time | Config, cache, calling ffprobe, time math | Standard library, nothing to install |
| FFmpeg (ffprobe) | Reading episode lengths | System tool, installed with a package manager |
| HandBrake | Converting rips to MP4 | Desktop app, used once per batch |
| rbenv or mise | Installing the Ruby version | Same setup later on the Pi |

The browser side needs a little JavaScript to catch key presses and start the video at the right second. It stays small.

## Folder structure

One file per class under `lib`, a matching spec for each, and the web layer kept separate so the core never depends on it.

```text
nostalgia_box/
  Gemfile
  config.ru                 # starts the Sinatra app
  config/
    channels.yml            # the channel lineup
  lib/
    nostalgia_box.rb        # requires everything below
    nostalgia_box/
      episode.rb
      show.rb
      channel.rb
      library.rb
      duration_probe.rb
      slot.rb
      scheduler.rb
      tuner.rb
  app/
    web.rb                  # Sinatra routes
    views/guide.erb         # the TV guide page
    public/
      guide.css
      guide.js              # key presses and video seeking
  spec/
    spec_helper.rb
    fixtures/               # tiny fake config and media folders
    nostalgia_box/          # one spec per class in lib
    web_spec.rb
  cache/
    durations.json          # git-ignored
```

The media folder lives outside the repo, since the video files are large and shouldn't go to GitHub.

## Testing approach

Write each spec before the class it tests, and run it red, then green. Specs use a tiny fixtures folder with fake config and empty placeholder files, plus a fake DurationProbe that returns fixed lengths, so no real video is needed.

First specs to write, roughly in build order:

- [ ] Episode reads its show, season and episode number from a path like `Show A/S01E02.mp4`
- [ ] Library builds the right shows and channels from the fixture config
- [ ] Library skips files that aren't video, and reports a show in the config with no folder
- [ ] Slot reports the correct offset in seconds for a time inside it, and nothing for a time outside it
- [ ] Scheduler fills a window back to back, with no gaps or overlaps
- [ ] Scheduler with the same seed and day gives the same lineup, and a different seed gives a different one
- [ ] Scheduler only picks episodes from that channel's shows
- [ ] Scheduler doesn't air the same episode twice in a row
- [ ] Tuner wraps from the last channel back to the first on `channel_up`
- [ ] Web: the lineup route returns each channel's current and next slots as JSON

Once the last one passes, the whole core works without ever opening a browser.

## Milestones

Each milestone ends with something that can be run or watched.

1. **Setup:** Gemfile, RSpec and the empty folder structure, with one passing placeholder spec.
2. **Library:** load the config and print every channel, show and episode in the terminal.
3. **Durations:** read real episode lengths with ffprobe and cache them.
4. **Scheduler:** print today's lineup for every channel, and "what's on channel 3 right now, and how far in".
5. **Playback:** a bare page that plays channel 3 from the right second.
6. **TV guide:** video across the top, scrolling channel grid underneath, styled.
7. **Keyboard:** channel up and down, number keys, guide toggle. This is the learning finish line.
8. **Pi:** composite output, kiosk mode on boot, remote or buttons.

## Open questions

- Which shows go on which channels to start with?
- Filler between episodes, like old bumpers or commercials, or episodes straight back to back?
- Should some channels follow time-of-day blocks, such as Saturday morning cartoons, or is fully random fine for now?

## Watching (milestones 6 and 7)

Start the app with `bundle exec ruby app.rb` and open http://localhost:4567. The picture is on top and the guide is below it.

| Key | What it does |
| --- | --- |
| ↑ / PageUp / + | Channel up (wraps around) |
| ↓ / PageDown / - | Channel down |
| 0-9 | Type a channel number. It tunes after two digits, after Enter, or after a short pause |
| G | Show or hide the guide (remembered between channel changes) |

In development, add `?at=2026-12-21T21:25` to a `/watch/<channel>` URL to see the guide and the screen at another time.

Browsers block video with sound from starting on its own. If you see "Press any key to tune in", press a key once. For the kiosk later, start Chromium with `--autoplay-policy=no-user-gesture-required`.
