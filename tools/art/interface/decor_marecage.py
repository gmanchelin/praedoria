"""Décor du Marécage, 640x400 : data/images/decors/marecage.png.

Vue de dessus en 3/4 (les objets verticaux montent vers le haut de l'écran, leurs ombres tombent en bas
à droite ; lumière du haut à gauche, nuit tombante). Le plateau repose sur une ancienne dalle de pierre
du royaume du Grand-Étang, à demi engloutie : une dalle par emplacement, un canal d'eau entre les deux
camps. Autour : l'eau sombre et calme, deux berges (gauche et droite), des roseaux, des nénuphars, les
racines d'un vieux saule, de la brume ; une lance des Oiseaux fichée dans l'eau à droite du plateau,
une oriflamme du Grand-Étang en bas à droite. Les détails vivent dans les marges ; derrière le plateau,
tout reste calme.

T20 : le plateau est recentré et la pierre de résolution passe à sa gauche, à mi-hauteur
(ScreenLayout : BOARD, RESOLUTION_SLOT). La dalle et la pierre ont suivi ; les nénuphars, les pierres
moussues, les plumes, les roseaux et les lucioles qui seraient tombés sous la dalle ont glissé dans
l'eau restée libre (le bord droit, entre la dalle et la berge, et autour de la pierre) ; les racines du
saule s'arrêtent avant la dalle ; ses rameaux, au-dessus de l'en-tête du match, ne sont plus qu'une
frange en haut à droite.

L'écran montre les 360 premières lignes (ScreenLayout.BACKDROP_POSITION = (0, 0)) ; les 40 dernières
(écrans 16:10) ne portent rien d'important. Sous les boîtes de texte de la colonne de gauche (consigne,
aide), l'eau reste nue.

Usage : python decor_marecage.py [dossier_de_sortie]   (par défaut : data/images/decors/)
"""
from __future__ import annotations

import math
import random
import sys
from pathlib import Path

from pixel import (Canvas, ValueNoise, bayer, bezier, border, ellipse, lambert, band, line, polygon,
                   save_strict, ROOT)

W, H = 640, 400

# Plateau (ScreenLayout, T20) : colonnes et lignes des emplacements 44x60.
COLS = [126, 186, 246, 306, 366]
ROWS = [30, 92, 168, 230]
SLOT_W, SLOT_H = 44, 60
BOARD = (118, 22, 419, 297)         # dalle : x0, y0, x1, y1 (surface du dessus), 8 px autour des emplacements
CHANNEL = (152, 167)                 # canal entre les deux camps (lignes y incluses)
RESOLUTION = (36, 130)               # zone de résolution 44x60

STONE = ["peau_grise_1", "peau_grise_2", "peau_grise_3", "peau_grise_4", "peau_grise_5"]
STONE_DOWN = {"peau_grise_5": "peau_grise_4", "peau_grise_4": "peau_grise_3", "peau_grise_3": "peau_grise_2",
              "peau_grise_2": "peau_grise_1", "peau_grise_1": "contour_3", "contour_3": "contour_2"}
# assombrir l'eau (ombres portées)
DOWN = {"gris_3": "vase_3", "vase_3": "vase_2", "vase_2": "vase_1", "vase_1": "contour_1", "contour_1": "contour_1",
        "vase_4": "vase_3", "vase_5": "vase_4", "eau_1": "contour_1", "roseau_1": "vase_1", "roseau_2": "roseau_1",
        "brume_1": "gris_3", "sauge_1": "contour_2", "sauge_2": "sauge_1", "peau_grise_1": "contour_2",
        "peau_grise_2": "peau_grise_1"}
# éclaircir l'eau (brume, reflets)
UP = {"contour_1": "vase_1", "vase_1": "vase_2", "vase_2": "vase_3", "vase_3": "gris_3", "eau_1": "vase_2",
      "gris_3": "brume_1"}

noise = ValueNoise(11)
noise2 = ValueNoise(23)
noise3 = ValueNoise(37)

c = Canvas(W, H)
region: list[list[str | None]] = [[None] * W for _ in range(H)]


def tag(x: int, y: int, r: str) -> None:
    if 0 <= x < W and 0 <= y < H:
        region[y][x] = r


def reg(x: int, y: int) -> str | None:
    if 0 <= x < W and 0 <= y < H:
        return region[y][x]
    return None


def is_water(x: int, y: int) -> bool:
    return reg(x, y) == "water"


def shade_water(x: int, y: int, steps: int = 1) -> None:
    if is_water(x, y):
        col = c.get(x, y)
        for _ in range(steps):
            col = DOWN.get(col, col)
        c.put(x, y, col)


# --------------------------------------------------------------------------- eau
def vignette(x: int, y: int) -> float:
    """0 au cœur de la scène, 1 et plus vers les bords (plus marqué en haut et en bas)."""
    dx = (x - 300) / 380
    dy = (y - 165) / 210
    return math.sqrt(dx * dx + dy * dy * 1.6)


def paint_water() -> None:
    """Eau calme : de grandes plages unies, un ton plus clair près des berges et de la dalle."""
    for y in range(H):
        for x in range(W):
            v = 1.15 - vignette(x, y) * 0.95 + (noise.fbm(x / 120, y / 80, 3) - 0.5) * 0.5
            # trois plages : très sombre / sombre / moins sombre, tramage étroit aux frontières
            col = "vase_1"
            for (t, lo, hi) in ((0.35, "contour_1", "vase_1"), (0.95, "vase_1", "vase_2")):
                if abs(v - t) < 0.05:
                    col = hi if (v - t + 0.05) / 0.1 > bayer(x, y) else lo
                    break
                if v < t:
                    col = lo
                    break
                col = hi
            c.put(x, y, col)
            tag(x, y, "water")


def shallows(mask: set[tuple[int, int]], width: int) -> None:
    """Halo d'eau moins profonde autour d'un masque (berge, dalle)."""
    ring = set(mask)
    for k in range(width):
        nxt = set()
        for (x, y) in ring:
            for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                p = (x + dx, y + dy)
                if p not in mask and is_water(*p):
                    nxt.add(p)
        for (x, y) in nxt:
            t = k / width
            if t < 0.45 or bayer(x, y) > (t - 0.45) * 1.8:
                cur = c.get(x, y)
                if cur in ("contour_1", "eau_1"):
                    c.put(x, y, "vase_1")
                elif cur == "vase_1":
                    c.put(x, y, "vase_2")
        mask = mask | nxt
        ring = nxt


def reflections() -> None:
    """Reflets horizontaux de la lumière sur l'eau, regroupés en nappes."""
    r = random.Random(5)
    zones = [(424, 30, 40, 80, 12), (424, 136, 38, 150, 14), (92, 116, 26, 90, 6), (0, 116, 26, 90, 4),
             (480, 40, 150, 300, 30), (120, 300, 360, 50, 14), (10, 300, 100, 80, 8)]
    for (zx, zy, zw, zh, n) in zones:
        for _ in range(n):
            x = zx + r.randint(0, zw)
            y = zy + r.randint(0, zh)
            length = r.randint(3, 11)
            for k in range(length):
                xx = x + k
                if not is_water(xx, y):
                    break
                cur = c.get(xx, y)
                col = UP.get(cur, cur)
                if 0 < k < length - 1 and length > 5:
                    col = UP.get(col, col)
                c.put(xx, y, col)
            # un second trait plus court, décalé, pour l'ondulation
            if length > 6 and r.random() < 0.6:
                for k in range(length // 2):
                    xx = x + 2 + k
                    if is_water(xx, y + 2):
                        cur = c.get(xx, y + 2)
                        c.put(xx, y + 2, UP.get(cur, cur))


def ripple(x: float, y: float, rx: float) -> None:
    ry = max(1.0, rx * 0.38)
    for (xx, yy) in border(ellipse(x, y, rx, ry)):
        if is_water(xx, yy) and (xx + yy) % 5 != 0:
            cur = c.get(xx, yy)
            c.put(xx, yy, UP.get(cur, cur))


def mist() -> None:
    """Nappes de brume : un ton plus clair, tramé sur les bords, étirées à l'horizontale."""
    wisps = [(440, 206, 26, 6), (440, 52, 24, 5), (60, 118, 50, 4), (330, 322, 120, 7), (560, 160, 100, 10),
             (60, 372, 140, 9), (106, 196, 14, 4)]
    for (cx, cy, rx, ry) in wisps:
        for y in range(int(cy - ry * 2), int(cy + ry * 2)):
            for x in range(int(cx - rx * 1.3), int(cx + rx * 1.3)):
                if not is_water(x, y):
                    continue
                dx = (x - cx) / rx
                dy = (y - cy) / ry
                n = noise3.fbm(x / 26, y / 7, 3)
                d = dx * dx + dy * dy - (n - 0.5) * 1.6
                if d < 1.0:
                    density = 1.0 - d
                    if density > 0.4 or bayer(x, y) < density * 1.6:
                        cur = c.get(x, y)
                        cur = UP.get(cur, cur)
                        if density > 0.75 and bayer(x, y) < (density - 0.75) * 3:
                            cur = UP.get(cur, cur)
                        c.put(x, y, cur)


# --------------------------------------------------------------------------- dalle du plateau
def board_outline() -> set[tuple[int, int]]:
    x0, y0, x1, y1 = BOARD
    pts = [(x0 + 3, y0), (x0 + 40, y0 - 1), (x0 + 120, y0), (x0 + 200, y0 - 1), (x1 - 6, y0),
           (x1, y0 + 4), (x1 + 1, y0 + 60), (x1, y0 + 140), (x1 + 1, y0 + 220), (x1, y1 - 3),
           (x1 - 4, y1), (x0 + 150, y1 + 1), (x0 + 60, y1), (x0 + 4, y1), (x0, y1 - 4),
           (x0 - 1, y0 + 200), (x0, y0 + 90), (x0 - 1, y0 + 30), (x0, y0 + 3)]
    m = polygon(pts)
    for (bx, by, r) in [(x1 - 1, y0 + 101, 4), (x0 + 1, y0 + 182, 3.5), (x0 + 96, y1, 4), (x1, y1 - 40, 3),
                        (x0 + 180, y0 - 1, 3), (x0 + 1, y0 + 47, 2.5), (x1 - 1, y0 + 236, 2.5)]:
        m -= ellipse(bx, by, r, r * 0.8)
    return m


def slab_joints() -> tuple[set[int], set[int]]:
    vx = {(a + SLOT_W + b - 1) // 2 for a, b in zip(COLS, COLS[1:])}
    hy = {(a + SLOT_H + b - 1) // 2 for a, b in ((ROWS[0], ROWS[1]), (ROWS[2], ROWS[3]))}
    return vx, hy


def paint_board() -> set[tuple[int, int]]:
    mask = board_outline()
    x0, y0, x1, y1 = BOARD
    vx, hy = slab_joints()
    cy0, cy1 = CHANNEL
    shallows(mask, 7)
    # ombre portée de la dalle sur l'eau (à droite et en bas)
    for (x, y) in mask:
        for k in range(1, 6):
            if (x + k, y + k // 2 + 6) not in mask:
                shade_water(x + k, y + k // 2 + 6)
    for (x, y) in mask:
        tag(x, y, "board")
        col_i = sum(1 for v in vx if x > v)
        row_i = sum(1 for h in hy if y > h) + (2 if y > cy1 else 0)
        tone = (col_i * 7 + row_i * 3) % 5
        base = "peau_grise_2"
        # usure : grandes taches plus claires ou plus sombres, sans tramage
        n = noise2.fbm(x / 6 + tone * 3.7, y / 5, 2)
        if n > 0.76:
            base = "peau_grise_3"
        elif n < 0.2:
            base = "peau_grise_1"
        c.put(x, y, base)
    # dalles : joint sombre, arête claire en haut à gauche de chaque dalle, sombre en bas à droite
    for (x, y) in mask:
        if x in vx or y in hy:
            c.put(x, y, "contour_3")
            tag(x, y, "joint")
    for (x, y) in mask:
        if reg(x, y) != "board":
            continue
        if reg(x - 1, y) == "joint" or reg(x, y - 1) == "joint":
            c.put(x, y, "peau_grise_3")
        elif reg(x + 1, y) == "joint" or reg(x, y + 1) == "joint":
            c.put(x, y, "peau_grise_1")
    # bord de la dalle
    for (x, y) in border(mask):
        if (x, y + 1) not in mask or (x + 1, y) not in mask:
            c.put(x, y, "peau_grise_1")
        else:
            c.put(x, y, "peau_grise_4")
    for (x, y) in border(mask):
        if ((x - 1, y) not in mask or (x, y - 1) not in mask) and (x + 1, y + 1) in mask:
            if reg(x + 1, y + 1) == "board":
                c.put(x + 1, y + 1, "peau_grise_3")
    # tranche avant : la dalle plonge dans l'eau
    for x in range(x0 - 2, x1 + 3):
        col = [y for (xx, y) in mask if xx == x]
        if not col:
            continue
        bottom = max(col)
        depth = 6
        for k in range(1, depth + 1):
            yy = bottom + k
            if (x, yy) in mask:
                continue
            shade = "peau_grise_2" if k == 1 else ("peau_grise_1" if k < depth - 1 else "contour_3")
            if 1 < k < depth and x % 23 == 0:
                shade = "contour_3"
            if k == 2 and x % 23 == 1:
                shade = "peau_grise_2"
            c.put(x, yy, shade)
            tag(x, yy, "face")
        yy = bottom + depth + 1
        if is_water(x, yy) and (x % 7) in (1, 2, 3):
            c.put(x, yy, UP.get(c.get(x, yy), "vase_3"))
    paint_channel(mask)
    paint_carving(mask)
    paint_moss(mask)
    paint_cracks()
    return mask


def paint_carving(mask) -> None:
    """Gravure ancienne : un filet creusé qui fait le tour du plateau, des rosaces aux coins."""
    gx0, gy0, gx1, gy1 = BOARD[0] + 3, BOARD[1] + 4, BOARD[2] - 4, BOARD[3] - 4
    cy0, cy1 = CHANNEL

    def groove(x, y, horizontal):
        if (x, y) in mask and reg(x, y) == "board" and not (cy0 - 1 <= y <= cy1 + 1):
            c.put(x, y, "peau_grise_1")
            lx, ly = (x, y + 1) if horizontal else (x + 1, y)
            if reg(lx, ly) == "board":
                c.put(lx, ly, "peau_grise_3")

    for x in range(gx0 + 4, gx1 - 3):
        groove(x, gy0, True)
        groove(x, gy1, True)
    for y in range(gy0 + 4, gy1 - 3):
        groove(gx0, y, False)
        groove(gx1, y, False)
    # rosaces gravées aux coins et au milieu des côtés (nénuphar stylisé)
    rosette = [".ab.", "abba", "abbc", ".bc."]
    for (x, y) in [(gx0 - 1, gy0 - 1), (gx1 - 2, gy0 - 1), (gx0 - 1, gy1 - 2), (gx1 - 2, gy1 - 2),
                   (gx0 - 1, 88), (gx1 - 2, 88), (gx0 - 1, 228), (gx1 - 2, 228)]:
        for j, row in enumerate(rosette):
            for i, ch in enumerate(row):
                if ch != "." and reg(x + i, y + j) == "board":
                    c.put(x + i, y + j, {"a": "peau_grise_1", "b": "peau_grise_2", "c": "peau_grise_3"}[ch])


def paint_channel(mask) -> None:
    cy0, cy1 = CHANNEL
    x0, _, x1, _ = BOARD
    for y in range(cy0, cy1 + 1):
        for x in range(x0 - 3, x1 + 4):
            if (x, y) in mask or reg(x, y) == "face":
                k = y - cy0
                if k == 0:
                    col = "peau_grise_1"
                elif k == 1:
                    col = "contour_3"
                elif k == cy1 - cy0:
                    col = "peau_grise_3"
                elif k == cy1 - cy0 - 1:
                    col = "peau_grise_1"
                elif k == 2:
                    col = "vase_1"
                else:
                    col = "vase_2"
                    if (x * 5 + k * 11) % 17 == 0 and 3 < k < 12:
                        for i in range(4):
                            if (x + i, y) in mask:
                                c.put(x + i, y, "vase_3")
                        continue
                if c.get(x, y) != "vase_3" or k in (0, 1, cy1 - cy0, cy1 - cy0 - 1):
                    c.put(x, y, col)
                tag(x, y, "channel")


def moss_clump(x: int, y: int, r: float, seed: int) -> None:
    """Touffe de mousse : forme ronde irrégulière, ombre en bas à droite, éclat en haut à gauche."""
    rr = random.Random(seed)
    m = set()
    for _ in range(3):
        m |= ellipse(x + rr.uniform(-r * 0.6, r * 0.6), y + rr.uniform(-r * 0.4, r * 0.4),
                     r * rr.uniform(0.6, 1.0), r * rr.uniform(0.45, 0.75))
    m = {p for p in m if reg(*p) in ("board", "joint", "face", "stone")}
    for (px, py) in m:
        v = lambert(px, py, x, y, r * 1.3, r, 0.5)
        c.put(px, py, band(v, ["vase_2", "roseau_1", "roseau_2", "roseau_3"], [0.3, 0.6, 0.88]))
        tag(px, py, "moss")
    for (px, py) in border(m):
        if (px, py + 1) not in m:
            c.put(px, py, "vase_1" if reg(px, py + 1) != "water" else "roseau_1")


def paint_moss(mask) -> None:
    """Mousse sur les bords de la dalle et dans les coins, jamais au milieu d'une dalle."""
    x0, y0, x1, y1 = BOARD
    spots = [(x0 + 2, y0 + 60, 4), (x0 + 1, y0 + 130, 3), (x0 + 3, y1 - 20, 5), (x0 + 30, y1, 4),
             (x0 + 140, y1 - 1, 3), (x1 - 2, y1 - 10, 4), (x1 - 1, y0 + 80, 3), (x1 - 2, y0 + 190, 4),
             (x1 - 20, y0 + 1, 3), (x0 + 70, y0 + 1, 3), (x0 + 210, y1 + 1, 3), (x1, y0 + 30, 3),
             (x0 + 2, y0 + 230, 3)]
    for i, (x, y, r) in enumerate(spots):
        moss_clump(x, y, r, i)
    # brins de mousse dans les joints
    vx, hy = slab_joints()
    for (x, y) in mask:
        if reg(x, y) == "joint" and noise3.at(x / 3, y / 3) > 0.72:
            c.put(x, y, "roseau_1")


def paint_cracks() -> None:
    r = random.Random(3)
    for _ in range(10):
        x = r.randint(BOARD[0] + 6, BOARD[2] - 6)
        y = r.randint(BOARD[1] + 6, BOARD[3] - 6)
        if reg(x, y) != "board":
            continue
        length = r.randint(4, 9)
        dx = r.choice((-1, 1))
        for i in range(length):
            if reg(x, y) != "board":
                break
            c.put(x, y, "peau_grise_1")
            y += 1
            if r.random() < 0.5:
                x += dx


# --------------------------------------------------------------------------- pierre de résolution
def paint_resolution_stone() -> None:
    rx, ry = RESOLUTION
    cx, cy = rx + 22, ry + 30
    top = ellipse(cx, cy, 33, 38)
    shallows(top, 6)
    face_depth = 5
    for (x, y) in top:
        for k in range(1, 7):
            if (x + k // 2 + 1, y + k + face_depth) not in top:
                shade_water(x + k // 2 + 1, y + k + face_depth)
    for (x, y) in top:
        for k in range(1, face_depth + 1):
            if (x, y + k) not in top:
                shade = "peau_grise_2" if k == 1 else ("peau_grise_1" if k < face_depth else "contour_3")
                c.put(x, y + k, shade)
                tag(x, y + k, "face")
    for (x, y) in top:
        d = ((x + 0.5 - cx) / 33) ** 2 + ((y + 0.5 - cy) / 38) ** 2
        col = "peau_grise_2"
        n = noise2.fbm(x / 6 + 40, y / 5, 2)
        if n > 0.76:
            col = "peau_grise_3"
        elif n < 0.2:
            col = "peau_grise_1"
        if d > 0.8 and (x - cx) + (y - cy) * 0.9 > 0:
            col = "peau_grise_1"          # pourtour à l'ombre, en bas à droite
        elif d > 0.82 and (x - cx) + (y - cy) * 0.9 < -10:
            col = "peau_grise_3"          # pourtour éclairé, en haut à gauche
        c.put(x, y, col)
        tag(x, y, "stone")
    for (x, y) in border(top):
        if (x, y + 1) not in top or (x + 1, y) not in top:
            c.put(x, y, "peau_grise_1")
        else:
            c.put(x, y, "peau_grise_4")
    # cercle gravé autour de la carte, serti de pierres de lune (la magie de l'étang)
    ring = ellipse(cx, cy, 29, 34) - ellipse(cx, cy, 28, 33)
    for (x, y) in ring:
        c.put(x, y, "contour_3")
    for (x, y) in ring:
        if (x + 1, y + 1) not in ring and (x + 1, y + 1) in top and c.get(x + 1, y + 1) != "contour_3":
            c.put(x + 1, y + 1, "peau_grise_3")
    for i in range(8):
        a = i * math.pi / 4 + math.pi / 8
        px = round(cx + math.cos(a) * 28.5)
        py = round(cy + math.sin(a) * 33.5)
        c.sprite(px - 1, py - 1, [".a.", "abc", ".c."], {"a": "portee_3", "b": "eau_5", "c": "portee_1"})
    moss_clump(cx - 26, cy + 18, 4, 40)
    moss_clump(cx + 22, cy - 26, 3, 41)
    moss_clump(cx + 28, cy + 8, 3, 42)


# --------------------------------------------------------------------------- berges
def bank(points: list[tuple[float, float]], seed: int) -> set[tuple[int, int]]:
    """Berge herbeuse : terre sombre, herbe et mousse, lèvre de vase au bord de l'eau."""
    m = polygon(points)
    m = {(x, y) for (x, y) in m if 0 <= x < W and 0 <= y < H}
    # bord irrégulier
    edge = border(m)
    for (x, y) in list(edge):
        if noise3.at(x / 4, y / 4) > 0.6:
            m.discard((x, y))
    shallows(m, 8)
    for (x, y) in m:
        n = noise2.fbm(x / 10, y / 8, 3)
        v = n + (0.15 if noise.at(x / 3, y / 3) > 0.6 else 0) - vignette(x, y) * 0.35
        col = band(v, ["contour_2", "sauge_1", "peau_grise_1", "sauge_2"], [0.3, 0.46, 0.6])
        c.put(x, y, col)
        tag(x, y, "bank")
    # lèvre de vase et ligne d'eau
    for (x, y) in border(m):
        below = (x, y + 1)
        if below not in m:
            c.put(x, y, "peau_grise_2")
            if is_water(x, y + 1):
                c.put(x, y + 1, "contour_1")
                tag(x, y + 1, "face")
                if is_water(x, y + 2) and x % 4 != 0:
                    c.put(x, y + 2, UP.get(c.get(x, y + 2), "vase_2"))
        elif (x - 1, y) not in m or (x + 1, y) not in m:
            c.put(x, y, "peau_grise_1")
    # touffes d'herbe
    r = random.Random(seed)
    pts = sorted(m)
    for _ in range(len(pts) // 170):
        x, y = r.choice(pts)
        grass_tuft(x, y, r)
    return m


def grass_tuft(x: int, y: int, r: random.Random) -> None:
    for i in range(r.randint(3, 5)):
        h = r.randint(2, 5)
        lean = r.choice((-1, 0, 0, 1))
        bx = x + i - 2
        for k in range(h):
            px = bx + (lean if k > h // 2 else 0)
            col = "sauge_1" if k < h // 2 else ("roseau_1" if k < h - 1 else "roseau_2")
            if reg(px, y - k) in ("bank",):
                c.put(px, y - k, col)


# --------------------------------------------------------------------------- roseaux
def reed_bed(cx: int, cy: int, n: int, height: int, rx: float, ry: float, seed: int,
             cattails: int = 3) -> None:
    """Massif de roseaux en 3/4 : tiges fines qui montent depuis leur pied, de l'arrière vers l'avant."""
    r = random.Random(seed)
    bases = []
    for _ in range(n):
        a = r.random() * math.tau
        d = math.sqrt(r.random())
        bases.append((cx + math.cos(a) * rx * d, cy + math.sin(a) * ry * d))
    # pied du massif : ombre et anneau d'eau
    foot = ellipse(cx, cy + 1, rx + 2, ry + 1.5)
    for (x, y) in foot:
        if is_water(x, y):
            c.put(x, y, "vase_1" if c.get(x, y) != "contour_1" else "contour_1")
    for (x, y) in border(ellipse(cx, cy + 2, rx + 4, ry + 2.5)):
        if is_water(x, y) and y > cy and (x + y) % 4 != 0:
            c.put(x, y, UP.get(c.get(x, y), "vase_2"))
    for (x, y) in ellipse(cx + 3, cy + 3, rx + 2, ry + 1):
        shade_water(x, y)
    bases.sort(key=lambda b: b[1])
    tail_ids = set(r.sample(range(n), min(cattails, n)))
    for i, (bx, by) in enumerate(bases):
        h = int(height * (0.45 + r.random() * 0.55) * (0.85 + 0.3 * (by - cy + ry) / (2 * ry + 0.01)))
        lean = r.uniform(-0.25, 0.25) + (bx - cx) / (rx + 0.01) * 0.18
        thick = h > height * 0.7
        pts = []
        for k in range(h):
            t = k / max(1, h - 1)
            pts.append((bx + lean * k * (0.3 + t), by - k))
        for k, (px, py) in enumerate(pts):
            t = k / max(1, h - 1)
            ix, iy = round(px), round(py)
            if t < 0.2:
                col = "vase_2"
            elif t < 0.55:
                col = "roseau_1"
            elif t < 0.85:
                col = "roseau_2"
            else:
                col = "roseau_3"
            c.put(ix, iy, col)
            tag(ix, iy, "reed")
            if thick and t < 0.6:
                c.put(ix + 1, iy, "vase_1" if t < 0.2 else "roseau_1")
                c.put(ix - 1, iy, col if t > 0.3 else "roseau_1") if (k % 9 == 0 and t > 0.3) else None
        # pointe éclairée
        if h > 5:
            tx, ty = pts[-1]
            c.put(round(tx), round(ty), "roseau_4")
        # massette
        if i in tail_ids and h > 12:
            k = int(h * 0.72)
            tx, ty = round(pts[k][0]), round(pts[k][1])
            c.sprite(tx - 1, ty - 5, [".a.", "abc", "abc", "bbc", "bcc", "bcc", ".c."],
                     {"a": "roux_4", "b": "roux_3", "c": "roux_2"})
        # feuille arquée
        if r.random() < 0.3 and h > 10:
            k0 = int(h * 0.3)
            sx, sy = pts[k0]
            dirx = r.choice((-1, 1))
            for k in range(7):
                px = round(sx + dirx * (k + 1))
                py = round(sy - k * 0.9 + (k * k) * 0.12)
                c.put(px, py, "roseau_2" if k < 4 else "roseau_3")


# --------------------------------------------------------------------------- nénuphars
def lily_pad(cx: float, cy: float, rx: float, notch_angle: float, flower: str | None = None,
             tone: int = 0) -> None:
    ry = rx * 0.68
    m = ellipse(cx, cy, rx, ry)
    a0 = notch_angle
    notch = polygon([(cx, cy), (cx + math.cos(a0 - 0.3) * rx * 1.4, cy + math.sin(a0 - 0.3) * ry * 1.4),
                     (cx + math.cos(a0 + 0.3) * rx * 1.4, cy + math.sin(a0 + 0.3) * ry * 1.4)])
    m -= notch
    m = {p for p in m if is_water(*p) or reg(*p) == "pad"}
    if not m:
        return
    for (x, y) in m:
        for (sx, sy) in ((x + 1, y + 1), (x + 2, y + 1)):
            if (sx, sy) not in m:
                shade_water(sx, sy)
    ramps = [["vase_3", "vase_4", "vase_5", "roseau_3"],
             ["vase_2", "vase_3", "vase_4", "vase_5"],
             ["roseau_1", "roseau_2", "roseau_3", "roseau_4"]]
    ramp = ramps[tone]
    for (x, y) in m:
        v = lambert(x, y, cx, cy, rx, ry, 1.6)
        c.put(x, y, band(v, ramp, [0.62, 0.8, 0.93]))
        tag(x, y, "pad")
    # nervures
    for k in range(6):
        a = a0 + math.pi + (k - 2.5) * 0.62
        for t in range(2, int(rx)):
            x = round(cx + math.cos(a) * t)
            y = round(cy + math.sin(a) * t * ry / rx)
            if (x, y) in m and t % 2 == 0:
                cur = c.get(x, y)
                i = ramp.index(cur) if cur in ramp else 1
                c.put(x, y, ramp[max(0, i - 1)])
    for (x, y) in border(m):
        if (x, y + 1) not in m or (x + 1, y) not in m:
            c.put(x, y, "vase_1" if tone != 2 else "roseau_1")
        elif (x, y - 1) not in m and x < cx:
            c.put(x, y, ramp[-1])
    if flower:
        water_lily(round(cx - rx * 0.2), round(cy - ry * 0.3), flower)


def water_lily(x: int, y: int, kind: str = "blanc") -> None:
    keys = {"blanc": {"a": "gris_11", "b": "gris_10", "c": "brume_2", "d": "or_5", "e": "brume_1", "o": "vase_1"},
            "mauve": {"a": "magie_2", "b": "violet_5", "c": "magie_2", "d": "or_5", "e": "violet_4", "o": "violet_1"}}[kind]
    c.sprite(x - 4, y - 4, [
        "...oo....",
        "..oaao...",
        ".oaabao..",
        "oabcdcbao",
        "oebcdcbeo",
        ".oeeeeeo.",
        "..ooooo..",
    ], keys)


# --------------------------------------------------------------------------- pierres
def mossy_stone(cx: float, cy: float, rx: float, ry: float, moss: float = 0.5, seed: int = 0) -> None:
    m = ellipse(cx, cy, rx, ry)
    m = {(x, y) for (x, y) in m if y <= cy + ry * 0.5}
    for (x, y) in m:
        for k in (1, 2, 3):
            if (x + k, y + 1) not in m:
                shade_water(x + k, y + 1)
    for (x, y) in m:
        v = lambert(x, y, cx, cy, rx, ry, 0.3)
        col = band(v, ["gris_1", "gris_2", "gris_4", "brume_1"], [0.2, 0.55, 0.86])
        top = (y - (cy - ry)) / (2 * ry)
        if top < moss and noise3.at(x / 2.5 + seed, y / 2.5) > 0.3:
            col = band(v, ["vase_2", "roseau_1", "roseau_2", "roseau_3"], [0.2, 0.55, 0.86])
        c.put(x, y, col)
        tag(x, y, "rock")
    for (x, y) in border(m):
        if (x, y + 1) not in m:
            c.put(x, y, "vase_3")
        elif (x + 1, y) not in m and x > cx:
            c.put(x, y, "contour_3")
    bottom = max(y for (_, y) in m)
    ripple(cx, bottom + 1, rx + 2)


# --------------------------------------------------------------------------- racines du saule
ROOT_RAMP = ["sauge_1", "peau_grise_2", "peau_grise_3", "sauge_5"]


def root(points: list[tuple[float, float]], r0: float, r1: float, submerge=()) -> None:
    path = bezier(points, 160)
    centers = []
    mask = set()
    for i, (x, y) in enumerate(path):
        t = i / (len(path) - 1)
        if any(a <= t <= b for a, b in submerge):
            continue
        rr = r0 + (r1 - r0) * t + 0.7 * math.sin(t * 17 + r0) + (2.5 * (1 - t / 0.12) if t < 0.12 else 0)
        disc = ellipse(x, y, rr, rr * 0.75)
        mask |= disc
        centers.append((x, y, rr, t))
    if not mask:
        return
    for (x, y) in mask:
        for k in (1, 2, 3):
            if (x + k, y + k) not in mask:
                shade_water(x + k, y + k)
    # ombrage : lumière d'en haut à gauche, stries le long de la racine
    for (x, y) in mask:
        best, along = -1.0, 0.0
        for (px, py, rr, t) in centers[::2]:
            if abs(px - x) <= rr + 1 and abs(py - y) <= rr + 1:
                v = lambert(x, y, px, py, rr + 0.6, (rr + 0.6) * 0.75, 0.3)
                if v > best:
                    best, along = v, t
        streak = (noise2.at(along * 40, (x + y) / 2.2) - 0.5) * 0.35
        c.put(x, y, band(best + streak, ROOT_RAMP, [0.25, 0.55, 0.88]))
        tag(x, y, "root")
    for (x, y) in border(mask):
        if (x, y + 1) not in mask or (x + 1, y) not in mask:
            c.put(x, y, "contour_2")
        elif (x, y - 1) not in mask:
            c.put(x, y, "sauge_5" if (x // 3) % 2 == 0 else "peau_grise_3")
    # mousse sur le dessus
    for (x, y) in mask:
        if (x, y - 1) not in mask and noise3.at(x / 4, y / 4) > 0.55:
            c.put(x, y, "roseau_2")
            if (x, y + 1) in mask:
                c.put(x, y + 1, "roseau_1")
    for a, b in submerge:
        for t in (a, b):
            i = int(t * (len(path) - 1))
            x, y = path[i]
            ripple(x, y + 1, r0 + 2)


# --------------------------------------------------------------------------- accessoires
def frog_banner(x: int, y: int) -> None:
    """Hampe plantée dans la berge et oriflamme du Grand-Étang : eau et sauge, nénuphar brodé."""
    pole_h = 58
    # ombre de la hampe sur le sol
    for k in range(1, 14):
        if reg(x + 1 + k, y) in ("bank", "water"):
            cur = c.get(x + 1 + k, y)
            c.put(x + 1 + k, y, DOWN.get(cur, cur))
    for k in range(pole_h):
        c.put(x, y - k, "peau_grise_3")
        c.put(x + 1, y - k, "peau_grise_1")
    c.sprite(x - 1, y - pole_h - 3, [".a.", "aba", "aba", ".c."], {"a": "or_3", "b": "or_5", "c": "or_1"})
    top = y - pole_h + 2
    c.hline(x - 2, x + 19, top, "peau_grise_3")
    c.hline(x - 2, x + 19, top + 1, "peau_grise_1")
    c.put(x - 2, top, "or_3")
    c.put(x + 19, top, "or_3")
    cloth_w, cloth_h = 16, 30
    for j in range(cloth_h):
        wave = 1 if 9 <= j < 19 else 0
        for i in range(cloth_w):
            xx = x + 2 + i + wave
            yy = top + 2 + j
            if j >= cloth_h - 7 and abs(i - cloth_w / 2 + 0.5) < (j - (cloth_h - 8)) * 1.15:
                continue
            fold = math.sin((i + 1) / 2.4)
            col = "gris_3" if fold > 0.4 else ("portee_1" if fold > -0.3 else "vase_3")
            if j in (0, 1):
                col = "sauge_6" if j == 0 else "sauge_4"
            if i == cloth_w - 1:
                col = "vase_2"
            if i == 0:
                col = "vase_3" if j > 1 else col
            c.put(xx, yy, col)
            tag(xx, yy, "banner")
    for j in range(cloth_h - 1):
        for i in range(cloth_w + 2):
            xx = x + 2 + i
            if reg(xx, top + 2 + j) == "banner" and reg(xx + 1, top + 2 + j) != "banner" and reg(xx + 1, top + 3 + j) != "banner":
                pass
    c.sprite(x + 5, top + 10, [
        "...aa...",
        ".aabbaa.",
        "abbccbba",
        "abcddcba",
        ".bcccc..",
        "..bbbb..",
    ], {"a": "sauge_6", "b": "sauge_8", "c": "sauge_9", "d": "or_5"})


def bird_lance(x: int, y: int) -> None:
    """Lance d'un chevalier oiseau fichée de travers dans la berge, oriflamme rousse à queue d'aronde."""
    length = 66
    pts = line(x, y, x + 10, y - length)
    for i, (px, py) in enumerate(pts):
        c.put(px, py, "roux_2" if i < len(pts) - 10 else "acier_4")
        c.put(px + 1, py, "roux_1" if i < len(pts) - 10 else "acier_2")
    tipx, tipy = pts[-1]
    c.sprite(tipx - 1, tipy - 7, ["..a.", ".ab.", ".ab.", "aabb", ".ab.", ".cc.", ".cc."],
             {"a": "acier_7", "b": "acier_5", "c": "or_3"})
    ax, ay = pts[-14]
    for j in range(9):
        for i in range(22):
            xx = ax - 2 - i
            yy = ay + j + round(math.sin(i / 4.0) * 1.2) + i // 8
            if i > 14 and abs(j - 4) < (i - 14) * 0.75:
                continue
            col = "roux_4" if j < 3 else ("roux_3" if j < 7 else "roux_2")
            if math.sin(i / 3.0) > 0.6 and j < 7:
                col = "roux_5" if j < 3 else "roux_4"
            if j == 0:
                col = "roux_5"
            c.put(xx, yy, col)
            tag(xx, yy, "banner")
    # bande dorée sur l'oriflamme
    for i in range(14):
        yy = ay + 4 + round(math.sin(i / 4.0) * 1.2) + i // 8
        if reg(ax - 2 - i, yy) == "banner":
            c.put(ax - 2 - i, yy, "or_3")
    ripple(x, y + 1, 4)


def sunken_shield(x: int, y: int) -> None:
    """Bouclier rond du Grand-Étang, à demi englouti (souvenir de la bataille)."""
    m = ellipse(x, y, 7, 5)
    m = {(px, py) for (px, py) in m if py <= y + 2}
    for (px, py) in m:
        v = lambert(px, py, x, y, 7, 5, 0.4)
        c.put(px, py, band(v, ["sauge_1", "sauge_2", "sauge_3", "sauge_4"], [0.3, 0.6, 0.85]))
    for (px, py) in border(m):
        c.put(px, py, "gris_2" if py < y else "gris_1")
    c.sprite(x - 1, y - 2, ["ab", "bc"], {"a": "gris_5", "b": "gris_4", "c": "gris_1"})
    for px in range(x - 8, x + 9):
        if is_water(px, y + 3) and px % 3:
            c.put(px, y + 3, UP.get(c.get(px, y + 3), "vase_2"))


def feather(x: int, y: int, flip: bool = False) -> None:
    rows = ["......oo", "...ooaao", ".oaabbo.", "oabbbo..", ".ooo...."]
    if flip:
        rows = [r[::-1] for r in rows]
    c.sprite(x, y, rows, {"o": "roux_2", "a": "roux_5", "b": "roux_4"})


def willow_strands() -> None:
    """Rameaux d'un saule (hors champ) qui pendent au-dessus de l'eau, en haut à droite :
    des chapelets de feuilles en losange, plus clairs à gauche (lumière), ombre portée sur l'eau."""
    r = random.Random(12)
    leaf = [".a.", "abc", "bcd", ".d."]
    # très courts : une frange au-dessus du titre du match (ScreenLayout.HEADER, en haut à droite depuis T20)
    for i, (x, length) in enumerate([(410, 7), (423, 9), (436, 8), (449, 10), (462, 8), (474, 10)]):
        sway = r.uniform(-0.08, 0.08)
        pts = [(x + sway * k + math.sin(k / 10 + i) * 1.2, k) for k in range(length)]
        # ombre portée sur l'eau, décalée en bas à droite
        for (px, py) in pts[6::2]:
            for dx in (3, 4, 5):
                shade_water(round(px) + dx, py + 6)
        for k, (px, py) in enumerate(pts):
            c.put(round(px), py, "sauge_1")
            tag(round(px), py, "willow")
        for k in range(3, length - 1, 4):
            px, py = pts[k]
            side = -1 if (k // 4) % 2 else 1
            light = k > length * 0.35
            keys = ({"a": "roseau_2", "b": "sauge_3", "c": "sauge_2", "d": "sauge_1"} if light else
                    {"a": "sauge_2", "b": "sauge_2", "c": "sauge_1", "d": "contour_2"})
            c.sprite(round(px) + side - 1, py - 1, leaf, keys)
        tx, ty = pts[-1]
        c.sprite(round(tx) - 1, ty - 1, leaf, {"a": "roseau_2", "b": "roseau_3", "c": "sauge_3", "d": "sauge_2"})
    # lisière du feuillage tout en haut
    for x in range(400, 480):
        h = 2 + round(2 * (1 + math.sin(x / 3.1)) + 2 * noise.at(x / 4, 0.5))
        for y in range(h):
            c.put(x, y, "contour_2" if y < h - 1 else "sauge_1")


def firefly(x: int, y: int) -> None:
    c.sprite(x - 1, y - 1, [".a.", "aba", ".a."], {"a": "roseau_3", "b": "or_6"})


# --------------------------------------------------------------------------- composition
def build() -> Canvas:
    paint_water()
    # berges : à gauche (côté joueur, oriflamme) et à droite (vieux saule, hors champ derrière le panneau)
    bank([(-2, 150), (10, 160), (18, 190), (14, 222), (24, 250), (30, 290), (22, 330), (8, 360), (-2, 380)], 1)
    bank([(452, -2), (470, 30), (462, 62), (472, 110), (468, 160), (478, 200), (470, 250), (480, 300),
          (476, 350), (490, 402), (642, 402), (642, -2)], 3)
    reflections()
    board = paint_board()
    paint_resolution_stone()
    mist()
    # racines du saule : elles sortent de la berge droite et plongent dans l'eau, avant la dalle
    root([(492, 120), (468, 112), (450, 130), (430, 126)], 6, 2.5, submerge=[(0.62, 0.72)])
    root([(486, 236), (464, 226), (448, 248), (430, 244)], 5.5, 2, submerge=[(0.5, 0.6)])
    root([(482, 282), (462, 290), (446, 286)], 3.5, 1.8)
    # nénuphars, en groupes
    # (T20 : les groupes qui seraient tombés sous la dalle ou sous la pierre ont glissé dans l'eau libre :
    # le bord droit, entre la dalle et la berge, et autour de la pierre de résolution)
    groups = [
        [(438, 44, 8, 0.6, "blanc", 0), (428, 60, 5, 2.2, None, 1), (448, 62, 4, 4.0, None, 0)],
        [(104, 146, 6, 5.5, None, 0), (110, 160, 4, 1.0, None, 1)],
        [(436, 146, 6, 1.2, "blanc", 0), (448, 154, 4, 4.4, None, 0)],
        [(436, 180, 7, 2.5, "mauve", 0), (426, 194, 4, 4.4, None, 1), (444, 200, 4, 0.9, None, 0)],
        [(434, 268, 6, 5.0, None, 0), (430, 312, 7, 3.3, "blanc", 0), (446, 300, 4, 1.6, None, 1)],
        [(300, 330, 6, 2.0, None, 1), (96, 346, 8, 4.2, None, 0), (380, 372, 8, 1.4, None, 0),
         (200, 382, 9, 4.4, "blanc", 0)],
        [(62, 316, 6, 0.4, None, 1), (40, 330, 7, 3.0, None, 0)],
        [(106, 192, 5, 0.8, None, 0), (14, 124, 5, 3.9, None, 1),
         (112, 304, 5, 4.6, None, 2), (100, 122, 4, 5.2, None, 0), (30, 292, 6, 1.7, "blanc", 1)],
    ]
    for g in groups:
        for p in g:
            lily_pad(*p)
    mossy_stone(434, 92, 7, 6, 0.45, 1)
    mossy_stone(445, 99, 4, 3, 0.5, 2)
    mossy_stone(110, 206, 5, 4, 0.5, 3)
    # roseaux : au bord de l'écran à gauche (à côté de la pierre, rien qui dépasse sur la colonne des
    # textes), à droite
    reed_bed(6, 140, 8, 16, 4, 2, 1, 0)
    reed_bed(8, 216, 10, 18, 5, 2, 2, 2)
    reed_bed(468, 158, 16, 26, 8, 3, 3, 2)
    reed_bed(462, 216, 26, 34, 12, 5, 4, 4)
    reed_bed(440, 334, 10, 20, 5, 2, 5, 1)
    reed_bed(100, 136, 6, 12, 3, 2, 6, 1)
    willow_strands()
    # les deux peuples : la lance d'un chevalier oiseau fichée à droite du plateau, l'oriflamme du
    # Grand-Étang et un bouclier englouti en bas à droite, à côté de la main du joueur
    bird_lance(452, 188)
    frog_banner(456, 356)
    sunken_shield(432, 344)
    feather(428, 162)
    feather(98, 172, True)
    for (x, y) in [(10, 176), (30, 230), (432, 112), (470, 296), (446, 270), (104, 118), (8, 30)]:
        firefly(x, y)
    for (x, y, r) in [(108, 128, 3), (440, 154, 5), (20, 146, 3), (446, 116, 3), (436, 290, 4)]:
        ripple(x, y, r)
    return c


def main() -> None:
    out_dir = Path(sys.argv[1]) if len(sys.argv) > 1 else ROOT / "data" / "images" / "decors"
    canvas = build()
    save_strict(canvas, out_dir / "marecage.png", (W, H))
    print("marecage.png :", len(canvas.colors()), "couleurs")


if __name__ == "__main__":
    main()
