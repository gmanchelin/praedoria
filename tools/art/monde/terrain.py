"""Briques communes des décors d'exploration (village, monde, intérieurs).

Une carte (data/maps/<id>.json) est une grille de cases de 16×16 pixels. Le décor se peint d'après elle :
chaque pixel choisit sa matière parmi celles des cases voisines (mélange bilinéaire et bruit), ce qui
arrondit les berges et les lisières sans jamais s'écarter beaucoup de la case, donc de la collision.

Chaque décor sort en deux images : le sol (<id>.png), sous les personnages, et le dessus
(<id>_dessus.png, transparent), par-dessus : les toits et les feuillages derrière lesquels on passe.
"""
from __future__ import annotations

import json
import math
import random
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "interface"))
from pixel import (Canvas, PAL, ROOT, ValueNoise, band, bayer, border, ellipse, lambert, line,  # noqa: E402,F401
                   polygon, rect_mask, save_strict)

TILE = 16
MAPS = ROOT / "data" / "maps"
OUT = ROOT / "data" / "images" / "monde"

# Un ton plus sombre (ombres portées), un ton plus clair (lueur des lanternes).
DARKER = {
    "sauge_2": "sauge_1", "roseau_1": "sauge_1", "roseau_2": "roseau_1", "roseau_3": "roseau_2", "sauge_1": "vase_1",
    "bois_4": "bois_3", "bois_3": "bois_2", "bois_2": "bois_1", "bois_5": "bois_4", "bois_1": "contour_2",
    "vase_3": "vase_2", "vase_2": "vase_1", "vase_1": "contour_1", "gris_3": "vase_3", "vase_4": "vase_3",
    "peau_grise_4": "peau_grise_3", "peau_grise_3": "peau_grise_2", "peau_grise_2": "peau_grise_1",
    "peau_grise_5": "peau_grise_4", "sauge_3": "sauge_2", "sauge_4": "sauge_3", "roseau_4": "roseau_3",
    "vase_5": "vase_4", "marine_3": "marine_2", "marine_2": "eau_1", "marine_4": "marine_3",
    "dorure_1": "bois_3", "brun_5": "brun_4", "brun_4": "brun_3", "brun_3": "brun_2", "peau_grise_1": "contour_2",
}
LIGHTER = {
    "sauge_1": "sauge_2", "sauge_2": "roseau_1", "roseau_1": "roseau_2", "roseau_2": "roseau_3",
    "bois_1": "bois_2", "bois_2": "bois_3", "bois_3": "bois_4", "bois_4": "bois_5", "bois_5": "dorure_1",
    "vase_1": "vase_2", "vase_2": "vase_3", "vase_3": "vase_4", "contour_1": "vase_1",
    "peau_grise_1": "peau_grise_2", "peau_grise_2": "peau_grise_3", "peau_grise_3": "peau_grise_4",
    "peau_grise_4": "peau_grise_5",
}


class Scene:
    """Une carte en cours de peinture : sa grille, son sol, son dessus."""

    def __init__(self, map_id: str):
        self.data = json.loads((MAPS / f"{map_id}.json").read_text(encoding="utf-8"))
        self.id = map_id
        self.rows: list[str] = self.data["rangees"]
        self.cols, self.lines = len(self.rows[0]), len(self.rows)
        self.w, self.h = self.cols * TILE, self.lines * TILE
        self.ground = Canvas(self.w, self.h, "contour_1")
        self.above = Canvas(self.w, self.h)
        self.matter: list[list[str]] = [["~"] * self.w for _ in range(self.h)]
        self.noise = ValueNoise(11)
        self.noise2 = ValueNoise(29)

    def tile(self, x: int, y: int) -> str:
        return self.rows[max(0, min(self.lines - 1, y))][max(0, min(self.cols - 1, x))]

    def cells(self, chars: str) -> list[tuple[int, int, str]]:
        return [(x, y, c) for y, row in enumerate(self.rows) for x, c in enumerate(row) if c in chars]

    def spread(self, matter_of, rough: float = 0.5, scale: float = 9.0) -> None:
        """Donne sa matière à chaque pixel ; matter_of(case) -> matière."""
        kinds = sorted({matter_of(c) for row in self.rows for c in row})
        offsets = {k: i * 57.3 for i, k in enumerate(kinds)}
        for y in range(self.h):
            fy = (y + 0.5) / TILE - 0.5
            iy = math.floor(fy)
            ty = fy - iy
            for x in range(self.w):
                fx = (x + 0.5) / TILE - 0.5
                ix = math.floor(fx)
                tx = fx - ix
                weights: dict[str, float] = {}
                for dx, dy, v in ((0, 0, (1 - tx) * (1 - ty)), (1, 0, tx * (1 - ty)), (0, 1, (1 - tx) * ty), (1, 1, tx * ty)):
                    k = matter_of(self.tile(ix + dx, iy + dy))
                    weights[k] = weights.get(k, 0.0) + v
                if len(weights) > 1:
                    for k in weights:
                        o = offsets[k]
                        weights[k] += (self.noise.fbm(x / scale + o, y / scale + o, 2) - 0.5) * rough
                self.matter[y][x] = max(weights, key=lambda k: weights[k])

    def at(self, x: int, y: int) -> str:
        """La matière d'un pixel ; hors de la carte, celle du bord."""
        return self.matter[max(0, min(self.h - 1, y))][max(0, min(self.w - 1, x))]

    def shade(self, mask) -> None:
        for (x, y) in mask:
            c = self.ground.get(x, y)
            if c is not None:
                self.ground.put(x, y, DARKER.get(c, c))

    def glow(self, cx: float, cy: float, radius: float) -> None:
        """La lueur d'une lanterne : le sol s'éclaircit d'un ou deux tons, tramé vers le bord."""
        for (x, y) in ellipse(cx, cy, radius, radius * 0.75):
            d = math.hypot((x - cx) / radius, (y - cy) / (radius * 0.75))
            for step in (0.95, 0.45):
                if d < step and bayer(x, y) < (step - d) * 2.2:
                    c = self.ground.get(x, y)
                    if c is not None:
                        self.ground.put(x, y, LIGHTER.get(c, c))

    def stamp(self, sprite: Canvas, x: int, y: int, solid_top: int) -> None:
        """Pose un objet ; au-dessus de la ligne solid_top (pixels de la carte), il passe par-dessus les
        personnages."""
        for j in range(sprite.h):
            for i in range(sprite.w):
                c = sprite.px[j][i]
                if c is None:
                    continue
                if y + j < solid_top:
                    self.above.put(x + i, y + j, c)
                else:
                    self.ground.put(x + i, y + j, c)
                    if self.above.get(x + i, y + j) is not None:
                        self.above.put(x + i, y + j, None)

    def save(self) -> None:
        save_strict(self.ground, OUT / f"{self.id}.png", (self.w, self.h))
        save_strict(self.above, OUT / f"{self.id}_dessus.png", (self.w, self.h))
        print(f"{self.id} : {self.w}×{self.h}, {len(self.ground.colors() | self.above.colors())} couleurs")


def outline(c: Canvas, color: str = "contour_2") -> None:
    """Un contour sombre d'un pixel autour du dessin."""
    mask = {(x, y) for y in range(c.h) for x in range(c.w) if c.px[y][x] is not None}
    for (x, y) in mask:
        for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
            if (x + dx, y + dy) not in mask:
                c.put(x + dx, y + dy, color)


def foliage(c: Canvas, blobs, ramp: list[str], seed: int, thresholds=(0.1, 0.4, 0.68, 0.9)) -> None:
    """Un feuillage : des boules d'ombre et de lumière, de l'arrière vers l'avant, au bord découpé."""
    noise = ValueNoise(seed)
    for (bx, by, rx, ry) in blobs:
        for (x, y) in ellipse(bx, by, rx, ry):
            v = lambert(x, y, bx, by, rx, ry, 0.25) + (noise.at(x / 2.2, y / 1.7) - 0.5) * 0.55
            d = ((x + 0.5 - bx) / rx) ** 2 + ((y + 0.5 - by) / ry) ** 2
            if d > 0.8 and noise.at(x / 1.7 + 9, y / 1.7) > 0.62:
                continue
            c.put(x, y, band(v, ramp, list(thresholds)))
