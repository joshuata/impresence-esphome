#!/usr/bin/env -S uv run --script
# /// script
# requires-python = ">=3.12"
# dependencies = []
# ///
"""Check that every generated output is up to date with its sources.

Run as `mise run check:outputs` (the hk pre-commit hook does). It copies the
staged tree (the git index, what the commit will contain) into a temporary
directory, rebuilds everything there with `mise run --force build`, and
compares each file matched by a task's `outputs` in mise.toml with the staged
copy. Exits 1, listing the stale files, if any differ or are missing.

Your working tree is not touched. The generators are deterministic, so an
unchanged source tree rebuilds to identical bytes.
"""

import hashlib
import os
import subprocess
import sys
import tempfile
import tomllib
from pathlib import Path

ROOT = Path(subprocess.run(["git", "rev-parse", "--show-toplevel"], capture_output=True, text=True,
                           check=True).stdout.strip())


def output_globs() -> list[str]:
    tasks = tomllib.loads((ROOT / "mise.toml").read_text()).get("tasks", {})
    return [g for t in tasks.values() if isinstance(t, dict) for g in t.get("outputs", [])]


def snapshot(base: Path, globs: list[str]) -> dict[str, str]:
    return {str(p.relative_to(base)): hashlib.sha256(p.read_bytes()).hexdigest()
            for g in globs for p in base.glob(g) if p.is_file()}


def main() -> int:
    globs = output_globs()
    with tempfile.TemporaryDirectory(prefix="presence-check-") as t:
        tmp = Path(t)
        # The staged tree, with filters applied (Git LFS files come out as their real content).
        subprocess.run(["git", "checkout-index", "--all", f"--prefix={tmp}/"], cwd=ROOT, check=True)
        staged = snapshot(tmp, globs)
        env = {**os.environ, "MISE_TRUSTED_CONFIG_PATHS": str(tmp)}
        build = subprocess.run(["mise", "run", "--force", "build"], cwd=tmp, env=env,
                               capture_output=True, text=True)
        if build.returncode != 0:
            print(build.stdout[-4000:], build.stderr[-4000:], sep="\n", file=sys.stderr)
            print("check:outputs: the build failed on the staged tree (see above)", file=sys.stderr)
            return 1
        rebuilt = snapshot(tmp, globs)

    stale = sorted(f for f in rebuilt if staged.get(f) != rebuilt[f])
    if stale:
        print("Generated outputs are out of date with their sources:", file=sys.stderr)
        for f in stale:
            print(f"  {f}{'' if f in staged else '  (not staged)'}", file=sys.stderr)
        print("Run `mise run build`, then stage the results.", file=sys.stderr)
        return 1
    print(f"check:outputs: {len(rebuilt)} outputs up to date")
    return 0


if __name__ == "__main__":
    sys.exit(main())
