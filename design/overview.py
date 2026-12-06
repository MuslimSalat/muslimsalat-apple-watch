# The first board (overview, feature list, decisions) and the canvas index. Executed by screens.py.
INK2, MUTE2, LINE2 = "#1F1D18", "#5E5A50", "#E7E2D6"


def h2(t):
    return f'<h2 style="margin: 0; font-family: {SERIF}; font-size: 24px; font-weight: 600; color: {INK2}">{t}</h2>'


def lst(items, tag="ul"):
    return (f'<{tag} style="margin: 0; padding-left: 20px; display: flex; flex-direction: column; gap: 7px; font-size: 14px; line-height: 1.5; color: {INK2}">'
            + "".join(f"<li>{i}</li>" for i in items) + f"</{tag}>")


def panel(t, inner, flex="1 1 400px"):
    return box(f"flex: {flex}; min-width: 0; background: #FFFFFF; border: 1px solid {LINE2}; border-radius: 16px; padding: 22px; box-sizing: border-box; display: flex; flex-direction: column; gap: 14px", h2(t) + inner)


features = [
    ("Today", ["Next prayer as the hero with a live countdown; today’s list with current, next and past", "Sunrise row; Friday shows Jumu’ah; after Isha counts to tomorrow’s Fajr", "Gregorian and Hijri date; times always in the chosen place’s time zone", "Always-on display state"]),
    ("Alerts", ["Per prayer: Adhan, Chime, Vibrate only, Silent notification, Off, plus “set all”", "Watch default: Vibrate. Pre-prayer reminder 5 to 30 min", "Stop on every adhan alert; any tap stops a playing adhan", "Scheduled days ahead from saved times; background top-up; warning before they run out", "Optional “break through Focus” (Time Sensitive); Silent Mode is always honoured"]),
    ("Ramadan", ["Switches itself on and off; day counter; Hijri adjustment −2 to +2", "Suhoor reminder (off, 15, 30, 45, 60 min) and Imsak alert: never adhan", "Iftar is the Maghrib alert relabelled: one alert, not two"]),
    ("Place and method", ["Watch’s own location, or search by dictation, Scribble, keyboard; saved places", "Method and Asr default to “Automatic: my local mosque”; either can be chosen instead", "Today and Settings say whose times these are; moving more than about 5 km fetches the new place’s mosque", "Offline: month files cached, next month fetched early, Ramadan file when near"]),
    ("Qibla", ["Astrolabe dial, turn left or right, haptic when facing", "Bearing and distance where there is no compass or it is unsure"]),
    ("Faces and iPhone", ["Complications: circular, corner, rectangular, inline; Smart Stack card", "Works without an iPhone; takes place and settings from the iPhone app when present"]),
    ("Updates", ["New methods and timetables arrive without an app update: saved times are refetched and alerts reset", "“Update available” once per version; “Please update” never blocks times or alerts; notices shown once"]),
]
feature_html = box("display: flex; flex-wrap: wrap; gap: 18px 28px",
                   "".join(box("flex: 1 1 360px; min-width: 0; display: flex; flex-direction: column; gap: 8px", f'<h3 style="margin: 0; font-size: 15px; font-weight: 600; color: #7A5A0C">{n}</h3>' + lst(i)) for n, i in features))

limits = [
    "<b>No adhan sound from a watch alert.</b> The watchOS 27.2 SDK marks custom notification sounds unavailable on Apple Watch, so the 30-second clip the spec describes cannot be attached. The alert taps the wrist; the adhan plays on “Play adhan”, or by itself if the app is on screen.",
    "<b>Chime and Vibrate sound the same from an alert.</b> A watch alert taps with the watch’s own tone; Silent Mode is how you get a tap with no sound. Our chime plays only while the app is on screen.",
    "<b>The adhan on the watch speaker with the wrist down is unproven</b> until tried on a real watch.",
    "<b>Alerts reach only some days ahead</b> (the system caps waiting alerts). Background refresh tops them up and a last alert asks you to open the app if it could not.",
]
decisions = [
    "<b>Adhan on the watch</b> works as described in “What a watch cannot do” (board 4). Accept?",
    "<b>Adhan length:</b> I propose the full adhan (about 3 min 20 s once the 9 seconds of silence at the start of the file are trimmed) when you ask to hear it, with its opening phrase of about 18 seconds as the other choice.",
    "<b>Both iPhone and watch alerting:</b> I propose both apps give each alert the same identifier so it shows once, with “Alerts on watch” to turn the watch off. This needs the iOS app to match, and a test on real devices.",
    "<b>Imsak = Fajr</b> (London, New York, Istanbul, Karachi…): the API sends the same time, so I show “Suhoor ends at Fajr”, with no Imsak row or alert, and count the Suhoor reminder from Fajr. Worth adding to the shared spec.",
    "<b>Fajr recording:</b> only one adhan file exists, without “as-salatu khayrun min an-nawm”. Can you provide a Fajr recording? Until then Fajr uses the same one.",
    "<b>Bundle id:</b> the iOS app’s id plus <i>.watchkitapp</i> (suggested com.muslimsalat.app.watchkitapp).",
]
nav = [
    "Today is the root. Crown scrolls: hero, then today’s list, then dates, Qibla and Settings.",
    "Top-left button on Today opens Qibla.",
    "A tapped alert opens the adhan screen (Adhan mode) or Today.",
    "Settings follow the shared order; every sub-screen has Back.",
]
W = 1280
H = 1630
head = row(Size(0, 0, 0, 0, 1), img("icon", "width: 72px; height: 72px; border-radius: 50%")
           + box("display: flex; flex-direction: column; gap: 4px",
                 f'<h1 style="margin: 0; font-family: {SERIF}; font-size: clamp(30px, 4vw, 44px); font-weight: 600; color: {INK2}">MuslimSalat for Apple Watch</h1>'
                 + box(f"font-size: 15px; color: {MUTE2}", "Designs for approval · watchOS 10 and later · 41, 45 and 49 mm · boards 1 to 11 are below")), 14)
main = box(f"max-width: 1280px; margin: 0 auto; box-sizing: border-box; padding: 40px 28px; display: flex; flex-direction: column; gap: 20px; font-family: {UI}",
           head
           + box("display: flex; flex-wrap: wrap; gap: 20px", panel("For you to decide", lst(decisions, "ol"), "1 1 520px") + panel("What a watch cannot do", lst(limits), "1 1 460px"))
           + panel("Features", feature_html, "none")
           + box("display: flex; flex-wrap: wrap; gap: 20px", panel("Moving around", lst(nav))
                 + panel("Look", lst(["Navy #10172E, gold #E8B83A, cards with soft corners; black when the wrist is down", "Fraunces for prayer names and countdown, the system font for the rest, Amiri for Arabic", "The website’s logo and astrolabe Qibla dial; no star shapes",
                                      "Mockups are drawn at 176×215, 198×242 and 205×251 pt; the newer 42 and 46 mm sizes will be checked in the simulator"]))))
write("Main.dc.html", "Overview and features", W, H, box(f"background: #FBFAF6; min-height: {H}px", box("", main)))

# canvas index: one column of boards
order = ["Main.dc.html"] + [b[0] for b in BOARDS]
titles = {b[0]: b[1] for b in BOARDS}
boards = {"Main.dc.html": {"x": 0, "y": 0, "w": W, "h": H, "title": "Overview and features", "expand": "fill"}}
y = H + 120
for path, ttl, w, h in BOARDS:
    boards[path] = {"x": 0, "y": y, "w": w, "h": h, "title": ttl}
    y += h + 120
json.dump({"v": 3, "createdOnFiles": {"v": 1, "at": "2026-12-06T01:20:00Z"}, "title": "MuslimSalat — Apple Watch designs", "launch": {"view": "canvas"},
           "pages": [], "boards": boards, "order": order, "notes": {}, "designSystems": []}, open(OUT + "/project/canvas.json", "w"), ensure_ascii=False, indent=1)
