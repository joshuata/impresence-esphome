#!/usr/bin/env -S uv run --script
# /// script
# requires-python = ">=3.12"
# dependencies = []
# ///
"""Strip timestamps from KiCad's Gerber/drill output and zip it reproducibly.

    uv run pack_gerbers.py <gerber-dir> <out.zip>

KiCad stamps every Gerber, drill and job file with the export time, so the
fabrication zip would change on every run. This removes the optional
TF.CreationDate attributes and the dates in the header comments, sets the
job file's (required) CreationDate to a fixed value, and writes the zip with
fixed entry times. The board data itself is untouched.
"""

import re
import sys
import zipfile
from pathlib import Path

FIXED_DATE = "2000-01-01T00:00:00Z"  # placeholder for reproducible builds


def normalise(path: Path) -> bytes:
    text = path.read_text()
    match path.suffix:
        case ".gbr":
            text = re.sub(r"^%TF\.CreationDate,[^*]*\*%\n", "", text, flags=re.M)
            text = re.sub(r"^(G04 Created by KiCad \([^)]*\)) date [^*]*\*", r"\1*", text, flags=re.M)
        case ".drl":
            text = re.sub(r"^; #@! TF\.CreationDate,.*\n", "", text, flags=re.M)
            text = re.sub(r"^(; DRILL file .*?) date \S+$", r"\1", text, flags=re.M)
        case ".gbrjob":
            text = re.sub(r'("CreationDate":\s*")[^"]*(")', rf"\g<1>{FIXED_DATE}\g<2>", text)
    return text.encode()


def main(src: str, out: str) -> None:
    files = sorted(p for p in Path(src).iterdir() if p.is_file())
    with zipfile.ZipFile(out, "w", zipfile.ZIP_DEFLATED) as z:
        for p in files:
            info = zipfile.ZipInfo(p.name, date_time=(1980, 1, 1, 0, 0, 0))
            info.compress_type = zipfile.ZIP_DEFLATED
            z.writestr(info, normalise(p))
    print(f"wrote {out} ({len(files)} files)")


if __name__ == "__main__":
    main(sys.argv[1], sys.argv[2])
