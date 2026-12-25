"""Runs inside Blender: paints every scene of a previs in one go. <list.json> has the files that stage.py wrote, in the shape of
assets/page/make/bpy_paint.py of L1, which does the painting."""
import json
import sys
import time

import bpy  # noqa: F401  the code below needs it loaded

jobs, tool = sys.argv[sys.argv.index("--") + 1 :][:2]
source = open(tool, encoding="utf-8").read()
code = {"__name__": "tool", "__file__": tool}
exec(compile(source[: source.rindex("main(sys.argv")], tool, "exec"), code)
for path in json.load(open(jobs, encoding="utf-8")):
    began = time.time()
    code["PLAIN"].clear()  # its materials went away with the scene before
    try:
        code["main"](path)
        print("PAINTED", path, round(time.time() - began, 1), "s", flush=True)
    except Exception as wrong:  # one scene that fails does not take the others
        print("FAILED", path, repr(wrong), flush=True)
print("ALL_DONE")
