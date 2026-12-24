"""Finds the shots of a recording by their slates, green before the first frame and red after the last, and writes where each one is.
py -X utf8 assets/trailer/film/takes.py <video> "<what the director answered>" [takes.json]     its pts.json, beside it as <video>.json
py -X utf8 assets/trailer/film/takes.py sheet <video> <from> <to> <count> <out.png>     a sheet of frames, to look at"""

import json
import re
import struct
import subprocess
import sys
import tempfile
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFont

HERE = Path(__file__).resolve().parent


def frames(video: str, times: list[float], width: int = 0) -> tuple[list[Image.Image], list[str]]:
    """The frames of a video at those seconds, and what it is like. Four readers at once: each frame takes half a second, and Windows
    gives only the whole frames of the video, one in 180, to who asks for many together."""
    parts = [times[i::4] for i in range(4) if times[i::4]]
    with ThreadPoolExecutor(4) as pool:
        read = list(pool.map(lambda part: some(video, part, width), parts))
    return [read[n % 4][0][n // 4] for n in range(len(times))], read[0][1]


def some(video: str, times: list[float], width: int) -> tuple[list[Image.Image], list[str]]:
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


def sizes(data: bytes) -> list[int]:
    """How many bytes each frame of an MP4 takes: the sizes in the box `stsz` of the track that has whole frames, the picture."""

    def boxes(at: int, end: int):
        while at < end:
            size, kind = struct.unpack(">I4s", data[at : at + 8])
            head = 8
            if size == 1:
                size, head = struct.unpack(">Q", data[at + 8 : at + 16])[0], 16
            yield kind.decode("latin"), at + head, at + (size or end - at)
            at += size or end - at

    def inside(path: list[str], at: int, end: int):
        for kind, first, last in boxes(at, end):
            if kind == path[0]:
                yield from inside(path[1:], first, last) if path[1:] else [(first, last)]

    for first, last in inside(["moov", "trak", "mdia", "minf", "stbl"], 0, len(data)):
        found = {kind: at for kind, at, _ in boxes(first, last)}
        if "stss" in found:
            count = struct.unpack(">I", data[found["stsz"] + 8 : found["stsz"] + 12])[0]
            return list(struct.unpack(f">{count}I", data[found["stsz"] + 12 : found["stsz"] + 12 + 4 * count]))
    return []


def find(video: str, said: str, out: Path) -> None:
    """`said` is what the director answered: each shot and the second it began, by the clock of the server. The first slate of the
    recording says when that clock was at its start, and pts.json which frames there are."""
    shots = [(name, float(at)) for name, at in zip(said.split()[::2], said.split()[1::2])]
    listed = Path(video).with_suffix(".json")
    real = [p["pts"] / 90000 for p in json.loads(listed.read_text())]
    weights = sizes(Path(video).read_bytes())
    length, wide, tall = frames(video, [0], 64)[1][:3]
    # Slowly up to the first slate, and then frame by frame to its end.
    green = None
    for low in np.arange(0, float(length), 2.0):
        times = np.arange(low, min(low + 2, float(length) - 0.1), 0.2).tolist()
        colours = [slate(p) for p in frames(video, times, 64)[0]]
        if "g" in colours:
            green = times[colours.index("g")]
            break
    if green is None:
        sys.exit("takes: there is no slate")
    near = [t for t in real if green <= t <= green + 0.5]
    start = next(t for t, p in zip(near, frames(video, near, 64)[0]) if slate(p) != "g")
    takes = json.loads(out.read_text()) if out.exists() else {}
    for (name, at), last in zip(shots, lengths(shots)):
        begins = start + at - shots[0][1]
        inside = [t for t in real if begins <= t < begins + last]
        gaps = np.diff(inside)
        takes[name] = {"file": f"takes/{Path(video).name}", "from": round(begins + 0.05, 4), "seconds": round(last - 0.2, 3), "width": int(wide), "height": int(tall)}
        # Studio draws nothing while its window is minimized: a still picture weighs next to nothing.
        weight = np.median([w for t, w in zip(real, weights) if begins <= t < begins + last] or [0])
        if weight < 2_000:
            print(f"{name}: DEAD, the picture stands still")
            del takes[name]
            continue
        print(f"{name}: from {begins:.2f}, {last} s, {len(inside) / last:.0f} frames a second, the longest gap {1000 * max(gaps, default=0):.0f} ms")
    out.write_text(json.dumps(takes, indent=2))


def lengths(shots: list[tuple[str, float]]) -> list[float]:
    """How long each shot is, as Shots.luau says."""
    text = (HERE / "Shots.luau").read_text(encoding="utf8")
    biome = float(re.search(r"local function biome.*?seconds = ([\d.]+)", text, re.S)[1])
    found = [re.search(rf"Shots\.{name} = {{\s*(?:--[^\n]*\s*)*seconds = ([\d.]+)", text) for name, _ in shots]
    return [float(m[1]) if m else biome for m in found]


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
    find(sys.argv[1], sys.argv[2], Path(sys.argv[3] if len(sys.argv) > 3 else "D:/desa-studio-trabajo/tanda1/v2/takes.json"))
