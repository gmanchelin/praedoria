"""La carte du monde, première zone : le Grand-Étang et son marais à l'ouest, la Route, la rivière et ses
gués, les collines, une forêt, et les montagnes des Prédateurs Aériens au nord-est.

Plus claire que le village (on y lit un territoire, pas une ambiance), avec les mêmes couleurs sourdes.
"""
from __future__ import annotations

import math
import random

from terrain import Canvas, Scene, TILE, band, border, ellipse, foliage, lambert, outline, polygon
from village import dither, shore_distance

SWAMP, PLAIN = ",", "."


def matter_of(c: str) -> str:
    if c in "~=":
        return "eau"
    if c in ",V":
        return "marais"
    return "chemin" if c == ":" else "herbe"


def paint_ground(s: Scene) -> None:
    g, n, n2 = s.ground, s.noise, s.noise2
    s.spread(matter_of, rough=0.75, scale=7.0)
    dist = shore_distance(s, 22)
    for y in range(s.h):
        for x in range(s.w):
            m = s.at(x, y)
            if m == "eau":
                v = dist[y][x] / 22 + (n.fbm(x / 40, y / 24, 2) - 0.5) * 0.35
                g.put(x, y, dither(v, x, y, [(0.16, "gris_3"), (0.4, "etoffe_3"), (0.85, "etoffe_2"), (9, "etoffe_1")]))
            elif m == "marais":
                v = n2.fbm(x / 13, y / 7, 2)
                g.put(x, y, dither(v, x, y, [(0.3, "vase_2"), (0.44, "vase_3"), (0.7, "sauge_2"), (9, "roseau_1")]))
            elif m == "chemin":
                g.put(x, y, "bois_4" if n2.at(x / 3, y / 3) > 0.24 else "bois_3")
            else:
                v = n.fbm(x / 40, y / 28, 3)
                g.put(x, y, dither(v, x, y, [(0.34, "sauge_2"), (0.56, "sauge_3"), (9, "roseau_2")]))
    for y in range(s.h):
        for x in range(s.w):
            m = s.at(x, y)
            if m == "eau":
                if s.at(x, y - 1) != "eau":
                    g.put(x, y, "bois_3")
                elif s.at(x, y - 2) != "eau":
                    g.put(x, y, "bois_1")
                elif s.at(x, y - 4) != "eau" and x % 6 > 1:
                    g.put(x, y, "brume_1")
            elif s.at(x, y + 1) == "eau" or s.at(x - 1, y) == "eau" or s.at(x + 1, y) == "eau":
                g.put(x, y, "roseau_3" if m != "marais" else "roseau_2")
            elif m == "chemin" and s.at(x, y - 1) != "chemin":
                g.put(x, y, "bois_3")
            elif m == "chemin" and s.at(x, y + 1) != "chemin":
                g.put(x, y, "bois_5")


def paint_details(s: Scene) -> None:
    r, g = random.Random(3), s.ground
    for _ in range(1500):
        x, y = r.randrange(s.w), r.randrange(4, s.h)
        m = s.at(x, y)
        if m == "eau":
            length = r.randint(3, 7)
            if all(s.at(x + k, y + j) == "eau" for k in (-3, length + 3) for j in (-5, 4)):
                g.hline(x, x + length, y, "gris_3")
        elif m == "herbe":
            g.put(x, y, "roseau_3")
            g.put(x + 1, y - 1, "roseau_3")
            g.put(x - 1, y - 1, "roseau_1")
    for x0, y0, _ in s.cells(SWAMP):
        for _ in range(2):
            x, y = x0 * TILE + r.randrange(16), y0 * TILE + r.randrange(4, 16)
            if s.at(x, y) != "marais":
                continue
            if r.random() < 0.4:              # une flaque
                pool = {p for p in ellipse(x, y, r.randint(4, 7), r.randint(2, 3)) if s.at(*p) == "marais"}
                for p in pool:
                    g.put(*p, "vase_2")
                for (px, py) in border(pool):
                    g.put(px, py, "gris_3" if (px, py - 1) in pool else "vase_1")
            else:                             # des joncs
                for dx, h in ((0, 6), (2, 4), (-2, 5), (4, 3)):
                    for k in range(h):
                        g.put(x + dx, y - k, "roseau_1" if k < 2 else ("roseau_2" if k < h - 1 else "roseau_4"))
    for x0, y0, _ in s.cells("="):
        for y in range(y0 * TILE + 1, y0 * TILE + 15):
            for x in range(x0 * TILE - 2, x0 * TILE + 18):
                g.put(x, y, "bois_1" if x % 4 == 3 else ("bois_5" if y in (y0 * TILE + 1, y0 * TILE + 14) else "bois_4"))
        for x in range(x0 * TILE, x0 * TILE + 16):
            g.put(x, y0 * TILE + 15, "bois_1")
            g.put(x, y0 * TILE + 16, "etoffe_1")


def mountain(seed: int, tall: int) -> Canvas:
    """Un pic : un versant clair à gauche, un versant sombre à droite, de la neige au sommet."""
    r = random.Random(seed)
    w, h = 30, tall
    c = Canvas(w, h)
    peak, crest = w // 2 + r.randint(-3, 2), w // 2
    for y in range(1, h):
        t = y / h
        x0 = round(peak - peak * t + r.randint(-1, 1) * (t < 0.95))
        x1 = round(peak + (w - peak) * t + r.randint(-1, 1) * (t < 0.95))
        crest = peak + round(math.sin(y / 3 + seed) * 1.6 + t * 2)
        for x in range(max(1, x0), min(w - 1, x1)):
            lit = x < crest
            crack = (x * 3 + y * 2 + seed) % 11 == 0
            snow = t < 0.3 + 0.07 * math.sin(x * 1.7 + seed)
            if snow:
                c.put(x, y, "gris_10" if lit else "gris_7")
            else:
                c.put(x, y, ("gris_5" if crack else "gris_4") if lit else ("contour_3" if crack else ("gris_2" if x < crest + 5 else "gris_1")))
    outline(c)
    return c


def hill(seed: int) -> Canvas:
    c = Canvas(20, 13)
    m = {(x, y) for (x, y) in ellipse(10, 11, 8.5, 9) if y < 12}
    for (x, y) in m:
        c.put(x, y, band(lambert(x, y, 10, 11, 8.5, 9, 0.2), ["sauge_1", "sauge_2", "roseau_2", "roseau_3"], [0.2, 0.5, 0.82]))
    for (x, y) in border(m):
        if (x, y - 1) not in m or (x + 1, y) not in m:
            c.put(x, y, "sauge_1" if x > 9 else "roseau_4")
    return c


def small_tree(seed: int) -> Canvas:
    c = Canvas(15, 19)
    c.rect(6, 13, 3, 5, "bois_3")
    c.vline(8, 13, 17, "bois_1")
    ramp = ["vase_1", "vase_2", "vase_3", "vase_4", "vase_5"] if seed % 9 else ["roux_1", "rainette_2", "rainette_3", "rainette_4", "rainette_5"]
    foliage(c, [(7.5, 9, 6, 5), (7.5, 5.5, 4.6, 4.2)], ramp, seed)
    outline(c)
    return c


def village_icon() -> Canvas:
    c = Canvas(38, 34)
    def hut(x: int, y: int, w: int, ramp: list[str]) -> None:
        for j in range(9):
            half = 2 + j * (w / 2 - 1) / 8
            for i in range(round(w / 2 - half), round(w / 2 + half)):
                c.put(x + i, y + j, ramp[0] if i < w * 0.36 else (ramp[1] if i < w * 0.7 else ramp[2]))
        c.hline(x, x + w - 1, y + 9, "bois_1")
        c.rect(x + 2, y + 10, w - 4, 6, "bois_2")
        c.rect(x + 3, y + 11, 2, 3, "or_5")
        c.rect(x + w - 5, y + 11, 2, 3, "or_5")
        c.rect(x + w // 2 - 1, y + 11, 3, 5, "roux_4")
    hut(12, 1, 14, ["etoffe_4", "etoffe_3", "etoffe_2"])
    hut(1, 9, 14, ["laque_4", "laque_3", "laque_2"])
    hut(23, 9, 14, ["bois_5", "dorure_1", "bois_3"])
    c.sprite(12, 20, ["aaaaaaaaaaaaaa", ".abbbbbbbbbba.", "...ab....ab...", ".bbbbbbbbbbbb.", "...ab....ab...", "...ab....ab...",
                      "...ab....ab...", "...ab....ab...", "...ab....ab...", "...kk....kk..."],
             {"a": "rainette_4", "b": "rainette_2", "k": "laque_1"})
    outline(c)
    return c


def cave() -> Canvas:
    c = Canvas(30, 26)
    m = {(x, y) for (x, y) in ellipse(15, 21, 13, 19) if y < 25}
    for (x, y) in m:
        c.put(x, y, band(lambert(x, y, 15, 21, 13, 19, .2), ["gris_1", "gris_2", "gris_4", "gris_5"], [.2, .55, .85]))
    for (x, y) in ellipse(15, 22, 7, 10):
        if y < 25:
            c.put(x, y, "contour_1")
    for (x, y, k) in ((10, 21, 3), (15, 20, 4), (20, 22, 3), (13, 16, 2.5), (18, 16, 2)):
        for (px, py) in ellipse(x, y, k, k * .8):
            c.put(px, py, "peau_grise_5" if px + py < x + y - 1 else "peau_grise_3")
    outline(c)
    return c


def citadel() -> Canvas:
    """La citadelle des Oiseaux : des tours blanches et fines, des toits rouges, des bannières."""
    c = Canvas(44, 62)
    m = mountain(5, 40)
    for y in range(m.h):
        for x in range(m.w):
            if m.px[y][x]:
                for k in (0, 1):
                    c.put(round(x * 1.42) + k, 21 + y, m.px[y][x])
    def tower(x: int, y: int, w: int, h: int) -> None:
        for j in range(h):
            for i in range(w):
                c.put(x + i, y + j, "gris_11" if i < w / 3 else ("gris_7" if i < 2 * w / 3 else "gris_5"))
        for j in range(8):
            half = j * (w + 2) / 16
            for i in range(round(w / 2 - half), round(w / 2 + half) + 1):
                c.put(x + i, y - 8 + j, "rouge_3" if i < w / 2 else "rouge_2")
        for j in range(4, h - 3, 7):
            c.rect(x + w // 2, y + j, 1, 3, "contour_3")
    tower(9, 23, 7, 22)
    tower(28, 26, 7, 20)
    tower(17, 12, 9, 36)
    for x, y in ((21, 1), (12, 12), (31, 15)):
        c.vline(x, y, y + 4, "or_3")
        c.sprite(x + 1, y, ["aab", "ab."], {"a": "rouge_vif", "b": "rouge_2"})
    outline(c)
    return c


def build() -> None:
    s = Scene("monde")
    paint_ground(s)
    paint_details(s)
    r = random.Random(12)
    items: list[tuple[int, int, Canvas, int]] = []        # base, gauche, image, ligne du dessus
    for x, y, c in s.cells("^nf"):
        left, base = x * TILE, (y + 1) * TILE
        inner = s.tile(x, y - 1) == "^" and s.tile(x, y + 1) == "^"
        if c == "^":
            if (x + y) % 2 == 0 or not inner:
                m = mountain(r.randrange(999), r.randint(30, 38) if inner else r.randint(20, 26))
                items.append((base + r.randint(-1, 1), left + 8 - m.w // 2 + r.randint(-2, 2), m, base - TILE))
        elif c == "n":
            if (x + y) % 2 == 0:
                items.append((base - 1, left - 2 + r.randint(-3, 3), hill(1), base - TILE))
        else:
            for dx, dy in ((-2, -6), (7, -1)):
                items.append((base + dy + r.randint(-1, 1), left + dx + r.randint(-1, 1), small_tree(r.randrange(999)), base - TILE))
    v = min(s.cells("V"))
    items.append(((v[1] + 2) * TILE, v[0] * TILE - 3, village_icon(), v[1] * TILE))
    a = min(s.cells("A"))
    items.append(((a[1] + 2) * TILE + 1, a[0] * TILE - 6, citadel(), a[1] * TILE))
    k = s.cells("C")[0]
    items.append(((k[1] + 1) * TILE + 1, k[0] * TILE - 7, cave(), k[1] * TILE))
    for x, y, _ in s.cells("P"):
        c = Canvas(14, 15)
        c.sprite(1, 1, ["aaaaaaaaaab.", "abkkbkkkbbbb", "abbbbbbbbbbb", "abkkkbkkbbb.", "bbbbbbbbbb..", "....kab.....",
                        "....kab.....", "....kab.....", "....kab.....", "....kab....."], {"a": "bois_5", "b": "bois_4", "k": "bois_1"})
        outline(c)
        items.append(((y + 1) * TILE, x * TILE + 1, c, y * TILE))
    for base, left, sprite, top in sorted(items, key=lambda i: (i[0], i[1])):
        s.shade(ellipse(left + sprite.w / 2 + 3, base - 2, sprite.w * 0.42, 3))
        s.stamp(sprite, left, base - sprite.h, top)
    s.save()


if __name__ == "__main__":
    build()
