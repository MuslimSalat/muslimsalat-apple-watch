#!/usr/bin/env python3
"""Writes Shared/Localizable.xcstrings from the website's translations (v5/internal/i18n/locales).

Only words the website already has are translated; every other string stays English.
Usage: python3 -I tools/make_strings.py   (run from apps/apple-watch)
"""
import json, pathlib

root = pathlib.Path(__file__).resolve().parents[1]
locales = root.parents[1] / "v5/internal/i18n/locales"
out = root / "Shared/Localizable.xcstrings"

# app string -> website key
KEYS = {
    "Fajr": "prayer.fajr", "Sunrise": "prayer.sunrise", "Dhuhr": "prayer.dhuhr", "Asr": "prayer.asr",
    "Maghrib": "prayer.maghrib", "Isha": "prayer.isha", "Suhoor": "prayer.suhoor", "Iftar": "prayer.iftar",
    "Jumu’ah": "prayer.jumuah", "Hanafi": "asr.hanafi",
    "Muharram": "hijri.1", "Safar": "hijri.2", "Rabi al-Awwal": "hijri.3", "Rabi al-Thani": "hijri.4",
    "Jumada al-Ula": "hijri.5", "Jumada al-Akhirah": "hijri.6", "Rajab": "hijri.7", "Shaban": "hijri.8",
    "Ramadan": "hijri.9", "Shawwal": "hijri.10", "Dhu al-Qadah": "hijri.11", "Dhu al-Hijjah": "hijri.12",
    "Qibla": "home.qibla", "Today": "menu.today", "Next prayer": "today.next", "Choose a place": "panel.chooselabel",
    "City or town": "search.label", "Search a city": "search.labelcity", "Use my location": "search.locate2",
    "Change": "today.change", "Done": "home.done", "Finding you…": "js.finding", "No connection": "off.title",
    "Location": "build.location", "Search": "lang.search",
}
# the app's code for a website language
CODES = {"zh": "zh-Hans", "pnb": "pa-Arab"}


def read(path):
    d = {}
    for line in path.read_text(encoding="utf-8").splitlines():
        if line and not line.startswith("#") and "=" in line:
            k, v = line.split("=", 1)
            d[k.strip()] = v.strip()
    return d


en = read(locales / "en.txt")
tables = {p.stem: read(p) for p in sorted(locales.glob("*.txt")) if p.stem != "en"}
strings = {}
for text, key in KEYS.items():
    loc = {}
    for lang, t in tables.items():
        v = t.get(key)
        if v and "{" not in v:
            loc[CODES.get(lang, lang)] = {"stringUnit": {"state": "translated", "value": v}}
    strings[text] = {"extractionState": "manual", "localizations": loc}
# "Iftar — Maghrib" is the two words joined
loc = {}
for lang, t in tables.items():
    a, b = t.get("prayer.iftar"), t.get("prayer.maghrib")
    if a and b:
        loc[CODES.get(lang, lang)] = {"stringUnit": {"state": "translated", "value": f"{a} — {b}"}}
strings["Iftar — Maghrib"] = {"extractionState": "manual", "localizations": loc}
out.write_text(json.dumps({"sourceLanguage": "en", "strings": strings, "version": "1.0"}, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")
print(len(strings), "strings,", len(tables), "languages ->", out)
