# MuslimSalat for Apple Watch

Prayer times, adhan and Qibla on your wrist. The watch app works without an iPhone, keeps a month of times offline and uses your local mosque's timetable by default.

Part of [MuslimSalat](https://muslimsalat.com). Built with Swift and SwiftUI. It ships inside the [iPhone app](https://github.com/MuslimSalat/muslimsalat-ios) and also runs on its own.

**[Download on the App Store](https://apps.apple.com/app/id6843680017)**

| | | |
|:-:|:-:|:-:|
| <img src="store/screenshots/1-next-prayer.png" width="200" alt="Next prayer countdown"> | <img src="store/screenshots/2-today.png" width="200" alt="Today's times"> | <img src="store/screenshots/3-ramadan.png" width="200" alt="Ramadan"> |
| <img src="store/screenshots/4-adhan.png" width="200" alt="Adhan playing"> | <img src="store/screenshots/5-qibla.png" width="200" alt="Qibla"> | <img src="store/screenshots/6-alerts.png" width="200" alt="Alerts"> |

## Features

- **Next prayer** with a live countdown, today's times, Jumu'ah on Fridays, the Hijri date and an always-on view
- **Alerts** for each prayer: adhan, chime, vibrate, silent or off (vibrate by default), plus an optional reminder before the prayer and an option to break through Focus
- **Adhan** played on the watch speaker, with its own recording for Fajr
- **Ramadan mode** that switches on by itself: Suhoor reminder, Imsak and Iftar
- **Local mosque times** by default, or any calculation method and Asr setting you choose
- **Place** from the watch's own location, or search by dictation, Scribble or keyboard, with saved places
- **Qibla** with the astrolabe dial and a haptic when you face the Kaaba, or bearing and distance when there is no compass
- **Complications** (circular, corner, rectangular, inline) and a Smart Stack card
- **Works offline**, with no account, ads or tracking. Prayer names and Hijri months in 38 languages

## Getting started

### Requirements

- A Mac with Xcode 16 or later
- A watchOS 10 or later simulator or watch
- The Makefile uses the "Apple Watch Series 12 (46mm)" simulator. Pass `SIM="<simulator name>"` to use another one

### Build and run

```bash
git clone https://github.com/MuslimSalat/muslimsalat-apple-watch.git
cd muslimsalat-apple-watch
make build
```

Or open `MuslimSalatWatch.xcodeproj` in Xcode and run the `MuslimSalatWatch` scheme on a watch simulator.

Signing is automatic and no team is set, so the simulator needs nothing more. To run on a real watch, pick your own team under Signing & Capabilities. You will probably need to change the bundle identifiers (`com.muslimsalat.app.watchkitapp…`) and the App Group (`group.com.muslimsalat.app`) to ones your team can register.

Debug builds take launch arguments that put the app in a chosen state, for example `-ms.reset 1 -ms.place London -ms.now 2027-02-19T05:20:00Z`. The full list is in `Watch/App/DebugLaunch.swift`.

### Run the tests

```bash
make test         # SalatCore unit tests on your Mac
make test-watch   # the same tests in the watch simulator
```

Release builds are made by the maintainers, as part of the iPhone app. The iPhone project expects this repo checked out next to it in a folder named `apple-watch` (see the [iPhone app's README](https://github.com/MuslimSalat/muslimsalat-ios)). `tools/add_to_ios.py` is the script that first added the watch targets to that project.

## Project structure

```
Core/      SalatCore Swift package: parsing, time zones, alert planning, Ramadan, the day's
           screen model, caching, updates (with unit tests and fixtures)
Watch/     The app: model, services (alerts, adhan, location, compass, iPhone link), SwiftUI screens
Widgets/   Complications and the Smart Stack card
Shared/    Colours, fonts and translations used by the app and widgets
design/    Sources for the design boards in docs/design
store/     Store text, privacy policy draft and screenshots
tools/     Helper scripts for translations and the iPhone project
```

## How it works

Prayer times come from the [MuslimSalat](https://muslimsalat.com) API. The app fetches the month (and the next one near month end), caches it, and schedules alerts days ahead from the cache. watchOS keeps at most 64 waiting notifications, so the app tops them up in the background and warns before they run out.

A few rules worth knowing before you change anything:

- **Local mosque first.** Don't send a `method` or `asr` value unless the user picked one. Without them, the API uses the local mosque's own timetable, and the app shows its name ("Times: Regent's Park Mosque"). Times are fetched again after a move of about 5 km.
- **Times are local to the place**, not the watch's time zone.
- **The API key** in `Core/Sources/SalatCore/Config.swift` identifies this app. It isn't a secret. If you publish your own build, please ask for your own key at info@muslimsalat.com.
- **API quirks** (handled in `Core/Sources/SalatCore/APIResponse.swift` and `Dates.swift`): dates come unpadded (`2026-12-6`), times look like `6:05 am`, values change between numbers and strings, and an unknown place returns `status_valid: 0`. In most countries `imsak` equals `fajr`, so the app shows one row and one alert.
- **A watch alert can't carry a custom sound** (`UNNotificationSound(named:)` isn't available on watchOS). Alerts are a tap on the wrist, and the adhan plays when the app is on screen or the user taps "Play adhan". The lead-in silence of each recording is skipped in `AdhanPlayer.Track`.
- **Alert identifiers** (`ms.<day>.<prayer>`) match the iPhone app's, so an alert that reaches both shows only once.
- **The iPhone link** (`Watch/Services/PhoneLink.swift`) takes the place and settings from the iPhone app when they arrive. The watch never depends on it.
- **Translations** in `Shared/Localizable.xcstrings` come from the website's own translations (`tools/make_strings.py`). Only prayer names, Hijri months and about twenty labels are translated; the rest is English.

## Contributing

Contributions are welcome: bug reports, fixes and new features.

1. Open an issue first for anything bigger than a small fix, so we can agree on the approach.
2. Keep pull requests focused on one change.
3. Run `make test` before you push, and check the change on a small (40 or 41 mm) and a large (46 or 49 mm) watch simulator.

The watch has no tips or donate button. Those live in the iPhone app.

## Design

The original design boards are in [`docs/design`](docs/design). To regenerate them, run `make designs` (needs Google Chrome). It reports any board that overflows; the Qibla board always does, because of its rotated dial layers.

<details>
<summary>Show the design boards</summary>

| | |
|:-:|:-:|
| Overview<br><img src="docs/design/Main.png" width="380"> | First run<br><img src="docs/design/FirstRun.png" width="380"> |
| Today<br><img src="docs/design/Today.png" width="380"> | Ramadan<br><img src="docs/design/Ramadan.png" width="380"> |
| Alerts and adhan<br><img src="docs/design/Alerts.png" width="380"> | Qibla<br><img src="docs/design/Qibla.png" width="380"> |
| Location search<br><img src="docs/design/Search.png" width="380"> | Settings<br><img src="docs/design/Settings.png" width="380"> |
| Errors and offline<br><img src="docs/design/States.png" width="380"> | Complications and Smart Stack<br><img src="docs/design/Complications.png" width="380"> |
| Complications close up<br><img src="docs/design/Closeups.png" width="380"> | Updates<br><img src="docs/design/Updates.png" width="380"> |

</details>

## MuslimSalat apps

[Android](https://github.com/MuslimSalat/muslimsalat-android) · [iPhone and iPad](https://github.com/MuslimSalat/muslimsalat-ios) · **Apple Watch** · [Wear OS](https://github.com/MuslimSalat/muslimsalat-wear-os) · [Mac](https://github.com/MuslimSalat/muslimsalat-macos) · [Windows](https://github.com/MuslimSalat/muslimsalat-windows) · [ChromeOS](https://github.com/MuslimSalat/muslimsalat-chromeos) · [Vision Pro](https://github.com/MuslimSalat/muslimsalat-vision-pro) · [Meta Quest](https://github.com/MuslimSalat/muslimsalat-quest) · [Meta glasses](https://github.com/MuslimSalat/muslimsalat-meta-glasses) · [WordPress](https://github.com/MuslimSalat/muslimsalat-wordpress)

## License

The code is licensed under [Apache 2.0](LICENSE). The fonts (Amiri Quran, Fraunces) are under the SIL Open Font License, see [`AmiriQuran-OFL.txt`](Shared/Fonts/AmiriQuran-OFL.txt) and [`Fraunces-OFL.txt`](Shared/Fonts/Fraunces-OFL.txt). The adhan recordings aren't covered by the Apache license.

The MuslimSalat name and logo aren't covered by the license either. Please use a different name for your own builds.
