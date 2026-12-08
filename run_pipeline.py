#!/usr/bin/env python
"""One-command entry point:  python run_pipeline.py [--no-figures] [--no-dashboard]"""
import argparse
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent / "src"))

from ukpay import pipeline  # noqa: E402

if __name__ == "__main__":
    ap = argparse.ArgumentParser(description=__doc__)
    ap.add_argument("--no-figures", action="store_true", help="skip matplotlib figures")
    ap.add_argument("--no-dashboard", action="store_true", help="skip the HTML dashboard build")
    a = ap.parse_args()
    pipeline.run(make_figures=not a.no_figures, make_dashboard=not a.no_dashboard)
