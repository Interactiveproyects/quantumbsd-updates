#!/usr/local/bin/python3.12
"""Build the QuantumBSD desktop channel on an amd64 FreeBSD build machine."""

import argparse
import hashlib
import json
from pathlib import Path
import shutil
import subprocess
import tempfile

PKG = "/usr/local/sbin/pkg-static"
NAME = "quantum-game-bar"
VERSION_FILE = Path("usr/local/share/quantum/game-bar-version")
TOOLS = {"usr/local/bin/quantum-theme", "usr/local/bin/quantum-optimize"}
PREFIXES = ("usr/local/etc/xdg/quickshell/quantum/", "usr/local/share/backgrounds/quantum/")


def create(root, destination, version):
    files = {"/" + str(path.relative_to(root)): "-" for path in root.rglob("*") if path.is_file()}
    spec = {
        "name": NAME, "version": version, "origin": f"misc/{NAME}",
        "comment": "Actualizaciones del escritorio QuantumBSD",
        "desc": "La Barra de Juego, las mejoras del escritorio y los estilos de QuantumBSD.",
        "maintainer": "QuantumBSD <quantumbsd@users.noreply.github.com>",
        "www": "https://quantumbsd.sourceforge.io/",
        "prefix": "/usr/local", "files": files,
    }
    with tempfile.NamedTemporaryFile(mode="w", dir=root.parent) as manifest:
        json.dump(spec, manifest)
        manifest.flush()
        subprocess.run([PKG, "create", "-M", manifest.name, "-r", str(root), "-o", str(destination)], check=True)
    return destination / f"{NAME}-{version}.pkg"


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("version")
    parser.add_argument("key", type=Path)
    parser.add_argument("out", type=Path)
    args = parser.parse_args()
    if not args.version.isdecimal() or int(args.version) <= 3:
        parser.error("La versión del catálogo debe ser un entero mayor a 3.")
    source = Path(__file__).resolve().parent.parent / "components"
    args.out.mkdir()
    repository = args.out / "repository"
    bootstrap = args.out / "bootstrap"
    repository.mkdir()
    bootstrap.mkdir()
    with tempfile.TemporaryDirectory() as work:
        desktop = Path(work) / "desktop"
        seed = Path(work) / "seed"
        for root, version in ((desktop, args.version), (seed, "3")):
            stamp = root / VERSION_FILE
            stamp.parent.mkdir(parents=True)
            stamp.write_text(version + "\n")
        for f in sorted(source.rglob("*")):
            if f.is_symlink():
                raise ValueError(f"Ruta simbólica en el paquete: {f}")
            if not f.is_file():
                continue
            relative = f.relative_to(source)
            if str(relative) not in TOOLS and not str(relative).startswith(PREFIXES):
                raise ValueError(f"Ruta fuera del escritorio: {relative}")
            dest = desktop / relative
            dest.parent.mkdir(parents=True, exist_ok=True)
            shutil.copy2(f, dest)
        create(desktop, repository, args.version)
        base = create(seed, bootstrap, "3")
        with base.open("rb") as stream:
            digest = hashlib.file_digest(stream, "sha256").hexdigest()
        (bootstrap / "seed.sha256").write_text(f"{digest}  {base.name}\n")
    subprocess.run([PKG, "repo", str(repository), str(args.key.resolve())], check=True)


if __name__ == "__main__":
    main()
