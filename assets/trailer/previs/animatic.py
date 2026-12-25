"""Puts the held poses one after the other at the length of each shot, with their words and a stand-in for the sound, made here with
numbers. py -X utf8 assets/trailer/previs/animatic.py a|b : frames-a/ and sound-a.wav; encode.py makes the film of them. `a` is the script the
user approved (list `second` of shots.json) and `b`, the one of the dandelion (list `dandelion`)."""

import json
import shutil
import sys
import wave
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE.parent / "cut"))
import words  # noqa: E402

WORK = Path("D:/desa-studio-trabajo/tanda1/v2/previs")
SIZE, FPS, R = (640, 360), 24, 48000
PLAN = json.loads((HERE.parent / "shots.json").read_text(encoding="utf8"))
BEAT = 60 / PLAN["bpm"]
# How the beats of a shot are shared among its poses: (pose, beats), and None for black.
HOLDS = {
    "D1": [(0, 1.4), (1, 1.3), (2, 1.3)], "D2": [(0, 0.8), (1, 1.2)], "D3": [(0, 3)], "D4": [(0, 1), (1, 1), (2, 1)], "D5": [(0, 1.7), (1, 1.3)],
    "D6": [(0, 1.2), (1, 1.8)], "D7": [(0, 1), (1, 1), (2, 1)], "D8": [(0, 1.7), (1, 1.3)], "D9": [(0, 1), (0, 2)], "D10": [(0, 4)], "D11": [(0, 2)],
    "D12": [(0, 0.7), (1, 0.7), (2, 0.6)], "D13": [(0, 1.5), (1, 2.5)], "D14": [(k, 1) for k in range(6)], "D15": [(0, 1.4), (1, 1.6)],
    "D16": [(0, 2), (1, 0.7), (2, 1.3)], "D17": [(0, 2)], "D18": [(0, 1.5), (1, 1.5)], "D19": [(0, 5)], "D20": [(0, 1.2), (1, 1.1), (2, 1.0), (None, 0.7)],
    "T1": [(0, 1.4), (1, 1.3), (2, 1.3)], "T2": [(0, 0.8), (1, 1.2)], "T3": [(0, 2)], "T4": [(0, 1), (1, 1), (2, 1)], "T5": [(0, 1.2), (1, 1.8)],
    "T6": [(0, 1), (1, 1), (2, 1)], "T7": [(0, 0.8), (1, 1.2)], "T8": [(0, 1), (1, 1), (2, 1)], "T9": [(0, 0.8), (0, 0.9), (None, 0.3)],
    "T10": [(0, 1.5), (1, 1.5)], "T11": [(0, 1), (1, 1)], "T12": [(0, 0.7), (1, 0.7), (2, 0.6)], "T13": [(0, 0.25), (1, 0.75)], "T14": [(0, 1), (1, 1)],
    "T15": [(0, 1), (1, 1.2), (2, 1.8)], **{f"T{n}": [(0, 1)] for n in range(16, 21)}, "T21": [(0, 1.4), (1, 1.6)], "T22": [(0, 1.5), (1, 0.4), (2, 1.1)],
    "T23": [(0, 0.8), (1, 1.2)], "T24": [(0, 0.8), (1, 0.6), (2, 0.6)], "T25": [(0, 1), (1, 1), (2, 1)], "T26": [(0, 0.6), (1, 1.4)], "T27": [(0, 4)],
    "T28": [(0, 1.2), (1, 1.1), (2, 1.0), (3, 0.4), (None, 0.3)],
}  # fmt: skip
LOW = {"D3", "D14", "T7", "T15", "T16", "T17", "T18", "T19", "T20", "T22"}  # their words go under the face
LATE = {"T15": 2}  # the pose their words wait for


def lids(picture: Image.Image, share: float, skin="#050508", bolts=False) -> Image.Image:
    """What a beast sees between its lids, `share` open."""
    w, h = SIZE[0] * 3, SIZE[1] * 3
    mask, x = Image.new("L", (w, h), 0), np.linspace(-0.04, 1.04, 60)
    arc = 1 - (2 * x - 1) ** 2
    top, low = [(a * w, h * (0.52 - share * 0.5 * b)) for a, b in zip(x, arc)], [(a * w, h * (0.52 + share * 0.42 * b)) for a, b in zip(x, arc)]
    ImageDraw.Draw(mask).polygon(top + low[::-1], 255)
    dark = Image.new("RGB", SIZE, skin)
    if bolts:  # the lightning of the Thundernap, to know who looks
        for x, y in ((470, 12), (150, 268)):
            spark = [(x, y), (x + 34, y), (x + 14, y + 34), (x + 36, y + 34), (x - 16, y + 84), (x - 2, y + 46), (x - 22, y + 46)]
            ImageDraw.Draw(dark).polygon(spark, "#37c8ff")
    dark.paste(picture, (0, 0), mask.resize(SIZE, Image.LANCZOS).filter(ImageFilter.GaussianBlur(2)))
    return dark


def lettering(shot: dict):
    """The words of a shot, drawn once, and where their middle goes."""
    if shot.get("tone") == "title":
        return words.block(words.title(PLAN["title"], SIZE[0] * 0.86, 90), 3), (0.5, 0.42)
    if "text" not in shot:
        return None
    share = 0.42 if shot.get("spot") else 0.62
    return words.block([(shot["text"], words.size_for(shot["text"], SIZE[0] * share, 46), shot["tone"])], 4), (shot.get("spot", 0.5), 0.88 if shot["id"] in LOW else 0.13)


# --- the sound ----------------------------------------------------------------------------------------
total, rng = np.zeros(int(32 * R)), np.random.default_rng(1)


def put(sound, beat, gain=1.0):
    k = int(beat * BEAT * R)
    n = min(len(sound), len(total) - k)
    total[k : k + n] += sound[:n] * gain


def clock(long):
    return np.arange(int(long * R)) / R


def thump(low=52, long=0.4):
    t = clock(long)
    return np.sin(2 * np.pi * (low * t + 60 * (1 - np.exp(-t * 26)) / 26)) * np.exp(-t * 9)


def tick(hz=950, long=0.09):
    t = clock(long)
    return np.sin(2 * np.pi * hz * t) * np.exp(-t * 60)


def hiss(long, rise=False, soft=60):
    t = clock(long)
    air = np.convolve(rng.normal(size=len(t)), np.ones(soft) / soft, "same") * np.sqrt(soft) * 0.4
    return air * ((t / long) ** 2.2 if rise else np.exp(-t * 3.2 / long))


def snore(long=1.1):
    t = clock(long)
    return np.sign(np.sin(2 * np.pi * (46 + 6 * np.sin(np.pi * t / long)) * t)) * 0.25 * np.sin(np.pi * t / long) ** 2 + hiss(long, soft=110) * np.sin(np.pi * t / long) * 0.35


def pop():
    t = clock(0.12)
    return np.sin(2 * np.pi * (420 * t + 2600 * t * t)) * np.exp(-t * 34) + hiss(0.12, soft=4) * 0.5


def score_a(start: dict) -> None:
    at = start.__getitem__
    put(snore(1.5), 0.2, 0.9)
    for k in (0.8,):
        put(tick(1500, 0.16), at("D2") + k, 0.6)
    for k in range(3):
        put(tick(700 + 90 * k), at("D4") + k, 0.6)
        put(tick(760), at("D7") + k, 0.6), put(thump(60, 0.25), at("D7") + k, 0.5)
    put(hiss(0.6, soft=90), at("D5") + 1.5, 0.5)
    put(thump(), at("D6") + 1.2, 1.0)
    put(thump(44, 0.3), at("D9") + 1, 0.8), put(thump(44, 0.3), at("D9") + 1.35, 0.6)
    put(hiss(0.55, soft=30), at("D11") + 0.4, 0.5)  # D10 is silent: it is the joke
    put(pop(), at("D12") + 1.4, 1.3)
    put(thump(40, 0.9), at("D13"), 1.5), put(hiss(0.8, soft=16), at("D13"), 0.7)
    for k in range(8):
        put(thump(62, 0.2), at("D13") + k / 2, 0.6)
    for k in range(6):
        put(thump(), at("D14") + k, 1.0), put(tick(1100), at("D14") + k + 0.5, 0.4)
    for k in range(6):
        put(tick(1800 + 160 * k, 0.2), at("D15") + k / 2, 0.45)
    put(thump(), at("D15"), 1.0)
    put(thump(30, 1.2), at("D16") + 2, 0.9)
    put(hiss(BEAT * 3, True, 24), at("D18"), 1.1)
    put(hiss(1.9, soft=9), at("D19") + 0.12, 1.5), put(thump(34, 1.2), at("D19") + 0.12, 1.7), put(thump(48, 0.6), at("D19") + 1.5, 1.2)
    put(snore(1.4), at("D20") + 0.1, 0.9), put(pop(), at("D20") + 3.3, 1.3)


def score_b(start: dict) -> None:
    at = start.__getitem__
    put(snore(1.6), 0.1, 0.9), put(tick(1500, 0.16), at("T2") + 0.8, 0.7)
    for k in range(3):
        put(tick(700 + 90 * k), at("T4") + k, 0.6)
        put(tick(760), at("T6") + k, 0.6), put(thump(60, 0.25), at("T6") + k, 0.5)
        put(tick(520 * 1.19**k, 0.5), at("T8") + k, 0.6)
    put(thump(), at("T5") + 1.2, 1.0)
    put(tick(880, 0.8), at("T7") + 0.8, 0.4), put(tick(880, 0.8), at("T24"), 0.4)  # the same lonely note, both times it lands
    put(thump(44, 0.3), at("T9") + 0.8, 0.8)
    put(hiss(0.7, soft=30), at("T11"), 0.6)  # T10 is silent
    put(pop(), at("T12") + 1.4, 1.3), put(tick(2400, 0.3), at("T13") + 0.25, 0.8)
    put(thump(40, 0.9), at("T15"), 1.6), put(hiss(0.8, soft=16), at("T15"), 0.7)
    for k in range(4):
        put(thump(62, 0.2), at("T15") + k / 2, 0.6)
    put(tick(1300, 0.2), at("T15") + 2.2, 0.5)
    for k in range(5):
        put(thump(), at("T16") + k, 1.0), put(tick(1100), at("T16") + k + 0.5, 0.4)
    put(thump(), at("T21"), 1.1)
    for k in range(6):
        put(tick(1800 + 160 * k, 0.2), at("T21") + k / 2, 0.45)
    put(thump(30, 1.2), at("T22") + 1.5, 0.9)
    put(hiss(BEAT * 3, True, 24), at("T25"), 1.1)
    put(hiss(1.9, soft=9), at("T26"), 1.5), put(thump(34, 1.2), at("T26"), 1.7), put(thump(48, 0.6), at("T27") + 1.5, 1.2)
    put(snore(1.5), at("T28") + 0.1, 0.9), put(pop(), at("T28") + 3.3, 1.3)


def main(which: str) -> None:
    folder = WORK / f"frames-{which}"
    shutil.rmtree(folder, ignore_errors=True)
    folder.mkdir(parents=True)
    start, at, number, notes = {}, 0.0, 0, []
    for shot in PLAN["second" if which == "a" else "dandelion"]:
        name = shot["id"]
        start[name], drawn = at, lettering(shot)
        first = round(at * BEAT * FPS)
        wait = round(BEAT * FPS * 1.5) if shot.get("tone") == "title" else 0
        for n, (pose, beats) in enumerate(HOLDS[name]):
            still = Image.new("RGB", SIZE, "black") if pose is None else Image.open(WORK / "stills" / f"{name}-{pose}.png").convert("RGB")
            if name == "D9":
                still = lids(still, (0.42, 0.98)[n])
            if name == "T9" and pose is not None:
                still = lids(still, (0.45, 0.8)[n], "#2c2e35", True)
            at += beats
            while number < round(at * BEAT * FPS):
                frame, since = still, number - first - wait
                if drawn and since >= 0 and pose is not None and n >= LATE.get(name, 0):
                    frame = still.convert("RGBA")
                    small = words.bounce(since * 2.5) if since < 4 else 1
                    frame.alpha_composite(words.placed(drawn[0], SIZE, drawn[1], scale=small))
                    frame = frame.convert("RGB")
                frame.save(folder / f"{number:04}.png", compress_level=1)
                number += 1
        assert abs(at - start[name] - shot["beats"]) < 1e-6, name
        notes.append(f"{name} {start[name] * BEAT:.2f}")
    (score_a if which == "a" else score_b)(start)
    sound = np.tanh(total[: int(number / FPS * R)] * 0.55)
    with wave.open(str(WORK / f"sound-{which}.wav"), "wb") as file:
        file.setnchannels(2), file.setsampwidth(2), file.setframerate(R)
        file.writeframes((np.repeat(sound[:, None], 2, 1) * 30000).astype("<i2").tobytes())
    print(number, "frames", number / FPS, "s |", " ".join(notes))


if __name__ == "__main__":
    main(sys.argv[1])
