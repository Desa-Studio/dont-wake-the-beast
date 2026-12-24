"""Finds the shots of a recording by their slates, green before the first frame and red after the last, and writes where each one is.
py -X utf8 assets/trailer/film/takes.py <video> <shot,shot,...> [takes.json]
py -X utf8 assets/trailer/film/takes.py sheet <video> <from> <to> <count> <out.png>     a sheet of frames, to look at"""

import json
import subprocess
import sys
import tempfile
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFont

HERE = Path(__file__).resolve().parent
COARSE, FINE = 1 / 8, 1 / 60


def frames(video: str, times: list[float], width: int = 0) -> tuple[list[Image.Image], list[str]]:
    with tempfile.TemporaryDirectory() as folder:
        listed = Path(folder) / "times.txt"
        listed.write_text("\n".join(f"{t:.4f}" for t in times))
        command = ["powershell", "-NoProfile", "-ExecutionPolicy", "Bypass", "-File", str(HERE / "frames.ps1"), str(Path(video)), folder, str(listed), str(width)]
        said = subprocess.run(command, check=True, capture_output=True, text=True, errors="replace").stdout.split()
        return [Image.open(Path(folder) / f"t{n}.png").convert("RGB").copy() for n in range(len(times))], said


def slate(picture: Image.Image) -> str:
    """g or r when nearly the whole picture is that pure colour, and - when it is a picture."""
    pixels = np.asarray(picture, float)
    r, g, b = (pixels[..., i] for i in range(3))
    if ((g > 170) & (r < 90) & (b < 90)).mean() > 0.9:
        return "g"
    return "r" if ((r > 170) & (g < 90) & (b < 90)).mean() > 0.9 else "-"


def edge(video: str, low: float, high: float, colour: str, leaves: bool) -> float:
    """The first frame between two seconds where the slate `colour` is over, or has begun."""
    times = np.arange(low, high + FINE, FINE).tolist()
    for t, picture in zip(times, frames(video, times, 64)[0]):
        if (slate(picture) == colour) != leaves:
            return t
    return high


def find(video: str, names: list[str], out: Path) -> None:
    length = float(frames(video, [0], 64)[1][0])
    times = np.arange(0, length - 0.05, COARSE).tolist()
    seen = "".join(slate(p) for p in frames(video, times, 64)[0])
    print(seen)
    takes = json.loads(out.read_text()) if out.exists() else {}
    said, at = frames(video, [0], 64)[1], 0
    for name in names:
        green = seen.find("g", at)
        first = seen.find("-", green)
        red = seen.find("r", first)
        if min(green, first, red) < 0:
            print(f"{name}: no slate")
            return
        begins = edge(video, times[first - 1], times[first], "g", True)
        ends = edge(video, times[red - 1], times[red], "r", False)
        takes[name] = {"file": f"takes/{Path(video).name}", "from": round(begins, 4), "seconds": round(ends - begins, 4), "width": int(said[1]), "height": int(said[2])}
        print(name, takes[name])
        at = red
    out.write_text(json.dumps(takes, indent=2))


def sheet(video: str, first: float, last: float, count: int, out: str) -> None:
    times = np.linspace(first, last, count).tolist()
    pictures, said = frames(video, times, 640)
    print(*said)
    w, h = pictures[0].size
    across = 3 if w > h else 6
    whole = Image.new("RGB", (across * w, -(-count // across) * h))
    pen, font = ImageDraw.Draw(whole), ImageFont.truetype("arialbd.ttf", 26)
    for n, (t, picture) in enumerate(zip(times, pictures)):
        spot = (n % across * w, n // across * h)
        whole.paste(picture, spot)
        pen.text((spot[0] + 10, spot[1] + h - 38), f"{t:.2f} s", "white", font, stroke_width=3, stroke_fill="black")
    whole.save(out)


if sys.argv[1] == "sheet":
    sheet(sys.argv[2], float(sys.argv[3]), float(sys.argv[4]), int(sys.argv[5]), sys.argv[6])
else:
    find(sys.argv[1], sys.argv[2].split(","), Path(sys.argv[3] if len(sys.argv) > 3 else "D:/desa-studio-trabajo/tanda1/v2/takes.json"))
