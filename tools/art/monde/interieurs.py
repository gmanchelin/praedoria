"""Les intérieurs des quatre maisons du village : 13×9 cases (208×144), tatamis, murs de bois et de papier.

Un meuble tient dans sa case, ou dans un groupe de cases de la même lettre ; il est dessiné d'après sa
lettre dans la carte (FURNITURE).
"""
from __future__ import annotations

import math

from terrain import Canvas, Scene, TILE, ellipse

ROOMS = {"maison_doyenne": ("rainette_2", "rainette_3"), "maison_forge": ("laque_2", "laque_3"),
         "maison_pecheurs": ("dendrobate_2", "dendrobate_3"), "maison_soins": ("jade_2", "jade_3")}


def paint_shell(s: Scene, accent: tuple[str, str]) -> None:
    g = s.ground
    for y in range(s.h):
        for x in range(s.w):
            cx, cy = x // TILE, y // TILE
            g.put(x, y, "contour_1")
            if s.tile(cx, cy) != "W" or cy in (0, 1) and 0 < cx < s.cols - 1:
                if cy >= 2:
                    mat = (cx - 1) // 2 + (cy - 2) // 2
                    straw = "sauge_7" if (y + (x // 5)) % 3 == 0 and mat % 2 else "sauge_5"
                    if mat % 2 == 0:
                        straw = "sauge_5" if (x + y // 5) % 3 else "sauge_4"
                    if (cx - 1) % 2 == 0 and x % TILE == 0:
                        straw = accent[0]
                    if (cy - 2) % 2 == 0 and y % TILE == 0:
                        straw = "sauge_3"
                    g.put(x, y, straw)
    x0, x1 = TILE, s.w - TILE - 1
    for y in range(4, 2 * TILE):                       # le mur du fond : poutre, papier, plinthe
        for x in range(x0, x1 + 1):
            col = "bois_3" if y < 8 else ("dorure_3" if y < 26 else "bois_2")
            if y in (4, 26):
                col = "bois_4"
            if y in (8, 9):
                col = "dorure_1"
            if (x - x0) % 22 in (0, 1) and y >= 8:
                col = "bois_3" if (x - x0) % 22 else "bois_2"
            g.put(x, y, col)
    for x in range(x0, x1 + 1):                        # l'ombre du mur sur le sol
        for y in (32, 33, 34):
            g.put(x, y, "sauge_3")
    for y in range(4, (s.lines - 1) * TILE + 4):       # les murs des côtés et du bas
        for k in range(5):
            col = "bois_4" if k == 0 else ("bois_2" if k < 4 else "bois_1")
            g.put(x0 - 1 - k, y, col)
            g.put(x1 + 1 + k, y, col)
    for x in range(x0 - 5, x1 + 6):
        door = 6 * TILE <= x < 7 * TILE
        for k in range(6):
            if not door:
                g.put(x, (s.lines - 1) * TILE + k, "bois_4" if k == 0 else ("bois_2" if k < 5 else "bois_1"))
    dy = (s.lines - 1) * TILE                          # le seuil, et la nuit bleue dehors
    for y in range(dy, dy + TILE):
        for x in range(6 * TILE, 7 * TILE):
            g.put(x, y, "bois_4" if y < dy + 5 else ("bois_3" if y < dy + 9 else ("bois_2" if y < dy + 13 else "bois_1")))
    # un store à la couleur de la maison, au milieu du mur
    for x in range(5 * TILE + 8, 7 * TILE + 8):
        for y in range(9, 25):
            k = (x - 5 * TILE - 8) % 8
            g.put(x, y, accent[1] if k < 5 else accent[0])
    g.sprite(6 * TILE + 3, 13, ["...aa...", ".aabbaa.", "abbccbba", ".aaaaaa."], {"a": "gris_10", "b": "sauge_8", "c": "or_5"})


def block(g: Canvas, x: int, y: int, w: int, h: int, top: str, front: str, light: str, depth: int) -> None:
    """Un meuble de bois : un dessus, une face, une arête claire, une ombre."""
    g.rect(x + 1, y + h, w, 2, "sauge_3")
    g.rect(x, y, w, h, front)
    g.rect(x, y, w, h - depth, top)
    g.hline(x, x + w - 1, y, light)
    g.frame(x - 1, y - 1, w + 2, h + 2, "contour_2")


def shelf(g: Canvas, x: int, w: int, kind: str) -> None:
    block(g, x + 1, 14, w - 2, 32, "bois_3", "bois_3", "bois_5", 1)
    for row, y in enumerate((17, 27, 37)):
        g.rect(x + 3, y, w - 6, 8, "bois_1")
        for i, px in enumerate(range(x + 4, x + w - 6, 5)):
            k = (i * 3 + row * 2) % 4
            if kind == "b":
                a, b = (("matin_4", "matin_3"), ("rouge_3", "rouge_2"), ("matin_4", "dorure_3"), ("dendrobate_3", "dendrobate_2"))[k]
                g.rect(px, y + 2 + k % 2, 4, 6 - k % 2, a)
                g.vline(px + 3, y + 2 + k % 2, y + 7, b)
            elif kind == "r":
                g.vline(px + 1, y + 1, y + 5, "acier_6")
                g.vline(px + 2, y + 1, y + 5, "acier_4")
                g.rect(px, y + 6, 4, 2, "or_3" if k % 2 else "rainette_3")
            else:                                      # des filets et des flotteurs
                for yy in range(8):
                    for xx in range(4):
                        if (xx + yy) % 3 == 0:
                            g.put(px + xx, y + yy, "sauge_7")
                g.put(px + 1, y + 6, "rouge_3")
        g.hline(x + 2, x + w - 3, y + 8, "bois_5")


def jar(g: Canvas, x: int, y: int, seed: int) -> None:
    a, b, c = (("brun_5", "brun_4", "brun_2"), ("etoffe_5", "etoffe_4", "etoffe_2"), ("dorure_2", "dorure_1", "brun_2"))[seed % 3]
    g.sprite(x + 2, y + 2, ["...kkkkkk..", "...kaabbk..", "....kkkk...", "...kabbck..", "..kaabbbck.", ".kaabbbbcck",
                            ".kabbbbbcck", ".kaabbbbcck", ".kabbbbbcck", "..kabbbcck.", "...kkkkkk.."],
             {"k": "contour_2", "a": a, "b": b, "c": c})


def hearth(g: Canvas, x: int, y: int, w: int) -> None:
    block(g, x + 1, y + 1, w - 2, 14, "peau_grise_4", "peau_grise_2", "peau_grise_6", 4)
    g.rect(x + 4, y + 3, w - 8, 7, "roux_1")
    cx = x + w // 2
    for (px, py) in ellipse(cx, y + 7, w * 0.3, 3):
        g.put(px, py, "roux_4")
    g.sprite(cx - 4, y - 3, ["...a....", "..aa.a..", ".aabaa..", ".abbbaa.", "aabcbba.", "abbccba.", ".abccba."],
             {"a": "rainette_4", "b": "or_5", "c": "or_6"})


def futon(g: Canvas, x: int, y: int, accent: tuple[str, str]) -> None:
    block(g, x + 1, y + 1, 14, 30, accent[1], accent[0], "gris_10", 2)
    g.rect(x + 1, y + 1, 14, 9, "gris_8")
    g.rect(x + 3, y + 3, 10, 5, "gris_11")
    g.hline(x + 3, x + 12, y + 7, "gris_7")
    g.hline(x + 1, x + 14, y + 10, "gris_10")
    for k in range(0, 14, 4):
        for yy in range(14, 28, 6):
            g.put(x + 2 + k, y + yy + (k % 8) // 2, "gris_10")


def table(g: Canvas, x: int, y: int, h: int) -> None:
    block(g, x + 2, y + 3, 28, h - 6, "bois_4", "bois_2", "bois_5", 5)
    g.rect(x + 6, y + 7, 8, 5, "matin_4")
    g.hline(x + 7, x + 11, y + 8, "gris_4")
    g.hline(x + 7, x + 12, y + 10, "gris_4")
    g.sprite(x + 19, y + 6, [".aaa.", "abbba", "acccb", ".bbb."], {"a": "portee_3", "b": "portee_2", "c": "vase_4"})


def armour(g: Canvas, x: int, y: int) -> None:
    g.sprite(x, y - 10, [
        ".o............o.", ".oo..kkkkkk..oo.", "..oookaabbkooo..", "....kaabbbbk....", "...kkkkkkkkkk...", "....kcccccck....",
        "....kckkkkck....", ".kkkkkcccckkkkk.", "kaabkaabbbbkaabk", "kbbckooooookbbck", "kaabkaabbbbkaabk", "kbbckbbbbbckbbck",
        ".kk.kooooook.kk.", "....kaabbbbk....", "...kaakbbkbbk...", "...kbbkbbkbbk...", "...kaakbbkbck...", "...kkkkkkkkkk...",
        "......kddk......", "......kddk......", "....kddddddk....", "....kkkkkkkk...."],
        {"k": "contour_2", "a": "rainette_4", "b": "rainette_3", "c": "rainette_1", "o": "or_3", "d": "bois_3"})


def anvil(g: Canvas, x: int, y: int) -> None:
    g.sprite(x, y + 2, ["..kkkkkkkkkkkkk.", "kkaaaaaaaaaabbck", "kaabbbbbbbbbbck.", ".kkkbbbbbbckkk..", "....kbbbbck.....", "....kbbbck......",
                        "...kbbbbbck.....", "..kkkkkkkkkk....", "..kddeddeedk....", "..kdedddeedk....", "..kkkkkkkkkk...."],
             {"k": "contour_2", "a": "acier_6", "b": "acier_4", "c": "acier_2", "d": "bois_3", "e": "bois_2"})


def lamp(g: Canvas, x: int, y: int) -> None:
    g.sprite(x + 3, y - 4, ["..kkkkkk..", ".kaabbaak.", ".kabwwbak.", ".kabwwbak.", ".kabwwbak.", ".kaabbaak.", "..kkkkkk..", "....kk....",
                            "....kk....", "....kk....", "....kk....", "....kk....", "....kk....", "...kkkk...", "..kkkkkk.."],
             {"k": "bois_1", "a": "roux_5", "b": "or_5", "w": "or_6"})


def plant(g: Canvas, x: int, y: int) -> None:
    for a in range(-4, 5):
        for k in range(10 - abs(a)):
            g.put(round(x + 8 + a * k / 5), y + 8 - k, "jade_4" if a < 0 else "jade_3")
    g.sprite(x + 3, y + 8, ["kkkkkkkkkk", "kaabbbbbck", ".kabbbbck.", ".kabbbbck.", "..kkkkkk.."],
             {"k": "contour_2", "a": "etoffe_5", "b": "etoffe_4", "c": "etoffe_2"})


def build(map_id: str) -> None:
    s = Scene(map_id)
    accent = ROOMS[map_id]
    paint_shell(s, accent)
    g = s.ground
    done: set[tuple[int, int]] = set()
    for x, y, c in s.cells("brmhtfcjanKp"):
        if (x, y) in done:
            continue
        w = 1                                          # le groupe de cases de la même lettre
        while s.tile(x + w, y) == c and c not in "jf":
            w += 1
        h = 1
        while s.tile(x, y + h) == c and c in "ft":
            h += 1
        done |= {(x + i, y + j) for i in range(w) for j in range(h)}
        px, py = x * TILE, y * TILE
        if c in "brm":
            shelf(g, px, w * TILE, c)
        elif c == "h":
            hearth(g, px, py, w * TILE)
        elif c == "t":
            table(g, px, py, h * TILE)
        elif c == "f":
            futon(g, px, py, accent)
        elif c == "c":
            block(g, px + 2, py + 2, w * TILE - 4, 12, "roux_3", "roux_2", "roux_5", 6)
            g.rect(px + w * TILE // 2 - 2, py + 6, 4, 4, "or_3")
        elif c == "j":
            jar(g, px, py, x + y)
        elif c == "a" and s.tile(x - 1, y) != "a":
            armour(g, px + (w - 1) * 8, py + 4)
        elif c == "n":
            anvil(g, px, py)
        elif c == "K":
            lamp(g, px, py)
        elif c == "p":
            plant(g, px, py)
    s.save()


if __name__ == "__main__":
    import sys
    for room in sys.argv[1:] or ROOMS:
        build(room)
