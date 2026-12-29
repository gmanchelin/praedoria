"""Les habitants : une planche de 16×24 par image, data/images/monde/personnages/<apparence>.png.

Colonnes : debout, un pas, l'autre pas. Lignes : de face, de dos, vers la droite, vers la gauche. De face et
de dos, on ne dessine que la moitié gauche, l'autre est son miroir. L'ombrage est vertical : le miroir ne
retourne donc pas la lumière.
"""
from __future__ import annotations

from terrain import Canvas, OUT, save_strict

W, H = 16, 24
HEAD = 11            # les 11 premières lignes d'un corps : la tête

# o contour, 1 2 3 peau (sombre, moyenne, claire), b ventre, w œil, p pupille, c C K habit (sombre à clair), g ceinture
FROG_FRONT = ["...ooo..", "..o33ooo", ".o3wwo33", ".o3wpo33", ".o33o333", "o3322233", "o2222222", "o2o22222", ".o2ooooo", ".o12bbbb", "..oooooo"]
FROG_BACK = ["...ooo..", "..o33ooo", ".o322o33", ".o222o33", ".o22o333", "o3222333", "o2222222", "o2222222", ".o221222", ".o112222", "..oooooo"]
FROG_SIDE = [".......oooo.....", "......o3333o....", "...ooo33wwpo....", "..o33333wwpoo...", ".o33333333333oo.", ".o2222222222222o",
             ".o2222222222222o", ".o222222222oooo.", ".o122222222222o.", "..o112222bbbbo..", "...oooooooooo..."]
# les salamandres et les axolotls : le crâne rond, les yeux écartés, et (x) les branchies
NEWT_FRONT = ["........", "...ooooo", "..o33333", "xoo33333", "xxo33333", "xo32wp33", "xxo2pp22", ".oo22222", "..o222oo", "..o12bbb", "...ooooo"]
NEWT_BACK = ["........", "...ooooo", "..o33333", "xoo33333", "xxo33333", "xo322333", "xxo22222", ".oo22222", "..o22222", "..o11222", "...ooooo"]
NEWT_SIDE = ["................", "....ooooooo.....", "...o3333333oo...", ".xxo33333333o...", "x.xo333333333o..", ".xxx33333wp33o..",
             "x.xo22222pp222o.", ".x.o2222222222o.", "...o222222oooo..", "...o1122bbbbo...", "....ooooooooo..."]
BODY_FRONT = [".oCCCCKK", "oCcCCCKg", "o2oCCCCg", "o2occCCg", ".ooggggg", "..oCCCCc", "..ocCCcc"]
BODY_BACK = [".oCCCCCC", "oCcCCCCC", "o2oCCCCC", "o2occCCC", ".ooggggg", "..oCCCCC", "..ocCCCc"]
BODY_SIDE = ["....oCCCCKKo....", "....oCcCCCKo....", "....oC22CCCo....", "....oc22CCCo....", "....oggggggo....", "....oCCCCCCo....", "....occCCCco...."]
LEGS_FRONT = [["..occcooooccco..", "..o22o....o22o..", "..oooo....oooo.."], ["..occcooooccco..", "..oooo....o22o..", "..........oooo.."]]
LEGS_SIDE = [["....occooccо....".replace("о", "o"), "....o222o22o....", "....oooooooo...."], ["...occo..occo...", "..o22o....o22o..", "..oooo....oooo.."]]

# Ce qui se pose par-dessus : (ligne du haut, lignes) pour la face, le dos et le profil droit.
STRAW = ["......oooo......", "....ooKKhhoo....", "..ooKKKKhhhhoo..", "ooKKKKKhhhhhhhoo", "oooooooooooooooo"]
OVERLAYS = {
    "paille": {"keys": {"o": "bois_1", "K": "roux_7", "h": "dorure_2"}, "face": (-3, STRAW), "dos": (-3, STRAW), "profil": (-3, STRAW)},
    "bandeau": {"keys": {"r": "rainette_4", "R": "rainette_3", "w": "gris_10"},
                "face": (4, ["..rrr.rwwr.rrr..", ".RRRRRRRRRRRRRR."]), "dos": (4, ["..rrr.rrrr.rrr..", ".RRRRRRRRRRRRRR.", "......R.R.......", ".....R...R......"]),
                "profil": (4, ["..rrrrrrrrrrr...", "RRRRRRRRRRRRRR..", "R..............."])},
    "katana": {"keys": {"k": "laque_1", "g": "or_3", "s": "laque_3"},
               "face": (15, ["............g.sk", "............gsk."]), "dos": (12, ["k...............", ".ks.............", "..gg............", "....ss..........", "......ss........", "........ss......"]),
               "profil": (15, [".........gsk....", "..sssss.g......."])},
    "kabuto": {"keys": {"o": "contour_2", "r": "rainette_3", "R": "rainette_2", "g": "or_5", "G": "or_3"},
               "face": (-2, ["..g..........g..", "..gg..oooo..gg..", "...ggorrrrogg...", "......oGGo......"]),
               "dos": (-1, ["......oooo......", ".....orrrro.....", "....orrrrrro....", "...oRRRRRRRRo...", "..oRrRrRrRrRro..", ".oRRRRRRRRRRRRo.", ".oooooooooooooo."]),
               "profil": (-2, ["...........gg...", "....ooo...gg....", "...orrrooGg.....", "..orrrrro.......", ".oRRRRo.........", ".oRRRo.........."])},
    "lance": {"keys": {"a": "acier_7", "b": "acier_5", "h": "roux_4", "r": "rainette_3"},
              "face": (-3, ["a", "ab", "ab", "r"] + ["h"] * 20), "dos": None, "profil": None, "x": 0},
    "perles": {"keys": {"g": "or_5", "G": "roux_3"}, "face": (10, ["...G........G...", "....g.G..G.g....", "......g.Gg......"]),
               "dos": None, "profil": (10, ["....G...........", ".....gGgGg......"])},
    "barbe": {"keys": {"w": "gris_10", "W": "gris_7"}, "face": (8, ["...ww.wwww.ww...", "....wwwwwwww....", ".....wwwwWW.....", "......wwWW......", ".......wW......."]),
              "dos": None, "profil": (8, [".........wwwww..", ".........wwWW...", "..........wW...."])},
    "chignon": {"keys": {"o": "contour_2", "g": "gris_7", "G": "gris_5", "e": "or_5"},
                "face": (-2, ["......oooo......", "....eoggGGoe....", "......oGGo......"]), "dos": (-2, ["......oooo......", "....eoggGGoe....", ".....ogGGGo....."]),
                "profil": (-1, ["...oooo.........", "..oggGGo........", "...oGGoo........"])},
    "tablier": {"keys": {"w": "gris_8", "W": "gris_7"}, "face": (13, ["......wwww......", "......wwww......", "....wwwwwwww....", ".....wwwwww.....", ".....wwWWww....."]),
                "dos": (15, ["......wWWw......"]), "profil": (13, ["........www.....", "........www.....", ".......wwww.....", "........www.....", "........wWW....."])},
    "bandage": {"keys": {"w": "gris_10", "W": "gris_7", "r": "rouge_3"},
                "face": (5, ["..wwwwwwwwrwww..", "...WWWWWWWWWWW.."]), "dos": (5, [".wwwwwwwwwwwwww.", "..WWWWWWWWWWWW.."]), "profil": (5, ["..wwwwwwwrwwww..", "..WWWWWWWWWWW..."])},
    "taches": {"keys": {"v": "brun_3"}, "face": (4, ["...v......v.....", "................", "..v....v.....v..", "....v.....v....."]),
               "dos": (4, ["...v..v...v.....", ".....v......v...", "..v.....v.......", "....v.....v....."]), "profil": (4, ["....v...v.......", "......v....v....", "..v.....v......."])},
    "tatouage": {"keys": {"t": "tatouage_2"}, "face": (6, [".t............t.", ".tt..........tt.", "..t..........t.."]),
                 "dos": (5, [".......tt.......", "......t..t......", ".......tt......."]), "profil": (6, ["..ttt...........", "...tt..........."])},
}

SKINS = {
    "vert": ("jade_2", "jade_3", "jade_4", "jade_6"), "orange": ("rainette_3", "rainette_4", "rainette_5", "matin_4"),
    "bleu": ("dendrobate_2", "dendrobate_3", "dendrobate_4", "dendrobate_5"), "jaune": ("jaune_1", "jaune_2", "jaune_3", "jaune_4"),
    "brun": ("brun_3", "brun_4", "brun_5", "brun_6"), "rose": ("laque_rouge_1", "axolotl_1", "axolotl_2", "gris_11"),
    "sauge": ("sauge_3", "sauge_5", "sauge_7", "sauge_9"), "violet": ("violet_4", "violet_5", "magie_2", "gris_8"),
}
CLOTHS = {
    "indigo": ("dendrobate_1", "dendrobate_2", "dendrobate_3"), "laque": ("rainette_1", "rainette_2", "rainette_3"),
    "blanc": ("gris_5", "gris_7", "gris_10"), "ocre": ("or_1", "or_3", "or_5"), "gris": ("etoffe_2", "etoffe_3", "etoffe_4"),
    "sarcelle": ("tatouage_1", "portee_1", "portee_2"), "noir": ("laque_1", "laque_2", "laque_3"), "mauve": ("violet_3", "violet_4", "violet_5"),
    "vert": ("vase_3", "vase_4", "vase_5"), "bois": ("bois_2", "bois_3", "bois_4"),
}

# apparence : tête, peau, habit, ceinture, ce qui s'ajoute, enfant
PEOPLE = {
    "heros_guerrier": ("grenouille", "vert", "indigo", "rainette_4", ["bandeau", "katana"], False),
    "garde": ("grenouille", "orange", "laque", "or_3", ["kabuto", "lance"], False),
    "moine": ("salamandre", "jaune", "ocre", "roux_3", ["perles"], False),
    "marchande": ("grenouille", "bleu", "sarcelle", "or_5", ["paille"], False),
    "ancien": ("grenouille", "brun", "gris", "bois_2", ["taches", "barbe"], False),
    "enfant_vert": ("grenouille", "vert", "laque", "or_5", ["bandeau"], True),
    "enfant_rose": ("axolotl", "rose", "sarcelle", "gris_10", [], True),
    "pecheur": ("grenouille", "sauge", "indigo", "bois_4", ["paille"], False),
    "salamandre": ("salamandre", "orange", "vert", "gris_8", ["tablier"], False),
    "doyenne": ("grenouille", "sauge", "mauve", "or_3", ["chignon", "tatouage"], False),
    "scribe": ("grenouille", "jaune", "noir", "gris_7", [], False),
    "forgeron": ("grenouille", "brun", "noir", "roux_3", ["taches", "bandeau", "tablier"], False),
    "apprentie": ("grenouille", "orange", "bois", "roux_5", ["bandeau"], False),
    "cuisiniere": ("grenouille", "vert", "ocre", "gris_8", ["tablier"], False),
    "jeune_pecheur": ("grenouille", "sauge", "sarcelle", "bois_4", ["bandeau"], False),
    "soigneuse": ("axolotl", "rose", "blanc", "jade_3", [], False),
    "blesse": ("grenouille", "vert", "gris", "bois_3", ["bandage"], False),
}


def mirrored(rows: list[str]) -> list[str]:
    return [r + r[::-1] for r in rows]


def frame(look: tuple, view: str, step: int) -> Canvas:
    head, skin, cloth, belt, extras, child = look
    newt = head != "grenouille"
    if view == "profil":
        rows = list(NEWT_SIDE if newt else FROG_SIDE)
        body, legs = list(BODY_SIDE), LEGS_SIDE[1 if step else 0]
    else:
        front = view == "face"
        rows = mirrored((NEWT_FRONT if front else NEWT_BACK) if newt else (FROG_FRONT if front else FROG_BACK))
        body, legs = mirrored(BODY_FRONT if front else BODY_BACK), LEGS_FRONT[1 if step else 0]
        if step == 2:
            legs = [r[::-1] for r in legs]
    if child:                                 # un enfant : la même tête, un corps deux fois plus court
        body = body[:1] + body[3:5]
    s1, s2, s3, belly = SKINS[skin]
    c1, c2, c3 = CLOTHS[cloth]
    keys = {"o": "contour_2", "1": s1, "2": s2, "3": s3, "b": belly, "w": "gris_11", "p": "contour_1", "c": c1, "C": c2, "K": c3,
            "g": belt, "x": "rouge_3" if head == "axolotl" else None}
    c = Canvas(W, H)
    upper = rows + body
    top = H - len(upper) - len(legs)
    bob = 1 if step else 0                    # le corps monte d'un pixel à chaque pas
    c.sprite(0, H - len(legs), legs, keys)
    if bob:
        c.sprite(0, H - len(legs) - 1, upper[-1:], keys)
    c.sprite(0, top - bob, upper, keys)
    for name in extras:
        overlay = OVERLAYS[name][view]
        if overlay is not None:
            row, drawn = overlay
            if child and row > HEAD:
                continue
            c.sprite(OVERLAYS[name].get("x", 0), top - bob + row, drawn, OVERLAYS[name]["keys"])
    return c


def flipped(c: Canvas) -> Canvas:
    out = Canvas(c.w, c.h)
    out.px = [row[::-1] for row in c.px]
    return out


def sheet(name: str) -> Canvas:
    out = Canvas(W * 3, H * 4)
    for step in range(3):
        for line, view in enumerate(("face", "dos", "profil", "profil")):
            drawn = frame(PEOPLE[name], view, step)
            out.paste(flipped(drawn) if line == 3 else drawn, step * W, line * H)
    return out


def build() -> None:
    for name in PEOPLE:
        save_strict(sheet(name), OUT / "personnages" / f"{name}.png", (W * 3, H * 4))
    print(f"personnages : {len(PEOPLE)} planches de {W * 3}×{H * 4}")


if __name__ == "__main__":
    build()
