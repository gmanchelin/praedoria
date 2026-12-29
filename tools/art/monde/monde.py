"""La carte du monde, première zone : le Grand-Étang et son marais à l'ouest, la Route, la rivière et ses
gués, les collines, une forêt, et les montagnes des Prédateurs Aériens au nord-est.

Plus claire que le village (on y lit un territoire, pas une ambiance), avec les mêmes couleurs sourdes.
"""
from __future__ import annotations

import math
import random

from terrain import Canvas, Scene, TILE, ValueNoise, band, big, border, ellipse, foliage, lambert, outline
from village import dither, shore_distance, speckle

SWAMP, PLAIN = ",", "."


def matter_of(c: str) -> str:
    if c in "~=":
        return "eau"
    if c in ",V":
        return "marais"
    return "chemin" if c == ":" else "herbe"


def paint_ground(s: Scene) -> None:
    g, n, n2 = s.ground, s.noise, s.noise2
    s.spread(matter_of, rough=0.75, scale=14.0)
    dist = shore_distance(s, 44)
    for y in range(s.h):
        for x in range(s.w):
            m = s.at(x, y)
            if m == "eau":
                v = dist[y][x] / 44 + (n.fbm(x / 80, y / 48, 3) - 0.5) * 0.35
                g.put(x, y, dither(v, x, y, [(0.16, "gris_3"), (0.4, "etoffe_3"), (0.85, "etoffe_2"), (9, "etoffe_1")]))
            elif m == "marais":
                v = n2.fbm(x / 26, y / 14, 3)
                g.put(x, y, dither(v, x, y, [(0.3, "vase_2"), (0.44, "vase_3"), (0.7, "sauge_2"), (9, "roseau_1")]))
            elif m == "chemin":
                v = n2.fbm(x / 10, y / 7, 3)
                g.put(x, y, "bois_3" if v < 0.3 else ("bois_5" if v > 0.8 else "bois_4"))
            else:
                v = n.fbm(x / 80, y / 56, 3)
                g.put(x, y, speckle(dither(v, x, y, [(0.34, "sauge_2"), (0.56, "sauge_3"), (9, "roseau_2")]), n2.at(x / 2.4, y / 1.8)))
    for y in range(s.h):
        for x in range(s.w):
            m = s.at(x, y)
            if m == "eau":
                deep = next((k for k in range(1, 9) if s.at(x, y - k) != "eau"), 9)
                if deep <= 3:
                    g.put(x, y, "bois_3" if n.at(x / 3, y / 2) > 0.3 else "bois_2")
                elif deep <= 5:
                    g.put(x, y, "bois_1")
                elif deep == 8 and x % 13 > 2:
                    g.put(x, y, "brume_1")
            elif s.at(x, y + 1) == "eau" or s.at(x - 1, y) == "eau" or s.at(x + 1, y) == "eau":
                g.put(x, y, "roseau_3" if m != "marais" else "roseau_2")
            elif m == "chemin" and "chemin" != s.at(x, y - 2):
                g.put(x, y, "bois_3")
            elif m == "chemin" and s.at(x, y + 1) != "chemin":
                g.put(x, y, "bois_5")


def paint_details(s: Scene) -> None:
    r, g = random.Random(3), s.ground
    for _ in range(3400):
        x, y = r.randrange(s.w), r.randrange(8, s.h)
        m = s.at(x, y)
        if m == "eau":
            length = r.randint(6, 15)
            if all(s.at(x + k, y + j) == "eau" for k in (-6, length + 6) for j in (-10, 8)):
                g.hline(x, x + length, y, "gris_3")
        elif m == "herbe":
            for dx, h in ((0, r.randint(3, 5)), (2, 3), (-2, 2)):
                g.vline(x + dx, y - h, y, "roseau_3" if dx >= 0 else "roseau_1")
    for x0, y0, _ in s.cells(SWAMP):
        for _ in range(2):
            x, y = x0 * TILE + r.randrange(32), y0 * TILE + r.randrange(8, 32)
            if s.at(x, y) != "marais":
                continue
            if r.random() < 0.4:              # une flaque
                pool = {p for p in ellipse(x, y, r.randint(8, 14), r.randint(4, 6)) if s.at(*p) == "marais"}
                for p in pool:
                    g.put(*p, "vase_2")
                for (px, py) in border(pool):
                    g.put(px, py, "gris_3" if (px, py - 1) in pool else "vase_1")
            else:                             # des joncs
                for dx, h in ((0, 12), (3, 9), (-3, 10), (6, 7), (-6, 6), (1, 7)):
                    for k in range(h):
                        g.put(x + dx + (k // 5 if dx > 0 else -(k // 6)), y - k, "roseau_1" if k < 5 else ("roseau_2" if k < h - 2 else "roseau_4"))
    for x0, y0, _ in s.cells("="):
        left, top = x0 * TILE, y0 * TILE
        for y in range(top + 2, top + 30):
            for x in range(left - 4, left + 36):
                rail = y in (top + 2, top + 3, top + 28, top + 29)
                k = x % 8
                g.put(x, y, "bois_5" if rail else ("bois_1" if k == 7 else ("bois_3" if s.noise2.at(k + x // 8 * 9, y / 6) > 0.7 else "bois_4")))
        g.rect(left, top + 30, TILE, 2, "bois_1")
        g.rect(left, top + 32, TILE, 2, "etoffe_1")


def mountain(seed: int, tall: int) -> Canvas:
    """Un pic : un versant clair à gauche, un versant sombre à droite, de la neige au sommet."""
    r, noise = random.Random(seed), ValueNoise(seed)
    w, h = 60, tall
    c = Canvas(w, h)
    peak = w // 2 + r.randint(-6, 4)
    for y in range(1, h):
        t = y / h
        x0 = round(peak - peak * t + (noise.at(y / 3, 1) - 0.5) * 7 * min(1, t * 4))
        x1 = round(peak + (w - peak) * t + (noise.at(y / 3, 9) - 0.5) * 7 * min(1, t * 4))
        crest = peak + (noise.fbm(y / 9, 20, 2) - 0.5) * 16 * min(1, t * 3) + t * 4
        for x in range(max(1, x0), min(w - 1, x1)):
            lit = x < crest
            # des arêtes qui descendent du sommet, de part et d'autre de la crête
            fold = noise.fbm((x - peak) / (3 + t * 7), y / 26 + 40, 2)
            if t < 0.3 + (noise.at(x / 3.2, 60) - 0.5) * 0.3:
                c.put(x, y, ("gris_11" if fold > 0.45 else "gris_10") if lit else ("gris_7" if fold > 0.4 else "gris_6"))
            elif lit:
                c.put(x, y, "gris_5" if fold > 0.6 else ("gris_4" if fold > 0.34 else "gris_3"))
            else:
                c.put(x, y, "gris_3" if fold > 0.72 else ("gris_2" if fold > 0.42 else "gris_1"))
    outline(c)
    return c


def hill(seed: int) -> Canvas:
    c, noise = Canvas(40, 26), ValueNoise(seed)
    m = {(x, y) for (x, y) in ellipse(20, 22, 17, 18) if y < 24}
    for (x, y) in m:
        v = lambert(x, y, 20, 22, 17, 18, 0.2) + (noise.at(x / 2.5, y / 2) - 0.5) * 0.18
        c.put(x, y, band(v, ["sauge_1", "sauge_2", "roseau_2", "roseau_3"], [0.2, 0.5, 0.82]))
    for (x, y) in border(m):
        if (x, y - 1) not in m or (x + 1, y) not in m:
            c.put(x, y, "sauge_1" if x > 19 else "roseau_4")
    return c


def small_tree(seed: int) -> Canvas:
    c = Canvas(30, 38)
    c.rect(12, 26, 6, 10, "bois_3")
    c.vline(12, 26, 35, "bois_4")
    c.rect(16, 26, 2, 10, "bois_1")
    ramp = ["vase_1", "vase_2", "vase_3", "vase_4", "vase_5"] if seed % 9 else ["roux_1", "rainette_2", "rainette_3", "rainette_4", "rainette_5"]
    foliage(c, [(15, 19, 12, 9), (9, 16, 7, 6), (21, 17, 7, 6), (15, 10, 9, 8)], ramp, seed)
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
    c = big(c)
    outline(c)
    return c


def cave() -> Canvas:
    c, noise = Canvas(60, 52), ValueNoise(8)
    m = {(x, y) for (x, y) in ellipse(30, 42, 26, 38) if y < 50}
    for (x, y) in m:
        v = lambert(x, y, 30, 42, 26, 38, .2) + (noise.fbm(x / 6, y / 5, 2) - 0.5) * 0.5
        c.put(x, y, band(v, ["gris_1", "gris_2", "gris_3", "gris_4", "gris_5"], [.2, .42, .6, .85]))
    for (x, y) in ellipse(30, 44, 14, 20):
        if y < 50:
            c.put(x, y, "contour_1")
    for (x, y, k) in ((20, 42, 6), (30, 40, 8), (40, 44, 6), (26, 32, 5), (36, 32, 4)):
        stone = ellipse(x, y, k, k * .8)
        for (px, py) in stone:
            c.put(px, py, "peau_grise_5" if px + py < x + y - 3 else ("peau_grise_4" if px + py < x + y + 2 else "peau_grise_3"))
        for (px, py) in border(stone):
            if py > y or px > x + k / 2:
                c.put(px, py, "contour_3")
    outline(c)
    return c


def citadel() -> Canvas:
    """La citadelle des Oiseaux : des tours blanches et fines, des toits rouges, des bannières."""
    c = Canvas(88, 124)
    m = mountain(5, 80)
    for y in range(m.h):
        for x in range(m.w):
            if m.px[y][x]:
                for k in (0, 1):
                    c.put(round(x * 1.42) + k, 42 + y, m.px[y][x])

    def tower(x: int, y: int, w: int, h: int) -> None:
        for j in range(h):
            for i in range(w):
                joint = j % 6 == 5 or (i + j // 6 * 5) % 9 == 0
                col = ("gris_11", "gris_10") if i < w / 3 else (("gris_8", "gris_7") if i < 2 * w / 3 else ("gris_5", "gris_4"))
                c.put(x + i, y + j, col[1] if joint else col[0])
        for j in range(18):
            half = j * (w + 5) / 36
            for i in range(round(w / 2 - half), round(w / 2 + half) + 1):
                tile_edge = j % 5 == 4
                c.put(x + i, y - 18 + j, ("rouge_2" if tile_edge else "rouge_3") if i < w / 2 else ("rouge_1" if tile_edge else "rouge_2"))
        for j in range(8, h - 8, 14):
            c.rect(x + w // 2 - 1, y + j, 3, 6, "contour_3")
            c.hline(x + w // 2 - 1, x + w // 2 + 1, y + j + 6, "gris_10")
    tower(18, 46, 14, 44)
    tower(56, 52, 14, 40)
    tower(34, 25, 18, 72)
    for x, y in ((43, 1), (25, 22), (63, 28)):
        c.vline(x, y, y + 9, "or_3")
        c.sprite(x + 1, y, ["aaaaa.", "aaaaab", "aaaab.", "abbb..", "bb...."], {"a": "rouge_vif", "b": "rouge_2"})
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
                tall = r.randint(60, 76) if inner else r.randint(42, 54)
                if s.tile(x, y - 1) == ":":          # un pic au bord de la Route ne cache pas qui y passe
                    tall = 34
                m = mountain(r.randrange(999), tall)
                items.append((base + r.randint(-2, 2), left + 16 - m.w // 2 + r.randint(-4, 4), m, base - TILE))
        elif c == "n":
            if (x + y) % 2 == 0:
                items.append((base - 2, left - 4 + r.randint(-6, 6), hill(r.randrange(99)), base - TILE))
        else:
            for dx, dy in ((-4, -12), (14, -2)):
                items.append((base + dy + r.randint(-2, 2), left + dx + r.randint(-3, 3), small_tree(r.randrange(999)), base - TILE))
    v = min(s.cells("V"))
    items.append(((v[1] + 2) * TILE, v[0] * TILE - 6, village_icon(), v[1] * TILE))
    a = min(s.cells("A"))
    items.append(((a[1] + 2) * TILE + 2, a[0] * TILE - 12, citadel(), a[1] * TILE))
    k = s.cells("C")[0]
    items.append(((k[1] + 1) * TILE + 2, k[0] * TILE - 14, cave(), k[1] * TILE))
    for x, y, _ in s.cells("P"):
        c = Canvas(14, 15)
        c.sprite(1, 1, ["aaaaaaaaaab.", "abkkbkkkbbbb", "abbbbbbbbbbb", "abkkkbkkbbb.", "bbbbbbbbbb..", "....kab.....",
                        "....kab.....", "....kab.....", "....kab.....", "....kab....."], {"a": "bois_5", "b": "bois_4", "k": "bois_1"})
        c = big(c)
        outline(c)
        items.append(((y + 1) * TILE, x * TILE + 2, c, y * TILE))
    for base, left, sprite, top in sorted(items, key=lambda i: (i[0], i[1])):
        s.shade(ellipse(left + sprite.w / 2 + 6, base - 4, sprite.w * 0.42, 6))
        s.stamp(sprite, left, base - sprite.h, top)
    s.save()


if __name__ == "__main__":
    build()
