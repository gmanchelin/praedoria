"""Vérifie l'habillage livré (T18a) dans data/images.

Usage : python tools/art/interface/verifier.py [racine_images]

Pour chaque image attendue (liste de generer.build_all) :
  - le fichier existe, a la bonne taille, n'utilise que la palette, alpha 0 ou 255 ;
  - il est identique, pixel pour pixel, à ce que produisent les scripts (images reproductibles) ;
  - icônes 8×8 : 5 couleurs au plus (bible artistique).
Signale aussi les PNG présents dans interface/ ou decors/ que les scripts ne produisent pas.
Code de sortie 0 si tout va bien, 1 sinon.
"""
from __future__ import annotations

import sys
from pathlib import Path

from PIL import Image

from generer import build_all
from pixel import ROOT, check_image, pixels

MAX_ICON_COLORS = 5


def opaque_colors(img: Image.Image) -> set[tuple[int, int, int]]:
    return {(r, g, b) for (r, g, b, a) in pixels(img) if a == 255}


def check_file(path: Path, canvas, size: tuple[int, int], rel: str) -> list[str]:
    if not path.exists():
        return ["fichier absent"]
    with Image.open(path) as img:
        img.load()
        errors = check_image(img, size)
        if errors:
            return errors
        if pixels(img) != pixels(canvas.to_image()):
            errors.append("différente de ce que produisent les scripts (relancer generer.py)")
        if rel.startswith("interface/icones/"):
            n = len(opaque_colors(img))
            if n > MAX_ICON_COLORS:
                errors.append(f"{n} couleurs (icône : {MAX_ICON_COLORS} au plus)")
    return errors


def main() -> int:
    root = Path(sys.argv[1]) if len(sys.argv) > 1 else ROOT / "data" / "images"
    expected = build_all()
    failures = 0
    for rel, (canvas, size) in expected.items():
        errors = check_file(root / rel, canvas, size, rel)
        status = "ok" if not errors else "ÉCHEC : " + " ; ".join(errors)
        print(f"{rel:48s} {size[0]:>3}x{size[1]:<3} {status}")
        failures += bool(errors)
    for folder in ("interface", "decors"):
        for path in sorted((root / folder).rglob("*.png")):
            rel = path.relative_to(root).as_posix()
            if rel not in expected:
                print(f"{rel:48s} ÉCHEC : image inconnue des scripts")
                failures += 1
    print(f"\n{len(expected)} images attendues, {failures} problème(s).")
    return 1 if failures else 0


if __name__ == "__main__":
    sys.exit(main())
