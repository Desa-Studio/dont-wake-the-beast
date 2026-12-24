"""Builds the laboratory and opens it in a Studio of its own; one that has this same place open is
closed first, and no other.

    py vfxlab/open.py [folder of the place]

Prints the id of the process, which strip.py asks for. Press Play to walk among the effects.
"""
import os
import re
import subprocess
import sys
import time
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent


def studios(place):
    """The ids of the Studios that have `place` open: whatever else is open belongs to somebody else."""
    ask = ("Get-CimInstance Win32_Process -Filter \"Name='RobloxStudioBeta.exe'\" | "
           "ForEach-Object { \"$($_.ProcessId)|$($_.CommandLine)\" }")
    listed = subprocess.run(["powershell", "-NoProfile", "-Command", ask],
                            capture_output=True, text=True, check=True).stdout
    wanted, found = str(place.resolve()).replace("\\", "/").lower(), set()
    for line in listed.splitlines():
        process, _, command = line.partition("|")
        command = command.replace("\\", "/").strip().rstrip('"').lower()
        if process.isdigit() and re.search(r'[\s"]' + re.escape(wanted) + "$", command):
            found.add(int(process))
    return found


def program():
    """The Studio that was installed last."""
    versions = Path(os.environ["LOCALAPPDATA"]) / "Roblox" / "Versions"
    return max(versions.glob("*/RobloxStudioBeta.exe"), key=lambda found: found.stat().st_mtime)


def main(folder):
    folder.mkdir(parents=True, exist_ok=True)
    place = folder.resolve() / "vfxlab.rbxl"
    for own in studios(place):
        subprocess.run(["taskkill", "/PID", str(own), "/F"], capture_output=True, check=True)
        time.sleep(1)
    subprocess.run(["rojo", "build", "vfxlab.project.json", "-o", str(place)], cwd=ROOT, check=True)
    subprocess.Popen([str(program()), str(place)], creationflags=subprocess.DETACHED_PROCESS)
    for _ in range(15):
        time.sleep(1)
        opened = studios(place)
        if opened:
            print("Studio", max(opened))
            return
    sys.exit("Studio did not open")


if __name__ == "__main__":
    main(Path(sys.argv[1]) if len(sys.argv) > 1 else ROOT / "build")
