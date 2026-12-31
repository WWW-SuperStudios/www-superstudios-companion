# WWW SuperStudios Companion

A free, native Mac utility that tucks a player, a calendar and a handful of small tools into the space around the camera. Hover to open it. Move away and it folds back up. Works on displays without a notch, too.

<img src="Docs/home.png" width="536" alt="Example player and day planner in the expanded black and gold panel">

No Companion account, pairing, purchase or background server. SwiftUI and AppKit, with no third-party package dependencies. [MIT licensed](LICENSE). Fork it and make it yours, under your own name and mark: see [Name and mark](#name-and-mark).

## Build and open

Use macOS 14 or later with Xcode 16 or newer and a Swift 6 toolchain. From a terminal on your Mac, run

```sh
git clone https://github.com/WWW-SuperStudios/www-superstudios-companion.git
cd www-superstudios-companion
make app
open ".build/WWW SuperStudios Companion.app"
```

This builds for your Mac and signs the app locally. Use the app bundle for permission prompts. The raw Swift executable lacks the bundle's privacy descriptions. The build has no Developer ID signature or Apple notarization. You can copy the bundle to Applications. macOS may request permissions again after a rebuild.

Look at the top center of the built-in display. The compact panel adds about 32 points on each side of the camera area. On a display without a cutout, it sits just below the menu bar. Open by hovering or clicking. Right-click the top strip for **Keep open**, **Unpin** or **Quit**. The trident takes you home. The gear opens settings. There is no Dock icon.

### If you built Interfusion Companion

This is the same app under a new name. Quit the old one first (right-click its top strip, then **Quit**), pull, run `make app` and open the new bundle. Then delete `Interfusion Companion.app` where you kept it.

There is nothing to move: the app saves no settings. It keeps its identifier, so macOS treats it as the same app. macOS may ask for Calendar, Camera or Automation once more, as after any rebuild.

## What works

| Tool | How to use it |
| --- | --- |
| Local player | Click the folder or cover. Pick one audio file that macOS can decode, such as an MP3, WAV or M4A. Play, pause, drag to seek, or jump 15 seconds. The player reads embedded titles, artists and artwork when available. |
| Spotify | Open the Spotify desktop app, select a track, then choose **Connect Spotify** and allow Automation. Play, pause, seek and skip tracks. Click the green waveform again to disconnect. Your Spotify account and its playback restrictions still apply. Browser playback is unsupported. |
| Synced lines | Use the speech bubble to open a UTF-8 LRC file up to 2 MB. A same-name file beside local audio loads automatically. Click a line to seek. Sync is per line. Changing tracks clears the lines. |
| Calendar | Browse days without a permission prompt. **Connect Calendar** reads events for the selected day. macOS calls this full access. Companion never edits events. |
| Weather | Choose one of 15 cities for current conditions and the next five hours in Celsius. Choose again to refresh. Forecasts use the city's local time. |
| Timer | Drag the dial or use the minute controls to choose 1–99 minutes. Start, pause or reset. The visual alert works while Companion is running. |
| Stopwatch | Switch from Timer to Stopwatch. Mark splits while running. The last three laps appear beside the clock. **Start mirror** requests a local camera preview. Close it or leave the panel to stop it. |
| File shelf | Drop files onto the panel or use **+**. Drag them out, share them with the system share sheet, or right-click a file to remove its reference. The shelf keeps paths in memory. Moving or deleting the originals can break references. |
| System activity | Click the battery ring or pulse icon for CPU, active + wired + compressed memory, power, home volume space and traffic. Samples update about every two seconds while open. Network totals include non-loopback interfaces and can double-count VPN traffic. The graph scale tops out at 10 MB/s. No per-process attribution. |
| Compact alerts | Timer completion and power-source changes appear briefly on the panel. There is no sound, Notification Center access or system overlay replacement. |

<img src="Docs/lyrics3.png" width="536" alt="The synced lines view with original sample text">
<img src="Docs/activity.png" width="536" alt="CPU view with illustrative readings">

### Bring your own files

For `Morning.m4a`, put a file named `Morning.lrc` beside it. For example,

```text
[00:00.00]Ready
[00:05.50]First cue
[00:12.00]Next cue
```

No songs or lyric downloads are included. The artwork examples use invented text, track metadata, events, forecasts, files and readings. A fresh launch starts without those examples.

**Agents** shows a local import, with no provider login. Select Codex or Claude Code and import one or more UTF-8 JSON Lines files under 50 MB each. Each import replaces that provider's snapshot. You can also use this small format in a file named `usage.jsonl`

```json
{"day":"2026-06-24","tokens":12400}
{"day":"2026-06-25","tokens":18100}
```

Codex session imports use `token_count` events with `last_token_usage.total_tokens` and show a five-hour limit snapshot when present. Claude Code imports count input, output, cache creation and cache reads once per message ID when available. Dates follow the first ten characters of the recorded timestamp. The chart covers the last 15 recorded days. Totals are estimates. Overlapping exports, repeated usage records and provider format changes can affect them. Use the provider for current limits and billing.

### Data and permissions

- Companion keeps the shelf, current sources, timers and imported totals in memory for this session. It has no telemetry. Only select session files you trust. They can contain private conversation text. Parsing happens locally.
- Weather sends the selected city's coordinates to [Open-Meteo](https://open-meteo.com/), with [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/) attribution. No device location request. Check service terms before commercial use.
- Spotify control uses Apple Events with the running desktop app. Cover images may load from Spotify's image CDN. Polling continues while connected. Disconnect through the gear or the waveform.
- Camera access is for the optional mirror only. There is no recording, microphone access or camera upload. Calendar, Camera and Automation permissions can be managed in System Settings under Privacy & Security.

## Reproduce the pictures

To export the same SwiftUI views offscreen with example data, pass a new or empty directory to the bundled executable. This path opens no panel and connects to no services.

```sh
".build/WWW SuperStudios Companion.app/Contents/MacOS/SuperStudiosCompanion" --artwork .build/pictures
```

The images illustrate the interface. The initial build was compiled, locally signed and rendered on Apple silicon. Interactive behavior, device permissions and live service connections still need hands-on verification.

## Name and mark

The code is under the [MIT licence](LICENSE). The WWW SuperStudios name and the trident are reserved. You may say that your version is based on this one. Please give it its own name and mark if you publish it, and do not suggest that we made or endorse it.
