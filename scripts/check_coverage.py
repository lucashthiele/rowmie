#!/usr/bin/env python3
"""Fails when the test coverage of the app's logic is not above the minimum.

Usage: scripts/check_coverage.py <path to .xcresult> [--min 90]

Out of the count, because a unit test would say nothing useful about them:
  - SwiftUI views and design tokens;
  - the Firebase adapters, which need the emulator (LUC-147), and the app entry point;
  - inside the remaining files, colors, icons and relative heights, and sample data for previews.
"""
import argparse
import json
import re
import subprocess
import sys

IGNORED_FILES = re.compile(
    r"(View|Components|Steps|BlockRow|BlockSheet|Skeleton)\.swift$"
    r"|/(SessionDetailProfile|SessionEditorProfile|RWTheme|rowmieApp|CloudSession|FirestoreDocumentStore)\.swift$"
)
IGNORED_FUNCTIONS = re.compile(
    r"\.(color|colorBackground|fg|bg|symbol|icon|intensity)\.getter$"
    r"|Mock\.|\.mock(\w*)(\.getter|\(.*\))$"
)
# Closures are already part of the lines of the function that contains them.
NESTED = re.compile(r"^(implicit )?closure #")


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("result")
    parser.add_argument("--min", type=float, default=90)
    args = parser.parse_args()

    report = json.loads(subprocess.check_output(["xcrun", "xccov", "view", "--report", "--json", args.result]))
    app = next((t for t in report["targets"] if t["name"] == "rowmie.app"), None)
    if app is None:
        sys.exit("No coverage for rowmie.app in this result bundle.")

    rows = []
    for file in app["files"]:
        if IGNORED_FILES.search(file["path"]):
            continue
        ignored = [f for f in file["functions"]
                   if IGNORED_FUNCTIONS.search(f["name"]) and not NESTED.match(f["name"])]
        lines = file["executableLines"] - sum(f["executableLines"] for f in ignored)
        covered = file["coveredLines"] - sum(f["coveredLines"] for f in ignored)
        if lines > 0:
            rows.append((covered / lines * 100, covered, lines, file["name"]))
    if not rows:
        sys.exit("No logic files found in the coverage report.")

    for percent, covered, lines, name in sorted(rows):
        print(f"{percent:6.1f}%  {covered:4}/{lines:<4}  {name}")
    total = sum(r[1] for r in rows) / sum(r[2] for r in rows) * 100
    print(f"\nLogic coverage: {total:.1f}% (must be above {args.min:g}%). Whole app: {app['lineCoverage'] * 100:.1f}%.")
    if total <= args.min:
        sys.exit("Coverage is too low.")


if __name__ == "__main__":
    main()
