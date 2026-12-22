"""Deterministic, reviewed, offline dialogue catalogue from the original French story."""
import json
import re
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
TEXT = ROOT / "assets/voice_text"
LANGUAGES = ("fr", "en", "es", "ja", "zh", "ar", "ko")
EXTRAS = ["greet_0", "greet_1", "greet_2", "chat", "danger", "farewell"] + [f"boss_{c}" for c in range(10)] + ["preview", "escort"]

def read_story():
    source = (ROOT / "scripts/chronicles.gd").read_text(encoding="utf-8")
    fields = re.findall(r'"(intro|ending|npc|line|reply|done)"\s*:\s*"((?:\\.|[^"\\])*)"', source)
    chapters, chapter, quest = [], None, None
    for field, raw in fields:
        value = json.loads('"' + raw + '"')
        if field == "intro":
            chapter = {"intro": value, "quests": []}
            chapters.append(chapter)
        elif field == "ending":
            chapter[field] = value
        elif field == "npc":
            quest = {"npc": value}
            chapter["quests"].append(quest)
        else:
            quest[field] = value
    assert len(chapters) == 10 and all(len(c["quests"]) == 5 for c in chapters)
    return chapters

def key(c, q, field):
    return f"c{c:02d}_{field}" if q is None else f"c{c:02d}_q{q:02d}_{field}"

def french(chapters):
    lines, speakers = {}, {}
    for c, chapter in enumerate(chapters):
        for field in ("intro", "ending"):
            k = key(c, None, field)
            lines[k], speakers[k] = chapter[field], "Narrateur"
        for q, quest in enumerate(chapter["quests"]):
            for field in ("line", "reply", "done"):
                k = key(c, q, field)
                lines[k] = quest[field]
                speakers[k] = "Kayro" if field == "reply" else quest["npc"]
    return lines, speakers

def translated(lang):
    blocks = (TEXT / f"{lang}.txt").read_text(encoding="utf-8").strip().split("\n\n")
    assert len(blocks) == 10, (lang, len(blocks))
    out = {}
    for c, block in enumerate(blocks):
        rows = [r.split("|") for r in block.splitlines() if r.strip()]
        assert len(rows) == 6 and len(rows[0]) == 2, (lang,c,"chapter")
        for field, text in zip(("intro", "ending"), rows[0]):
            out[key(c, None, field)] = text.strip()
        for q, row in enumerate(rows[1:]):
            assert len(row) == 3, (lang,c,q,"quest")
            for field, text in zip(("line", "reply", "done"), row):
                out[key(c, q, field)] = text.strip()
    assert all(out.values()), lang
    return out

def build():
    fr, speakers = french(read_story())
    languages = {code: fr if code == "fr" else translated(code) for code in LANGUAGES}
    extras = json.loads((TEXT / "extras.json").read_text(encoding="utf-8"))
    for code, lines in languages.items():
        assert len(lines) == 170 and set(lines) == set(speakers), code
        assert len(extras[code]) == len(EXTRAS), code
        lines.update(zip(EXTRAS, extras[code]))
    for k in EXTRAS:
        speakers[k] = "Kayro" if k == "preview" else "Gardien" if k.startswith("boss_") else "Habitant"
    speakers["escort"] = "Habitant"
    return {"languages": languages, "speakers": speakers}

if __name__ == "__main__":
    catalog = build()
    path = TEXT / "catalog.json"
    serial = json.dumps(catalog, ensure_ascii=False, indent=1) + "\n"
    if "--check" in __import__("sys").argv:
        assert path.read_text(encoding="utf-8") == serial, "Voice catalogue needs regeneration"
    else:
        path.write_text(serial, encoding="utf-8")
    print("KAYRO_VOICE_CATALOG_OK", len(LANGUAGES), len(catalog["speakers"]), len(LANGUAGES)*len(catalog["speakers"]))
