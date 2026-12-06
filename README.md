# MuslimSalat for Apple Watch

Follows the shared spec `../SPEC.md`.

## Status

Design approved on 6 December 2026 (below). The app is built; screen checks are partly done.

### Checked and still to do (6 December 2026)

- Unit tests pass in the watch simulator.
- Looked at on the 46 mm simulator against the approved boards: all first-run steps, Today (hero, list, list end, Friday, last five minutes, Ramadan, another city), adhan, Qibla (turning, facing, no compass), location search, every settings screen, About, and the banners (saved to, alerts off, times updated, update available, please update). 40 and 49 mm: Today, list, Qibla, Settings, Ramadan.
- Languages: prayer names, Hijri months and about twenty labels come from the website's translations (`tools/make_strings.py` writes `Shared/Localizable.xcstrings`); the rest of the text is English. Arabic and French were looked at in the simulator. In Arabic the Qibla button sits over the clock; check on a real watch.
- Not looked at: the 42 and 44 mm sizes, notification long look, permission prompts, complications and the Smart Stack (a watch face cannot be driven from the simulator tool).
- Added to the iPhone project (6 December 2026, with the owner's OK): `tools/add_to_ios.py` added the watch app and watch widgets targets and an "Embed Watch Content" phase to `apps/ios/MuslimSalat.xcodeproj`; the watch sources stay in this folder. The iPhone scheme builds the watch app and puts it inside `MuslimSalat.app/Watch` (checked with a simulator build, no signing). The change in `apps/ios` is not committed; that repository is the iOS session's.
- Needs a real watch: speaker adhan with the wrist down, Silent Mode, compass, one alert for iPhone and watch together, settings from the iPhone.

## Build, test, run

```bash
make build        # app and widgets for the watch simulator
make test         # unit tests on the Mac
make test-watch   # the same tests in the watch simulator
```

| Folder | Holds |
|---|---|
| `Core/` | `SalatCore`: parsing, time zones, alert planning, Ramadan, the day's screen model, caching, updates; tests and fixtures |
| `Watch/` | The app: model, services (notifications, adhan, location, compass, iPhone link), SwiftUI screens |
| `Widgets/` | Complications and the Smart Stack card |
| `Shared/` | Colours and fonts used by both |
| `store/` | Store text, privacy policy draft, screenshots |

Debug builds take launch arguments that put the app in a chosen state (see `Watch/App/DebugLaunch.swift`), for example `-ms.reset 1 -ms.place London -ms.now 2027-02-19T05:20:00Z`.

## Design sources

`design/*.py` draw the mockup boards (`python3 -B design/gen.py OUT_DIR`); `design/export.sh` renders them to `docs/design/` and reports anything that overflows. The Qibla board always reports "over": those are the rotated dial layers.

## Build notes

- Update check: `/api/apps.json` (SPEC §7) is not deployed yet; build against a local v5 or a fixture.
- Local mosque matching (SPEC §2): send no `method` and no `asr` unless the user picked one in Settings; show `prayer_method_name`; refetch after moving about 5 km.
- `UNNotificationSound(named:)` does not compile for watchOS (checked, watchOS 27.2 SDK): a watch alert cannot carry an adhan or chime sound.
- `imsak` equals `fajr` in most countries (`v5/internal/core/compute.go`, `ImsakMinutes`).
- `adhan.mp3` starts with about 9 s of silence.
- Fajr uses its own recording, `Watch/Resources/Audio/adhan-fajr.mp3` (4 min 2 s, with "as-salatu khayrun min an-nawm"); every other prayer uses `adhan.mp3` (SPEC §3). The watch plays it only when the app plays the adhan itself ("Play adhan", or the app on screen): a watch alert cannot carry a sound, so the Fajr alert is still a tap on the wrist. Its start (1.7 s) and the opening-phrase end (16.4 s) are in `AdhanPlayer.Track.fajr`; the Arabic line on the adhan screen is hidden for Fajr because the pauses in this recording are not mapped to words.
- Provenance of the Fajr recording (this repo only): source abodehq/Athan-MP3, "Athan Al-fajer - Malek chebae.mp3"; no licence stated; the owner confirmed the right to use it on 6 December 2026.
- No donate button or tips on the watch (SPEC §8); the iPhone app has them.
- A later re-approval gets a new dated entry under "Approved design"; never overwrite an earlier one.

## Approved design

### 6 December 2026

Approved by the owner ("Approve, build it"), including the six proposals on the first board. Design: https://claude.ai/artifact/5ULxFm2aEMomGLxMYq2RWn

#### Feature list as approved

- **Today:** next prayer as the hero with a live countdown; today's list with current, next and past; Sunrise row; Friday shows Jumu'ah; after Isha counts to tomorrow's Fajr; Gregorian and Hijri date; times in the chosen place's own time zone; always-on state.
- **Alerts:** each prayer Adhan, Chime, Vibrate only, Silent notification or Off, plus "set all"; watch default Vibrate; pre-prayer reminder off/5/10/15/20/30; Stop on every adhan alert and any tap stops a playing adhan; scheduled days ahead from saved times, topped up in the background, with a warning before they run out; optional "break through Focus" (Time Sensitive); Silent Mode always honoured.
- **Ramadan:** turns itself on and off; day counter; Hijri adjustment -2..+2; Suhoor reminder (off, 15, 30, 45, 60 min) and Imsak alert, never an adhan; Iftar is the Maghrib alert relabelled, one alert.
- **Place and method:** the watch's own location, or search by dictation, Scribble or keyboard; saved places; Method and Asr default to "Automatic: my local mosque"; Today and Settings say whose times these are; a move of more than about 5 km fetches the new place's mosque; month files cached, next month fetched early, Ramadan file when near.
- **Qibla:** the website's astrolabe dial, turn left or right, haptic when facing; bearing and distance where there is no compass or it is unsure.
- **Faces and iPhone:** circular, corner, rectangular and inline complications; Smart Stack card; works without an iPhone and takes place and settings from the iPhone app when present.
- **Updates (SPEC 7):** saved times refetched and alerts reset when the server's data changes; "Update available" once per version; "Please update" that never blocks times or alerts; notices once.

#### Decisions

| # | Question | Owner's answer |
|---|---|---|
| 1 | Adhan on the watch: a watch alert cannot carry a sound, so it taps the wrist and the adhan plays on "Play adhan", or by itself if the app is on screen | Accepted |
| 2 | Adhan length | Full adhan (silence at the start trimmed) by default; the opening phrase of about 18 s as the other choice |
| 3 | iPhone and watch both alerting | Same alert identifiers in both apps so each shows once, with an "Alerts on watch" switch; needs the iOS app to match and a test on real devices |
| 4 | Imsak equal to Fajr | "Suhoor ends at Fajr", no separate Imsak row or alert, Suhoor reminder counts from Fajr |
| 5 | Fajr recording with "as-salatu khayrun min an-nawm" | Use the one recording until a Fajr recording is supplied; keep the slot ready (not yet supplied) |
| 6 | Bundle id | `com.muslimsalat.app.watchkitapp` |

#### Boards

**Overview and feature list**

![Overview and feature list](docs/design/Main.png)

**1. First-run setup**

![First-run setup](docs/design/FirstRun.png)

**2. Today**

![Today](docs/design/Today.png)

**3. Ramadan**

![Ramadan](docs/design/Ramadan.png)

**4. Alerts and adhan**

![Alerts and adhan](docs/design/Alerts.png)

**5. Qibla**

![Qibla](docs/design/Qibla.png)

**6. Location search**

![Location search](docs/design/Search.png)

**7. Settings**

![Settings](docs/design/Settings.png)

**8. States, errors and offline**

![States, errors and offline](docs/design/States.png)

**9. Complications and Smart Stack**

![Complications and Smart Stack](docs/design/Complications.png)

**10. Complications close up**

![Complications close up](docs/design/Closeups.png)

**11. Updates**

![Updates](docs/design/Updates.png)
