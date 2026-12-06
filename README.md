# MuslimSalat for Apple Watch

Follows the shared spec `../SPEC.md`.

## Status

Design approved on 6 December 2026 (below). Building the app.

## Design sources

`design/*.py` draw the mockup boards (`python3 -B design/gen.py OUT_DIR`); `design/export.sh` renders them to `docs/design/` and reports anything that overflows. The Qibla board always reports "over": those are the rotated dial layers.

## Build notes

- Update check: `/api/apps.json` (SPEC §7) is not deployed yet; build against a local v5 or a fixture.
- Local mosque matching (SPEC §2): send no `method` and no `asr` unless the user picked one in Settings; show `prayer_method_name`; refetch after moving about 5 km.
- `UNNotificationSound(named:)` does not compile for watchOS (checked, watchOS 27.2 SDK): a watch alert cannot carry an adhan or chime sound.
- `imsak` equals `fajr` in most countries (`v5/internal/core/compute.go`, `ImsakMinutes`).
- `adhan.mp3` starts with about 9 s of silence.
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
