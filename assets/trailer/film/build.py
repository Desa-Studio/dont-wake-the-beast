"""The place the trailer is shot in: the game as it is, and the two scripts that shoot it. The game does not know them: they only exist in
this copy. py -X utf8 assets/trailer/film/build.py [out.rbxl]"""

import json
import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[3]
WORK = Path("D:/desa-studio-trabajo/tanda1/v2/film")
HERE = ROOT / "assets/trailer/film"


def absolute(node: dict) -> None:
    for key, value in node.items():
        if key == "$path":
            node[key] = (ROOT / value).as_posix()
        elif isinstance(value, dict):
            absolute(value)


def main(out: str) -> None:
    project = json.loads((ROOT / "default.project.json").read_text(encoding="utf8"))
    tree = project["tree"]
    absolute(tree)
    tree["ReplicatedStorage"]["FilmShots"] = {"$path": (HERE / "Shots.luau").as_posix()}
    tree["ServerScriptService"]["FilmDirector"] = {"$path": (HERE / "Director.server.luau").as_posix()}
    tree["StarterPlayer"]["StarterPlayerScripts"]["FilmCamera"] = {"$path": (HERE / "Camera.client.luau").as_posix()}
    WORK.mkdir(parents=True, exist_ok=True)
    (WORK / "film.project.json").write_text(json.dumps(project, indent=1), encoding="utf8")
    subprocess.run(["rojo", "build", str(WORK / "film.project.json"), "-o", out], check=True)


main(sys.argv[1] if len(sys.argv) > 1 else str(WORK / "film.rbxl"))
