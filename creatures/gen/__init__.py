"""The generator of creatures."""

import os

# Before anything brings numpy in. Its sums here are on arrays of three columns, which more threads do
# not speed up, and each one takes some 20 MB as numpy loads: half a gigabyte on a PC of 24 threads. The
# Blender that the generator starts brings a numpy of its own, and takes this from here.
os.environ.setdefault("OPENBLAS_NUM_THREADS", "1")
