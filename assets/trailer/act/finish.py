"""What goes over the frames of night.py, and a stand-in for their sound, made with numbers: whoever does the sound will change it.
py -X utf8 assets/trailer/act/finish.py <folder out> <folders in...>"""

import sys
import wave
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


def main(out: str, *folders: str) -> None:
    out = Path(out)
    (out / "frames").mkdir(parents=True, exist_ok=True)
    found = sorted((p for f in folders for p in Path(f).glob("*.png")), key=lambda p: p.name)
    names = [p.stem for p in found]
    assert names == [f"{i:04d}" for i in range(len(names))], "a frame is missing or is twice"
    for path in found:
        finished(path).save(out / "frames" / path.name)
    # sneak from beat 0, shush from 3, lift from 6 and carry from 9
    for k in range(4):
        a.put(a.snore(1.1), 0.3 + 3 * k, 0.55)
    for k in range(3):
        a.put(a.tick(720 + 60 * k), k + 0.02, 0.4), a.put(a.tick(720), 9 + k, 0.4), a.put(a.thump(58, 0.25), 9 + k, 0.55)
    a.put(a.tick(1500, 0.16), 2.0, 0.6)  # the slipper squeaks
    a.put(a.hiss(0.5, soft=20), 4.45, 0.5)  # shhh
    a.put(a.hiss(0.6, True, 60), 6.8, 0.5), a.put(a.thump(), 8.3, 1.0)
    sound = np.tanh(a.total[: int(len(found) / a.FPS * a.R)] * 0.55)
    with wave.open(str(out / "sound.wav"), "wb") as file:
        file.setnchannels(2), file.setsampwidth(2), file.setframerate(a.R)
        file.writeframes((np.repeat(sound[:, None], 2, 1) * 30000).astype("<i2").tobytes())
    print(len(found), "frames", round(len(found) / a.FPS, 2), "s")


main(*sys.argv[1:])
