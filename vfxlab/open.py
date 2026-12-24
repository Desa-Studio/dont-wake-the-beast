"""Builds the laboratory and opens it in a Studio of its own; the one it opened before is closed first.

    py vfxlab/open.py [folder of the place]

Prints the id of the process, which strip.py asks for. Press Play to walk among the effects.
"""
import os
import subprocess
import sys
import time
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent


def studios():
    listed = subprocess.run(["tasklist", "/FI", "IMAGENAME eq RobloxStudioBeta.exe", "/FO", "CSV", "/NH"],
                            capture_output=True, text=True).stdout
    return {int(line.split('","')[1]) for line in listed.splitlines() if line.startswith('"Roblox')}


def program():
    """The Studio that was installed last."""
    versions = Path(os.environ["LOCALAPPDATA"]) / "Roblox" / "Versions"
    return max(versions.glob("*/RobloxStudioBeta.exe"), key=lambda found: found.stat().st_mtime)


def main(folder):
    folder.mkdir(parents=True, exist_ok=True)
    note, place = folder / "studio.pid", folder / "vfxlab.rbxl"
    own = note.read_text().strip() if note.exists() else ""
    if own and int(own) in studios():
        subprocess.run(["taskkill", "/PID", own, "/F"], capture_output=True, check=True)
        time.sleep(1)
    subprocess.run(["rojo", "build", "vfxlab.project.json", "-o", str(place)], cwd=ROOT, check=True)
    before = studios()
    subprocess.Popen([str(program()), str(place)], creationflags=subprocess.DETACHED_PROCESS)
    for _ in range(60):
        time.sleep(0.5)
        new = studios() - before
        if new:
            note.write_text(str(max(new)))
            print("Studio", max(new))
            return
    sys.exit("Studio did not open")


if __name__ == "__main__":
    main(Path(sys.argv[1]) if len(sys.argv) > 1 else ROOT / "build")
