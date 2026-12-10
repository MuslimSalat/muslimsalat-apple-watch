#!/usr/bin/env python3
"""Draws the Apple Watch design boards (static .dc.html files for the design canvas).

    python3 design/gen.py OUT_DIR

OUT_DIR/project/ gets the canvas files; OUT_DIR/preview/ gets plain pages for a local check.
Sample times: muslimsalat.com API, London and Kuala Lumpur (fetched 6 Dec 2026)."""
import json, math, os, re, sys

OUT = sys.argv[1]
# The website's static art (not in this repo). Set MS_WEB_STATIC to point elsewhere.
V5 = os.environ.get("MS_WEB_STATIC", os.path.normpath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "..", "v5", "internal", "web", "static")))

BLOB = {
    "icon": ("/_blob/10f63265e5c46a40eb1b57265e696a18", V5 + "/icon-512.png"),
    "throne": ("/_blob/66b1b45239a56b1537d8e2c502d5804e", V5 + "/qibla/throne.webp"),
    "body": ("/_blob/8c8adddbb772c715244f0a09fc8453ff", V5 + "/qibla/body.webp"),
    "rete": ("/_blob/1bd0c8eca3750c98a202fc96549aae28", V5 + "/qibla/rete.webp"),
    "needle": ("/_blob/24ae89cb84f7548858048ce3bf05db5c", V5 + "/qibla/needle.webp"),
    "hub": ("/_blob/7ae431c869296ff2a4da4449a939806a", V5 + "/qibla/hub.webp"),
    "kaaba": ("/_blob/5d82987905d30df00047090af14ee7cc", V5 + "/qibla/kaaba.webp"),
}


def img(key, style, alt=""):
    return f'<img src="{BLOB[key][0]}" alt="{alt}" style="{style}">'


NAVY, CARD, CARD2, LINE = "#10172E", "#1C2547", "#27325C", "#35406E"
INK, MUTED, DIM, GOLD, GOLDSOFT, GREEN, RED = "#F3F1EA", "#B7BED2", "#8891B0", "#E8B83A", "#33301F", "#9BD3AA", "#FF8C7C"
UI = "-apple-system, BlinkMacSystemFont, 'Inter', sans-serif"
SERIF = "'Fraunces', Georgia, serif"
ARABIC = "'Amiri', serif"


class Size:
    def __init__(self, mm, w, h, r, k):
        self.mm, self.w, self.h, self.r, self.k = mm, w, h, r, k

    def n(self, v):
        return round(v * self.k, 1)

    def p(self, v):
        return f"{self.n(v)}px"


SIZES = [Size(41, 176, 215, 40, 1.0), Size(45, 198, 242, 46, 1.1), Size(49, 205, 251, 52, 1.14)]


# ---------- small pieces ----------
def box(style, inner=""):
    return f'<div style="{style}">{inner}</div>'


def T(s, text, size=13, color=INK, weight=400, extra="", font=None):
    fam = f"font-family: {font};" if font else ""
    return box(f"font-size: {s.p(size)}; line-height: 1.22; color: {color}; font-weight: {weight}; {fam} {extra}", text)


def col(s, inner, gap=5, extra=""):
    return box(f"display: flex; flex-direction: column; gap: {s.p(gap)}; {extra}", inner)


def row(s, inner, gap=5, extra=""):
    return box(f"display: flex; align-items: center; gap: {s.p(gap)}; {extra}", inner)


PATHS = {
    "gear": '<circle cx="12" cy="12" r="3.2"/><path d="M12 3v3M12 18v3M3 12h3M18 12h3M5.6 5.6l2.1 2.1M16.3 16.3l2.1 2.1M18.4 5.6l-2.1 2.1M7.7 16.3l-2.1 2.1"/>',
    "compass": '<circle cx="12" cy="12" r="9"/><path d="M12 6.5l3 5.500h-6z" fill="currentColor"/><path d="M12 17.500l-3-5.500h6z"/>',
    "arrow": '<path d="M20 4L4 11l7 2 2 7z" fill="currentColor"/>',
    "search": '<circle cx="11" cy="11" r="6.500"/><path d="M16 16l4.500 4.500"/>',
    "mic": '<rect x="9" y="3" width="6" height="11" rx="3"/><path d="M5.500 11a6.500 6.500 0 0 0 13 0M12 17.500V21"/>',
    "pen": '<path d="M4 20l1-4L16 5l3 3L8 19z"/>',
    "vibrate": '<rect x="8" y="5" width="8" height="14" rx="2.500"/><path d="M4.500 8.500v7M1.800 10.500v3M19.500 8.500v7M22.200 10.500v3"/>',
    "adhan": '<path d="M4 9.500h3.500L13 5v14l-5.500-4.500H4z"/><path d="M16.500 8.500a5 5 0 0 1 0 7M19.500 6a8.500 8.500 0 0 1 0 12"/>',
    "chime": '<path d="M6 17V11a6 6 0 0 1 12 0v6l1.500 1.500h-15z"/><path d="M10 21h4"/>',
    "silent": '<path d="M6 17V11a6 6 0 0 1 9.500-4.900M18 11v6l1.500 1.500h-13M10 21h4M4 4l16 16"/>',
    "off": '<circle cx="12" cy="12" r="8"/><path d="M6.500 6.500l11 11"/>',
    "check": '<path d="M5 12.500l4.500 4.500L19 7.500"/>',
    "next": '<path d="M9 5l7 7-7 7"/>',
    "back": '<path d="M15 5l-7 7 7 7"/>',
    "x": '<path d="M6 6l12 12M18 6L6 18"/>',
    "nowifi": '<path d="M3 9a14 14 0 0 1 18 0M6.500 12.800a9 9 0 0 1 11 0M10 16.500a4 4 0 0 1 4 0M4 3l16 18"/>',
    "warn": '<path d="M12 4l9 16H3z"/><path d="M12 10v4.500M12 17.300v.2"/>',
    "moon": '<path d="M19 15.500A8.500 8.500 0 0 1 8.500 5 8.500 8.500 0 1 0 19 15.500z" fill="currentColor"/>',
    "sunrise": '<path d="M3 18h18M7 18a5 5 0 0 1 10 0M12 5v5M9.500 7.500L12 5l2.500 2.500"/>',
    "update": '<path d="M12 4v11M7.500 10.500L12 15l4.500-4.500M5 20h14"/>',
    "phone": '<rect x="7" y="2.500" width="10" height="19" rx="2.500"/><path d="M11 18.500h2"/>',
    "stop": '<rect x="6" y="6" width="12" height="12" rx="2" fill="currentColor"/>',
    "play": '<path d="M7 5l12 7-12 7z" fill="currentColor"/>',
}


def ic(s, name, size=14, color=INK, sw=2):
    return (f'<svg width="{s.n(size)}" height="{s.n(size)}" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="{sw}" '
            f'stroke-linecap="round" stroke-linejoin="round" aria-hidden="true" style="color: {color}; flex: none">{PATHS[name]}</svg>')


def circbtn(s, name, label, color=GOLD, bg=CARD2):
    return (f'<button aria-label="{label}" style="width: {s.p(27)}; height: {s.p(27)}; flex: none; border: 0; padding: 0; border-radius: 50%; background: {bg}; '
            f'display: flex; align-items: center; justify-content: center">{ic(s, name, 15, color)}</button>')


def top(s, left="", time="1:52", dim=False):
    t = box(f"font-size: {s.p(13.5)}; font-weight: 600; color: {MUTED if dim else INK}; margin-left: auto", time)
    return box(f"display: flex; align-items: center; gap: {s.p(6)}; height: {s.p(37)}; flex: none; padding: {s.p(6)} {s.p(17)} 0 {s.p(13)}", left + t)


def title(s, text, color=GOLD):
    return box(f"font-size: {s.p(13.5)}; font-weight: 600; color: {color}; white-space: nowrap", text)


def body(s, inner, gap=5, extra="", pad=9):
    return box(f"flex: 1; min-height: 0; display: flex; flex-direction: column; gap: {s.p(gap)}; padding: 0 {s.p(pad)} {s.p(7)}; {extra}", inner)


def btn(s, label, kind="gold", icon=None, h=33):
    bg, fg = {"gold": (GOLD, "#1A1400"), "grey": (CARD2, INK), "red": ("#C8382C", "#FFFFFF"), "plain": ("transparent", GOLD)}[kind]
    i = ic(s, icon, 13, fg) if icon else ""
    return (f'<button style="display: flex; align-items: center; justify-content: center; gap: {s.p(5)}; width: 100%; min-height: {s.p(h)}; flex: none; border: 0; '
            f'border-radius: 999px; background: {bg}; color: {fg}; font-family: {UI}; font-size: {s.p(13.5)}; font-weight: 600; padding: 0 {s.p(8)}">{i}<span>{label}</span></button>')


def card(s, inner, bg=CARD, pad=8, extra=""):
    return box(f"background: {bg}; border-radius: {s.p(13)}; padding: {s.p(pad)} {s.p(10)}; flex: none; {extra}", inner)


def item(s, name, value="", sub="", lead=None, trail="next", selected=False, h=34):
    left = ""
    if lead:
        left = ic(s, lead, 14, GOLD)
    mid = T(s, name, 13.5, INK, 600 if selected else 500)
    if sub:
        mid += T(s, sub, 11, MUTED)
    right = ""
    if value:
        right += box(f"font-size: {s.p(12)}; color: {GOLD if selected else MUTED}; white-space: nowrap", value)
    if selected:
        right += ic(s, "check", 14, GOLD, 3)
    elif trail:
        right += ic(s, trail, 11, DIM, 2.4)
    return card(s, row(s, left + box("flex: 1; min-width: 0", mid) + right, 7, f"min-height: {s.p(h - 14)}"), GOLDSOFT if selected else CARD, 7)


def switch(s, name, on=True, sub=""):
    knob = box(f"width: {s.p(15)}; height: {s.p(15)}; border-radius: 50%; background: #FFFFFF; margin-{'left' if on else 'right'}: auto")
    sw = box(f"width: {s.p(30)}; padding: {s.p(2)}; display: flex; border-radius: 999px; background: {'#B8860B' if on else '#4B557E'}; flex: none", knob)
    mid = T(s, name, 13, INK, 500) + (T(s, sub, 10.5, MUTED) if sub else "")
    return card(s, row(s, box("flex: 1; min-width: 0", mid) + sw, 7), CARD, 7)


def dots(s, at, n=3):
    d = "".join(box(f"width: {s.p(5 if i != at else 14)}; height: {s.p(5)}; border-radius: 99px; background: {GOLD if i == at else '#56608C'}") for i in range(n))
    return row(s, d, 4, "justify-content: center; flex: none")


def banner(s, text, icon="moon", color=GOLD, bg=GOLDSOFT):
    return row(s, ic(s, icon, 11, color) + T(s, text, 11, color, 600), 4, f"justify-content: center; background: {bg}; border-radius: 99px; padding: {s.p(3)} {s.p(8)}; flex: none; align-self: center")


def bar(s, frac, color=GOLD, track=CARD2, h=4):
    return box(f"height: {s.p(h)}; border-radius: 99px; background: {track}; overflow: hidden; flex: none", box(f"height: 100%; width: {int(frac * 100)}%; background: {color}"))


def hero(s, name, at, count, frac, foot, label="Next prayer", namesize=21, countsize=35):
    return ((T(s, label, 11, MUTED, 500, "text-align: center") if label else "")
            + row(s, T(s, name, namesize, GOLD, 600, "", SERIF) + T(s, at, 14, INK, 600), 6, "justify-content: center; align-items: baseline; flex-wrap: wrap")
            + T(s, count, countsize, INK, 600, "text-align: center; font-variant-numeric: tabular-nums; line-height: 1.05; letter-spacing: -0.5px", SERIF)
            + box(f"padding: 0 {s.p(12)}", bar(s, frac))
            + T(s, foot, 11, MUTED, 500, "text-align: center"))


def prayer(s, name, at, state="", mode="vibrate", sub=""):
    colour = {"past": DIM, "now": GOLD, "next": INK, "": INK}[state]
    bg = {"past": "transparent", "now": GOLDSOFT, "next": CARD2, "": CARD}[state]
    ring = f"box-shadow: inset 0 0 0 {s.p(1.4)} {GOLD};" if state == "next" else ""
    left = box("flex: 1; min-width: 0", T(s, name, 13 if len(name) > 12 else 13.5, colour, 600 if state in ("now", "next") else 500, "white-space: nowrap") + (T(s, sub, 10.5, DIM if state == "past" else MUTED) if sub else ""))
    m = ic(s, mode, 11, DIM) if mode else ""
    right = T(s, at, 13.5, colour, 600, "font-variant-numeric: tabular-nums; white-space: nowrap")
    return box(f"display: flex; align-items: center; gap: {s.p(6)}; background: {bg}; {ring} border-radius: {s.p(11)}; padding: {s.p(4.5)} {s.p(9)}; min-height: {s.p(18)}; flex: none", left + m + right)


def scrollbar(s, at=0.1):
    return box(f"position: absolute; right: {s.p(3.5)}; top: {s.p(58)}; width: {s.p(3)}; height: {s.p(46)}; border-radius: 9px; background: #3B4470",
               box(f"margin-top: {s.p(at * 30)}; height: {s.p(16)}; border-radius: 9px; background: {GREEN}"))


# ---------- the watch ----------
def device(s, screen, caption, note="", bg=NAVY, scroll=None, name=""):
    ultra = s.mm == 49
    bz = 13 if ultra else 11
    rim = "#8F8A80" if ultra else "#4A4E59"
    crown = box(f"position: absolute; right: -6px; top: 22%; width: 6px; height: 20%; border-radius: 0 4px 4px 0; background: {rim}")
    side = box(f"position: absolute; right: -4px; top: 52%; width: 4px; height: 22%; border-radius: 0 3px 3px 0; background: {rim}")
    action = box("position: absolute; left: -5px; top: 30%; width: 5px; height: 22%; border-radius: 4px 0 0 4px; background: #E8752A") if ultra else ""
    sb = scrollbar(s, scroll) if scroll is not None else ""
    flag = ' data-scroll="1"' if scroll is not None else ""
    scr = (f'<div data-screen="{name or caption} {s.mm}"{flag} style="position: relative; width: {s.w}px; height: {s.h}px; border-radius: {s.r}px; overflow: hidden; background: {bg}; '
           f'display: flex; flex-direction: column; color: {INK}; font-family: {UI}">{screen}{sb}</div>')
    shell = box(f"position: relative; padding: {bz}px; border-radius: {s.r + bz}px; background: #000000; box-shadow: 0 0 0 2px {rim}, 0 10px 24px rgba(0,0,0,.35)", scr + crown + side + action)
    cap = box("font-size: 13px; font-weight: 600; color: #1F1D18; text-align: center; line-height: 1.35", caption)
    if note:
        cap += box("font-size: 12px; color: #5E5A50; text-align: center; line-height: 1.4; margin-top: 2px", note)
    return box("display: flex; flex-direction: column; align-items: center; gap: 12px; width: 250px", shell + box("width: 232px", cap))


# ---------- artboard files ----------
FONTS = '<link rel="stylesheet" href="https://fonts.googleapis.com/css2?family=Fraunces:opsz,wght@9..144,600&amp;family=Inter:wght@400;500;600;700&amp;family=Amiri:wght@400;700&amp;display=swap">'
BOARDS = []


def write(path, ttl, w, h, markup, extra=None):
    doc = f"""<!doctype html>
<html lang="en">
<head>
<meta charset="utf-8">
<title>{ttl}</title>
<script src="./support.js"></script>
</head>
<body>
<x-dc>
<helmet>
{FONTS}
<style>
body{{margin:0}}
a{{color:#7A5A0C}}a:hover{{color:#1F1D18}}
</style>
</helmet>
{markup}
</x-dc>
<script type="text/x-dc" data-dc-script data-props='{{"$preview":{{"width":{w},"height":{h}}}}}'>
class Component extends DCLogic {{
renderVals() {{
return {{}};
}}
}}
</script>
</body>
</html>
"""
    os.makedirs(OUT + "/project", exist_ok=True)
    os.makedirs(OUT + "/preview", exist_ok=True)
    open(f"{OUT}/project/{path}", "w").write(doc)
    local = markup
    for url, f in BLOB.values():
        local = local.replace(url, "file://" + f)
    check = """<script>
addEventListener('load', () => document.fonts.ready.then(() => {
  const bad = [];
  document.querySelectorAll('[data-screen]').forEach(el => {
    if (el.dataset.scroll) return;
    const r = el.getBoundingClientRect();
    let worst = 0;
    el.querySelectorAll('*').forEach(c => { if (c.parentElement.closest('[data-art]')) return; const b = c.getBoundingClientRect(); if (b.height) worst = Math.max(worst, b.bottom - r.bottom, b.right - r.right); });
    el.querySelectorAll('div').forEach(c => { if (c.scrollHeight - c.clientHeight > 2 && getComputedStyle(c).flexGrow === '1') worst = Math.max(worst, c.scrollHeight - c.clientHeight); });
    if (worst > 1.5) bad.push(el.dataset.screen + ' +' + Math.round(worst));
  });
  const root = document.body.firstElementChild;
  document.title = 'CHECK ' + JSON.stringify({over: bad, height: root.scrollHeight, width: root.scrollWidth});
}));
</script>"""
    open(f"{OUT}/preview/{path[:-8]}.html", "w").write(f'<!doctype html><html><head><meta charset="utf-8">{FONTS}<style>body{{margin:0}}</style></head><body>{local}{check}</body></html>')


def grid_board(path, ttl, sub, screens, h_extra=0):
    """screens: (caption, note, fn(size) -> screen markup, options)"""
    cols = len(screens)
    w = 140 + cols * 250 + (cols - 1) * 24 + 48
    parts = []
    for s in SIZES:
        label = box("width: 140px; flex: none; padding-top: 40px; box-sizing: border-box",
                    box(f"font-family: {SERIF}; font-size: 30px; font-weight: 600; color: #1F1D18", f"{s.mm} mm")
                    + box("font-size: 12px; color: #5E5A50", f"{s.w} × {s.h} pt" + ("<br>Ultra" if s.mm == 49 else "")))
        cells = "".join(device(s, fn(s), cap, note, name=cap, **(o[0] if o else {})) for cap, note, fn, *o in screens)
        parts.append(box("display: flex; gap: 24px; align-items: flex-start", label + cells))
    h = 1220 + h_extra
    head = (f'<h1 style="margin: 0; font-family: {SERIF}; font-size: 40px; font-weight: 600; color: #1F1D18">{ttl}</h1>'
            + box("font-size: 15px; color: #5E5A50; max-width: 900px; line-height: 1.5", sub))
    root = box(f"width: {w}px; height: {h}px; box-sizing: border-box; padding: 32px 24px; background: #FBFAF6; font-family: {UI}; display: flex; flex-direction: column; gap: 30px",
               box("display: flex; flex-direction: column; gap: 8px", head) + "".join(parts))
    write(path, ttl, w, h, root)
    BOARDS.append((path, ttl, w, h))


exec(open(os.path.join(os.path.dirname(os.path.abspath(__file__)), "screens.py")).read())
