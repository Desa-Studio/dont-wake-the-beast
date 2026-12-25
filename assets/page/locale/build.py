"""Writes the localization table of the game and says what does not fit: py assets/page/locale/build.py

It lists the texts first, with `extract`, so the table is never that of an older game. The table is `game.csv`, ready
for Creator Hub. Exits with 1 when a text has no translation or one breaks a rule."""

import csv
import json
import re
import subprocess
import sys
from pathlib import Path

from PIL import ImageFont

from translations import TEXTS

HERE = Path(__file__).resolve().parent
LOCALES = ("es", "pt")
HEADERS = LOCALES  # what Roblox calls them in its own table, if it is not that: ("es-es", "pt-br")
# As tests/shared/Config/Copy.spec.luau: every text of a button of the HUD, with what goes in it, is shorter.
MOST_LETTERS = 24
# A label shrinks its text to its box: past this many times the width of the English one it reads small.
MOST_WIDTH = 1.6
SHORT = 60  # pixels at size 20 from which the width counts: "On" may well double
BUTTONS = re.compile(
    r"^(Goals\.(List|Visit|Claim|Waiting|CanRebirth)|Hud\.(Capture|Locked|Calm|Help|Sprint|Panels|Barrier)\b|Hud\.Cart\.(Take|Park|Repair)"
    r"|Hud\.Chance\.(Button|Test|Priced|Waiting)|Panels\.(Biomes|Index|More|Settings)$)"
)
# The longest that goes in each kind of button.
FILLS = {"Goals.Claim": ("999.9M",), "Hud.Calm": ("10",), "Hud.Help": ("10",), "Hud.Cart.Repair": ("600,000",),
         "Hud.Chance.Priced": ("R", "1,999"), "Hud.Barrier.Ready": ("Volcán", "32M"), "Hud.Barrier.Poor": ("Volcán", "32M"),
         "Hud.Barrier.Previous": ("Volcán",)}  # fmt: skip


def numbered(text: str) -> str:
    """The text as Roblox writes its parameters: {1}, {2}… and a plain %."""
    count = iter(range(1, 10))
    return re.sub(r"%(?:[sd]|\.\df|g)", lambda _: f"{{{next(count)}}}", text).replace("%%", "%")


def letters():
    found = sorted(Path.home().glob("AppData/Local/Roblox/Versions/*/content/fonts/Montserrat-Black.ttf"))
    return ImageFont.truetype(str(found[0]), 20)


def filled(key: str, text: str) -> str:
    return re.sub(r"\{(\d)\}", lambda m: FILLS.get(key, ("88",) * 9)[int(m[1]) - 1], text)


def main() -> int:
    subprocess.run(["lune", "run", "assets/page/locale/extract"], cwd=HERE.parents[2], check=True)
    entries = json.loads((HERE / "english.json").read_text(encoding="utf-8"))
    rows, wrong, notes, seen, font = [], [], [], {}, letters()
    for entry in entries:
        key, source = entry["key"], numbered(entry["text"])
        if re.search(r"[^\W\d_]", re.sub(r"\{\d\}", "", source)):  # "{1}/{2}" says the same everywhere
            seen.setdefault(source, []).append(key)
    for source, keys in seen.items():
        # The names of the beasts are the same everywhere, as those of the players who talk about them.
        said = (source, source) if keys[0].startswith("Beasts.") else TEXTS.get(source)
        if said is None:
            wrong.append(f"no translation: {source!r} ({keys[0]})")
            continue
        for locale, text in zip(LOCALES, said):
            if sorted(re.findall(r"\{\d\}", text)) != sorted(re.findall(r"\{\d\}", source)):
                wrong.append(f"{locale} loses or adds a parameter: {source!r} -> {text!r}")
                continue
            for key in keys:
                shown = filled(key, text)
                if BUTTONS.match(key) and len(shown) >= MOST_LETTERS:
                    wrong.append(f"{locale} {key}: {len(shown)} letters, {shown!r}")
            wide, was = font.getlength(filled(keys[0], text)), font.getlength(filled(keys[0], source))
            if wide > SHORT and wide > was * MOST_WIDTH and len(source) < 30:
                notes.append(f"{locale} {wide / was:.2f} times as wide: {source!r} -> {text!r}")
        rows.append([keys[0], "", " · ".join(keys[:4]), source, *said])
    for lost in sorted(set(TEXTS) - set(seen)):
        notes.append(f"translated and no longer in the game: {lost!r}")
    with open(HERE / "game.csv", "w", encoding="utf-8", newline="") as file:
        out = csv.writer(file, lineterminator="\n")
        out.writerow(["Key", "Context", "Example", "Source", *HEADERS])
        out.writerows(sorted(rows))
    print("\n".join(["WRONG " + line for line in wrong] + ["note  " + line for line in notes]))
    print(f"{len(rows)} rows of {len(seen)} texts, {len(wrong)} wrong, {len(notes)} notes")
    return bool(wrong)


if __name__ == "__main__":
    sys.exit(main())
