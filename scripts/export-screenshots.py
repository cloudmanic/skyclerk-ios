#!/usr/bin/env python3
#
# export-screenshots.py
#
# Created on 2026-12-23.
# Copyright © 2026 Cloudmanic Labs, LLC. All rights reserved.
#
"""Copies the pictures the UI tests attached out of a result bundle, as <attachment name>.png."""

import json
import re
import shutil
import subprocess
import sys
import tempfile
from pathlib import Path


def export(bundle, target):
    """Copies every named picture. xcresulttool adds a counter and an id to each name, which are cut off again."""
    target.mkdir(parents=True, exist_ok=True)
    with tempfile.TemporaryDirectory() as folder:
        subprocess.run(["xcrun", "xcresulttool", "export", "attachments", "--path", str(bundle), "--output-path", folder],
                       check=True, stdout=subprocess.DEVNULL)
        for test in json.loads((Path(folder) / "manifest.json").read_text()):
            for item in test["attachments"]:
                name = re.fullmatch(r"(.+)_\d+_[0-9A-F-]{36}\.png", item["suggestedHumanReadableName"])
                if name and not name[1].startswith("UI Snapshot"):
                    shutil.copyfile(Path(folder) / item["exportedFileName"], target / f"{name[1]}.png")
                    print(name[1])


export(Path(sys.argv[1]), Path(sys.argv[2]))
