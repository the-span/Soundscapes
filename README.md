<p align="center"><sub><a href="https://thespan.studio/">THE SPAN</a>　 /　 COMMONS　 ·　 01</sub></p>
<h1 align="center">Soundscapes</h1>
<p align="center"><em>The quiet places we carry within.</em></p>

<p align="center"><a href="https://thespan.studio/#soundscapes"><strong>Listen in your browser</strong></a>　·　<a href="#build-on-macos">Build on macOS</a>　·　<a href="README.ru.md">По-русски</a></p>

[![Soundscapes for Mac. The Observatory at blue hour. Open the web player.](Docs/Observatory.jpg)](https://thespan.studio/#soundscapes)

Choose a place, set the light and mix twelve layers of sound. Save the painting and the mix together as a record. Eight places, 136 watercolour views, in English and Russian.

**[Web player](https://thespan.studio/#soundscapes)** · Open it and press Play. Your records stay in this browser on this device. No account or microphone.

**[Mac app](https://github.com/the-span/Soundscapes/releases/tag/v1.1.0)** · This repository contains the Swift source, artwork and audio. The app runs offline, with no analytics or third-party services. The release includes everything to build it with your Mac tools and signing identity. No prebuilt installer.

[Download an 80-second walk through all eight places · M4A](https://raw.githubusercontent.com/the-span/.github/main/profile/assets/eight-places.m4a)

## Two records to make

Choose the place and light first. Turn the other layers down to zero, then try these levels. Save your own variation.

| Record | Place and light | Sound layers |
| --- | --- | --- |
| A library by the river | The River · Spring · Dawn | River 52 · Pages 32 · Bell 14 |
| The last light in the studio | The Atelier · Autumn · Dusk | Pencil 48 · Rain 34 · Clock 12 |

![The river at spring dawn, summer afternoon, autumn dusk and winter night](Docs/Four.jpg)

## First listen on the Mac

The player starts silently. Press Space or click the record. Select a place on the shelf, or use the arrow keys to travel with a soft transition. Click a track name to mute or restore it. Each painting fits the window without cropping. Click the artwork to enter Immersion.

**Time and season** (⌘J) opens a live preview during playback or immersion. Choose either setting first. The other starts at the time or season closest to the original view. The eight places share that combination as you travel. Original brings back the original illustration and its seasonal sound levels.

A saved record recalls the full mix and painting. The sleep timer counts wall time, including pauses. It fades over the final ten seconds.

| Key | Action |
| --- | --- |
| Space | Play or pause |
| ←  → | Previous or next place |
| ⌘J | Time and season |
| ⌘L | Record shelf |
| ⌘S | Save a new mix |
| ⌘T | Set a sleep timer during playback |
| ⌘I | Immerse. Move the pointer for controls, Esc to return |
| ⌃⌘F | Toggle full screen |
| ⌘M | Minimize and keep listening |
| ⌘W | Close and quit |

## Build on macOS

This is a source release, targeting macOS 14 or newer. Tested on Apple Silicon with macOS 27.2.1, Swift 6.4.4 in Swift 5 mode and the Apple Command Line Tools. Older versions and Intel have not been tested. There are no package downloads during the build.

Start with the [studio ZIP and checksum](https://github.com/the-span/Soundscapes/releases/tag/v1.1.0) or clone the tagged release. The ZIP contains source files, artwork and audio. There is no prebuilt installer.

```sh
git clone --branch v1.1.0 --depth 1 https://github.com/the-span/Soundscapes.git
cd Soundscapes
```

Use your own valid macOS code signing identity in a login keychain. List available identities with `security find-identity -v -p codesigning`. Set SIGNING_IDENTITY to the exact identity name or hash. No signing material is included. The studio's own Mac uses its registered sign.py helper instead and stops if verification fails.

```sh
export SIGNING_IDENTITY="Your signing identity"
./build.sh build
open build/Soundscapes.app
```

Use a new output directory for each build. Distribution outside your development environment requires a separate distribution and signing process. This project does not publish or notarize builds.

## Verify

```sh
build/Soundscapes.app/Contents/MacOS/SpanCommonsAudio --proof proof-01
build/Soundscapes.app/Contents/MacOS/SpanCommonsAudio --window-test
```

The first command requires a new directory name. It renders eight places and all twelve layers offline, checks the output, timer and mix library, and writes preview images and an 80-second WAV tour. The second briefly opens an isolated window, tests the keyboard, native sheet, storage and muted hardware path, then quits. It needs a graphical Mac session with an audio output. Neither test uses your real mixes.

## How it works

- SwiftUI, AppKit and AVAudioEngine. Sources/Mixer.c mixes 24 kHz stereo samples with per-track gain ramps and soft limiting. The render callback performs no allocation or file I/O.
- The twelve PCM files in Assets were synthesized with Tools/Score.py. No music service or sample downloads are needed. Optional regeneration in a disposable copy uses Python 3, NumPy and SciPy and **replaces** the WAV files in that copy.
- Two original watercolour plates contain eight views. 32 additional [AI-painted plates](Docs/Watercolours.md) cover the sixteen combinations of four seasons and four times of day. Sources/Almanac.swift loads these offline on demand. Existing records keep their original art. Tools/Icon.swift draws the app icon using the river panel. System fonts and symbols are used through macOS APIs.
- The app stores the selected mix, levels, language and saved records locally in `~/Library/Application Support/The Span Commons Soundscapes/collection.json`. Back up this file while the app is closed. An unreadable collection is left untouched. Closing the window ends playback. Playback never starts automatically after sleep.

## License

MIT. See [LICENSE](LICENSE). The same permission applies to the included source, documentation, generated plates, previews and original synthesized recordings to the extent The Span holds rights in them. The Span name and brand are not a grant of endorsement. Please use a distinct name and bundle identifier for redistributed forks.

[По-русски](README.ru.md)
