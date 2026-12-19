"""Portrait pixel art 64x64 : crapaud oracle (3/4 face vers la droite, chibi, encapuchonné)."""
from PIL import Image
import math
import sys

W = H = 64
PAL = {
    'ol': (14, 12, 22),
    # capuche / robe (indigo)
    'k0': (20, 18, 34),
    'k1': (34, 30, 54),
    'k2': (52, 46, 80),
    'k3': (74, 66, 106),
    'k4': (100, 92, 136),
    # peau grisâtre
    's0': (32, 34, 36),
    's1': (54, 58, 58),
    's2': (80, 84, 80),
    's3': (108, 112, 104),
    's4': (138, 140, 130),
    's5': (168, 168, 156),
    # reflet bleuté de la boule sur la peau
    'u1': (86, 124, 134),
    'u2': (126, 176, 186),
    # yeux laiteux
    'e0': (112, 124, 144),
    'e1': (190, 200, 212),
    'e2': (240, 244, 248),
    # cheveux
    'w1': (150, 154, 166),
    'w2': (222, 224, 230),
    # boule de cristal
    'b0': (22, 34, 76),
    'b1': (38, 72, 136),
    'b2': (66, 126, 196),
    'b3': (128, 198, 236),
    'b4': (226, 250, 255),
    'v1': (96, 64, 150),
    'v2': (150, 110, 212),
}

img = [[None] * W for _ in range(H)]
reg = [[None] * W for _ in range(H)]

SKIN = ['s0', 's1', 's2', 's3', 's4', 's5']
HOOD = ['k0', 'k1', 'k2', 'k3', 'k4']


def ellipse(cx, cy, rx, ry):
    out = set()
    for y in range(H):
        for x in range(W):
            dx = (x + 0.5 - cx) / rx
            dy = (y + 0.5 - cy) / ry
            if dx * dx + dy * dy <= 1.0:
                out.add((x, y))
    return out


def polygon(pts):
    out = set()
    n = len(pts)
    for y in range(H):
        for x in range(W):
            px, py = x + 0.5, y + 0.5
            inside = False
            j = n - 1
            for i in range(n):
                xi, yi = pts[i]
                xj, yj = pts[j]
                if (yi > py) != (yj > py):
                    xint = xi + (py - yi) * (xj - xi) / (yj - yi)
                    if px < xint:
                        inside = not inside
                j = i
            if inside:
                out.add((x, y))
    return out


N4 = ((1, 0), (-1, 0), (0, 1), (0, -1))


def border(mask):
    return {(x, y) for (x, y) in mask
            if any((x + dx, y + dy) not in mask and 0 <= y + dy < H for dx, dy in N4)}


def put(x, y, c, r=None):
    if 0 <= x < W and 0 <= y < H:
        img[y][x] = c
        if r is not None:
            reg[y][x] = r


def get(x, y):
    if 0 <= x < W and 0 <= y < H:
        return img[y][x]
    return None


def norm(v):
    l = math.sqrt(sum(a * a for a in v))
    return tuple(a / l for a in v)


def lambert(x, y, ells, light):
    best = -1.0
    for (cx, cy, rx, ry) in ells:
        dx = (x + 0.5 - cx) / rx
        dy = (y + 0.5 - cy) / ry
        d = dx * dx + dy * dy
        if d <= 1.0:
            n = norm((dx, dy, math.sqrt(1.0 - d) + 0.15))
            best = max(best, n[0] * light[0] + n[1] * light[1] + n[2] * light[2])
    return best


def band(v, ramp, th):
    for t, c in zip(th, ramp):
        if v < t:
            return c
    return ramp[-1]


def line(pts):
    """Pixels d'une polyligne (DDA), sans doublons, dans l'ordre."""
    out = []
    for (x0, y0), (x1, y1) in zip(pts, pts[1:]):
        n = max(abs(x1 - x0), abs(y1 - y0))
        n = max(int(math.ceil(n)), 1)
        for i in range(n + 1):
            p = (round(x0 + (x1 - x0) * i / n), round(y0 + (y1 - y0) * i / n))
            if not out or out[-1] != p:
                out.append(p)
    return out


AMBIENT = norm((-0.6, -0.8, 0.7))      # faible lumière froide venue d'en haut à gauche
BALL_LIGHT = norm((0.4, 0.75, 0.55))   # la boule éclaire le visage par en dessous, à droite
BALL_C = (51.5, 60)
BALL_R = 11


def darker(c, n=1):
    for ramp in (SKIN, HOOD):
        if c in ramp:
            return ramp[max(0, ramp.index(c) - n)]
    return {'u2': 's3', 'u1': 's2'}.get(c, c)


def lighter(c, n=1):
    for ramp in (SKIN, HOOD):
        if c in ramp:
            return ramp[min(len(ramp) - 1, ramp.index(c) + n)]
    return {'u1': 'u2'}.get(c, c)


# ---------------------------------------------------------------- robe (petit corps chibi)
ROBE = polygon([(7, 64), (8, 58), (12, 53), (20, 50.5), (44, 50.5), (54, 52), (60, 56), (63, 64)])
for (x, y) in ROBE:
    put(x, y, band(lambert(x, y, [(34, 64, 30, 14)], AMBIENT), ['k1', 'k2'], [0.45]), 'robe')
for (x, y) in border(ROBE):
    put(x, y, 'ol', 'robe')

# ---------------------------------------------------------------- capuche : silhouette et ouverture
HOOD_OUT = polygon([(4, 57), (2.5, 48), (3, 38), (5, 29), (8.5, 21), (12, 14.5), (15, 9), (18.5, 4.2),
                    (23, 3.6), (30, 3.4), (39, 3.4), (47, 5.6), (54, 10), (59, 16), (62.4, 23.5), (63.6, 30),
                    (62, 32.4), (58, 33), (56, 50), (40, 53.5), (30, 56), (18, 58), (8, 58.5)])
OPENING = polygon([(25, 55), (19.5, 50), (17, 43), (17.5, 36.5), (20.5, 32), (25.5, 29.6), (32, 28.6), (39, 28.8),
                   (44, 29.8), (47, 30.6), (50, 29.8), (54, 29.6), (58, 30.8), (62, 32.4), (66, 34), (66, 60),
                   (40, 60)])
hood = HOOD_OUT - OPENING

for (x, y) in OPENING & HOOD_OUT:
    put(x, y, 'k0', 'cavity')

# ---------------------------------------------------------------- tête
HEAD_ELL = [(41, 40, 18.5, 10.5), (54.5, 40.5, 8.4, 7.2), (39.5, 47.2, 14, 5.6), (37, 32.6, 6.8, 6),
            (54, 33, 4.6, 5)]
head = set()
for e in HEAD_ELL:
    head |= ellipse(*e)
head = {(x, y) for (x, y) in head if x < 63}

MOUTH = [(23, 47), (25, 45), (31, 44), (39, 44.2), (47, 44), (54, 43.2), (59, 41.8), (62.6, 40.2)]


def mouth_y(x):
    for (x0, y0), (x1, y1) in zip(MOUTH, MOUTH[1:]):
        if x0 <= x <= x1:
            return y0 + (y1 - y0) * (x - x0) / (x1 - x0)
    return None


TOP_OPEN = {}
LEFT_OPEN = {}
for (x, y) in OPENING:
    TOP_OPEN[x] = min(TOP_OPEN.get(x, 99), y)
    LEFT_OPEN[y] = min(LEFT_OPEN.get(y, 99), x)


def skin_color(x, y):
    dist = math.hypot(x + 0.5 - BALL_C[0], y + 0.5 - BALL_C[1])
    glow = max(0.0, 1.35 - dist / 21.0) * (0.45 + 0.55 * max(0.0, lambert(x, y, HEAD_ELL, BALL_LIGHT)))
    amb = 0.3 * max(0.0, lambert(x, y, HEAD_ELL, AMBIENT))
    v = max(glow, amb)
    lvl = sum(1 for t in (0.1, 0.24, 0.42, 0.62, 0.8) if v >= t)
    d = y - TOP_OPEN.get(x, -99)              # ombre de contact sous le rebord de la capuche
    if d <= 1:
        lvl = 0
    elif d <= 5:
        lvl = min(lvl, 1)
    elif d <= 7:
        lvl = min(lvl, 2)
    if dist < 11 and lvl >= 4:
        return 'u2'
    if dist < 12 and lvl >= 3:
        return 'u1'
    return SKIN[lvl]


for (x, y) in head:
    put(x, y, skin_color(x, y), 'head')


def despeckle(mask):
    for _ in range(3):
        for (x, y) in sorted(mask):
            c = get(x, y)
            n = [get(x + dx, y + dy) for dx, dy in N4]
            if c not in n:
                best = max(set(n), key=n.count)
                if best is not None and n.count(best) >= 2:
                    put(x, y, best)


despeckle(head - border(head))
for (x, y) in border(head):
    put(x, y, 's0', 'head')

# bouche : trait sombre, lèvre inférieure éclairée, coin tombant
for x in range(24, 63):
    yy = round(mouth_y(x))
    if (x, yy) in head:
        put(x, yy, 's0')
        if (x, yy + 2) in head:
            put(x, yy + 1, lighter(get(x, yy + 1)))
put(23, 47, 's0'); put(23, 48, 's0'); put(24, 46, 's0')

# narine
put(59, 36, 's0'); put(60, 36, 's0')

# rides : pattes d'oie et goitre flasque
for pts in ([(28, 49), (32, 50.2), (37, 50.6)],):
    for (x, y) in line(pts):
        if (x, y) in head and (x, y) not in border(head):
            put(x, y, darker(get(x, y)))

# pustules
for (x, y) in [(47, 39), (52, 40), (44, 47), (34, 46), (26, 42)]:
    c = get(x, y)
    if (x, y) in head and c != 's0':
        put(x, y, lighter(c))
        put(x + 1, y + 1, darker(c))


# ---------------------------------------------------------------- yeux laiteux
def eye(cx, cy, rx, ry, lid_y, droop=0.22):
    m = ellipse(cx, cy, rx, ry)
    e = border(m)
    for (x, y) in m:
        lid_y_x = lid_y + round(droop * (cx - x - 0.5))
        if y < lid_y_x:
            put(x, y, 's1' if y < lid_y_x - 1 else 's2', 'eye')   # paupière lourde, bord éclairé
        elif y == lid_y_x:
            put(x, y, 'ol', 'eye')
        elif (x, y) in e:
            put(x, y, 's0', 'eye')
        elif y == lid_y_x + 1:
            put(x, y, 'e0', 'eye')          # ombre de la paupière
        else:
            dx = (x + 0.5 - cx) / rx
            dy = (y + 0.5 - (cy + 1.2)) / ry
            put(x, y, 'e2' if dx * dx + dy * dy < 0.22 else 'e1', 'eye')


eye(37.5, 35, 5.4, 5.0, 32)
eye(55, 35.2, 3.4, 4.6, 32, 0.0)

# marques de l'âge : poches sous les yeux, pattes d'oie
for pts in ([(34, 41), (36, 41.6), (40, 41.6)], [(31, 37), (29, 38)], [(32, 39), (30, 41)]):
    for (x, y) in line(pts):
        if reg[y][x] == 'head' and get(x, y) != 's0':
            put(x, y, darker(get(x, y)))

# ---------------------------------------------------------------- capuche (par-dessus)
HOOD_ELL = [(30, 31, 30, 29)]
for (x, y) in hood:
    put(x, y, band(lambert(x, y, HOOD_ELL, AMBIENT), ['k1', 'k2', 'k3'], [0.22, 0.62]), 'hood')


def dist_to(mask, x, y, r=4):
    return min((max(abs(x - ox), abs(y - oy)) for ox in range(x - r, x + r + 1) for oy in range(y - r, y + r + 1)
                if (ox, oy) in mask), default=99)


# ourlet épais autour de l'ouverture : bord intérieur noir, lèvre éclairée, creux derrière
for (x, y) in hood:
    d = dist_to(OPENING, x, y)
    top = y < 34
    if d == 1:
        put(x, y, 'k0', 'hood')
    elif d == 2:
        put(x, y, ('k4' if x < 50 else 'k3') if top else 'k2', 'hood')
    elif d == 3:
        put(x, y, 'k3' if top else 'k2', 'hood')
    elif d == 4:
        put(x, y, 'k1', 'hood')
# épaisseur du rebord vue d'en dessous, au bout du capuchon
for (x, y) in hood:
    if x >= 57 and y >= 29 and (x, y + 1) not in hood:
        put(x, y, 'k1', 'hood')

# plis du tissu (creux sombre + arête claire)
# tombé du tissu : un grand pli d'ombre derrière le crâne, et des plis qui tombent sur l'épaule
FOLD_SHADOWS = [polygon([(14, 22), (19, 15), (27, 10), (22, 16), (18, 24), (17, 34), (15, 30)]),
                polygon([(8, 40), (10, 34), (11, 44), (13, 54), (10, 55)])]
for mask in FOLD_SHADOWS:
    for (x, y) in mask:
        if (x, y) in hood and get(x, y) in HOOD[1:] and dist_to(OPENING, x, y) > 4:
            put(x, y, darker(get(x, y)))

for (x, y) in border(HOOD_OUT) & hood:
    if any(get(x + dx, y + dy) is None or reg[y + dy][x + dx] == 'robe'
           for dx, dy in N4 if 0 <= x + dx < W and 0 <= y + dy < H):
        put(x, y, 'ol', 'hood')

# ---------------------------------------------------------------- cheveux blancs
HAIRS = [
    [(28, 30), (26, 32), (24, 35), (23, 38), (23, 41), (22, 44)],
    [(28, 30), (27, 33), (26, 36), (26, 38)],
    [(30, 29), (30, 32), (29, 34)],
    [(46, 31), (45, 33), (45, 36), (44, 38)],
    [(46, 31), (47, 33), (47, 35)],
    [(60, 32), (61, 34), (61, 36), (62, 38)],
]
for strand in HAIRS:
    pts = line(strand)
    for i, (x, y) in enumerate(pts):
        put(x, y, 'w2' if i < len(pts) * 0.5 else 'w1', 'hair')

# ---------------------------------------------------------------- boule de cristal
ball = ellipse(BALL_C[0], BALL_C[1], BALL_R, BALL_R)


def wisp(t0, t1, phase, n=60):
    """Volute de brume : spirale lâche à l'intérieur de la boule (coordonnées normalisées)."""
    pts = []
    for i in range(n + 1):
        t = t0 + (t1 - t0) * i / n
        r = 0.18 + 0.55 * (t - t0) / (t1 - t0)
        pts.append((BALL_C[0] + BALL_R * r * math.cos(t + phase), BALL_C[1] + BALL_R * r * 0.8 * math.sin(t + phase)))
    return {(int(x), int(y)) for (x, y) in pts}


WISPS = wisp(0.6, 3.6, 2.4)
for (x, y) in ball:
    dx = (x + 0.5 - BALL_C[0]) / BALL_R
    dy = (y + 0.5 - BALL_C[1]) / BALL_R
    r = math.hypot(dx, dy)
    core = math.hypot(dx - 0.05, dy + 0.05)
    if r > 0.8:
        c = 'b1'
    elif core < 0.3:
        c = 'b3'
    else:
        c = 'b2'
    if (x, y) in WISPS and r < 0.82:
        c = 'v2' if core < 0.45 else 'v1'
    if 0.7 < r < 0.9 and dx > 0.25 and dy > 0.15:
        c = 'b3'                                   # lumière réfractée, en bas à droite
    put(x, y, c, 'ball')
# halo violet autour des volutes
for (x, y) in ball:
    if get(x, y) in ('b2', 'b1') and any(get(x + dx, y + dy) == 'v2' for dx, dy in N4):
        put(x, y, 'v1', 'ball')
for (x, y) in border(ball):
    put(x, y, 'b0', 'ball')
# reflet : arc clair en haut à gauche
for (x, y) in ball:
    dx = (x + 0.5 - BALL_C[0]) / BALL_R
    dy = (y + 0.5 - BALL_C[1]) / BALL_R
    a = math.degrees(math.atan2(dy, dx))
    if 0.6 < math.hypot(dx, dy) < 0.76 and -160 < a < -105:
        put(x, y, 'b4' if -145 < a < -118 else 'b3', 'ball')
put(round(BALL_C[0] - 0.62 * BALL_R) + 1, round(BALL_C[1] - 0.2 * BALL_R), 'b3', 'ball')
for (x, y) in ((55, 55), (50, 61)):                  # étincelles dans la brume
    put(x, y, 'b4', 'ball')


# ---------------------------------------------------------------- manche
# la main reste cachée dans la manche évasée, qui soutient la boule par en dessous
sleeve = polygon([(12, 64), (15, 57), (21, 53), (30, 52.4), (37, 55), (42, 60.5), (44, 64)])
for (x, y) in sleeve:
    put(x, y, band(lambert(x, y, [(26, 60, 14, 9)], AMBIENT), ['k1', 'k2', 'k3'], [0.35, 0.8]), 'sleeve')
cuff = {(x, y) for (x, y) in sleeve if (x + 3, y) not in sleeve or (x + 2, y - 2) not in sleeve}
for (x, y) in cuff:
    put(x, y, 'k4' if (x + 1, y) in sleeve else 'k3', 'sleeve')      # revers clair de la manche
for (x, y) in border(sleeve):
    put(x, y, 'ol', 'sleeve')
for (x, y) in sleeve:
    if (x + 1, y) not in sleeve and (x + 1, y) in ball:
        put(x + 1, y, 'b0', 'ball')
# ---------------------------------------------------------------- export
out = Image.new('RGBA', (W, H), (0, 0, 0, 0))
used = set()
for y in range(H):
    for x in range(W):
        c = img[y][x]
        if c is not None:
            out.putpixel((x, y), PAL[c] + (255,))
            used.add(c)
dest = sys.argv[1]
out.save(dest)
print('couleurs utilisées :', len(used))
assert len(used) <= 32

if len(sys.argv) < 3:
    sys.exit(0)
S = 8
prev = Image.new('RGBA', (W * S, H * S))
for y in range(H * S):
    for x in range(W * S):
        prev.putpixel((x, y), (200, 200, 200, 255) if ((x // 16 + y // 16) % 2) else (235, 235, 235, 255))
big = out.resize((W * S, H * S), Image.NEAREST)
prev.alpha_composite(big)
prev.save(sys.argv[2])
