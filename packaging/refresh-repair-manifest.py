#!/usr/bin/env python3
"""Include the desktop overlay in a QuantumBSD live repair manifest."""

import argparse
import hashlib
import json
from pathlib import Path

MANIFEST = Path("usr/local/share/quantum/branding-update.json")


def refresh(original, overlay):
    entries = json.loads(original.read_text())
    if not isinstance(entries, dict):
        raise ValueError("Expected a map of repair file hashes")
    for path in sorted(overlay.rglob("*")):
        relative = path.relative_to(overlay)
        if path.is_symlink():
            raise ValueError(f"Symbolic link in desktop overlay: {relative}")
        if not path.is_file() or relative == MANIFEST:
            continue
        if relative.parts[:2] != ("usr", "local"):
            raise ValueError(f"File outside the repair scope: {relative}")
        with path.open("rb") as stream:
            entries[relative.as_posix()] = hashlib.file_digest(stream, "sha256").hexdigest()
    return entries


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("original", type=Path)
    parser.add_argument("overlay", type=Path)
    parser.add_argument("output", type=Path)
    args = parser.parse_args()
    with args.output.open("x") as stream:
        json.dump(refresh(args.original, args.overlay), stream, indent=2, ensure_ascii=False, sort_keys=True)
        stream.write("\n")


if __name__ == "__main__":
    main()
