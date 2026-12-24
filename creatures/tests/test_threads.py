"""The generator does its sums with one thread: more take memory and give no speed."""

import os
import subprocess
import sys
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]


def said(**env: str) -> str:
    """What a new process finds once it has brought in the generator."""
    clean = {name: value for name, value in os.environ.items() if name != "OPENBLAS_NUM_THREADS"}
    code = "import gen, os; print(os.environ.get('OPENBLAS_NUM_THREADS'))"
    done = subprocess.run([sys.executable, "-c", code], cwd=ROOT, env=clean | env, capture_output=True, text=True, check=True)
    return done.stdout.strip()


class Threads(unittest.TestCase):
    def test_one_thread_unless_somebody_asks_for_more(self):
        # Blender is started from here and takes it too: it brings its own numpy.
        self.assertEqual(said(), "1")
        self.assertEqual(said(OPENBLAS_NUM_THREADS="4"), "4")
