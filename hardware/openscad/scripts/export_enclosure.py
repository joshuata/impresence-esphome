#!/usr/bin/env -S uv run --script
# /// script
# requires-python = ">=3.12"
# dependencies = []
# ///
"""Build the print files in hardware/enclosure/ from the OpenSCAD source.

Run it as `mise run enclosure`. Every STL is in print orientation:

- presence-enclosure-base.stl, presence-enclosure-cover.stl
- presence-wedge-<tilt>deg.stl for each tilt in WEDGE_TILTS
- presence-wall-wedge.stl: flat-wall wedge at its default tilt
- presence-enclosure.3mf: OrcaSlicer project, plate 1 the case, then one plate
  per corner wedge tilt, then the wall wedge; print settings from
  orca/project_settings.config
- presence-enclosure.scad, presence-wedge.scad, presence-wall-wedge.scad:
  single files for MakerWorld

Needs OpenSCAD (snapshot, Manifold backend) on PATH, or set OPENSCAD.
"""

import os
import subprocess
import tempfile
from pathlib import Path

import flatten_scad
import make_3mf

HERE = Path(__file__).resolve().parent.parent  # hardware/openscad
OUT = HERE.parent / "enclosure"
OPENSCAD = os.environ.get("OPENSCAD", "openscad")
WEDGE_TILTS = (0, 30)


def render(scad: Path, name: str, tmp: Path, *defines: str) -> Path:
    """Render to an ASCII STL in tmp (for the 3MF) and a binary STL in OUT."""
    args = [OPENSCAD, "--backend=manifold", "-q"]
    for d in defines:
        args += ["-D", d]
    ascii_stl = tmp / f"{name}.stl"
    subprocess.run([*args, "--export-format", "asciistl", "-o", ascii_stl, scad], check=True)
    subprocess.run([*args, "--export-format", "binstl", "-o", OUT / f"{name}.stl", scad], check=True)
    return ascii_stl


def main() -> None:
    with tempfile.TemporaryDirectory() as t:
        tmp = Path(t)
        plates: list[str] = []
        # include (not use) so the model's $fa/$fs apply; part="none" silences its own output
        for n, name in ((1, "presence-enclosure-base"), (2, "presence-enclosure-cover")):
            wrapper = tmp / f"plate{n}.scad"
            wrapper.write_text(f'include <{HERE / "enclosure.scad"}>\npart = "none";\nmw_plate_{n}();\n')
            plates.append(f"1:{name}:{render(wrapper, name, tmp)}")
        for i, tilt in enumerate(WEDGE_TILTS, start=2):
            name = f"presence-wedge-{tilt}deg"
            stl = render(HERE / "wedge.scad", name, tmp, 'part="print"', f"wedge_tilt={tilt}")
            plates.append(f"{i}:{name}:{stl}")
        name = "presence-wall-wedge"
        stl = render(HERE / "wall_wedge.scad", name, tmp, 'part="print"')
        plates.append(f"{len(WEDGE_TILTS) + 2}:{name}:{stl}")
        make_3mf.main(str(OUT / "presence-enclosure.3mf"), str(HERE / "orca" / "project_settings.config"), plates)

    for model in ("enclosure", "wedge", "wall_wedge"):
        flatten_scad.main(str(HERE / f"{model}.scad"), str(OUT / f"presence-{model.replace('_', '-')}.scad"))
    print(f"wrote print files in {OUT}")


if __name__ == "__main__":
    main()
