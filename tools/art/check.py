"""Vérifie toutes les images de data/images/cartes et data/images/portraits.

Usage, depuis la racine du projet : python tools/art/check.py [--manquantes]

Signale, pour chaque image : taille, couleurs hors palette, semi-transparence, fond transparent dans une
image qui doit être opaque, trop de couleurs. Avec --manquantes, liste aussi les cartes, jetons et
commandants qui n'ont pas encore leurs images. Code de sortie 1 s'il y a une violation.
"""
from __future__ import annotations

import csv
import sys
from pathlib import Path

from PIL import Image

sys.path.insert(0, str(Path(__file__).resolve().parent))

from px import ROOT, rgba_pixels, violations  # noqa: E402

CARDS = ROOT / "data" / "images" / "cartes"
PORTRAITS = ROOT / "data" / "images" / "portraits"


def rule(path: Path) -> tuple[tuple[int, int], bool, int]:
    """(taille, opaque, couleurs au plus) attendus pour ce fichier."""
    if path.stem.endswith("_vignette"):
        return (36, 36), True, 16
    if path.stem.endswith("_illustration"):            # l'illustration en scène d'un commandant (T26)
        return (112, 96), True, 32
    if path.parent == PORTRAITS:
        return (64, 64), False, 32
    return (112, 96), True, 32


def ids(csv_name: str) -> list[str]:
    with open(ROOT / "data" / csv_name, encoding="utf-8") as handle:
        return [row["id"] for row in csv.DictReader(handle)]


def missing() -> list[str]:
    out: list[str] = []
    for card_id in ids("deck_batrachians.csv") + ids("deck_birds.csv") + ids("tokens.csv"):
        for name in (f"{card_id}.png", f"{card_id}_vignette.png"):
            if not (CARDS / name).exists():
                out.append(f"cartes/{name}")
    for commander in ids("commanders.csv"):
        for name in (f"{commander}.png", f"{commander}_vignette.png"):
            if not (PORTRAITS / name).exists():
                out.append(f"portraits/{name}")
    return out


def main() -> int:
    if (sys.stdout.encoding or "").lower() != "utf-8":
        sys.stdout.reconfigure(encoding="utf-8")       # accents lisibles même dans un tube
    bad = 0
    files = sorted(CARDS.glob("*.png")) + sorted(PORTRAITS.glob("*.png"))
    for path in files:
        size, opaque, max_colors = rule(path)
        with Image.open(path) as img:
            problems = violations(img, size, opaque, max_colors)
            n = len({p[:3] for p in rgba_pixels(img) if p[3] == 255})
        rel = path.relative_to(ROOT).as_posix()
        if problems:
            bad += 1
            print(f"NON  {rel} : " + " ; ".join(problems))
        else:
            print(f"ok   {rel} ({n} couleurs)")
    print(f"{len(files)} image(s), {bad} en défaut")
    if "--manquantes" in sys.argv:
        absent = missing()
        print(f"{len(absent)} image(s) manquante(s)" + (" :" if absent else ""))
        for name in absent:
            print("     " + name)
    return 1 if bad else 0


if __name__ == "__main__":
    sys.exit(main())
