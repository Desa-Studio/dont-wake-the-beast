"""The edit, with what Windows brings to cut video: nothing to install. It reads the shots of shots.json and the takes film/takes.py found.
py -X utf8 assets/trailer/cut/cut.py trailer|clip1|clip2|clip3 [last shot]     into D:/desa-studio-trabajo/tanda1/v2/salida
With a last shot it cuts only up to it, to show how it goes while the rest has no take."""

import json
import shutil
import subprocess
import sys
from pathlib import Path

import words

HERE = Path(__file__).resolve().parent
WORK = Path("D:/desa-studio-trabajo/tanda1/v2")
FPS = 60
PLAN = json.loads((HERE.parent / "shots.json").read_text(encoding="utf8"))
BEAT = 60 / PLAN["bpm"]
# The far biomes share the shot A9, two beats each.
SPLIT = {"A9": ["A9a", "A9b", "A9c", "A9d"]}


def pieces(name: str) -> list[dict]:
    """Every shot of the edit with the frame it begins on and how many it lasts, rounded from the start so that no error adds up."""
    listed = PLAN["trailer"] if name == "trailer" else [{**s, "id": name + s["id"]} for s in PLAN["clips"][name]["shots"]]
    made, at = [], 0.0
    for shot in listed:
        first, at = round(at * FPS), at + (shot["beats"] * BEAT if "beats" in shot else shot["seconds"])
        made.append({**shot, "from": first, "frames": round(at * FPS) - first})
    return made


def title(room: float, most: int) -> list[tuple[str, int, str]]:
    """The name of the game in two lines, cut near its middle, wherever that is: it may change (V2-D04)."""
    said = PLAN["title"].split(" ")
    cut = min(range(1, len(said)), key=lambda i: abs(len(" ".join(said[:i])) - len(PLAN["title"]) / 2))
    high, low = " ".join(said[:cut]), " ".join(said[cut:])
    size = min(words.size_for(high, room, most), words.size_for(low, room, most))
    return [(high, size, "title"), (low, size, "gold")]


def lettering(piece: dict, screen: tuple[int, int], folder: Path) -> list[dict]:
    """The pictures of the words of a shot, each with its frame and how many it stays."""
    wide, tall = screen
    is_title = piece.get("tone") == "title"
    if "text" not in piece and not is_title:
        return []
    # The first words wait until the picture has been seen; the title, for the second beat.
    wait = 26 if piece["id"] == "A1" else round(BEAT * FPS) if is_title else 0
    lines = title(wide * 0.84, 230) if is_title else [(piece["text"], words.size_for(piece["text"], wide * 0.8, 150), piece["tone"])]
    drawn = words.block(lines, 3 if is_title else 4)
    # With the bar of sleep in the shot, under it.
    middle = (0.5, 0.42 if is_title else 0.18 if tall > wide else 0.25 if piece.get("bar") else 0.15)
    begins, stays = piece["from"] + wait, piece["frames"] - wait
    leaves = 0 if is_title else 5
    made = []

    def put(first: int, count: int, **how) -> None:
        path = folder / f"{piece['id']}-{first}.png"
        words.placed(drawn, screen, middle, **how).save(path, compress_level=1)
        made.append({"file": str(path), "from": begins + first, "frames": count})

    for frame in range(words.POP):
        put(frame, 1, scale=words.bounce(frame), alpha=min(1, (frame + 1) / 4))
    put(words.POP, stays - words.POP - leaves)
    for frame in range(leaves):
        put(stays - leaves + frame, 1, alpha=1 - (frame + 1) / (leaves + 1))
    return made


def cover(found: dict, screen: tuple[int, int]) -> list[float]:
    """Where the take goes to fill the whole video: Studio records a few rows less, which would be left black."""
    scale = max(screen[0] / found["width"], screen[1] / found["height"])
    across, down = found["width"] * scale, found["height"] * scale
    return [(screen[0] - across) / 2, (screen[1] - down) / 2, across, down]


def light(video: Path, screen: tuple[int, int], seconds: float) -> Path:
    """A copy a phone receives: 720 lines, or columns when upright, and less than 20 MB."""
    copy = video.with_name(f"{video.stem}-720p.mp4")
    size = [str(side * 2 // 3) for side in screen]
    bitrate = min(8_000_000, int(17e6 * 8 / seconds))
    subprocess.run(["powershell", "-NoProfile", "-ExecutionPolicy", "Bypass", "-File", str(HERE / "small.ps1"), str(video), str(copy), *size, str(bitrate)], check=True)
    return copy


def main(name: str, last_shot: str | None = None) -> None:
    takes = json.loads((WORK / "takes.json").read_text())
    screen = (1920, 1080) if name == "trailer" else (1080, 1920)
    folder = WORK / "letras" / name
    shutil.rmtree(folder, ignore_errors=True)
    folder.mkdir(parents=True)
    clips, overlays = [], []
    listed = pieces(name)
    if last_shot:
        listed = listed[: [piece["id"] for piece in listed].index(last_shot) + 1]
    for piece in listed:
        ids = SPLIT.get(piece["id"], [piece["id"]])
        for i, take in enumerate(ids):
            first, last = (piece["from"] + round(piece["frames"] * n / len(ids)) for n in (i, i + 1))
            # A shot of a clip is a part of a longer take.
            take, skip = piece.get("take", take), piece.get("at", 0)
            found = takes.get(take)
            if found is None:
                sys.exit(f"cut: there is no take of {take}")
            spare = found["seconds"] - skip - (last - first) / FPS
            if spare < -0.02:
                sys.exit(f"cut: the take of {take} is {-spare:.2f} s short")
            clips.append({"id": take, "file": str(WORK / found["file"]), "from": found["from"] + skip, "frames": last - first, "cover": cover(found, screen)})
        overlays += lettering(piece, screen, folder)
    out = WORK / "salida" / f"{name}{'-' + last_shot if last_shot else ''}.mp4"
    out.parent.mkdir(exist_ok=True)
    job = folder / "job.json"
    job.write_text(json.dumps({"width": screen[0], "height": screen[1], "fps": FPS, "bitrate": 24_000_000, "out": str(out), "clips": clips, "overlays": overlays}))
    subprocess.run(["powershell", "-NoProfile", "-ExecutionPolicy", "Bypass", "-File", str(HERE / "cut.ps1"), str(job)], check=True)
    seconds = sum(c["frames"] for c in clips) / FPS
    copy = light(out, screen, seconds)
    print(out, seconds, "s;", copy.name, round(copy.stat().st_size / 1e6, 1), "MB")


main(*sys.argv[1:3])
