# MuslimSalat for Apple Watch

Follows the shared spec `../SPEC.md`. **Status: design waiting for approval; no app code yet.**

- Design canvas: https://claude.ai/artifact/5ULxFm2aEMomGLxMYq2RWn
- Updates (SPEC §7) are drawn on board 11; the server side (`/api/apps.json`) is not deployed yet, so build against a local v5 or a fixture.
- Design sources: `design/` (`python3 design/gen.py OUT_DIR` redraws the boards).

## Local mosque matching (SPEC §2)
Send no `method` and no `asr` unless the user picked one in Settings; show `prayer_method_name`; refetch after moving about 5 km.

## Watch facts that shape the app
- `UNNotificationSound(named:)` does not compile for watchOS (checked, watchOS 27.2 SDK): a watch alert cannot carry an adhan or chime sound.
- `imsak` equals `fajr` in most countries (`v5/internal/core/compute.go`, `ImsakMinutes`).
- `adhan.mp3` starts with about 9 s of silence.
