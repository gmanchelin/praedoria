"""Génère tout l'habillage de l'interface (T18a).

Usage : python tools/art/interface/generer.py [racine_images]
  racine_images : dossier qui reçoit interface/, decors/ (par défaut : data/images du dépôt).
Chaque image passe par save_strict : taille exacte, couleurs de la palette, alpha 0 ou 255.
"""
from __future__ import annotations

import sys
from pathlib import Path

import cartes
import cellules
import decor_marecage
import fenetres
import fonds_portrait
import icones
from pixel import ROOT, save_strict

PEOPLES = ("batraciens", "oiseaux")


def build_all() -> dict[str, tuple]:
    """Chemin relatif -> (Canvas, (largeur, hauteur))."""
    out: dict[str, tuple] = {}
    ui = "interface/"
    for p in PEOPLES + ("neutre",):
        out[f"{ui}carte_mini_{p}.png"] = (cartes.mini_frame(p), (40, 56))
        out[f"{ui}carte_zoom_{p}.png"] = (cartes.zoom_frame(p), (120, 168))
    for p in PEOPLES:
        out[f"{ui}carte_mini_{p}_sort.png"] = (cartes.mini_frame(p, spell=True), (40, 56))
        out[f"{ui}carte_zoom_{p}_sort.png"] = (cartes.zoom_frame(p, spell=True), (120, 168))
        out[f"{ui}carte_dos_{p}.png"] = (cartes.card_back(p), (40, 56))
        out[f"{ui}fond_portrait_{p}.png"] = (fonds_portrait.backdrop(p), (112, 96))
        out[f"{ui}embleme_{p}.png"] = (icones.emblem(p), (16, 16))
    out[f"{ui}emplacement.png"] = (cartes.slot(), (44, 60))
    out[f"{ui}emplacement_surbrillance.png"] = (cartes.slot_highlight(), (44, 60))
    out[f"{ui}fenetre_cadre.png"] = (fenetres.window_frame(), (24, 24))
    for state in fenetres.BUTTON_STATES:
        out[f"{ui}bouton_{state}.png"] = (fenetres.button(state), (16, 16))
    out[f"{ui}bandeau_phase.png"] = (fenetres.phase_band(), (32, 12))
    out[f"{ui}panneau_texte.png"] = (fenetres.text_panel(), (12, 12))
    # cellules à poser par-dessus l'illustration de la mini-carte (coût, portée)
    for p in PEOPLES + ("neutre",):
        for stat in ("cout", "portee"):
            out[f"{ui}cellules/mini_{stat}_{p}.png"] = (cellules.mini_cell(stat, p), (10, 10))
        # cases vides (stats qu'un artéfact n'a pas), à poser par-dessus la cellule du cadre
        out[f"{ui}cellules/mini_vide_{p}.png"] = (cellules.mini_empty(p), (10, 10))
        out[f"{ui}cellules/zoom_vide_{p}.png"] = (cellules.zoom_empty(p), (16, 16))
    for name in icones.ICONS:
        out[f"{ui}icones/{name}.png"] = (icones.make_icon(name), (8, 8))
    for kind in ("paix", "conquete"):
        out[f"{ui}compteurs/{kind}_eteint.png"] = (icones.counter(kind, False), (12, 12))
        out[f"{ui}compteurs/{kind}_allume.png"] = (icones.counter(kind, True), (12, 12))
    out["decors/marecage.png"] = (decor_marecage.build(), (640, 400))
    return out


def main() -> None:
    root = Path(sys.argv[1]) if len(sys.argv) > 1 else ROOT / "data" / "images"
    for rel, (canvas, size) in build_all().items():
        save_strict(canvas, root / rel, size)
        print(f"{rel:48s} {size[0]}x{size[1]}  {len(canvas.colors())} couleurs")


if __name__ == "__main__":
    main()
