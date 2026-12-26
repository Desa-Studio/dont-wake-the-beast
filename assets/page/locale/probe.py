"""Asks the engine whether it finds every row of game.csv in the texts the game shows, filled in as it fills them.
py assets/page/locale/probe.py writes the test; docs/pagina.md says how to run it. It is not part of the suite."""

import csv
import re
import sys
from pathlib import Path

HERE = Path(__file__).resolve().parent
NAMED = {  # the texts whose first parameters are names; the rest take amounts
    "Unlock {1} to find these": ("Swamp",), "{1}: {2} to go": ("Swamp", "1,250"), "Unlock {1} first": ("Swamp",),
    "Unlock {1} first!": ("Swamp",), "Unlock {1}: {2}": ("Swamp", "40K"), "{1} is open! Walk right in!": ("Swamp",),
    "A Legendary {1} appeared in {2}!": ("Slumberstag", "Swamp"), "Legendary in {1}!": ("Swamp",), "Needs {1}": ("Swamp",),
    "Hold {1} by the beast!": ("Capture",), "Bar low? Stop, press {1}!": ("Calm",), "{1} is yours!": ("Bag of Coins",),
    "{1} is on!": ("Auto Collect",), "{1} is waiting! Get the step before it.": ("x4 Speed",),
    "{1} {2}%": ("Golden", "5"), "{1} caught the {2}!": ("Alex_07", "Slumberstag"), "{1} got it home!": ("Alex_07",),
    "It got away in {1}! Catch it!": ("Swamp",), "A {1} beast wandered into {2}!": ("Swamp", "Meadow"), "It sleeps in {1}!": ("Swamp",),
    "A {1} {2} is sleeping in {3}!": ("Crystal", "Snorehorn", "Swamp"), "A star is falling on {1}!": ("Swamp",),
    "The star made a {1} {2}!": ("Golden", "Snorehorn"), "The {1} is stirring!": ("Bull",), "Calm the {1}!": ("Bull",),
    "Good night, {1}!": ("Bull",), "The {1} woke up!": ("Bull",), "Saturday, {1}": ("2 PM",), "Sunday, {1}": ("12:30 AM",),
    "Golden Hour over! Back Saturday, {1}!": ("16h",), "Golden Hour over! Back Sunday, {1}!": ("12:30 AM",),
}  # fmt: skip


def main(out: str) -> None:
    rows = list(csv.DictReader(open(HERE / "game.csv", encoding="utf-8")))
    said = {row["Source"]: row for row in rows}
    quote = lambda text: '"' + text.replace("\\", "\\\\").replace('"', '\\"') + '"'
    lines, tries = [], []
    for row in rows:
        lines.append(f'\t{{ {quote(row["Key"])}, {quote(row["Source"])}, {quote(row["es"])}, {quote(row["pt"])} }},')
        fills = NAMED.get(row["Source"], ("1,250", "3", "7"))
        put = lambda text, locale=None: re.sub(
            r"\{(\d)\}", lambda m: (said[f][locale] if locale and (f := fills[int(m[1]) - 1]) in said else fills[int(m[1]) - 1]), text)  # fmt: skip
        tries.append(f'\t{{ {quote(put(row["Source"]))}, {quote(put(row["es"], "es"))}, {quote(put(row["pt"], "pt"))} }},')
    text = (HERE / "probe.template.luau").read_text(encoding="utf-8")
    text = text.replace("\t-- ENTRIES", "\n".join(lines)).replace("\t-- TRIES", "\n".join(tries))
    Path(out).write_text(text, encoding="utf-8", newline="\n")


main(sys.argv[1])
