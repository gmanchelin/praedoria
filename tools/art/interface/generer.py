"""Génère tout l'habillage de l'interface (T18a ; cartes refaites en T21).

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
import statuts
from pixel import ROOT, save_strict

PEOPLES = ("batraciens", "oiseaux")


def build_all() -> dict[str, tuple]:
    """Chemin relatif -> (Canvas, (largeur, hauteur))."""
    out: dict[str, tuple] = {}
    ui = "interface/"
    # Les cadres (T21) : la carte (créature, artéfact ; le peuple neutre pour les jetons), le sort et le
    # commandant ; zoomés, une variante pour un type sur deux lignes.
    frames = [(p, "carte") for p in PEOPLES + ("neutre",)]
    frames += [(p, kind) for p in PEOPLES for kind in ("sort", "commandant")]
    for p, kind in frames:
        suffix = "" if kind == "carte" else f"_{kind}"
        out[f"{ui}carte_mini_{p}{suffix}.png"] = (cartes.mini_frame(p, kind), (40, 56))
        out[f"{ui}carte_zoom_{p}{suffix}.png"] = (cartes.zoom_frame(p, kind, 1), (120, 168))
        out[f"{ui}carte_zoom_{p}{suffix}_2lignes.png"] = (cartes.zoom_frame(p, kind, 2), (120, 168))
    out[f"{ui}carte_dos.png"] = (cartes.card_back(), (40, 56))
    for p in PEOPLES:
        out[f"{ui}fond_portrait_{p}.png"] = (fonds_portrait.backdrop(p), (112, 96))
        out[f"{ui}embleme_{p}.png"] = (icones.emblem(p), (16, 16))
    out[f"{ui}emplacement.png"] = (cartes.slot(), (44, 60))
    out[f"{ui}emplacement_surbrillance.png"] = (cartes.slot_highlight(), (44, 60))
    out[f"{ui}fenetre_cadre.png"] = (fenetres.window_frame(), (24, 24))
    for state in fenetres.BUTTON_STATES:
        out[f"{ui}bouton_{state}.png"] = (fenetres.button(state), (16, 16))
    out[f"{ui}bandeau_phase.png"] = (fenetres.phase_band(), (32, 12))
    out[f"{ui}panneau_texte.png"] = (fenetres.text_panel(), (12, 12))
    # Les cases que Godot pose sur les cadres (T21) : le coût (un rond orange clair) et les PV de la carte
    # zoomée (un cœur vert), les mêmes pour tous les peuples ; les autres cases et les cartouches, par peuple.
    out[f"{ui}cellules/mini_cout.png"] = (cellules.mini_cost(), (10, 10))
    out[f"{ui}cellules/zoom_cout.png"] = (cellules.zoom_cost(), (14, 14))
    out[f"{ui}cellules/zoom_pv.png"] = (cellules.zoom_hp(), (14, 14))
    for p in PEOPLES + ("neutre",):
        for stat in ("pv",) + cellules.BAND_STATS:
            out[f"{ui}cellules/mini_{stat}_{p}.png"] = (cellules.mini_cell(stat, p), (10, 10))
        for stat in cellules.BAND_STATS:
            out[f"{ui}cellules/zoom_{stat}_{p}.png"] = (cellules.zoom_badge(stat, p), (16, 16))
        out[f"{ui}cellules/cartouche_double_{p}.png"] = (cellules.zoom_cartouche(p, True), cellules.CARTOUCHE_DOUBLE)
        out[f"{ui}cellules/cartouche_simple_{p}.png"] = (cellules.zoom_cartouche(p, False), cellules.CARTOUCHE_SINGLE)
    for name in icones.ICONS:
        out[f"{ui}icones/{name}.png"] = (icones.make_icon(name), (8, 8))
    # Les marqueurs de statut de la carte zoomée (T21) : 16x16, une planche d'images côte à côte.
    for name, sheet in statuts.all_sheets().items():
        out[f"{ui}statuts/{name}.png"] = (sheet, (sheet.w, sheet.h))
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
