"""Planches de contrôle de l'habillage : chaque image livrée, agrandie, sur fond sombre et sur fond clair.

Usage : python tools/art/interface/planche.py <dossier_de_sortie> [racine_images]
Produit planche_cartes_x8.png, planche_zoom_x4.png (chaque genre, sur une ligne et sur deux),
planche_interface_x8.png (icônes, compteurs, cases et cartouches, marqueurs de statut), planche_fonds_x4.png,
et etirements_x3.png (les cadres 9-slice étirés aux tailles de l'écran).
"""
from __future__ import annotations

import sys
from pathlib import Path

from PIL import Image

from maquette import nine
from pixel import ROOT, upscale

OUT = Path(sys.argv[1]) if len(sys.argv) > 1 else Path(".")
IMG = Path(sys.argv[2]) if len(sys.argv) > 2 else ROOT / "data" / "images"
UI = IMG / "interface"
DARK = (16, 30, 28, 255)
LIGHT = (150, 154, 166, 255)


def load(rel: str) -> Image.Image:
    return Image.open(UI / rel).convert("RGBA")


def sheet(items: list[Image.Image], k: int, gap: int = 4, cols: int = 99, bg=DARK) -> Image.Image:
    rows = [items[i:i + cols] for i in range(0, len(items), cols)]
    w = max(sum(im.width + gap for im in r) for r in rows) + gap
    h = sum(max(im.height for im in r) + gap for r in rows) + gap
    out = Image.new("RGBA", (w, h), bg)
    y = gap
    for r in rows:
        x = gap
        for im in r:
            out.alpha_composite(im, (x, y))
            x += im.width + gap
        y += max(im.height for im in r) + gap
    return upscale(out, k)


def main() -> None:
    OUT.mkdir(parents=True, exist_ok=True)
    kinds = [(p, "") for p in ("batraciens", "oiseaux", "neutre")]
    kinds += [(p, k) for p in ("batraciens", "oiseaux") for k in ("_sort", "_commandant")]
    minis = [load(f"carte_mini_{p}{k}.png") for p, k in kinds]
    minis += [load("carte_dos.png"), load("emplacement.png"), load("emplacement_surbrillance.png")]
    sheet(minis, 8).save(OUT / "planche_cartes_x8.png")
    zooms = [load(f"carte_zoom_{p}{k}{lines}.png") for lines in ("", "_2lignes") for p, k in kinds]
    sheet(zooms, 4, cols=len(kinds)).save(OUT / "planche_zoom_x4.png")
    icons = [load(f"icones/{n}.png") for n in ("attaque", "defense", "pv", "portee", "ressource",
                                                "ressource_vide", "vol", "poison", "hemorragie", "engage")]
    counters = [load(f"compteurs/{n}.png") for n in ("paix_eteint", "paix_allume", "conquete_eteint",
                                                      "conquete_allume")]
    cells = [load("cellules/mini_cout.png"), load("cellules/zoom_cout.png"), load("cellules/zoom_pv.png")]
    cells += [load(f"cellules/mini_{s}_{p}.png") for p in ("batraciens", "oiseaux", "neutre")
              for s in ("pv", "attaque", "defense", "portee")]
    cells += [load(f"cellules/zoom_{s}_{p}.png") for p in ("batraciens", "oiseaux", "neutre")
              for s in ("attaque", "defense", "portee")]
    cartouches = [load(f"cellules/cartouche_{d}_{p}.png") for p in ("batraciens", "oiseaux", "neutre")
                  for d in ("double", "simple")]
    statuses = [load(f"statuts/{n}.png") for n in ("poison", "hemorragie", "vol", "engage")]
    frames = [load("fenetre_cadre.png")] + [load(f"bouton_{s}.png") for s in ("normal", "survol", "appuye",
                                                                                "desactive")]
    frames += [load("bandeau_phase.png"), load("panneau_texte.png")]
    emblems = [load(f"embleme_{p}.png") for p in ("batraciens", "oiseaux")]
    for bg, name in ((DARK, "planche_interface_x8.png"), (LIGHT, "planche_interface_clair_x8.png")):
        parts = [sheet(icons, 8, bg=bg), sheet(counters + emblems, 8, bg=bg), sheet(cells, 8, cols=12, bg=bg),
                 sheet(cartouches + statuses, 8, cols=6, bg=bg), sheet(frames, 8, bg=bg)]
        w = max(p.width for p in parts)
        out = Image.new("RGBA", (w, sum(p.height for p in parts)), bg)
        y = 0
        for p in parts:
            out.alpha_composite(p, (0, y))
            y += p.height
        out.save(OUT / name)
    fonds = [load(f"fond_portrait_{p}.png") for p in ("batraciens", "oiseaux")]
    sheet(fonds, 4).save(OUT / "planche_fonds_x4.png")
    # étirements des 9-slices aux tailles réelles
    canvas = Image.new("RGBA", (640, 360), DARK)
    canvas.alpha_composite(nine(load("fenetre_cadre.png"), 160, 360, 8), (480, 0))
    canvas.alpha_composite(nine(load("fenetre_cadre.png"), 400, 120, 8), (40, 8))
    canvas.alpha_composite(nine(load("panneau_texte.png"), 144, 80, 4), (488, 184))
    for i, s in enumerate(("normal", "survol", "appuye", "desactive")):
        canvas.alpha_composite(nine(load(f"bouton_{s}.png"), 100, 22, 4), (8 + i * 110, 140))
    canvas.alpha_composite(nine(load("bandeau_phase.png"), 244, 12, 8, 3), (60, 180))
    canvas.alpha_composite(nine(load("fenetre_cadre.png"), 24, 24, 8), (40, 210))
    canvas.alpha_composite(nine(load("bouton_normal.png"), 16, 16, 4), (80, 214))
    upscale(canvas, 3).save(OUT / "etirements_x3.png")


if __name__ == "__main__":
    main()
