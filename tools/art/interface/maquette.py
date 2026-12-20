"""Maquette de l'écran de match, assemblée à partir des images livrées (contrôle visuel, pas un livrable).

Usage : python tools/art/interface/maquette.py <dossier_de_sortie> [racine_images]
Produit, agrandies x3 (1920x1080) :
  maquette_match.png      plateau en milieu de partie, main, compteurs, panneau de droite
  maquette_grand_duc.png  fenêtre modale large (3 cartes zoomées) par-dessus l'écran assombri
  maquette_defausse.png   fenêtre de la défausse (mini-cartes)
Les rectangles viennent de data/images/gabarits/make_gabarits.py. Les illustrations sont des
silhouettes provisoires et le texte une police système : seule compte la lecture de l'habillage.
"""
from __future__ import annotations

import sys
from pathlib import Path

from PIL import Image, ImageDraw, ImageFont

from pixel import PAL, ROOT, upscale

OUT = Path(sys.argv[1]) if len(sys.argv) > 1 else Path(".")
IMG = Path(sys.argv[2]) if len(sys.argv) > 2 else ROOT / "data" / "images"
UI = IMG / "interface"

W, H = 640, 360
COLS = [60, 112, 160, 208, 260]
ROWS = [30, 92, 168, 230]

try:
    FONT = ImageFont.truetype("C:/Windows/Fonts/segoeuib.ttf", 9)
    FONT_S = ImageFont.truetype("C:/Windows/Fonts/segoeui.ttf", 8)
except OSError:
    FONT = FONT_S = ImageFont.load_default()


def load(rel: str) -> Image.Image:
    return Image.open(UI / rel).convert("RGBA")


def col(key: str) -> tuple[int, int, int, int]:
    return PAL[key] + (255,)


def nine(src: Image.Image, w: int, h: int, m: int, mtop: int | None = None) -> Image.Image:
    """Étire une image 9-slice (marges m, ou m à gauche/droite et mtop en haut/bas)."""
    mt = m if mtop is None else mtop
    sw, sh = src.size
    out = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    xs = [(0, m, 0, m), (m, sw - m, m, w - m), (sw - m, sw, w - m, w)]
    ys = [(0, mt, 0, mt), (mt, sh - mt, mt, h - mt), (sh - mt, sh, h - mt, h)]
    for (sx0, sx1, dx0, dx1) in xs:
        for (sy0, sy1, dy0, dy1) in ys:
            if sx1 <= sx0 or sy1 <= sy0 or dx1 <= dx0 or dy1 <= dy0:
                continue
            piece = src.crop((sx0, sy0, sx1, sy1)).resize((dx1 - dx0, dy1 - dy0), Image.NEAREST)
            out.alpha_composite(piece, (dx0, dy0))
    return out


def text(img: Image.Image, xy, s: str, fill: str, font=None, shadow: str | None = "contour_1", anchor="la"):
    d = ImageDraw.Draw(img)
    d.fontmode = "1"
    f = font or FONT
    if shadow:
        d.text((xy[0] + 1, xy[1] + 1), s, font=f, fill=col(shadow), anchor=anchor)
    d.text(xy, s, font=f, fill=col(fill), anchor=anchor)


# --------------------------------------------------------------------------- illustrations provisoires
def dummy_illustration(people: str, w: int, h: int, seed: int) -> Image.Image:
    img = Image.new("RGBA", (w, h), col("vase_2"))
    d = ImageDraw.Draw(img)
    sky = ["gris_3", "brume_1", "vase_3", "gris_2"][seed % 4]
    d.rectangle([0, 0, w, int(h * 0.55)], fill=col(sky))
    d.rectangle([0, int(h * 0.55), w, h], fill=col("vase_3" if people != "oiseaux" else "acier_3"))
    s = w / 36
    if people == "oiseaux":
        body = [(w * 0.62, h * 0.95), (w * 0.3, h * 0.95), (w * 0.38, h * 0.45), (w * 0.62, h * 0.3)]
        d.polygon(body, fill=col("roux_4"), outline=col("roux_1"))
        d.polygon([(w * 0.42, h * 0.38), (w * 0.2, h * 0.45), (w * 0.4, h * 0.5)], fill=col("or_3"),
                  outline=col("roux_1"))
        d.rectangle([w * 0.45, h * 0.36, w * 0.45 + 2 * s, h * 0.36 + 2 * s], fill=col("gris_11"))
        d.polygon([(w * 0.6, h * 0.6), (w * 0.85, h * 0.75), (w * 0.6, h * 0.85)], fill=col("acier_5"),
                  outline=col("acier_1"))
    elif people == "batraciens":
        d.ellipse([w * 0.2, h * 0.4, w * 0.75, h * 1.05], fill=col("sauge_4"), outline=col("sauge_1"))
        d.ellipse([w * 0.4, h * 0.25, w * 0.85, h * 0.65], fill=col("sauge_6"), outline=col("sauge_1"))
        d.ellipse([w * 0.62, h * 0.28, w * 0.62 + 4 * s, h * 0.28 + 4 * s], fill=col("or_3"),
                  outline=col("contour_1"))
        d.rectangle([w * 0.1, h * 0.55, w * 0.25, h * 0.9], fill=col("peau_grise_3"), outline=col("contour_1"))
    else:
        d.ellipse([w * 0.3, h * 0.45, w * 0.7, h * 0.85], fill=col("sauge_6"), outline=col("sauge_1"))
    return img


# --------------------------------------------------------------------------- cartes
FRAMES: dict[str, Image.Image] = {}


def frame(name: str) -> Image.Image:
    if name not in FRAMES:
        FRAMES[name] = load(name)
    return FRAMES[name]


def mini_card(people: str, stats=(2, 1, 3), cost=3, rng=1, spell=False, seed=0, engaged=False) -> Image.Image:
    """La mini-carte selon la bible (T21) : coût en haut à gauche, PV en haut à droite, bandeau Attaque,
    Défense, Portée en bas. `stats` : attaque, défense, PV."""
    suffix = "_sort" if spell else ""
    card = frame(f"carte_mini_{people}{suffix}.png").copy()
    card.alpha_composite(dummy_illustration(people, 36, 36, seed), (2, 2))
    card.alpha_composite(load("cellules/mini_cout.png"), (1, 1))
    text(card, (6, 2), str(cost), "gris_11", FONT_S, anchor="ma")
    if not spell:
        card.alpha_composite(load(f"cellules/mini_pv_{people}.png"), (29, 1))
        text(card, (34, 2), str(stats[2]), "gris_11", FONT_S, anchor="ma")
        for (stat, v), x in zip((("attaque", stats[0]), ("defense", stats[1]), ("portee", rng)), (3, 15, 27)):
            card.alpha_composite(load(f"cellules/mini_{stat}_{people}.png"), (x, 42))
            text(card, (x + 5, 43), str(v), "gris_11", FONT_S, anchor="ma")
    if engaged:
        card.alpha_composite(load("icones/engage.png"), (30, 30))
    return card


def zoom_card(people: str, spell=False, portrait=False) -> Image.Image:
    suffix = "_sort" if spell else ""
    card = frame(f"carte_zoom_{people}{suffix}.png").copy()
    if portrait:
        card.alpha_composite(load(f"fond_portrait_{people}.png"), (4, 20))
        p = Image.open(ROOT / "data" / "images" / "praedoria-art" / "portrait_crapaud_general.png").convert("RGBA")
        card.alpha_composite(p, (4 + 24, 20 + 32))
    else:
        card.alpha_composite(dummy_illustration(people, 112, 96, 2), (4, 20))
    card.alpha_composite(load("cellules/zoom_cout.png"), (4, 4))
    text(card, (11, 6), "3", "gris_11", anchor="ma")
    text(card, (60, 6), "GRENOUILLE", "contour_1", FONT, shadow=None, anchor="ma")
    text(card, (60, 119), "Créature · Batracien", "brume_2", FONT_S, anchor="ma")
    if not spell:
        # T21 : les PV en haut à droite, l'Attaque et la Défense en bas à gauche, la Portée en bas à droite.
        card.alpha_composite(load("cellules/zoom_pv.png"), (102, 4))
        text(card, (109, 6), "3", "gris_11", anchor="ma")
        card.alpha_composite(load(f"cellules/cartouche_double_{people}.png"), (6, 138))
        card.alpha_composite(load(f"cellules/cartouche_simple_{people}.png"), (83, 138))
        for (ic, v), x in zip((("attaque", 2), ("defense", 1), ("portee", 2)), (6, 34, 83)):
            card.alpha_composite(load(f"icones/{ic}.png"), (x + 3, 144))
            card.alpha_composite(load(f"cellules/zoom_{ic}_{people}.png"), (x + 12, 140))
            text(card, (x + 20, 144), str(v), "gris_11", anchor="ma")
    return card


# --------------------------------------------------------------------------- écran
def match_screen() -> Image.Image:
    bg = Image.open(IMG / "decors" / "marecage.png").convert("RGBA").crop((0, 0, W, H))
    scr = bg.copy()
    slot = load("emplacement.png")
    hi = load("emplacement_surbrillance.png")
    for y in ROWS:
        for x in COLS[:4]:
            scr.alpha_composite(slot, (x, y))
    # piles : deck et défausse
    scr.alpha_composite(slot, (260, 30))
    scr.alpha_composite(slot, (260, 92))
    scr.alpha_composite(slot, (260, 168))
    scr.alpha_composite(slot, (260, 230))
    back_b = load("carte_dos.png")
    back_o = back_b
    for k in range(3):
        scr.alpha_composite(back_o, (262 - k, 32 - k))
        scr.alpha_composite(back_b, (262 - k, 232 - k))
    scr.alpha_composite(mini_card("oiseaux", seed=3), (262, 94))
    scr.alpha_composite(mini_card("batraciens", spell=True, seed=1), (262, 170))
    # commandants
    scr.alpha_composite(mini_card("oiseaux", (3, 2, 6), 0, 2, seed=1), (62, 32))
    scr.alpha_composite(mini_card("oiseaux", (4, 1, 5), 0, 1, seed=2), (62, 94))
    scr.alpha_composite(mini_card("batraciens", (2, 2, 6), 0, 1, seed=0), (62, 170))
    scr.alpha_composite(mini_card("batraciens", (1, 3, 5), 0, 2, seed=3), (62, 232))
    # créatures
    scr.alpha_composite(mini_card("oiseaux", (3, 0, 2), 2, 2, seed=0), (114, 94))
    scr.alpha_composite(mini_card("oiseaux", (2, 1, 3), 3, 1, seed=1, engaged=True), (162, 94))
    scr.alpha_composite(mini_card("oiseaux", (1, 1, 2), 2, 3, seed=2), (114, 32))
    scr.alpha_composite(mini_card("batraciens", (2, 1, 3), 3, 1, seed=2), (114, 170))
    scr.alpha_composite(mini_card("neutre", (0, 0, 1), 0, 1, seed=0), (162, 170))
    scr.alpha_composite(mini_card("batraciens", (1, 2, 4), 4, 2, seed=1), (114, 232))
    scr.alpha_composite(hi, (208, 168))
    scr.alpha_composite(hi, (208, 230))
    scr.alpha_composite(hi, (160, 230))
    # bandeau de phase
    scr.alpha_composite(nine(load("bandeau_phase.png"), 244, 12, 8, 3), (60, 154))
    text(scr, (182, 155), "PHASE PRINCIPALE · Invoquez ou jouez un sort", "or_6", FONT_S, anchor="ma")
    # zone de résolution
    scr.alpha_composite(mini_card("oiseaux", spell=True, seed=2), (338, 132))
    # main de l'IA
    for i in range(6):
        scr.alpha_composite(back_o, (120 + i * 44, -30))
    # ta main
    hand = [("batraciens", False), ("batraciens", True), ("batraciens", False), ("batraciens", False),
            ("batraciens", True)]
    for i, (p, s) in enumerate(hand):
        y = 300 if i != 2 else 294
        scr.alpha_composite(mini_card(p, spell=s, seed=i, cost=i + 1), (120 + i * 44, y))
    # ressources et compteurs
    full, empty = load("icones/ressource.png"), load("icones/ressource_vide.png")
    for i in range(10):
        scr.alpha_composite(full if i < 5 else empty, (8 + i * 10, 4))
        scr.alpha_composite(full if i < 4 else empty, (8 + i * 10, 300))
    c_on, c_off = load("compteurs/conquete_allume.png"), load("compteurs/conquete_eteint.png")
    p_on, p_off = load("compteurs/paix_allume.png"), load("compteurs/paix_eteint.png")
    for i in range(7):
        scr.alpha_composite(c_on if i < 2 else c_off, (8 + i * 14, 16))
        scr.alpha_composite(p_on if i < 3 else p_off, (8 + i * 14, 312))
    # bouton
    scr.alpha_composite(nine(load("bouton_normal.png"), 100, 22, 4), (8, 332))
    text(scr, (58, 337), "FIN DE PHASE", "gris_11", FONT, anchor="ma")
    # panneau de droite
    scr.alpha_composite(nine(load("fenetre_cadre.png"), 160, 360, 8), (480, 0))
    scr.alpha_composite(zoom_card("batraciens"), (500, 8))
    scr.alpha_composite(nine(load("panneau_texte.png"), 144, 80, 4), (488, 184))
    lines = ["Tir groupé : inflige 1 dégât", "à une créature à portée.", "",
             "Vol · Peau toxique"]
    for k, s in enumerate(lines):
        text(scr, (494, 189 + k * 11), s, "gris_10" if k < 3 else "or_5", FONT_S)
    scr.alpha_composite(nine(load("panneau_texte.png"), 144, 82, 4), (488, 270))
    log = ["Tour 4 · Oiseaux", "Faucon pèlerin attaque", "Grenouille : -2 PV", "Tour 5 · Batraciens"]
    for k, s in enumerate(log):
        text(scr, (494, 275 + k * 11), s, "brume_1", FONT_S)
    return scr


def dimmed(scr: Image.Image) -> Image.Image:
    out = scr.copy()
    veil = Image.new("RGBA", (480, H), (0, 0, 0, 150))
    out.alpha_composite(veil, (0, 0))
    return out


def grand_duc() -> Image.Image:
    scr = dimmed(match_screen())
    scr.alpha_composite(nine(load("fenetre_cadre.png"), 400, 242, 8), (40, 59))
    text(scr, (240, 72), "Grand-Duc stratège : remettez ces cartes dans l'ordre", "or_6", FONT, anchor="ma")
    for i, (p, s) in enumerate((("oiseaux", False), ("oiseaux", True), ("batraciens", False))):
        scr.alpha_composite(zoom_card(p, spell=s, portrait=(i == 2)), (52 + i * 128, 93))
    scr.alpha_composite(nine(load("bouton_survol.png"), 100, 20, 4), (190, 269))
    text(scr, (240, 273), "VALIDER", "gris_11", FONT, anchor="ma")
    return scr


def defausse() -> Image.Image:
    scr = dimmed(match_screen())
    scr.alpha_composite(nine(load("fenetre_cadre.png"), 384, 250, 8), (48, 55))
    text(scr, (240, 68), "Ta défausse (20 cartes)", "or_6", FONT, anchor="ma")
    n = 0
    for row in range(3):
        for c in range(8):
            if n < 20:
                p = ("batraciens", "oiseaux", "neutre")[n % 3]
                scr.alpha_composite(mini_card(p, spell=(n % 5 == 4 and p != "neutre"), seed=n), (60 + c * 44, 89 + row * 60))
                n += 1
    scr.alpha_composite(nine(load("bouton_appuye.png"), 100, 20, 4), (190, 273))
    text(scr, (240, 278), "FERMER", "gris_10", FONT, anchor="ma")
    scr.alpha_composite(nine(load("bouton_desactive.png"), 60, 20, 4), (360, 273))
    text(scr, (390, 278), "TRIER", "peau_grise_4", FONT, shadow=None, anchor="ma")
    return scr


def main() -> None:
    OUT.mkdir(parents=True, exist_ok=True)
    for name, build in (("maquette_match", match_screen), ("maquette_grand_duc", grand_duc),
                        ("maquette_defausse", defausse)):
        img = build()
        upscale(img, 3).save(OUT / f"{name}.png")
        img.save(OUT / f"{name}_natif.png")
        print(OUT / f"{name}.png")


if __name__ == "__main__":
    main()
