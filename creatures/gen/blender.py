"""Find Blender and run one of our scripts in it, headless."""

from __future__ import annotations

import os
import re
import subprocess
from pathlib import Path
from typing import Mapping, Sequence

DEFAULT_ROOTS: tuple[Path, ...] = (Path(r"C:\Program Files\Blender Foundation"),)

# The line a script of ours prints as its last act. Blender exits with 0 for many failures, so a
# run only counts when this line is there.
OK_LINE = "GEN_OK"

TAIL_LINES = 20


class BlenderNotFound(RuntimeError):
    pass


class BlenderFailed(RuntimeError):
    pass


def _version(folder: Path) -> tuple[int, ...]:
    return tuple(int(number) for number in re.findall(r"\d+", folder.name))


def find_blender(
    env: Mapping[str, str] = os.environ, roots: Sequence[Path] = DEFAULT_ROOTS
) -> Path:
    """BLENDER_EXE if it names a file; otherwise the blender.exe of the newest installed version."""
    chosen = env.get("BLENDER_EXE")
    if chosen and Path(chosen).is_file():
        return Path(chosen)
    found: list[tuple[tuple[int, ...], Path]] = []
    for root in roots:
        if not root.is_dir():
            continue
        for folder in root.iterdir():
            exe = folder / "blender.exe"
            if exe.is_file():
                found.append((_version(folder), exe))
    if not found:
        where = ", ".join(str(root) for root in roots)
        raise BlenderNotFound(
            f"Blender not found: set BLENDER_EXE to its blender.exe, or install it under {where}"
        )
    return max(found)[1]


def run(
    script: Path,
    args: Sequence[str],
    timeout: float = 600.0,
    outputs: Sequence[Path] = (),
) -> str:
    """Run `script` in Blender with no window and no user settings, and return what it printed.

    `outputs` names the files the script must write. A run that fails removes them, so nothing
    half-written is left, and a run that ends well without writing one of them is a failure too.
    """
    command = [
        str(find_blender()),
        "-b",
        "--factory-startup",
        "--python-exit-code",
        "1",
        "--python",
        str(script),
        "--",
        *args,
    ]
    try:
        done = subprocess.run(
            command, capture_output=True, text=True, timeout=timeout, errors="replace"
        )
        printed = done.stdout + done.stderr
        failed = done.returncode != 0 or OK_LINE not in printed.splitlines()
    except subprocess.TimeoutExpired as late:
        printed = f"Blender did not finish in {timeout:g} s\n{late.stdout or ''}"
        failed = True
    missing = [Path(path).name for path in outputs if not Path(path).is_file()]
    if failed or missing:
        for path in outputs:
            Path(path).unlink(missing_ok=True)
        tail = "\n".join(printed.splitlines()[-TAIL_LINES:])
        if not failed:
            raise BlenderFailed(f"{script.name} did not write {', '.join(missing)}:\n{tail}")
        raise BlenderFailed(f"{script.name} failed in Blender:\n{tail}")
    return printed
