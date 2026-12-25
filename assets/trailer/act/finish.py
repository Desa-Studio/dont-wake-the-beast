"""What goes over the frames of night.py, and a stand-in for their sound, made with numbers: whoever does the sound will change it.
py -X utf8 assets/trailer/act/finish.py <folder out> <folders in...>"""

import sys
import wave
from concurrent.futures import ProcessPoolExecutor
from pathlib import Path

import numpy as np
from PIL import Image, ImageFilter

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "previs"))
import animatic as a  # noqa: E402


def finished(path: Path) -> Image.Image:
    """The light spills a little, the middle warms up, and the corners fall."""
    x = np.asarray(Image.open(path).convert("RGB"), np.float32) / 255
    h, w = x.shape[:2]
    bright = Image.fromarray((np.clip(x - 0.62, 0, 1) / 0.38 * 255).astype(np.uint8))
    halo = sum(np.asarray(bright.filter(ImageFilter.GaussianBlur(w * r)), np.float32) / 255 * k for r, k in ((0.006, 0.16), (0.03, 0.22)))
    x = 1 - (1 - x) * (1 - halo)
    grey = x.mean(2, keepdims=True)
    x = grey + (x - grey) * 1.1
    v, u = np.mgrid[-1 : 1 : h * 1j, -1 : 1 : w * 1j]
    x = x * (1 - 0.26 * np.clip((u * u + v * v)[..., None] - 0.45, 0, 1))
    return Image.fromarray((np.clip(x * 1.06, 0, 1) * 255).astype(np.uint8))


# The cut of night.py: each shot, the beat of its performance it starts at, and how many beats it lasts.
CUT = (("01", 0.6, 2.0), ("02", 2.6, 2.4), ("03", 0, 3), ("04", 0, 4.5), ("05", 0, 3), ("06", 0, 1.5), ("07", 1.5, 2.5), ("08", 0, 4), ("09", 0, 4), ("10", 0, 1.5), ("11", 0, 2))


def score() -> None:
    """Each sound by the beat of the performance it belongs to."""
    start, at = {}, 0.0
    for shot, begins, beats in CUT:
        start[shot], at = at - begins, at + beats

    def put(sound, shot, beat, gain):
        a.put(sound, start[shot] + beat, gain)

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


def main(out: str, *folders: str) -> None:
    out = Path(out)
    (out / "frames").mkdir(parents=True, exist_ok=True)
    for old in (out / "frames").glob("*.png"):
        old.unlink()
    found = sorted((p for f in folders for p in Path(f).glob("??-???.png")), key=lambda p: p.name)
    names, wanted = [p.stem for p in found], []
    for shot, begins, beats in CUT:
        wanted += [f"{shot}-{i:03d}" for i in range(round((begins + beats) * a.BEAT * a.FPS) - round(begins * a.BEAT * a.FPS))]
    assert names == wanted, sorted(set(wanted) ^ set(names))[:12]
    with ProcessPoolExecutor(4) as pool:
        for i, picture in enumerate(pool.map(finished, found, chunksize=8)):
            picture.save(out / "frames" / f"{i:04d}.png")
    score()
    sound = np.tanh(a.total[: int(len(found) / a.FPS * a.R)] * 0.55)
    with wave.open(str(out / "sound.wav"), "wb") as file:
        file.setnchannels(2), file.setsampwidth(2), file.setframerate(a.R)
        file.writeframes((np.repeat(sound[:, None], 2, 1) * 30000).astype("<i2").tobytes())
    print(len(found), "frames", round(len(found) / a.FPS, 2), "s")


if __name__ == "__main__":
    main(*sys.argv[1:])
