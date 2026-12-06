# Screens and boards. Executed by gen.py (shares its helpers).

RPM = "Regent’s Park Mosque (London Central Mosque)"
JAKIM = "JAKIM Malaysia (18° with 2 min ihtiyat)"
ELM = "East London Mosque (London Unified Prayer Timetable)"


def whose(s, mosque, color=MUTED, size=10, align="center", lines=2):
    return T(s, "Times: " + mosque, size, color, 500, f"text-align: {align}; flex: none; overflow: hidden; display: -webkit-box; -webkit-box-orient: vertical; -webkit-line-clamp: {lines}")


# ---------------------------------------------------------------- first run
def f_welcome(s):
    return (top(s) + body(s, col(s,
            img("icon", f"width: {s.p(48)}; height: {s.p(48)}; align-self: center; border-radius: 50%")
            + T(s, "MuslimSalat", 21, INK, 600, "text-align: center", SERIF)
            + T(s, "Prayer times and the call to prayer, on your wrist.", 12, MUTED, 400, "text-align: center; padding: 0 6px"), 6, "flex: 1; justify-content: center")
            + btn(s, "Get started"), 4, pad=14))


def f_phone(s):
    return (top(s) + body(s, col(s,
            ic(s, "phone", 22, GOLD) + T(s, "Set up on your iPhone", 15, INK, 600, "text-align: center", SERIF)
            + T(s, "London, UK · your method and alerts", 11.5, MUTED, 400, "text-align: center"), 5, "flex: 1; align-items: center; justify-content: center")
            + btn(s, "Use iPhone settings", h=31) + btn(s, "Set up here", "grey", h=28), 4, pad=11))


def f_location(s):
    return (top(s, title(s, "Location")) + body(s, dots(s, 1) + col(s,
            T(s, "Where are you?", 17, INK, 600, "text-align: center", SERIF)
            + T(s, "Your place gives accurate prayer times.", 11.5, MUTED, 400, "text-align: center"), 4, "flex: 1; justify-content: center")
            + btn(s, "Use my location", icon="arrow") + btn(s, "Search a city", "grey", "search"), 6, pad=14))


def f_sysloc(s):
    return top(s) + body(s, col(s, T(s, "Allow “MuslimSalat” to use your location?", 12.5, INK, 600, "text-align: center")
            + T(s, "For prayer times and the Qibla.", 10.5, MUTED, 400, "text-align: center"), 3, "flex: 1; align-items: center; justify-content: center")
            + btn(s, "While Using App", "grey", h=28) + btn(s, "Allow Once", "grey", h=28) + btn(s, "Don’t Allow", "grey", h=28), 4, pad=11)


def f_found(s):
    return (top(s, title(s, "Location")) + body(s, dots(s, 1) + col(s,
            ic(s, "check", 20, GREEN, 3) + T(s, "London", 21, INK, 600, "", SERIF) + T(s, "UK", 11, MUTED)
            + whose(s, RPM, GOLD, 10, lines=3), 2, "flex: 1; align-items: center; justify-content: center")
            + btn(s, "Continue") + btn(s, "Not here? Search", "plain", h=24), 3, pad=14))


def f_alerts(s):
    return (top(s, title(s, "Alerts")) + body(s, dots(s, 2) + T(s, "How should it call you?", 13, INK, 600, "text-align: center")
            + item(s, "Vibrate", sub="Tap on the wrist", lead="vibrate", trail=None, selected=True)
            + item(s, "Adhan", sub="Tap, then listen", lead="adhan", trail=None)
            + item(s, "Chime", sub="Tap and watch tone", lead="chime", trail=None)
            + btn(s, "Continue"), 4), )[0]


def f_sysnotif(s):
    return (top(s) + body(s, col(s, ic(s, "chime", 19, "#6FB1FF")
            + T(s, "“MuslimSalat” would like to send you notifications", 12.5, INK, 600, "text-align: center")
            + T(s, "This is how prayer alerts reach you.", 10.5, MUTED, 400, "text-align: center"), 5, "flex: 1; align-items: center; justify-content: center")
            + btn(s, "Allow", "grey", h=29) + btn(s, "Don’t Allow", "grey", h=29), 4, pad=11))


def f_done(s):
    line = lambda k, v: row(s, T(s, k, 11, MUTED) + T(s, v, 11.5, INK, 600, "margin-left: auto; white-space: nowrap"), 4, f"min-height: {s.p(16)}")
    return (top(s, title(s, "All set")) + body(s,
            card(s, line("Place", "London, UK") + line("Method", "Local mosque") + line("Asr", "Local mosque") + line("Alerts", "Vibrate"), CARD, 5)
            + whose(s, RPM, GOLD) + col(s, "", 0, "flex: 1")
            + btn(s, "Done", h=29) + btn(s, "Change", "grey", h=26), 3, pad=11))


def f_nonotif(s):
    return (top(s) + body(s, col(s, ic(s, "silent", 28, RED) + T(s, "Alerts are off", 16, INK, 600, "", SERIF)
            + T(s, "Turn them on in Settings › Notifications › MuslimSalat.", 11.5, MUTED, 400, "text-align: center"), 5, "flex: 1; align-items: center; justify-content: center")
            + btn(s, "Continue without", "grey"), 5, pad=14))


grid_board("FirstRun.dc.html", "1 · First run",
    "Three steps: Welcome, Location, Alerts. Method and Asr default to your local mosque and are offered as “Change” on the summary. Location denied goes straight to search (board 6). System permission sheets are drawn roughly; the watch draws its own.",
    [("Welcome", "Step 1", f_welcome), ("From iPhone", "Shown instead when the iPhone app has settings", f_phone),
     ("Location", "Step 2", f_location), ("Permission", "System sheet", f_sysloc), ("Found", "Confirms the place", f_found),
     ("Alerts", "Step 3 · Vibrate is the watch default", f_alerts, {"scroll": 0.2}), ("Notifications", "System sheet", f_sysnotif),
     ("Summary", "Done, or change method and Asr", f_done), ("Refused", "Never blocks the app", f_nonotif)])


# ---------------------------------------------------------------- today
def home(s, city, name, at, count, frac, foot, extra="", time="1:52", label="Next prayer", namesize=21, loc=True, mosque=RPM, countsize=35):
    left = circbtn(s, "compass", "Qibla")
    place = row(s, (ic(s, "arrow", 9, MUTED) if loc else "") + T(s, city, 11, MUTED, 600, "white-space: nowrap"), 3, "justify-content: center; flex: none")
    if extra:
        label, countsize = "", 31
    return (top(s, left, time) + body(s, place + extra + col(s, hero(s, name, at, count, frac, foot, label, namesize, countsize), 3, "flex: 1; justify-content: center")
                                      + box(f"padding: 0 {s.p(11)}; flex: none", whose(s, mosque)), 2, pad=8))


def t_home(s):
    return home(s, "London", "Maghrib", "3:55 pm", "2:03:12", 0.11, "Asr now · since 1:37")


def t_list(s):
    return (top(s, title(s, "Today")) + body(s,
            prayer(s, "Fajr", "6:05", "past") + prayer(s, "Sunrise", "7:47", "past", "silent")
            + prayer(s, "Dhuhr", "11:57", "past") + prayer(s, "Asr", "1:37", "now", sub="Now")
            + prayer(s, "Maghrib", "3:55", "next", sub="in 2 h 3 min") + prayer(s, "Isha", "5:33"), 3))


def t_foot(s):
    return (top(s, title(s, "Today")) + body(s,
            prayer(s, "Isha", "5:33")
            + col(s, T(s, "Sunday 6 December", 11.5, INK, 600, "text-align: center") + T(s, "26 Jumada al-Akhirah 1448", 11, MUTED, 400, "text-align: center")
                  + whose(s, RPM), 2, "padding: 3px 0")
            + btn(s, "Qibla 119°", "grey", "compass", 30) + btn(s, "Settings", "grey", "gear", 30), 4))


def t_friday(s):
    return home(s, "London", "Jumu’ah", "11:59 am", "1:29:00", 0.64, "Friday · Fajr was 6:11", time="10:30")


def t_night(s):
    return home(s, "London", "Fajr", "6:06 am", "8:26:00", 0.34, "Isha now · tomorrow’s Fajr", time="9:40")


def t_far(s):
    return home(s, "Makkah", "Maghrib", "5:38 pm", "0:46:00", 0.69, "Makkah time is 4:52 pm", loc=False, mosque="Umm Al-Qura University, Makkah")


def t_soon(s):
    return home(s, "London", "Maghrib", "3:55 pm", "4:59", 0.96, "Almost time", time="3:50")


def t_manual(s):
    return home(s, "London", "Maghrib", "3:56 pm", "2:04:00", 0.11, "Asr now · since 1:36", mosque=ELM)


def t_aod(s):
    return (top(s, "", "1:52", dim=True) + body(s, col(s,
            T(s, "Maghrib", 22, "#C99F36", 600, "text-align: center", SERIF) + T(s, "3:55 pm", 30, "#D9D7D0", 600, "text-align: center", SERIF)
            + T(s, "in 2 h 3 min", 12, DIM, 500, "text-align: center") + box(f"padding: {s.p(6)} {s.p(24)} 0", bar(s, 0.11, "#7A6428", "#20233A", 3)), 3, "flex: 1; justify-content: center")))


grid_board("Today.dc.html", "2 · Today",
    "The app opens here: the next prayer is the hero with a live countdown. Turn the Digital Crown for today’s list. The current prayer is gold, past ones are dimmed, the next one is outlined. The foot of the screen says whose times these are; a very long name is cut short there and shown in full at the end of the list and in Settings. Sample: London, Sunday 6 December 2026.",
    [("Next prayer", "Top-left button opens Qibla", t_home), ("Today’s list", "Icon = how that prayer alerts", t_list, {"scroll": 0.35}),
     ("List end", "Both dates, method, Qibla, Settings", t_foot, {"scroll": 1}), ("Friday", "Dhuhr is Jumu’ah", t_friday),
     ("After Isha", "Counts to tomorrow", t_night), ("Another city", "Times in that city’s own zone", t_far),
     ("Last 5 minutes", "Countdown in min:sec", t_soon), ("Chosen method", "Names the one you picked", t_manual), ("Wrist down", "Always-on: dim, no seconds", t_aod, {"bg": "#000000"})])


# ---------------------------------------------------------------- Ramadan
def r_day(s):
    return home(s, "Kuala Lumpur", "Iftar — Maghrib", "7:30 pm", "1:42:00", 0.38, "Asr now", banner(s, "Ramadan 12"), "5:48", "", 16, mosque=JAKIM)


def r_pre(s):
    return home(s, "Kuala Lumpur", "Imsak", "6:08 am", "48:00", 0.55, "Stop eating soon · Fajr 6:18", banner(s, "Ramadan 12"), "5:20", mosque=JAKIM)


def r_after(s):
    return home(s, "Kuala Lumpur", "Fajr", "6:18 am", "7:00", 0.3, "Fajr ends suhoor", banner(s, "Ramadan 12"), "6:11", mosque=JAKIM)


def r_list1(s):
    return (top(s, title(s, "Ramadan 12"), "5:20") + body(s,
            prayer(s, "Suhoor", "5:38", "", "chime", "30 min to Imsak")
            + prayer(s, "Imsak", "6:08", "next", "chime", "Stop eating soon")
            + prayer(s, "Fajr", "6:18", "", "vibrate", "Ends suhoor")
            + prayer(s, "Sunrise", "7:25", "", "silent") + prayer(s, "Dhuhr", "1:29"), 3))


def r_list2(s):
    return (top(s, title(s, "Ramadan 12"), "5:48") + body(s,
            prayer(s, "Dhuhr", "1:29", "past") + prayer(s, "Asr", "4:47", "now", sub="Now")
            + prayer(s, "Iftar — Maghrib", "7:30", "next", "", "One alert") + prayer(s, "Isha", "8:40")
            + T(s, "Friday 19 February", 10.5, MUTED, 400, "text-align: center; padding-top: 3px"), 3))


def r_london(s):
    return (top(s, title(s, "Ramadan 12"), "4:30") + body(s,
            prayer(s, "Suhoor", "4:57", "next", "chime", "30 min to Fajr")
            + prayer(s, "Fajr", "5:27", "", "vibrate", "Suhoor ends at Fajr")
            + prayer(s, "Sunrise", "7:04", "", "silent") + prayer(s, "Dhuhr", "12:19") + prayer(s, "Asr", "2:53"), 3))


def r_aod(s):
    return (top(s, "", "5:48", dim=True) + body(s, col(s,
            T(s, "Ramadan 12", 11, "#C99F36", 600, "text-align: center") + T(s, "Iftar — Maghrib", 17, "#C99F36", 600, "text-align: center", SERIF)
            + T(s, "7:30 pm", 30, "#D9D7D0", 600, "text-align: center", SERIF) + T(s, "in 1 h 42 min", 12, DIM, 500, "text-align: center"), 3, "flex: 1; justify-content: center")))


grid_board("Ramadan.dc.html", "3 · Ramadan mode",
    "Turns on and off by itself from the Hijri date (with your −2…+2 day adjustment). Suhoor and Imsak only remind, never adhan. Iftar is the Maghrib alert, relabelled, so it fires once. Where Imsak equals Fajr (London and many others) there is no Imsak row. Samples: 19 February 2027.",
    [("Fasting day", "Iftar is the hero after Asr", r_day), ("Before Imsak", "Both times shown", r_pre), ("Imsak passed", "Fajr is the end of suhoor", r_after),
     ("List, morning", "Kuala Lumpur: Imsak 10 min early", r_list1, {"scroll": 0.2}), ("List, afternoon", "Iftar — Maghrib: one row", r_list2, {"scroll": 0.6}),
     ("Imsak = Fajr", "London: one row, no double alert", r_london, {"scroll": 0.2}), ("Wrist down", "Always-on", r_aod, {"bg": "#000000"})])


# ---------------------------------------------------------------- alerts
def appicon(s, size=34):
    return img("icon", f"width: {s.p(size)}; height: {s.p(size)}; border-radius: 50%; flex: none")


def a_short(s):
    return (top(s) + body(s, col(s, appicon(s, 62) + T(s, "Maghrib", 22, INK, 600, "", SERIF)
            + T(s, "MuslimSalat", 11.5, GOLD, 600), 8, "flex: 1; align-items: center; justify-content: center")))


def notif(s, head, text, buttons, time="3:55", sub=""):
    c = card(s, row(s, appicon(s, 17) + T(s, "MuslimSalat", 10, MUTED, 600), 5)
             + T(s, head, 15, GOLD, 600, "padding-top: 3px", SERIF) + T(s, text, 11.5, INK)
             + (T(s, sub, 10, MUTED, 400, "padding-top: 2px") if sub else ""), CARD, 7)
    b = "".join(btn(s, l, k, i, 29) for l, k, i in buttons)
    return top(s, "", time) + body(s, c + b, 4)


def a_adhan_long(s):
    return notif(s, "Maghrib · 3:55", "Time for Maghrib in London.", [("Play adhan", "gold", "play"), ("Stop", "grey", "stop")])


def a_vib_long(s):
    return notif(s, "Isha · 5:33", "Time for Isha in London.", [("Stop", "grey", "stop")], "5:33")


def playing(s, name, arabic, at, frac, elapsed, time="3:55"):
    return (top(s, "", time) + body(s, col(s,
            row(s, ic(s, "adhan", 12, GOLD) + T(s, "Adhan · " + at, 11, MUTED, 600), 4, "justify-content: center")
            + T(s, name, 21, GOLD, 600, "text-align: center", SERIF)
            + box(f"font-family: {ARABIC}; direction: rtl; text-align: center; font-size: {s.p(19)}; line-height: 1.5; color: {INK}; font-weight: 700", arabic), 2, "flex: 1; justify-content: center")
            + box(f"padding: 0 {s.p(14)}", bar(s, frac)) + T(s, elapsed, 10, MUTED, 400, "text-align: center")
            + btn(s, "Stop", "red", "stop", 36), 4, pad=11))


def a_play(s):
    return playing(s, "Maghrib", "اللَّهُ أَكْبَرُ اللَّهُ أَكْبَرُ", "3:55", 0.07, "0:15 of 3:21 · tap anywhere to stop")


def a_fajr(s):
    return playing(s, "Fajr", "حَيَّ عَلَى الْفَلَاحِ", "6:05", 0.55, "1:50 of 3:21 · tap anywhere to stop", "6:07")


def a_after(s):
    return home(s, "London", "Isha", "5:33 pm", "1:37:30", 0.01, "Maghrib now", banner(s, "Adhan stopped", "check", GREEN, "#17362A"), "3:55")


def a_suhoor(s):
    return notif(s, "Suhoor reminder", "30 minutes until Imsak (6:08). Fajr is 6:18.", [("Dismiss", "grey", "x")], "5:38")


def a_imsak(s):
    return notif(s, "Imsak · 6:08", "Stop eating soon. Fajr (6:18) ends suhoor.", [("Dismiss", "grey", "x")], "6:08")


def a_iftar(s):
    return notif(s, "Iftar — Maghrib", "7:30 · time to break the fast.", [("Play adhan", "gold", "play"), ("Stop", "grey", "stop")], "7:30")


def a_pre(s):
    return notif(s, "Isha in 15 min", "Isha is at 5:33 pm.", [("Dismiss", "grey", "x")], "5:18")


def a_sun(s):
    return notif(s, "Sunrise · 7:47", "The time for Fajr has ended.", [("Dismiss", "grey", "x")], "7:47")


def a_jum(s):
    return notif(s, "Jumu’ah · 11:59", "Time for the Friday prayer in London.", [("Play adhan", "gold", "play"), ("Stop", "grey", "stop")], "11:59")


def a_runout(s):
    return notif(s, "Keep your alerts", "Open MuslimSalat once. Alerts are set only until tomorrow.", [("Open", "gold", None)], "7:00")


grid_board("Alerts.dc.html", "4 · Alerts and adhan",
    "A watch limit shapes this: watchOS gives apps no custom notification sound, so the adhan cannot sound from the notification itself. The wrist is tapped on time; the adhan plays when you tap “Play adhan”, or by itself if the app is on screen at prayer time.",
    [("Wrist raise", "Short look", a_short), ("Adhan mode", "Long look", a_adhan_long, {"scroll": 0}), ("Vibrate mode", "The default: tap and Stop", a_vib_long),
     ("Adhan playing", "Crown changes volume", a_play), ("Fajr adhan", "Needs a Fajr recording (overview)", a_fajr), ("Stopped", "Back to Today", a_after),
     ("Suhoor", "Chime only, never adhan", a_suhoor), ("Imsak", "Ramadan", a_imsak, {"scroll": 0}), ("Iftar", "Replaces Maghrib, fires once", a_iftar, {"scroll": 0}),
     ("Before prayer", "Gentle, off unless set", a_pre), ("Sunrise", "Silent, off unless set", a_sun), ("Friday", "Jumu’ah", a_jum, {"scroll": 0}), ("Running out", "If refresh could not run", a_runout)])


# ---------------------------------------------------------------- Qibla
def dial(s, size, heading, qibla=118.99):
    full = "position: absolute; left: 0; top: 0; width: 100%; height: 100%"
    inner = (box(f"{full}; transform: rotate({-heading:.1f}deg)",
                 img("throne", full) + img("body", full) + box(f"{full}; transform: rotate({qibla:.1f}deg)", img("kaaba", full)))
             + box(f"{full}; transform: rotate({40 - heading:.1f}deg)", img("rete", full))
             + box(f"{full}; transform: rotate({qibla - heading:.1f}deg)", img("needle", full)) + img("hub", full))
    return f'<div data-art="1" style="position: relative; width: {s.p(size)}; height: {s.p(size)}; align-self: center; flex: none">{inner}</div>'


def qibla(s, heading, text, color=INK, hint="", time="1:52", glow=False, size=122):
    ring = f"border-radius: 50%; box-shadow: 0 0 {s.p(22)} {s.p(3)} rgba(155,211,170,.55);" if glow else ""
    d = box(f"align-self: center; {ring}", dial(s, size, heading))
    return (top(s, circbtn(s, "back", "Back") + title(s, "Qibla"), time) + body(s,
            col(s, d, 0, "flex: 1; justify-content: center; margin-top: -6px") + T(s, text, 15, color, 600, "text-align: center", SERIF)
            + T(s, hint, 10.5, MUTED, 400, "text-align: center"), 2))


def q_right(s):
    return qibla(s, 95, "Turn right 24°", GOLD, "119° from north")


def q_left(s):
    return qibla(s, 160, "Turn left 41°", GOLD, "119° from north")


def q_on(s):
    return qibla(s, 119, "Facing the Qibla", GREEN, "A tap confirms it", glow=True)


def q_cal(s):
    return (top(s, circbtn(s, "back", "Back") + title(s, "Qibla")) + body(s, col(s,
            ic(s, "warn", 30, GOLD) + T(s, "Compass unsure", 16, INK, 600, "", SERIF)
            + T(s, "Move away from metal and magnets, then turn your wrist in a figure eight.", 11.5, MUTED, 400, "text-align: center"), 6, "flex: 1; align-items: center; justify-content: center")
            + btn(s, "Show the bearing", "grey"), 4, pad=14))


def q_static(s):
    return qibla(s, 0, "119° from north", INK, "4,794 km to Makkah · no compass", size=118)


def q_info(s):
    return (top(s, circbtn(s, "back", "Back") + title(s, "Qibla")) + body(s,
            item(s, "119° from north", sub="Clockwise, true north", lead="compass", trail=None)
            + item(s, "4,794 km", sub="To the Kaaba, Makkah", lead="arrow", trail=None)
            + item(s, "From London", sub="Your chosen place", trail=None)
            + T(s, "Hold the watch flat for a steady needle.", 10.5, MUTED, 400, "text-align: center; padding-top: 3px"), 4))


def q_none(s):
    return (top(s, circbtn(s, "back", "Back") + title(s, "Qibla")) + body(s, col(s,
            ic(s, "compass", 30, GOLD) + T(s, "Choose a place", 16, INK, 600, "", SERIF)
            + T(s, "The Qibla direction depends on where you are.", 11.5, MUTED, 400, "text-align: center"), 6, "flex: 1; align-items: center; justify-content: center")
            + btn(s, "Search a city", icon="search"), 4, pad=14))


grid_board("Qibla.dc.html", "5 · Qibla",
    "The website’s astrolabe dial. With a compass (the watch’s heading) the dial turns with you and says which way to turn, with a haptic when you face it. Without one it stays north-up and gives the bearing and distance.",
    [("Turn right", "Live compass", q_right), ("Turn left", "Live compass", q_left), ("Facing", "Within 3°", q_on), ("Low accuracy", "Calibration", q_cal),
     ("No compass", "Static dial", q_static), ("Details", "Turn the crown", q_info, {"scroll": 1}), ("No place yet", "", q_none)])


# ---------------------------------------------------------------- location search
def field(s, value="", placeholder="City or town"):
    shown = value or placeholder
    return card(s, row(s, ic(s, "search", 13, GOLD) + box("flex: 1; min-width: 0", T(s, shown, 13, INK if value else MUTED, 500)) + ic(s, "mic", 13, GOLD) + ic(s, "pen", 12, GOLD), 6, f"min-height: {s.p(20)}"), CARD2, 7)


def l_root(s):
    return (top(s, circbtn(s, "back", "Back") + title(s, "Location")) + body(s,
            switch(s, "Automatic", True, "Follows your watch")
            + btn(s, "Search city", "grey", "search", 31)
            + T(s, "Saved places", 11, MUTED, 600, "padding: 3px 4px 0")
            + item(s, "London", sub="UK · current", selected=True, trail=None)
            + item(s, "Makkah", sub="Mecca Region, Saudi Arabia", trail=None), 4))


def l_empty(s):
    return (top(s, circbtn(s, "back", "Back") + title(s, "Search")) + body(s, field(s)
            + col(s, T(s, "Speak, scribble or type the name of a city.", 11.5, MUTED, 400, "text-align: center")
                  + T(s, "Location is off, so search sets your place.", 10.5, DIM, 400, "text-align: center"), 5, "flex: 1; justify-content: center; padding: 0 6px"), 6))


def l_dict(s):
    wave = "".join(box(f"width: {s.p(4)}; height: {s.p(h)}; border-radius: 9px; background: {GOLD}") for h in (8, 18, 30, 14, 36, 22, 40, 18, 28, 10, 16))
    return (top(s, circbtn(s, "x", "Cancel", INK)) + body(s, col(s, row(s, wave, 3.5, "justify-content: center") + T(s, "Springfield, Illinois", 15, INK, 500, "text-align: center"), 12, "flex: 1; justify-content: center")
            + btn(s, "Done"), 4, pad=14))


def l_scribble(s):
    pad = box(f"flex: 1; border-radius: {s.p(18)}; border: 1px dashed #56608C; background: #151D3B; display: flex; align-items: center; justify-content: center",
              box(f"font-family: 'Snell Roundhand', cursive; font-size: {s.p(38)}; color: {INK}", "Lon"))
    keys = row(s, T(s, "Scribble", 10.5, GOLD, 600) + T(s, "space · delete", 10.5, MUTED), 8, "justify-content: space-between; padding: 0 6px")
    return (top(s, circbtn(s, "x", "Cancel", INK)) + body(s, T(s, "Lon", 15, INK, 600, "padding-left: 6px") + pad + keys + btn(s, "Done", h=29), 4, pad=11))


def l_loading(s):
    ring = box(f"width: {s.p(30)}; height: {s.p(30)}; border-radius: 50%; border: {s.p(3.5)} solid {CARD2}; border-top-color: {GOLD}; box-sizing: border-box")
    return (top(s, circbtn(s, "back", "Back") + title(s, "Search")) + body(s, field(s, "Springfield")
            + col(s, ring + T(s, "Looking…", 11.5, MUTED), 8, "flex: 1; align-items: center; justify-content: center"), 6))


def l_result(s):
    return (top(s, circbtn(s, "back", "Back") + title(s, "Is this it?")) + body(s,
            card(s, T(s, "Springfield", 18, INK, 600, "", SERIF) + T(s, "MO, USA", 12, GOLD, 600)
                 + whose(s, "ISNA / Fiqh Council of North America (15°)", MUTED, 10.5, "left"), CARD, 9)
            + col(s, "", 0, "flex: 1") + btn(s, "Use this place") + btn(s, "Search again", "grey", h=29), 4, pad=10))


def l_missing(s):
    return (top(s, circbtn(s, "back", "Back") + title(s, "Search")) + body(s, field(s, "Sprngfld")
            + col(s, ic(s, "search", 24, MUTED) + T(s, "No place found", 15, INK, 600, "", SERIF)
                  + T(s, "Try another spelling, or add the country.", 11, MUTED, 400, "text-align: center"), 4, "flex: 1; align-items: center; justify-content: center"), 6))


def l_offline(s):
    return (top(s, circbtn(s, "back", "Back") + title(s, "Search")) + body(s, col(s,
            ic(s, "nowifi", 28, GOLD) + T(s, "No connection", 15, INK, 600, "", SERIF)
            + T(s, "Search needs the internet. Saved places still work.", 11, MUTED, 400, "text-align: center"), 5, "flex: 1; align-items: center; justify-content: center")
            + btn(s, "Saved places", "grey"), 4, pad=14))


grid_board("Search.dc.html", "6 · Location and search",
    "Automatic uses the watch’s own location. Search uses the watch’s text input (dictation, Scribble or keyboard). The API returns one best match, so the watch shows city, state and country to confirm before using it.",
    [("Location", "Automatic and saved places", l_root, {"scroll": 0}), ("Search", "Also where a refused location lands", l_empty), ("Dictate", "System input", l_dict),
     ("Scribble", "System input", l_scribble), ("Looking", "", l_loading), ("Confirm", "city, state, country", l_result), ("Not found", "", l_missing), ("Offline", "", l_offline)])


# ---------------------------------------------------------------- settings
def page(s, name, inner, time="1:52"):
    return top(s, circbtn(s, "back", "Back") + title(s, name), time) + body(s, inner, 4)


def s_root1(s):
    return page(s, "Settings", card(s, whose(s, RPM, GOLD, 10.5, lines=3), GOLDSOFT, 6) + item(s, "Location", sub="London · automatic", lead="arrow")
                + item(s, "Method", sub="My local mosque", lead="compass") + item(s, "Asr", sub="My local mosque", lead="sunrise") + item(s, "Alerts", sub="Vibrate", lead="vibrate"))


def s_root2(s):
    return page(s, "Settings", item(s, "Alerts", sub="Vibrate", lead="vibrate") + item(s, "Ramadan", sub="Suhoor 30 min", lead="moon")
                + item(s, "Display", sub="Time: like watch", lead="gear") + item(s, "iPhone", sub="Synced 1:40 pm", lead="phone") + item(s, "About", sub="Version 1.0 · privacy", lead="warn"))


def s_method(s):
    return page(s, "Method", item(s, "Automatic", sub="My local mosque", selected=True, trail=None) + whose(s, RPM)
                + item(s, "East London Mosque", sub="Verified", trail=None) + item(s, "Birmingham Central", sub="Verified", trail=None)
                + item(s, "Egyptian General Authority", trail=None))


def s_replace(s):
    return (top(s, circbtn(s, "x", "Cancel", INK)) + body(s, col(s,
            T(s, "Use East London Mosque?", 14, INK, 600, "text-align: center", SERIF)
            + T(s, "It replaces your local mosque’s timetable.", 11, MUTED, 400, "text-align: center"), 5, "flex: 1; justify-content: center")
            + btn(s, "Keep Automatic", h=31) + btn(s, "Use it", "grey", h=29), 4, pad=12))


def s_method_set(s):
    return page(s, "Method", item(s, "Automatic", sub="My local mosque", trail=None) + item(s, "East London Mosque", sub="Chosen by you", selected=True, trail=None)
                + T(s, "Replaces your local mosque’s timetable.", 10.5, GOLD, 500, "text-align: center; padding: 2px 4px")
                + item(s, "Birmingham Central", sub="Verified", trail=None))


def s_asr(s):
    return page(s, "Asr", item(s, "Automatic", sub="As my local mosque", selected=True, trail=None) + item(s, "Standard", sub="Shafi’i, Maliki, Hanbali", trail=None)
                + item(s, "Hanafi", sub="Later Asr", trail=None) + T(s, "Today at your mosque: 1:37", 10.5, MUTED, 400, "text-align: center; padding-top: 4px"))


def s_asr_set(s):
    return page(s, "Asr", item(s, "Automatic", sub="As my local mosque", trail=None) + item(s, "Hanafi", sub="Chosen by you", selected=True, trail=None)
                + T(s, "Replaces your local mosque’s Asr.", 10.5, GOLD, 500, "text-align: center; padding: 2px 4px")
                + item(s, "Standard", sub="Shafi’i, Maliki, Hanbali", trail=None))


def s_alerts1(s):
    return page(s, "Alerts", item(s, "Set all prayers", lead="check") + item(s, "Fajr", "Adhan", lead="adhan") + item(s, "Sunrise", "Off", lead="off")
                + item(s, "Dhuhr", "Vibrate", lead="vibrate") + item(s, "Asr", "Vibrate", lead="vibrate") + item(s, "Maghrib", "Adhan", lead="adhan"))


def s_alerts2(s):
    return page(s, "Alerts", item(s, "Isha", "Chime", lead="chime") + item(s, "Remind before", "Off") + switch(s, "Alerts on watch", True, "Off = iPhone only")
                + switch(s, "Break through Focus", False, "Time Sensitive") + item(s, "Adhan length", "Full") + item(s, "Test alert", sub="In 5 seconds"))


def s_alerts3(s):
    return page(s, "Alerts", btn(s, "Test alert", "grey", "chime", 30)
                + card(s, T(s, "Set until Wed 16 Dec", 12, GREEN, 600) + T(s, "Topped up in the background. Works offline.", 10.5, MUTED), "#17362A", 8)
                + card(s, T(s, "A watch alert cannot play the adhan by itself. Tap it to listen. Silent Mode keeps taps quiet.", 10.5, MUTED), CARD, 8))


def s_mode(s):
    return page(s, "Fajr", item(s, "Adhan", sub="Tap, then listen", lead="adhan", selected=True, trail=None) + item(s, "Chime", sub="Tap and watch tone", lead="chime", trail=None)
                + item(s, "Vibrate only", sub="Tap", lead="vibrate", trail=None) + item(s, "Silent notification", sub="No tap, no sound", lead="silent", trail=None)
                + item(s, "Off", lead="off", trail=None))


def s_remind(s):
    return page(s, "Reminder", item(s, "Off", selected=True, trail=None) + item(s, "5 minutes", trail=None) + item(s, "10 minutes", trail=None)
                + item(s, "15 minutes", trail=None) + item(s, "20 minutes", trail=None) + item(s, "30 minutes", trail=None))


def stepper(s, label, value, note=""):
    mk = lambda n, l: (f'<button aria-label="{l}" style="width: {s.p(32)}; height: {s.p(32)}; border: 0; border-radius: 50%; background: {CARD2}; color: {GOLD}; font-size: {s.p(18)}; padding: 0">{n}</button>')
    return card(s, T(s, label, 11.5, MUTED, 600, "text-align: center") + row(s, mk("−", "Less") + T(s, value, 17, INK, 600, "flex: 1; text-align: center; white-space: nowrap", SERIF) + mk("+", "More"), 6, "padding-top: 4px")
                + (T(s, note, 10, MUTED, 400, "text-align: center; padding-top: 3px") if note else ""), CARD, 7)


def s_ramadan(s):
    return page(s, "Ramadan", stepper(s, "Suhoor reminder", "30 min", "before Imsak") + switch(s, "Imsak alert", True) + stepper(s, "Hijri adjustment", "0 days"))


def s_hijri(s):
    return page(s, "Ramadan", stepper(s, "Hijri adjustment", "−1 day", "Today: 25 Jumada al-Akhirah")
                + T(s, "Ramadan starts by local moon sighting, which can differ by a day or two.", 10.5, MUTED, 400, "text-align: center; padding: 4px 3px"))


def s_display(s):
    return page(s, "Display", T(s, "Time format", 11, MUTED, 600, "padding-left: 4px") + item(s, "Like the watch", selected=True, trail=None)
                + item(s, "12-hour", sub="3:55 pm", trail=None) + item(s, "24-hour", sub="15:55", trail=None))


def s_phone(s):
    return page(s, "iPhone", switch(s, "Use iPhone settings", True, "Place, method, Asr, alerts")
                + card(s, T(s, "Received 1:40 pm", 12, GREEN, 600) + T(s, "Changing a setting here switches this off.", 10.5, MUTED), "#17362A", 8)
                + T(s, "The watch works on its own too, without the iPhone.", 10.5, MUTED, 400, "text-align: center; padding-top: 4px"))


def s_about(s):
    return page(s, "About", col(s, appicon(s, 34) + T(s, "MuslimSalat 1.0", 13, INK, 600), 4, "align-items: center")
                + card(s, T(s, "Your place or location is sent to muslimsalat.com to get times. No account, no ads, no tracking.", 10.5, MUTED), CARD, 8)
                + T(s, "muslimsalat.com/privacy", 10.5, GOLD, 600, "text-align: center"))


grid_board("Settings.dc.html", "7 · Settings",
    "The shared order: Location, Method, Asr, Alerts, Ramadan, Display, General. Theme, adhan volume and launch at login are hidden because the watch cannot offer them; language follows the watch.",
    [("Settings", "Location: board 6", s_root1, {"scroll": 0}), ("Settings, end", "", s_root2, {"scroll": 1}), ("Method", "Local mosque by default", s_method, {"scroll": 0}), ("Choosing one", "Short note first", s_replace), ("Method chosen", "Automatic one tap away", s_method_set, {"scroll": 0}),
     ("Asr", "Local mosque by default", s_asr, {"scroll": 0}), ("Asr chosen", "", s_asr_set, {"scroll": 0}), ("Alerts", "Each prayer on its own", s_alerts1, {"scroll": 0}), ("Alerts, middle", "", s_alerts2, {"scroll": 0.6}),
     ("Alerts, end", "Honest about limits", s_alerts3, {"scroll": 1}), ("One prayer", "Five modes", s_mode, {"scroll": 0}), ("Before prayer", "", s_remind, {"scroll": 0}),
     ("Ramadan", "", s_ramadan, {"scroll": 0}), ("Hijri date", "−2 to +2", s_hijri), ("Display", "", s_display, {"scroll": 0}), ("iPhone", "Companion sync", s_phone, {"scroll": 0}), ("About", "", s_about)])


# ---------------------------------------------------------------- errors and offline
def x_loading(s):
    ring = box(f"width: {s.p(34)}; height: {s.p(34)}; border-radius: 50%; border: {s.p(4)} solid {CARD2}; border-top-color: {GOLD}; box-sizing: border-box")
    return top(s) + body(s, col(s, ring + T(s, "Getting times…", 13, INK, 600) + T(s, "London", 11, MUTED), 7, "flex: 1; align-items: center; justify-content: center"))


def x_cached(s):
    return home(s, "London", "Maghrib", "3:55 pm", "2:03:12", 0.11, "Alerts still set", banner(s, "Saved to 31 Jan", "nowifi", INK, CARD2))


def x_nocache(s):
    return top(s) + body(s, col(s, ic(s, "nowifi", 30, GOLD) + T(s, "Can’t get times", 16, INK, 600, "", SERIF)
            + T(s, "Connect once so the watch can download them.", 11.5, MUTED, 400, "text-align: center"), 6, "flex: 1; align-items: center; justify-content: center")
            + btn(s, "Try again") + btn(s, "Change place", "plain", h=22), 3, pad=14)


def x_server(s):
    return top(s) + body(s, col(s, ic(s, "warn", 30, RED) + T(s, "Something went wrong", 15, INK, 600, "text-align: center", SERIF)
            + T(s, "muslimsalat.com did not answer. Saved times are kept.", 11.5, MUTED, 400, "text-align: center"), 6, "flex: 1; align-items: center; justify-content: center")
            + btn(s, "Try again"), 4, pad=14)


def x_notif(s):
    return home(s, "London", "Maghrib", "3:55 pm", "2:03:12", 0.11, "Tap the banner to fix", banner(s, "Alerts are off", "silent", RED, "#3A1F2A"))


def x_runout(s):
    return home(s, "London", "Maghrib", "3:55 pm", "2:03:12", 0.11, "Connect to extend", banner(s, "Alerts end tomorrow", "warn"))


def x_lastloc(s):
    return home(s, "London", "Maghrib", "3:55 pm", "2:03:12", 0.11, "Location is off", banner(s, "Using last place", "arrow", INK, CARD2), loc=False)


def x_zone(s):
    return home(s, "Dubai", "Isha", "6:51 pm", "0:19:00", 0.76, "Maghrib now", banner(s, "Times updated", "check", GREEN, "#17362A"), "6:32", mosque="IACAD Dubai")


def x_moved(s):
    return home(s, "Manchester", "Asr", "2:04 pm", "0:12:00", 0.9, "Dhuhr now", banner(s, "New place · updated", "check", GREEN, "#17362A"), mosque="Manchester Central Mosque")


grid_board("States.dc.html", "8 · Offline, errors and warnings",
    "Alerts are always scheduled from saved times, never fetched at prayer time. A banner on Today says what is wrong and opens the fix.",
    [("First load", "", x_loading), ("Offline", "Saved times in use", x_cached), ("Nothing saved", "", x_nocache), ("Server error", "", x_server),
     ("Notifications off", "", x_notif), ("Running out", "", x_runout), ("Location off", "", x_lastloc), ("New city", "Moved over 5 km: its own mosque", x_moved), ("New time zone", "Times and mosque refetched", x_zone)])


# ---------------------------------------------------------------- complications and Smart Stack
def arc(cx, cy, r, a0, a1):
    pt = lambda a: (cx + r * math.sin(math.radians(a)), cy - r * math.cos(math.radians(a)))
    x0, y0 = pt(a0)
    x1, y1 = pt(a1)
    return f"M{x0:.2f} {y0:.2f}A{r} {r} 0 {1 if (a1 - a0) % 360 > 180 else 0} 1 {x1:.2f} {y1:.2f}"


def circular(size, head, big, frac, color=GOLD, bg="#1B1D24"):
    return (f'<svg width="{size}" height="{size}" viewBox="0 0 50 50" role="img" aria-label="{head} {big}"><circle cx="25" cy="25" r="25" fill="{bg}"/>'
            f'<path d="{arc(25, 25, 21, 210, 150)}" fill="none" stroke="#454955" stroke-width="4.5" stroke-linecap="round"/>'
            f'<path d="{arc(25, 25, 21, 210, 210 + 300 * frac)}" fill="none" stroke="{color}" stroke-width="4.5" stroke-linecap="round"/>'
            f'<text x="25" y="21" text-anchor="middle" font-size="8.5" font-weight="700" fill="{color}" font-family="{UI}">{head}</text>'
            f'<text x="25" y="33" text-anchor="middle" font-size="11.5" font-weight="700" fill="#FFFFFF" font-family="{UI}">{big}</text></svg>')


def rect(w, line1, line2, line3, frac=None, color=GOLD, bg="#14161D"):
    inner = (box(f"font-size: {w * 0.082:.1f}px; font-weight: 700; color: {color}; white-space: nowrap", line1)
             + box(f"font-size: {w * 0.105:.1f}px; font-weight: 700; color: #FFFFFF; white-space: nowrap", line2)
             + box(f"font-size: {w * 0.07:.1f}px; color: #C3C7D2; white-space: nowrap", line3))
    if frac is not None:
        inner += box(f"height: 4px; border-radius: 9px; background: #3E4250; margin-top: 3px; overflow: hidden", box(f"height: 100%; width: {int(frac * 100)}%; background: {color}"))
    return box(f"width: {w:.0f}px; box-sizing: border-box; padding: 6px 9px; border-radius: 12px; background: {bg}; font-family: {UI}", inner)


def corner(size, label, value, frac, color=GOLD, uid="c"):
    return (f'<svg width="{size}" height="{size}" viewBox="0 0 60 60" role="img" aria-label="{label} {value}">'
            f'<path id="{uid}" d="M9 56A47 47 0 0 1 56 9" fill="none"/>'
            f'<text font-size="9.5" font-weight="700" fill="{color}" font-family="{UI}"><textPath href="#{uid}" startOffset="50%" text-anchor="middle">{label}</textPath></text>'
            f'<path d="M21 56A35 35 0 0 1 56 21" fill="none" stroke="#454955" stroke-width="4" stroke-linecap="round"/>'
            f'<path d="M21 56A35 35 0 0 1 56 21" fill="none" stroke="{color}" stroke-width="4" stroke-linecap="round" pathLength="100" stroke-dasharray="{frac * 100:.0f} 100"/>'
            f'<text x="43" y="48" text-anchor="middle" font-size="12" font-weight="700" fill="#FFFFFF" font-family="{UI}">{value}</text></svg>')


def at(x, y, inner):
    return box(f"position: absolute; left: {x:.1f}px; top: {y:.1f}px", inner)


def placeholder(size):
    return box(f"width: {size}px; height: {size}px; border-radius: 50%; border: 3px solid #2C2F39; box-sizing: border-box")


def face_corner(s):
    k, w, h = s.k, s.w, s.h
    c = 62 * k
    hands = (f'<svg width="{w}" height="{h}" viewBox="0 0 {w} {h}" aria-hidden="true">'
             + "".join(f'<line x1="{w / 2 + 62 * k * math.sin(math.radians(i * 30)):.1f}" y1="{h / 2 - 62 * k * math.cos(math.radians(i * 30)):.1f}" x2="{w / 2 + 56 * k * math.sin(math.radians(i * 30)):.1f}" y2="{h / 2 - 56 * k * math.cos(math.radians(i * 30)):.1f}" stroke="#7D818E" stroke-width="2"/>' for i in range(12))
             + f'<line x1="{w / 2}" y1="{h / 2}" x2="{w / 2 + 30 * k:.1f}" y2="{h / 2 - 18 * k:.1f}" stroke="#FFFFFF" stroke-width="5" stroke-linecap="round"/>'
             + f'<line x1="{w / 2}" y1="{h / 2}" x2="{w / 2 - 42 * k:.1f}" y2="{h / 2 + 31 * k:.1f}" stroke="#FFFFFF" stroke-width="3" stroke-linecap="round"/>'
             + f'<circle cx="{w / 2}" cy="{h / 2}" r="4" fill="{GOLD}"/></svg>')
    flip = lambda inner, t: box(f"transform: {t}", inner)
    tl = corner(c, "MAGHRIB", "3:55", 0.11, uid=f"a{s.mm}")
    return (hands + at(5 * k, 5 * k, tl)
            + at(w - 36 * k, 14 * k, placeholder(20 * k)) + at(14 * k, h - 36 * k, placeholder(20 * k)) + at(w - 36 * k, h - 36 * k, placeholder(20 * k))
            + at(w / 2 - 22 * k, h / 2 + 12 * k, circular(44 * k, "Maghrib", "2:03", 0.11)))


def face_modular(s, ramadan=False):
    k, w, h = s.k, s.w, s.h
    colr = GOLD
    inline = "Iftar — Maghrib 7:30" if ramadan else "Maghrib 3:55 pm"
    now = "5:48" if ramadan else "1:52"
    r = (rect(w - 22 * k, "RAMADAN 12 · IFTAR", "Maghrib 7:30 pm", "in 1:42:00", 0.38) if ramadan
         else rect(w - 22 * k, "NEXT PRAYER", "Maghrib 3:55 pm", "in 2:03:12", 0.11))
    c1 = circular(43 * k, "Iftar", "7:30", 0.38) if ramadan else circular(43 * k, "Maghrib", "3:55", 0.11)
    return (box(f"padding: {15 * k:.0f}px {11 * k:.0f}px 0; display: flex; flex-direction: column; align-items: center; gap: {6 * k:.0f}px",
                box(f"font-size: {12 * k:.1f}px; font-weight: 700; color: {colr}; white-space: nowrap", inline)
                + box(f"font-size: {50 * k:.0f}px; font-weight: 600; line-height: 1; color: #FFFFFF; letter-spacing: -1px", now)
                + r + box(f"display: flex; gap: {12 * k:.0f}px; align-items: center", placeholder(40 * k) + c1 + placeholder(40 * k))))


def face_tint(s):
    k, w, h = s.k, s.w, s.h
    t = "#9BD3AA"
    return (at(5 * k, 5 * k, corner(62 * k, "ISHA", "5:33", 0.5, t, f"t{s.mm}")) + at(w - 52 * k, 9 * k, circular(43 * k, "Fajr", "6:05", 0.7, t))
            + box(f"position: absolute; left: 0; right: 0; top: {70 * k:.0f}px; text-align: center; font-size: {52 * k:.0f}px; font-weight: 600; color: {t}", "4:12")
            + at(11 * k, h - 74 * k, rect(w - 22 * k, "NEXT PRAYER", "Isha 5:33 pm", "in 1:21:00", 0.2, t)))


def face(fn, **kw):
    return lambda s: fn(s, **kw) if kw else fn(s)


def ss_card(s, line1, line2, line3, frac, times, current):
    cells = "".join(box("display: flex; flex-direction: column; align-items: center; gap: 1px",
                        T(s, n, 8.5, GOLD if i == current else "#C3C7D2", 700) + T(s, v, 9.5, GOLD if i == current else INK, 700)) for i, (n, v) in enumerate(times))
    return box(f"background: {CARD}; border-radius: {s.p(18)}; padding: {s.p(8)} {s.p(10)}; display: flex; flex-direction: column; gap: {s.p(3)}",
               row(s, T(s, line1, 10, GOLD, 700) + T(s, line3, 10, MUTED, 500, "margin-left: auto; font-variant-numeric: tabular-nums"), 4)
               + T(s, line2, 16, INK, 600, "white-space: nowrap", SERIF) + bar(s, frac, h=3) + row(s, cells, 0, "justify-content: space-between; padding-top: 2px"))


def ghost(s, text):
    return box(f"background: #1A1C23; border-radius: {s.p(18)}; padding: {s.p(10)}; height: {s.p(34)}; flex: none", T(s, text, 10.5, "#8F93A0"))


LONDON = [("Fajr", "6:05"), ("Dhuhr", "11:57"), ("Asr", "1:37"), ("Magh", "3:55"), ("Isha", "5:33")]


def stack(s, c, time="1:52"):
    return top(s, "", time) + body(s, c + ghost(s, "Another widget") + ghost(s, "Another widget"), 5)


def ss_day(s):
    return stack(s, ss_card(s, "NEXT PRAYER", "Maghrib 3:55 pm", "2:03:12", 0.11, LONDON, 3))


def ss_ram(s):
    return stack(s, ss_card(s, "RAMADAN 12", "Iftar 7:30 pm", "1:42:00", 0.38, [("Fajr", "6:18"), ("Dhuhr", "1:29"), ("Asr", "4:47"), ("Iftar", "7:30"), ("Isha", "8:40")], 3), "5:48")


def ss_pre(s):
    return stack(s, ss_card(s, "IMSAK 6:08", "Fajr ends 6:18", "48:00", 0.55, [("Fajr", "6:18"), ("Dhuhr", "1:29"), ("Asr", "4:47"), ("Iftar", "7:30"), ("Isha", "8:40")], 0), "5:20")


def ss_lower(s):
    return top(s, "", "10:10") + body(s, ghost(s, "Another widget") + ss_card(s, "NEXT PRAYER", "Dhuhr 11:57 am", "1:47:00", 0.55, LONDON, 1) + ghost(s, "Another widget"), 5)


BLACK = {"bg": "#000000"}
grid_board("Complications.dc.html", "9 · Watch face complications and Smart Stack",
    "Four WidgetKit sizes: circular, corner, rectangular, inline. Gold on full-colour faces, the face’s own tint otherwise. They tick from saved times without opening the app. The Smart Stack card rises about half an hour before each prayer.",
    [("Corner + circular", "Analog face", face_corner, BLACK), ("Inline, rectangular, circular", "Modular face", face_modular, BLACK),
     ("Ramadan", "Iftar countdown", face(face_modular, ramadan=True), BLACK), ("Tinted face", "One-colour rendering", face_tint, BLACK),
     ("Smart Stack", "On top near prayer time", ss_day, {**BLACK, "scroll": 0}), ("Stack, Ramadan", "Iftar", ss_ram, {**BLACK, "scroll": 0}),
     ("Stack, before dawn", "Imsak, then Fajr", ss_pre, {**BLACK, "scroll": 0}), ("Stack, between", "Sits lower", ss_lower, {**BLACK, "scroll": 0.3})])


# close-up of the complication types
def swatch(name, note, inner):
    return box("display: flex; flex-direction: column; align-items: center; gap: 12px; width: 300px",
               box("width: 300px; height: 190px; border-radius: 22px; background: #000000; display: flex; align-items: center; justify-content: center", inner)
               + box("font-size: 15px; font-weight: 600; color: #1F1D18", name) + box("font-size: 13px; color: #5E5A50; text-align: center; line-height: 1.45", note))


closeups = [
    swatch("Circular · time", "Ring fills from the current prayer to the next.", circular(130, "Maghrib", "3:55", 0.11)),
    swatch("Circular · countdown", "Option in the face editor.", circular(130, "Maghrib", "2:03", 0.11)),
    swatch("Corner", "Time inside, name on the curve.", corner(150, "MAGHRIB", "3:55", 0.4, uid="big")),
    swatch("Rectangular", "Name, time, live countdown.", rect(250, "NEXT PRAYER", "Maghrib 3:55 pm", "in 2:03:12", 0.11)),
    swatch("Rectangular · Ramadan", "Becomes Iftar; before dawn, Imsak and Fajr.", rect(250, "RAMADAN 12 · IFTAR", "Maghrib 7:30 pm", "in 1:42:00", 0.38)),
    swatch("Inline", "One line along the top of a face.", box(f"font-family: {UI}; font-size: 22px; font-weight: 700; color: {GOLD}", "Maghrib 3:55 pm")),
]
cw, ch = 24 * 2 + 3 * 300 + 2 * 24, 640
write("Closeups.dc.html", "10 · Complications close up", cw, ch,
      box(f"width: {cw}px; height: {ch}px; box-sizing: border-box; padding: 32px 24px; background: #FBFAF6; font-family: {UI}; display: flex; flex-direction: column; gap: 24px",
          f'<h1 style="margin: 0; font-family: {SERIF}; font-size: 40px; font-weight: 600; color: #1F1D18">10 · Complications close up</h1>'
          + box("display: flex; flex-wrap: wrap; gap: 24px", "".join(closeups))))
BOARDS.append(("Closeups.dc.html", "10 · Complications close up", cw, ch))

# ---------------------------------------------------------------- updates and notices (SPEC section 7)
def upd_banner(s, text, color=INK, bg=CARD2, close=False, icon="update"):
    x = (f'<button aria-label="Dismiss" style="display: flex; border: 0; padding: 0 0 0 {s.p(3)}; background: transparent">{ic(s, "x", 10, color, 2.6)}</button>') if close else ""
    return row(s, ic(s, icon, 11, color) + T(s, text, 11, color, 600, "white-space: nowrap") + x, 4,
               f"justify-content: center; background: {bg}; border-radius: 99px; padding: {s.p(3)} {s.p(8)}; flex: none; align-self: center")


def u_avail(s):
    return home(s, "London", "Maghrib", "3:55 pm", "2:03:12", 0.11, "Asr now · since 1:37", upd_banner(s, "Update available", close=True))


def u_sheet(s):
    return (top(s, circbtn(s, "x", "Close", INK)) + body(s, col(s,
            T(s, "Update available", 15, INK, 600, "text-align: center", SERIF) + T(s, "Version 1.1.0", 11, GOLD, 600, "text-align: center")
            + T(s, "Adds a new method for your area.", 11, INK, 400, "text-align: center")
            + T(s, "Update on your iPhone, or in the App Store here.", 10.5, MUTED, 400, "text-align: center"), 4, "flex: 1; justify-content: center")
            + btn(s, "Not now", "grey", h=31), 4, pad=13))


def u_must(s):
    return home(s, "London", "Maghrib", "3:55 pm", "2:03:12", 0.11, "Alerts still on", upd_banner(s, "Please update", "#1A1400", GOLD, icon="warn"))


def u_must_sheet(s):
    return (top(s, circbtn(s, "x", "Close", INK)) + body(s, col(s,
            T(s, "Please update", 16, GOLD, 600, "text-align: center", SERIF)
            + T(s, "Fixes an alert timing fault.", 11, INK, 400, "text-align: center")
            + T(s, "Update on your iPhone, or in the App Store here. Times and alerts keep working.", 10.5, MUTED, 400, "text-align: center"), 5, "flex: 1; justify-content: center")
            + btn(s, "Continue", h=31), 4, pad=13))


def u_notice(s):
    return (top(s, title(s, "Notice")) + body(s,
            card(s, T(s, "Times for your city now follow the local mosque timetable.", 11.5, INK) + T(s, "muslimsalat.com/news", 10.5, GOLD, 600, "padding-top: 4px"), CARD, 8)
            + col(s, "", 0, "flex: 1") + btn(s, "OK", h=31), 4, pad=11))


def u_ramadan(s):
    return (top(s, circbtn(s, "compass", "Qibla"), "5:48") + body(s,
            upd_banner(s, "Please update", "#1A1400", GOLD, icon="warn") + banner(s, "Ramadan 12")
            + col(s, hero(s, "Iftar — Maghrib", "7:30 pm", "1:42:00", 0.38, "Kuala Lumpur", "", 16, 29), 2, "flex: 1; justify-content: center") + box(f"padding: 0 {s.p(11)}; flex: none", whose(s, JAKIM)), 2, pad=8))


def u_about(s):
    return page(s, "About", card(s, row(s, appicon(s, 24) + T(s, "MuslimSalat 1.0.0", 12.5, INK, 600), 6), CARD, 7)
                + item(s, "Update", sub="1.1.0 is available", lead="update")
                + card(s, T(s, "Your place or location is sent to muslimsalat.com to get times. No account, no ads, no tracking.", 10.5, MUTED), CARD, 8))


grid_board("Updates.dc.html", "11 · Updates and notices",
    "The watch checks muslimsalat.com at launch and daily. A change to methods or timetables needs no screen: saved times are refetched and alerts reset silently. A newer version shows a dismissible banner once; a version below the minimum asks on every launch but never blocks times or alerts; a notice shows once. Offline, nothing is shown. A warning about alerts (board 8) outranks these banners. Message and notice texts are samples.",
    [("Update available", "Dismiss with ×, once per version", u_avail), ("Update details", "Tapping the banner", u_sheet),
     ("Please update", "Every launch, below the minimum", u_must), ("Why", "Never blocks the app", u_must_sheet),
     ("In Ramadan", "Both banners; city moves down", u_ramadan), ("Notice", "Once per notice", u_notice), ("About", "Stays after dismissing", u_about, {"scroll": 0})])

exec(open(os.path.join(os.path.dirname(os.path.abspath(__file__)), "overview.py")).read())
