"""Les icônes de lancement Android : la tête de Torita, Shogun Kaeru, sur le fond de portrait des Batraciens.

Usage, depuis la racine du projet : python tools/art/icones.py

Trois images, dans data/images/icones/, que le préréglage d'export Android (export_presets.cfg) donne au
téléphone :
- android_principale_192.png (192×192) : l'icône des anciens Android, d'un seul calque ;
- android_premier_plan_432.png (432×432, transparente) : le premier plan de l'icône adaptative ;
- android_fond_432.png (432×432) : son fond.

Rien n'est redessiné : le portrait de Torita (data/images/portraits/general_batracien.png, 64×64) et le fond
de portrait du jeu (data/images/interface/fond_portrait_batraciens.png, 112×96) sont agrandis d'un facteur
entier, au plus proche voisin, comme le jeu agrandit son écran : les pixels restent carrés et nets, sur la
palette.

L'icône adaptative : Android découpe une forme (cercle, carré arrondi…) dans le carré de 432 px et n'en
montre que les 288 px du milieu ; les 264 px du milieu sont toujours visibles, quelle que soit la forme.
Torita y est agrandi ×5 (320×320) : le cimier du kabuto tient dans la zone visible, les épaules sortent
par le bas et les côtés, comme un buste.
"""
from __future__ import annotations

import sys
from pathlib import Path

from PIL import Image

sys.path.insert(0, str(Path(__file__).resolve().parent))

from px import ROOT  # noqa: E402

PORTRAIT = ROOT / "data" / "images" / "portraits" / "general_batracien.png"
BACKDROP = ROOT / "data" / "images" / "interface" / "fond_portrait_batraciens.png"
OUT = ROOT / "data" / "images" / "icones"

ADAPTIVE_SIZE = 432         # le carré d'une icône adaptative
ADAPTIVE_VISIBLE = 288      # la partie du milieu qu'Android montre
ADAPTIVE_SCALE = 5          # Torita et son fond, agrandis ×5
ADAPTIVE_OVERFLOW = 40      # le bas du buste dépasse de tant de pixels sous la zone visible
LEGACY_SIZE = 192           # l'icône d'un seul calque
LEGACY_SCALE = 3            # 64 × 3 = 192 : le portrait remplit l'icône


def scaled(image: Image.Image, factor: int) -> Image.Image:
    return image.resize((image.width * factor, image.height * factor), Image.NEAREST)


def backdrop(size: int, factor: int) -> Image.Image:
    """Le fond de portrait agrandi, recadré au milieu en un carré de `size` pixels."""
    big = scaled(Image.open(BACKDROP).convert("RGBA"), factor)
    left, top = (big.width - size) // 2, (big.height - size) // 2
    return big.crop((left, top, left + size, top + size))


def torita(size: int, factor: int, bottom: int) -> Image.Image:
    """Le portrait agrandi sur un carré transparent de `size` pixels, centré, son bas à la ligne `bottom`."""
    head = scaled(Image.open(PORTRAIT).convert("RGBA"), factor)
    layer = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    layer.alpha_composite(head, ((size - head.width) // 2, bottom - head.height))
    return layer


def adaptive_foreground() -> Image.Image:
    bottom = (ADAPTIVE_SIZE + ADAPTIVE_VISIBLE) // 2 + ADAPTIVE_OVERFLOW
    return torita(ADAPTIVE_SIZE, ADAPTIVE_SCALE, bottom)


def adaptive_background() -> Image.Image:
    return backdrop(ADAPTIVE_SIZE, ADAPTIVE_SCALE)


def legacy() -> Image.Image:
    icon = backdrop(LEGACY_SIZE, LEGACY_SCALE)
    icon.alpha_composite(torita(LEGACY_SIZE, LEGACY_SCALE, LEGACY_SIZE))
    return icon.convert("RGB")


def main() -> int:
    OUT.mkdir(parents=True, exist_ok=True)
    images = {
        "android_principale_192.png": legacy(),
        "android_premier_plan_432.png": adaptive_foreground(),
        "android_fond_432.png": adaptive_background().convert("RGB"),
    }
    for name, image in images.items():
        image.save(OUT / name)
        print(f"{OUT / name} : {image.width}×{image.height}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
