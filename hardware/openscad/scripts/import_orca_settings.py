#!/usr/bin/env -S uv run --script
# /// script
# requires-python = ">=3.12"
# dependencies = []
# ///
"""Copy the print settings from the OrcaSlicer project back into the source.

Run it as `mise run enclosure-settings` after changing a setting in OrcaSlicer
and saving hardware/enclosure/presence-enclosure.3mf. It extracts
Metadata/project_settings.config into hardware/openscad/orca/, the file
`mise run enclosure` builds the 3MF from; commit it with the rebuilt 3MF.
"""

import json
import zipfile
from pathlib import Path

HERE = Path(__file__).resolve().parent.parent  # hardware/openscad
PROJECT = HERE.parent / "enclosure" / "presence-enclosure.3mf"
SETTINGS = HERE / "orca" / "project_settings.config"


def main() -> None:
    with zipfile.ZipFile(PROJECT) as z:
        data = z.read("Metadata/project_settings.config")
    json.loads(data)  # fail loudly on anything that is not the settings JSON
    if SETTINGS.exists() and SETTINGS.read_bytes() == data:
        print("settings unchanged")
        return
    SETTINGS.write_bytes(data)
    print(f"updated {SETTINGS}; run `mise run enclosure` and commit both")


if __name__ == "__main__":
    main()
