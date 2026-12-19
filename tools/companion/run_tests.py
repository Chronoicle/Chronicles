"""Run every companion test: python tools/companion/run_tests.py (each part is its own top-level folder)."""
import sys, unittest
from pathlib import Path

here = Path(__file__).resolve().parent
suite = unittest.TestSuite()
for part in ("notes", "bridge", "relay", "tests"):
    if (here / part).is_dir():
        suite.addTests(unittest.defaultTestLoader.discover(str(here / part), pattern="test_*.py", top_level_dir=str(here / part)))
sys.exit(not unittest.TextTestRunner(verbosity=1).run(suite).wasSuccessful())
