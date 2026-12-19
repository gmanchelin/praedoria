"""Gabarits de mise en page Praedoria (grille pixel art 640x360, rendu 1920x1080).

Usage : python make_gabarits.py <dossier_de_sortie>
"""
import sys
from pathlib import Path

from PIL import Image, ImageDraw, ImageFont

OUT = Path(sys.argv[1])
OUT.mkdir(parents=True, exist_ok=True)

W, H, S = 640, 360, 3
FONT_REG = "C:/Windows/Fonts/segoeui.ttf"
FONT_BOLD = "C:/Windows/Fonts/segoeuib.ttf"
_fonts = {}


def font(size, bold=False):
    key = (size, bold)
    if key not in _fonts:
        _fonts[key] = ImageFont.truetype(FONT_BOLD if bold else FONT_REG, size)
    return _fonts[key]


DECOR = (38, 51, 43)
COMMANDER = (224, 176, 48)
ENTITY = (95, 181, 95)
PILE = (154, 127, 209)
HAND = (74, 163, 223)
COUNTER = (224, 122, 58)
RESOLUTION = (224, 90, 154)
PANEL = (190, 190, 190)
TEXT = (150, 150, 150)
PHASE = (110, 200, 200)
BUTTON = (230, 220, 110)
WINDOW = (196, 156, 108)
FRAME = (176, 146, 106)
ILLU = (90, 150, 220)
STATS = (130, 130, 130)
ATTACK = (220, 70, 60)
DEFENSE = (120, 140, 190)
HP = (90, 190, 90)
RANGE = (110, 200, 200)
COST = (224, 122, 58)
BLACK = (0, 0, 0)


def shade(color, factor):
    return tuple(int(c * factor) for c in color)


def box(r):
    x, y, w, h = r
    return [x, y, x + w - 1, y + h - 1]


def zone(img, r, color, alpha=70, outline=True):
    ov = Image.new("RGBA", img.size, (0, 0, 0, 0))
    ImageDraw.Draw(ov).rectangle(
        box(r), fill=color + (alpha,), outline=(color + (255,)) if outline else None
    )
    img.alpha_composite(ov)


def upscale(img, k):
    return img.resize((img.width * k, img.height * k), Image.NEAREST)


def text_block(img, rect, lines, size=15, align="center"):
    """rect en pixels de l'image finale ; première ligne en gras."""
    d = ImageDraw.Draw(img)
    fonts = [font(size, bold=(i == 0)) for i in range(len(lines))]
    bboxes = [d.textbbox((0, 0), t, font=f) for t, f in zip(lines, fonts)]
    widths = [b[2] - b[0] for b in bboxes]
    lh = int(size * 1.3)
    bw = max(widths) + 12
    bh = lh * len(lines) + 6
    x, y, w, h = rect
    if align == "center":
        bx, by = x + (w - bw) // 2, y + (h - bh) // 2
    else:
        bx, by = x + 4, y + 4
    ov = Image.new("RGBA", img.size, (0, 0, 0, 0))
    ImageDraw.Draw(ov).rectangle([bx, by, bx + bw - 1, by + bh - 1], fill=(0, 0, 0, 170))
    img.alpha_composite(ov)
    d = ImageDraw.Draw(img)
    for i, (t, f) in enumerate(zip(lines, fonts)):
        tx = bx + (bw - widths[i]) // 2 if align == "center" else bx + 6
        d.text((tx - bboxes[i][0], by + 2 + i * lh), t, font=f, fill=(255, 255, 255, 255))


def annotate(native, labels, k=S):
    img = upscale(native, k)
    for rect, lines, size, align in labels:
        x, y, w, h = rect
        text_block(img, (x * k, y * k, w * k, h * k), lines, size, align)
    return img


# --- Cartes ----------------------------------------------------------------

def mini_card(img, x, y):
    """Mini-carte 40x56 : plateau, main, commandants, défausse."""
    zone(img, (x, y, 40, 56), FRAME, 200)
    zone(img, (x + 2, y + 2, 36, 36), ILLU, 170)
    zone(img, (x + 2, y + 40, 36, 14), STATS, 120)
    zone(img, (x + 1, y + 1, 10, 10), COST, 230)
    zone(img, (x + 29, y + 1, 10, 10), RANGE, 230)
    zone(img, (x + 3, y + 42, 10, 10), ATTACK, 230)
    zone(img, (x + 15, y + 42, 10, 10), DEFENSE, 230)
    zone(img, (x + 27, y + 42, 10, 10), HP, 230)


MINI_LABELS = [
    ((2, 12, 36, 26), ["Illustration", "≈ 36×36"], 15, "center"),
    ((1, 1, 10, 10), ["Coût"], 12, "center"),
    ((29, 1, 10, 10), ["Portée"], 12, "center"),
    ((3, 42, 10, 10), ["Att."], 12, "center"),
    ((15, 42, 10, 10), ["Déf."], 12, "center"),
    ((27, 42, 10, 10), ["PV"], 12, "center"),
]

BIG_BADGES = [("Att.", ATTACK), ("Déf.", DEFENSE), ("PV", HP), ("Portée", RANGE)]


def big_card(img, x, y):
    """Carte zoomée 120x168 : panneau de droite, fenêtre du Grand-Duc."""
    zone(img, (x, y, 120, 168), FRAME, 200)
    zone(img, (x + 4, y + 4, 14, 14), COST, 230)
    zone(img, (x + 20, y + 4, 96, 14), TEXT, 120)
    zone(img, (x + 4, y + 20, 112, 96), ILLU, 170)
    zone(img, (x + 4, y + 118, 112, 12), TEXT, 100)
    zone(img, (x + 4, y + 132, 112, 32), STATS, 120)
    for i, (_, color) in enumerate(BIG_BADGES):
        zone(img, (x + 10 + i * 28, y + 140, 16, 16), color, 230)


BIG_LABELS = [
    ((4, 4, 14, 14), ["Coût"], 14, "center"),
    ((20, 4, 96, 14), ["Nom (texte Godot)"], 15, "center"),
    ((4, 20, 112, 96), ["Illustration", "≈ 112×96"], 20, "center"),
    ((4, 118, 112, 12), ["Type et race (texte Godot)"], 15, "center"),
] + [((10 + i * 28, 140, 16, 16), [name], 13, "center") for i, (name, _) in enumerate(BIG_BADGES)]


def nine_slice(img, x, y, size, corner, color):
    zone(img, (x, y, size, size), shade(color, 1.0), 230)
    mid = size - 2 * corner
    edge = shade(color, 0.8)
    for r in [(x + corner, y, mid, corner), (x + corner, y + size - corner, mid, corner),
              (x, y + corner, corner, mid), (x + size - corner, y + corner, corner, mid)]:
        zone(img, r, edge, 255)
    dark = shade(color, 0.55)
    for cx, cy in [(x, y), (x + size - corner, y), (x, y + size - corner), (x + size - corner, y + size - corner)]:
        zone(img, (cx, cy, corner, corner), dark, 255)


def window(img, r):
    x, y, w, h = r
    zone(img, r, WINDOW, 235)
    zone(img, (x + 4, y + 4, w - 8, h - 8), shade(WINDOW, 0.8), 235)
    dark = shade(WINDOW, 0.55)
    for cx, cy in [(x, y), (x + w - 8, y), (x, y + h - 8), (x + w - 8, y + h - 8)]:
        zone(img, (cx, cy, 8, 8), dark, 255)


# --- Écran de match ----------------------------------------------------------

ROWS = [
    (30, ["Ligne arrière", "adverse"], ["Commandant", "arrière adv."], ["Deck adv.", "dos 40×56"]),
    (92, ["Ligne de front", "adverse"], ["Commandant", "de front adv."], ["Défausse", "adv. 40×56"]),
    (168, ["Ta ligne", "de front"], ["Ton commandant", "de front"], ["Ta défausse", "40×56"]),
    (230, ["Ta ligne", "arrière"], ["Ton commandant", "arrière"], ["Ton deck", "dos 40×56"]),
]
X_CMD, X_SLOTS, X_PILE = 60, (112, 160, 208), 260


def card_in_slot(img, x, y, color):
    zone(img, (x, y, 44, 60), color, 25)
    zone(img, (x + 2, y + 2, 40, 56), color, 110)


def counters(img, y):
    for i in range(10):
        zone(img, (8 + i * 10, y, 8, 8), COUNTER, 150)
    for i in range(7):
        zone(img, (8 + i * 14, y + 12, 12, 12), COUNTER, 90)


def screen(labels):
    img = Image.new("RGBA", (W, H), DECOR + (255,))

    # Bandeau adverse : ressources, objectif, main de l'IA (dos de carte qui dépassent du haut).
    counters(img, 4)
    labels.append(((8, 2, 100, 12), ["Ressources adv. : 10 × 8×8"], 13, "center"))
    labels.append(((8, 16, 96, 12), ["Objectif adv. : 7 max × 12×12"], 13, "center"))
    for i in range(8):
        zone(img, (120 + i * 44, -30, 40, 56), HAND, 110)
    labels.append(((120, 0, 348, 26), ["Main de l'IA : dos de carte 40×56", "(seul le bas dépasse)"], 15, "center"))

    # Plateau : 4 lignes.
    for y, row_name, cmd, pile in ROWS:
        labels.append(((0, y, 58, 60), row_name, 15, "center"))
        card_in_slot(img, X_CMD, y, COMMANDER)
        labels.append(((X_CMD, y, 44, 60), cmd + ["40×56"], 13, "center"))
        for x in X_SLOTS:
            card_in_slot(img, x, y, ENTITY)
            labels.append(((x, y, 44, 60), ["Entité", "40×56"], 14, "center"))
        card_in_slot(img, X_PILE, y, PILE)
        labels.append(((X_PILE, y, 44, 60), pile, 13, "center"))

    zone(img, (60, 154, 244, 12), PHASE, 60)
    labels.append(((60, 154, 244, 12), ["Bandeau de phase et consigne (texte Godot)"], 14, "center"))

    card_in_slot(img, 336, 130, RESOLUTION)
    labels.append(((336, 130, 44, 60), ["Zone de", "résolution", "40×56"], 13, "center"))

    # Bas : tes compteurs, bouton, ta main.
    counters(img, 300)
    labels.append(((8, 298, 100, 12), ["Tes ressources : 10 × 8×8"], 13, "center"))
    labels.append(((8, 312, 96, 12), ["Ton objectif : 7 max × 12×12"], 13, "center"))
    zone(img, (8, 332, 100, 22), BUTTON, 110)
    labels.append(((8, 332, 100, 22), ["Bouton « Fin de phase »", "cadre extensible 16×16"], 13, "center"))
    for i in range(8):
        zone(img, (120 + i * 44, 300, 40, 56), HAND, 110)
    labels.append(((120, 300, 348, 56), ["Ta main : mini-cartes 40×56 (8 max)",
                                         "survol → zoom dans le panneau de droite"], 16, "center"))

    # Panneau de droite.
    zone(img, (480, 0, 160, 360), PANEL, 35)
    big_card(img, 500, 8)
    labels.append(((504, 28, 112, 96), ["Illustration", "≈ 112×96"], 16, "center"))
    labels.append(((500, 132, 120, 40), ["Carte zoomée 120×168", "(360×504 à l'écran)"], 15, "center"))
    zone(img, (488, 184, 144, 80), TEXT, 60)
    labels.append(((488, 184, 144, 80), ["Texte complet de la carte", "effet, traits, glossaire",
                                         "(texte Godot, pas d'image)"], 16, "center"))
    zone(img, (488, 270, 144, 82), TEXT, 40)
    labels.append(((488, 270, 144, 82), ["Actions possibles", "et journal du match", "(texte Godot)"], 16, "center"))

    labels.append(((316, 34, 156, 90), ["Écran : 640×360 px natifs",
                                        "= 1920×1080 en 1080p (×3)",
                                        "Tout le fond = décor (Marécage)",
                                        "Emplacement 44×60, carte 40×56",
                                        "Les textes sont écrits par Godot"], 16, "center"))
    return img


def dimmed_screen():
    img = screen([])
    zone(img, (0, 0, 480, 360), BLACK, 170, outline=False)
    return img


RIGHT_PANEL_NOTE = ((480, 184, 160, 80), ["Reste visible :", "zoom et texte de", "la carte survolée"], 16, "center")


def grand_duc(labels):
    img = dimmed_screen()
    window(img, (40, 59, 400, 242))
    zone(img, (52, 71, 376, 16), TEXT, 90)
    labels.append(((52, 71, 376, 16), ["Titre : « Grand-Duc stratège : remettez ces cartes dans l'ordre »"], 15, "center"))
    for i in range(3):
        x = 52 + i * 128
        big_card(img, x, 93)
        first = "Carte 1 (dessus du deck)" if i == 0 else f"Carte {i + 1}"
        labels.append(((x, 113, 120, 96), [first, "grand format 120×168", "glisser pour réordonner"], 15, "center"))
    zone(img, (190, 269, 100, 20), BUTTON, 130)
    labels.append(((190, 269, 100, 20), ["Bouton « Valider »"], 15, "center"))
    labels.append(((40, 303, 400, 14), ["Fenêtre 400×242 natif : cadre extensible (source 24×24, coins 8×8)"], 15, "center"))
    labels.append(RIGHT_PANEL_NOTE)
    return img


def defausse(labels):
    img = dimmed_screen()
    window(img, (48, 55, 384, 250))
    zone(img, (60, 67, 360, 16), TEXT, 90)
    labels.append(((60, 67, 360, 16), ["Titre : « Ta défausse (20 cartes) »"], 15, "center"))
    n = 0
    for row in range(3):
        for col in range(8):
            if n < 20:
                mini_card(img, 60 + col * 44, 89 + row * 60)
                n += 1
    zone(img, (412, 89, 6, 176), STATS, 160)
    zone(img, (412, 89, 6, 60), (230, 230, 230), 230)
    labels.append(((60, 149, 348, 56), ["Mini-cartes 40×56, 8 par rangée",
                                        "ascenseur au-delà de 3 rangées"], 17, "center"))
    zone(img, (190, 273, 100, 20), BUTTON, 130)
    labels.append(((190, 273, 100, 20), ["Bouton « Fermer »"], 15, "center"))
    labels.append(((48, 307, 384, 14), ["Fenêtre 384×250 natif : même cadre extensible (24×24, coins 8×8)"], 15, "center"))
    labels.append(RIGHT_PANEL_NOTE)
    return img


# --- Planche des éléments -------------------------------------------------------

def paste_scaled(canvas, native, x, y, k, labels=()):
    canvas.alpha_composite(upscale(native, k), (x, y))
    for (nx, ny, nw, nh), lines, size, align in labels:
        text_block(canvas, (x + nx * k, y + ny * k, nw * k, nh * k), lines, size, align)


def caption(canvas, x, y, lines, size=18):
    d = ImageDraw.Draw(canvas)
    for i, t in enumerate(lines):
        d.text((x, y + i * int(size * 1.35)), t, font=font(size, bold=(i == 0)), fill=(235, 235, 235, 255))


def native(size, draw):
    img = Image.new("RGBA", size, (0, 0, 0, 0))
    draw(img)
    return img


def planche():
    canvas = Image.new("RGBA", (1920, 1080), (30, 30, 34, 255))
    caption(canvas, 40, 24, ["Praedoria : planche des éléments (tailles natives, agrandies ici pour la lecture)",
                             "1 px natif = 3 px à l'écran en 1080p · calques à la taille native dans le même dossier"], 26)

    mini = native((40, 56), lambda im: mini_card(im, 0, 0))
    paste_scaled(canvas, mini, 60, 140, 6, MINI_LABELS)
    caption(canvas, 60, 490, ["Mini-carte 40×56 (×6 ici)", "plateau, main, commandants,", "défausse, zone de résolution",
                              "Dos de carte : même format"])

    big = native((120, 168), lambda im: big_card(im, 0, 0))
    paste_scaled(canvas, big, 360, 140, 4, BIG_LABELS)
    caption(canvas, 360, 825, ["Carte zoomée 120×168 (×4 ici)", "panneau de droite, fenêtre du Grand-Duc",
                               "Sorts : pas de bandeau de stats, l'illustration peut descendre"])

    frame = native((24, 24), lambda im: nine_slice(im, 0, 0, 24, 8, WINDOW))
    paste_scaled(canvas, frame, 900, 140, 8, [
        ((0, 0, 8, 8), ["Coin"], 14, "center"),
        ((8, 0, 8, 8), ["Bord"], 14, "center"),
        ((8, 8, 8, 8), ["Centre"], 14, "center"),
    ])
    caption(canvas, 1112, 140, ["Cadre de fenêtre 24×24 (×8 ici)", "coins 8×8 : jamais étirés",
                                "bords et centre : étirés", "à la taille de la fenêtre"])

    button = native((16, 16), lambda im: nine_slice(im, 0, 0, 16, 4, BUTTON))
    paste_scaled(canvas, button, 900, 370, 8)
    caption(canvas, 1048, 370, ["Bouton 16×16 (×8 ici)", "coins 4×4, même principe", "états : normal, survol, appuyé"])

    slot = native((44, 60), lambda im: (zone(im, (0, 0, 44, 60), ENTITY, 40),
                                        zone(im, (2, 2, 40, 56), ENTITY, 15)))
    paste_scaled(canvas, slot, 1460, 140, 3, [((0, 0, 44, 60), ["Emplacement", "vide 44×60"], 15, "center")])
    caption(canvas, 1610, 140, ["Emplacement 44×60 (×3 ici)", "la carte 40×56 s'y pose", "avec 2 px de marge"])

    icons = ["Attaque", "Défense", "PV", "Portée", "Ressource"]
    colors = [ATTACK, DEFENSE, HP, RANGE, COST]
    for i, (name, color) in enumerate(zip(icons, colors)):
        icon = native((8, 8), lambda im, c=color: zone(im, (0, 0, 8, 8), c, 200))
        x = 900 + i * 120
        paste_scaled(canvas, icon, x, 560, 8)
        caption(canvas, x, 632, [name, "8×8"], 16)
    caption(canvas, 1500, 560, ["Icônes 8×8 (×8 ici)", "+ Vol, poison, engagé…", "même format"])

    states = [("Paix", "éteint", 0.45), ("Paix", "allumé", 1.0), ("Conquête", "éteint", 0.45), ("Conquête", "allumé", 1.0)]
    for i, (name, state, f) in enumerate(states):
        icon = native((12, 12), lambda im, c=shade(COUNTER, f): zone(im, (0, 0, 12, 12), c, 220))
        x = 900 + i * 150
        paste_scaled(canvas, icon, x, 720, 8)
        caption(canvas, x, 824, [name, state + ", 12×12"], 16)
    caption(canvas, 1500, 720, ["Compteurs d'objectif 12×12", "(×8 ici), un état éteint", "et un état allumé"])

    caption(canvas, 900, 900, ["À retenir",
                               "· Livrer les PNG à la taille native, fond transparent, sans lissage.",
                               "· Ne pas dessiner les textes ni les chiffres : Godot les écrit par-dessus.",
                               "· Chaque carte : une vignette ≈ 36×36 et une grande illustration ≈ 112×96.",
                               "· Décor : 640×360 (640×400 pour couvrir aussi les écrans 16:10)."], 19)
    return canvas, {"carte_mini_40x56_calque.png": mini, "carte_zoom_120x168_calque.png": big,
                    "cadre_fenetre_24x24_calque.png": frame, "bouton_16x16_calque.png": button,
                    "emplacement_44x60_calque.png": slot}


def main():
    for name, build in [("ecran", screen), ("fenetre_grand_duc", grand_duc), ("fenetre_defausse", defausse)]:
        labels = []
        img = build(labels)
        img.save(OUT / f"{name}_640x360_calque.png")
        annotate(img, labels).save(OUT / f"{name}_1920x1080_annote.png")
    canvas, calques = planche()
    canvas.save(OUT / "planche_elements_annotee.png")
    for name, img in calques.items():
        img.save(OUT / name)
    for p in sorted(OUT.iterdir()):
        with Image.open(p) as im:
            print(f"{p.name}: {im.size[0]}x{im.size[1]}")


main()
