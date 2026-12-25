"""What goes over the frames of night.py, and a stand-in for their sound, made with numbers: whoever does the sound will change it.
py -X utf8 assets/trailer/act/finish.py <night|worlds-a|worlds-b> <words: yes|no> <folder out> <folders in...>
The words go in a layer of their own, <folder out>/words, clear where there is nothing; with `no` it is not even drawn."""

import sys
import wave
from concurrent.futures import ProcessPoolExecutor
from pathlib import Path

import numpy as np
from PIL import Image, ImageFilter

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "previs"))
import animatic as a  # noqa: E402


def finished(path: Path, day=False) -> Image.Image:
    """The light spills a little, the middle warms up, and the corners fall."""
    x = np.asarray(Image.open(path).convert("RGB"), np.float32) / 255
    h, w = x.shape[:2]
    bright = Image.fromarray((np.clip(x - 0.62, 0, 1) / 0.38 * 255).astype(np.uint8))
    halo = sum(np.asarray(bright.filter(ImageFilter.GaussianBlur(w * r)), np.float32) / 255 * k for r, k in ((0.006, 0.06 if day else 0.16), (0.03, 0.08 if day else 0.22)))
    x = 1 - (1 - x) * (1 - halo)
    grey = x.mean(2, keepdims=True)
    x = grey + (x - grey) * (1.16 if day else 1.1)
    v, u = np.mgrid[-1 : 1 : h * 1j, -1 : 1 : w * 1j]
    x = x * (1 - (0.1 if day else 0.26) * np.clip((u * u + v * v)[..., None] - 0.45, 0, 1))
    return Image.fromarray((np.clip(x * 1.06, 0, 1) * 255).astype(np.uint8))


# The cut of night.py: each shot, the beat of its performance it starts at, and how many beats it lasts.
NIGHT = (("01", 0.6, 2.0), ("02", 2.6, 2.4), ("03", 0, 3), ("04", 0, 4.5), ("05", 0, 3), ("06", 0, 1.5), ("07", 1.5, 2.5), ("08", 0, 4), ("09", 0, 4), ("10", 0, 1.5), ("11", 0, 2))
WORLDS = tuple((f"W{n}", n - 1, 1) for n in range(1, 7))  # each is painted from its first frame: the beat is only for how many
TITLE = (("TT", 0, 5),)  # the script of the dandelion takes its first four beats
CUTS = {"title": TITLE, "night": NIGHT, "worlds-a": WORLDS, "worlds-b": WORLDS[:5]}
WORDS = {"worlds-a": {f"W{n}": "D14" for n in range(1, 7)}, "worlds-b": {f"W{n}": f"T{15 + n}" for n in range(1, 6)}}  # whose words of shots.json


def score(cut) -> None:
    """Each sound by the beat of the performance it belongs to."""
    start, at = {}, 0.0
    for shot, begins, beats in cut:
        start[shot], at = at - begins, at + beats

    def put(sound, shot, beat, gain):
        a.put(sound, start[shot] + beat, gain)

    if "TT" in start:
        put(a.hiss(1.9, soft=9), "TT", 0.0, 1.4), put(a.thump(34, 1.2), "TT", 0.0, 1.6)
        for k, (_, lands) in enumerate(HITS):
            put(a.thump(60 - 8 * k, 0.5), "TT", lands, 1.0 + 0.3 * k)
        put(a.snore(1.4), "TT", 3.5, 0.6)
        return
    if "W1" in start:  # a beat for each world, and their steps in between
        for shot, begins, _ in cut:
            put(a.thump(), shot, begins, 1.0), put(a.tick(1100), shot, begins + 0.5, 0.4)
        return

    for shot, beat in (("01", 0.7), ("02", 3.4), ("03", 0.2), ("04", 0.1), ("05", 0.3)):
        put(a.snore(1.0), shot, beat, 0.5)
    for shot, beat in (("01", 1), ("01", 2), ("02", 3), ("05", 0), ("05", 1), ("05", 2)):
        put(a.tick(720), shot, beat + 0.02, 0.4)
        if shot == "05":
            put(a.thump(58, 0.25), shot, beat, 0.5)
    put(a.tick(1500, 0.18), "02", 3.05, 0.7)  # the slipper squeaks
    put(a.hiss(0.5, soft=20), "03", 1.42, 0.5), put(a.hiss(0.4, soft=20), "11", 1.1, 0.35)  # shhh
    put(a.thump(70, 0.2), "04", 1.1, 0.5), put(a.thump(70, 0.2), "04", 1.68, 0.7)  # one, two
    put(a.hiss(0.5, True, 60), "04", 2.6, 0.5), put(a.thump(), "04", 3.55, 1.0)
    put(a.pop(), "06", 0.44, 1.2), put(a.tick(2400, 0.35), "06", 1.08, 0.8)  # then nothing: they do not even breathe
    put(a.thump(40, 0.9), "08", 0.28, 1.5), put(a.hiss(0.7, soft=16), "08", 0.28, 0.6)
    for k in range(9):
        put(a.thump(60, 0.2), "08", 1.3 + k * 0.27, 0.45 + 0.06 * k)
    put(a.hiss(0.5, soft=9), "08", 3.1, 0.9)
    put(a.hiss(0.35, soft=40), "09", 0.55, 0.35), put(a.hiss(0.5, soft=40), "09", 1.5, 0.35)
    put(a.thump(28, 1.6), "09", 2.1, 1.1), put(a.thump(28, 1.2), "09", 3.0, 0.8)
    put(a.thump(90, 0.12), "10", 0.93, 0.7)


def layer(shot: dict, since: int, size: tuple[int, int]) -> Image.Image:
    """The words of a shot at a frame of it: they jump in and stay."""
    tall = size[0] / a.SIZE[0]
    share = 0.42 if shot.get("spot") else 0.62
    drawn = a.words.block([(shot["text"], a.words.size_for(shot["text"], size[0] * share, round(46 * tall)), shot["tone"])], 4)
    return a.words.placed(drawn, size, (shot.get("spot", 0.5), 0.88), scale=a.words.bounce(since * 2.5) if since < 4 else 1)


HITS = (("CARRY A", 1.0), ("SLEEPING", 1.5), ("BEAST", 2.0))  # when each word lands; title.py shakes the camera then
NOSE = (0.5, 0.75)  # where in the picture the wind comes from


def title_layer(n: int, size: tuple[int, int]) -> Image.Image:
    """The name of the game comes with the wind, letter by letter: small from the nose of the Giant, turning, past its size, and nailed to its place."""
    lines = a.words.title(a.PLAN["title"], size[0] * 0.8, round(size[0] * 0.15))
    assert " ".join(text for text, _, _ in lines) == " ".join(word for word, _ in HITS), "the words of the title are not those that land"
    whole, tops = Image.new("RGBA", size, (0, 0, 0, 0)), (0.17, 0.375)
    for (text, tall, tone), middle in zip(lines, tops):
        letters = a.words.font(tall)
        wide, column = letters.getlength(text), 0
        for word, lands in HITS:
            if word not in text:
                continue
            start = text.index(word)
            for k, letter in enumerate(word):
                x = letters.getlength(text[: start + k]) + letters.getlength(letter) / 2 - wide / 2
                home = np.array((size[0] / 2 + x, size[1] * middle - x * 0.045))
                drawn = a.words.line(letter, tall, tone)
                # While it flies, four moments of the frame one over the other: it is what a camera would see.
                moments = [n + s for s in (0, 0.17, 0.33, 0.5)] if n / a.FPS / a.BEAT < lands + 0.05 else [n]
                for moment in moments:
                    t = moment / a.FPS / a.BEAT - lands + 0.04 * (len(word) - 1 - k) - 0.02
                    u = np.clip(t / 0.62 + 1, 0, 1)
                    if u <= 0:
                        continue
                    after = max(t, 0)
                    scale = (0.12 + 1.35 * u**2.2) if t < 0 else 1 + 0.47 * np.exp(-9 * after) * np.cos(11 * after)
                    scale *= 1 + 0.008 * max(n / a.FPS / a.BEAT - 2, 0)
                    turn = 2.6 + (1 - u) * (260 if k % 2 else -220) + 7 * np.exp(-6 * after) * np.sin(16 * after) * (t >= 0)
                    spot = np.array(NOSE) * size * (1 - u**1.6) + home * u**1.6 - (0, size[1] * 0.16 * np.sin(np.pi * u) * (t < 0))
                    one = drawn.resize([max(2, round(v * scale)) for v in drawn.size], Image.LANCZOS).rotate(turn, Image.BICUBIC, expand=True)
                    if len(moments) > 1:
                        one.putalpha(one.getchannel("A").point(lambda v: int(v * 0.45)))
                    place = Image.new("RGBA", size, (0, 0, 0, 0))
                    place.paste(one, (round(spot[0] - one.width / 2), round(spot[1] - one.height / 2)))
                    whole.alpha_composite(place)
    return whole


def lettered(job) -> None:
    """A frame of the title with its words, and the words alone."""
    path, n, out = job
    picture = finished(path)
    over = title_layer(n, picture.size)
    over.save(out / "words" / f"{n:04d}.png")
    Image.alpha_composite(picture.convert("RGBA"), over).convert("RGB").save(out / "frames" / f"{n:04d}.png")


def main(cut: str, words: str, out: str, *folders: str) -> None:
    out, shots = Path(out), CUTS[cut]
    for part in ("frames", "words"):
        (out / part).mkdir(parents=True, exist_ok=True)
        for old in (out / part).glob("????.png"):
            old.unlink()
    found = {p.stem: p for f in folders for p in Path(f).glob("??-???.png")}
    wanted = []
    for shot, begins, beats in shots:
        wanted += [(shot, i) for i in range(round((begins + beats) * a.BEAT * a.FPS) - round(begins * a.BEAT * a.FPS))]
    lost = [f"{shot}-{i:03d}" for shot, i in wanted if f"{shot}-{i:03d}" not in found]
    assert not lost, f"{len(lost)} frames are missing: {lost[:8]}"
    paths = [found[f"{shot}-{i:03d}"] for shot, i in wanted]
    plan = {s["id"]: s for part in ("second", "dandelion") for s in a.PLAN[part]}
    with ProcessPoolExecutor(4) as pool:
        lettering = cut == "title" and words == "yes"
        if lettering:
            list(pool.map(lettered, [(path, n, out) for n, path in enumerate(paths)], chunksize=4))
        for n, picture in enumerate(() if lettering else pool.map(finished, paths, [cut.startswith("worlds")] * len(paths), chunksize=8)):
            shot, i = wanted[n]
            says = WORDS.get(cut, {}).get(shot)
            if words == "yes" and says:
                # The same words over several shots come in only once.
                over = layer(plan[says], n if says == "D14" else i, picture.size)
                over.save(out / "words" / f"{n:04d}.png")
                picture = Image.alpha_composite(picture.convert("RGBA"), over).convert("RGB")
            picture.save(out / "frames" / f"{n:04d}.png")
    score(shots)
    sound = np.tanh(a.total[: int(len(paths) / a.FPS * a.R)] * 0.55)
    with wave.open(str(out / "sound.wav"), "wb") as file:
        file.setnchannels(2), file.setsampwidth(2), file.setframerate(a.R)
        file.writeframes((np.repeat(sound[:, None], 2, 1) * 30000).astype("<i2").tobytes())
    print(cut, len(paths), "frames", round(len(paths) / a.FPS, 2), "s, words:", words)


if __name__ == "__main__":
    main(*sys.argv[1:])
