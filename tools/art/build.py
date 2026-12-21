"""Régénère les illustrations des cartes et les portraits à partir des scripts de tools/art/.

Usage, depuis la racine du projet :
  python tools/art/build.py                          tout
  python tools/art/build.py crapaud_buffle tetard    seulement ces ids
  python tools/art/build.py crapaud_buffle --apercu C:/chemin/hors/du/depot

Chaque script de tools/art/cartes/<id>.py définit PEUPLE, illustration() et vignette() ; chaque script de
tools/art/portraits/<id>.py définit PEUPLE, portrait() et vignette(), et illustration() si le commandant a
son illustration en scène (T26, <id>_illustration.png). Les images sont vérifiées avant
d'être écrites (taille, palette, transparence, nombre de couleurs) : une image hors règle est refusée.
Avec --apercu, les agrandissements, silhouettes et maquettes vont dans ce dossier (jamais dans le dépôt).
"""
from __future__ import annotations

import argparse
import importlib.util
import sys
import time
from pathlib import Path
from types import ModuleType

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE))

import preview  # noqa: E402
from PIL import Image  # noqa: E402
from px import ROOT, Canvas  # noqa: E402

CARDS_DIR = HERE / "cartes"
PORTRAITS_DIR = HERE / "portraits"
CARDS_OUT = ROOT / "data" / "images" / "cartes"
PORTRAITS_OUT = ROOT / "data" / "images" / "portraits"

# (largeur, hauteur), opaque, couleurs au plus
ILLUSTRATION = ((112, 96), True, 32)
PORTRAIT = ((64, 64), False, 32)
VIGNETTE = ((36, 36), True, 16)


def load(path: Path) -> ModuleType:
    spec = importlib.util.spec_from_file_location(f"art_{path.stem}", path)
    assert spec and spec.loader
    module = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(module)
    return module


def scripts() -> dict[str, tuple[str, Path]]:
    found: dict[str, tuple[str, Path]] = {}
    for kind, folder in (("carte", CARDS_DIR), ("portrait", PORTRAITS_DIR)):
        for path in sorted(folder.glob("*.py")):
            if not path.stem.startswith("_"):
                found[path.stem] = (kind, path)
    return found


def build_one(card_id: str, kind: str, path: Path, previews: Path | None) -> list[tuple[str, Canvas]]:
    module = load(path)
    people = getattr(module, "PEUPLE", "neutre")
    if kind == "carte":
        main, main_rule, out_dir = module.illustration(), ILLUSTRATION, CARDS_OUT
    else:
        main, main_rule, out_dir = module.portrait(), PORTRAIT, PORTRAITS_OUT
    small = module.vignette()
    # T26 : un commandant peut avoir son illustration en scène (112×96), que montre sa carte zoomée
    scene = module.illustration() if kind == "portrait" and hasattr(module, "illustration") else None
    n_main, n_small = len(main.colors()), len(small.colors())
    extra = f", illustration {len(scene.colors())} couleurs" if scene is not None else ""
    print(f"{card_id} : {kind} {n_main} couleurs, vignette {n_small} couleurs{extra}")
    if previews is not None:                  # d'abord les aperçus : on voit même une image refusée
        shown, shown_kind = (scene, "carte") if scene is not None else (main, kind)
        suffix = "_illustration" if scene is not None else ""
        before = out_dir / f"{card_id}{suffix}.png"
        old = Image.open(before).convert("RGBA") if before.exists() else None
        write_previews(card_id, shown_kind, people, shown, small, previews, old)
    main.save(out_dir / f"{card_id}.png", *main_rule)
    small.save(out_dir / f"{card_id}_vignette.png", *VIGNETTE)
    built = [(card_id, main), (f"{card_id} (vignette)", small)]
    if scene is not None:
        scene.save(out_dir / f"{card_id}_illustration.png", *ILLUSTRATION)
        built.append((f"{card_id} (illustration)", scene))
    return built


def write_previews(card_id: str, kind: str, people: str, main: Canvas, small: Canvas, folder: Path,
                   before: Image.Image | None) -> None:
    big = main.to_image()
    vig = small.to_image()
    checker = kind == "portrait"
    preview.save(preview.upscale(preview.flatten(big, checker=checker), 4), folder, f"{card_id}_x4.png")
    preview.save(preview.upscale(preview.flatten(big, checker=checker), 8), folder, f"{card_id}_x8.png")
    preview.save(preview.upscale(vig, 8), folder, f"{card_id}_vignette_x8.png")
    shapes = [preview.silhouette(small)]
    if kind == "carte":
        shapes.append(preview.silhouette(main))
    for i, shape in enumerate(shapes):
        suffix = "" if i == 0 else "_illustration"
        preview.save(preview.upscale(shape, 8 if i == 0 else 4), folder, f"{card_id}_silhouette{suffix}.png")
    window = big if kind == "carte" else preview.portrait_window(big, people)
    sheet = preview.mockup(window, vig, preview.silhouette(small), people)
    preview.save(sheet, folder, f"{card_id}_maquette.png")
    shape = preview.silhouette(main)
    preview.save(preview.comparison(big, vig, shape, checker, before), folder, f"{card_id}_comparaison.png")


def main() -> int:
    if (sys.stdout.encoding or "").lower() != "utf-8":
        sys.stdout.reconfigure(encoding="utf-8")       # accents lisibles même dans un tube
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("ids", nargs="*", help="ids à régénérer (tous par défaut)")
    parser.add_argument("--apercu", type=Path, help="dossier des aperçus (hors du dépôt)")
    args = parser.parse_args()
    available = scripts()
    wanted = args.ids or sorted(available)
    unknown = [i for i in wanted if i not in available]
    if unknown:
        print("scripts introuvables :", ", ".join(unknown))
        return 1
    if args.apercu is not None and ROOT in args.apercu.resolve().parents:
        print("--apercu doit être hors du dépôt")
        return 1
    done: list[tuple[str, Canvas]] = []
    failures = 0
    for card_id in wanted:
        kind, path = available[card_id]
        start = time.perf_counter()
        try:
            done += build_one(card_id, kind, path, args.apercu)
        except Exception as error:  # on signale et on continue avec les autres images
            failures += 1
            print(f"{card_id} : ÉCHEC : {error}")
            continue
        print(f"   ({time.perf_counter() - start:.1f} s)")
    if args.apercu is not None and done:
        sheet = preview.contact_sheet([(label, c.to_image()) for label, c in done], k=3, columns=4)
        preview.save(sheet, args.apercu, "planche.png")
    return 1 if failures else 0


if __name__ == "__main__":
    sys.exit(main())
