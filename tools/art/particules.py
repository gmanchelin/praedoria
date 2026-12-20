"""Les planches des particules (T19) : data/images/particules/.

Usage : python tools/art/particules.py [--apercu DOSSIER]
  --apercu : écrit aussi les planches agrandies ×8 dans DOSSIER (HORS du dépôt), pour les juger.

Chaque planche est une rangée d'images de même taille (ParticleSettings, src/ui/particles/) :
- plumes.png : une plume penchée à gauche, à plat, penchée à droite (le balancement de sa chute), en
  roux (première rangée) puis en acier (seconde rangée) : le plumage des Oiseaux (docs/ART.md) ;
- bulles.png : une petite bulle, une grosse, puis la bulle qui éclate : le vert du poison, comme son
  icône (interface/icones/poison.png) ;
- luciole.png : une luciole faible, puis de plus en plus forte, entourée de sa lueur.

Les couleurs viennent de la palette (docs/art/praedoria.gpl), alpha 0 ou 255, aucun lissage : Godot les
dessine pixel par pixel, sans rotation ni agrandissement. save_strict refuse toute image hors règles.
"""
from __future__ import annotations

import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent / "interface"))

from pixel import ROOT, Canvas, save_strict, upscale  # noqa: E402

OUT = ROOT / "data" / "images" / "particules"

# --- Plumes : 7×7 par image, 3 images, 2 rangées (roux, acier) --------------------------------------
FEATHER_CELL = 7
# Q : le bout du tuyau (sombre) ; S : le rachis et le dessous (sombre) ; V : le vexille ; L : son bord
# éclairé (la lumière vient du haut à gauche) ; T : la pointe claire.
FEATHER_FRAMES = [
    # penchée à gauche : la pointe en haut à gauche, le tuyau en bas à droite
    [
        ".......",
        ".TL....",
        ".LVV...",
        "..VVS..",
        "...VSS.",
        "....S..",
        ".....Q.",
    ],
    # à plat : la pointe à droite, qui se relève un peu
    [
        ".......",
        ".......",
        "...LLLT",
        "QSVVVVL",
        "..SSSS.",
        ".......",
        ".......",
    ],
    # penchée à droite : la pointe en haut à droite, le tuyau en bas à gauche
    [
        ".......",
        "....LT.",
        "...LVV.",
        "..SVV..",
        ".SSV...",
        "..S....",
        ".Q.....",
    ],
]
FEATHER_COLORS = [
    {"Q": "roux_2", "S": "roux_3", "V": "roux_5", "L": "roux_6", "T": "roux_7"},
    {"Q": "acier_2", "S": "acier_3", "V": "acier_5", "L": "acier_6", "T": "acier_7"},
]

# --- Bulles : 5×5 par image, 3 images ------------------------------------------------------------------
BUBBLE_CELL = 5
# Comme l'icône du poison : o le contour sombre (il détache la bulle des illustrations claires comme
# des sombres) ; H le reflet (la lumière vient du haut à gauche) ; L le vert ; S le vert dans l'ombre.
BUBBLE_FRAMES = [
    # petite bulle
    [
        ".....",
        ".oo..",
        "oHLo.",
        "oLSo.",
        ".oo..",
    ],
    # grosse bulle
    [
        ".ooo.",
        "oHLLo",
        "oLLSo",
        "oLSSo",
        ".ooo.",
    ],
    # elle éclate : sa paroi s'ouvre en morceaux
    [
        ".L.L.",
        "o...o",
        ".....",
        "o...o",
        ".S.S.",
    ],
]
BUBBLE_COLORS = {"o": "vase_1", "H": "roseau_4", "L": "pv_3", "S": "pv_2"}

# --- Luciole : 3×3 par image, 3 images -----------------------------------------------------------------
FIREFLY_CELL = 3
# c, M, C : le cœur, de plus en plus fort ; g, h : la lueur autour.
FIREFLY_FRAMES = [
    ["...", ".c.", "..."],
    [".g.", "gMg", ".g."],
    [".h.", "hCh", ".h."],
]
FIREFLY_COLORS = {"c": "roseau_3", "M": "or_5", "C": "or_6", "g": "roseau_2", "h": "roseau_4"}


def sheet(frames: list[list[str]], cell: int, colorways: list[dict[str, str]]) -> Canvas:
    canvas = Canvas(cell * len(frames), cell * len(colorways))
    for row, colors in enumerate(colorways):
        for index, rows in enumerate(frames):
            canvas.sprite(index * cell, row * cell, rows, colors)
    return canvas


def build_all() -> dict[str, Canvas]:
    return {
        "plumes.png": sheet(FEATHER_FRAMES, FEATHER_CELL, FEATHER_COLORS),
        "bulles.png": sheet(BUBBLE_FRAMES, BUBBLE_CELL, [BUBBLE_COLORS]),
        "luciole.png": sheet(FIREFLY_FRAMES, FIREFLY_CELL, [FIREFLY_COLORS]),
    }


def main() -> None:
    preview: Path | None = None
    if "--apercu" in sys.argv:
        preview = Path(sys.argv[sys.argv.index("--apercu") + 1])
        preview.mkdir(parents=True, exist_ok=True)
    for name, canvas in build_all().items():
        size = (canvas.w, canvas.h)
        if preview is not None:
            upscale(canvas.to_image(), 8).save(preview / name.replace(".png", "_x8.png"))
        save_strict(canvas, OUT / name, size)
        print(f"particules/{name:14s} {size[0]}x{size[1]}  {len(canvas.colors())} couleurs")


if __name__ == "__main__":
    main()
