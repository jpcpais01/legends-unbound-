"""Bake the two sanctuaries on a one-pixel grid. Only geometric primitives and seeded noise."""

from PIL import Image, ImageDraw, ImageFilter
import numpy as np
from scipy.ndimage import gaussian_filter
import random
from math import sin, cos, pi
from functools import lru_cache

W, H = 1320, 540
CX = W // 2
Y, X = np.mgrid[:H, :W]


def noise(scale):
    a = gauss[scale] if scale in gauss else None
    if a is None:
        a = gaussian_filter(rng.normal(size=(H, W)), scale)
        gauss[scale] = a / a.std()
    return gauss[scale]


@lru_cache(None)
def rgb(c):
    return tuple(bytes.fromhex(c)) if isinstance(c, str) else c


def tone(c, n):
    return tuple(max(0, min(255, int(x * n))) for x in rgb(c))


def box(x, y, w, h, c):
    if w > 0 and h > 0:
        d.rectangle((int(x), int(y), int(x) + w - 1, int(y) + h - 1), rgb(c))


def path(c, *pts, w=1):
    d.line(pts, rgb(c), w)


def poly(c, *pts):
    d.polygon(pts, rgb(c))


def oval(x, y, a, b, c):
    d.ellipse((x - a, y - b, x + a, y + b), rgb(c))


def ring(x, y, r, c, width=1):
    d.ellipse((x - r, y - r * 0.56, x + r, y + r * 0.56), outline=rgb(c), width=width)


def gem(x, y, w, h, c):
    poly(c, x - w, y, x, y - h, x + w, y, x, y + h)


def rp(r, a):
    return (CX + round(r * cos(a)), 292 + round(0.56 * r * sin(a)))


def arc(r, a, b, c, w=1):
    path(c, *[rp(r, a + (b - a) * t / 10) for t in range(11)], w=w)


def compass():
    x, y = CX, 292
    for r in [241, 210, 162, 100, 78]:
        for dr, c in [
            (4, shade),
            (2, light),
            (1, bronze),
            (0, shade),
            (-2, gilt),
            (-4, shade),
        ]:
            ring(x, y, r + dr, c)
    for i in range(64):
        a = i * pi / 32
        path(shade, rp(210, a), rp(241, a))
        path(light, rp(210, a + 0.007), rp(241, a + 0.007))
        path(bronze, rp(163, a), rp(176 if i % 4 == 0 else 168, a))
        if i % 2:
            continue
        # Incised radial script
        for k in range(5):
            t = a + 0.038 + k * 0.027
            path(bronze, rp(218, t), rp(pick([223, 227, 233]), t + 0.006))
            if k % 2:
                path(shade, rp(230, t), rp(224, t + 0.031))
        if i % 4 == 0:
            poly(shade, rp(76, a - 0.12), rp(139, a), rp(76, a + 0.12), rp(54, a))
            poly(gilt, rp(78, a - 0.09), rp(132, a), rp(62, a))
            poly(bronze, rp(78, a + 0.09), rp(132, a), rp(62, a))
    for n in range(8):
        a = (n + 0.5) * pi / 4
        tip = 205 if n % 2 else 159
        poly(shade, rp(36, a - 0.4), rp(tip, a), rp(36, a + 0.4), rp(12, a))
        poly(gilt, rp(39, a - 0.34), rp(tip - 7, a), rp(21, a))
        poly(bronze, rp(39, a + 0.34), rp(tip - 7, a), rp(21, a))
        for side in [-1, 1]:
            path(shade, rp(56, a + side * 0.21), rp(tip - 21, a))
        q = rp(194, n * pi / 4)
        for s, c in [(23, shade), (19, gilt), (15, bronze), (11, shade), (6, accent)]:
            gem(*q, s, s * 0.57, c)
    for r, c in [
        (52, shade),
        (50, gilt),
        (47, bronze),
        (42, shade),
        (40, stone),
        (30, bronze),
        (28, shade),
    ]:
        oval(x, y, r, r * 0.56, c)
    for i in range(24):
        a = i * pi / 12
        path(gilt, rp(32, a), rp(40, a))
    for r, c in [(21, gilt), (18, bronze), (12, accent)]:
        gem(x, y, r, r * 0.6, c)


def pave():
    box(0, 0, W, H, shade)
    # staggered, diamond-cut limestone blocks
    for j in range(28):
        for i in range(-1, W // 82 + 2):
            x = 82 * i + (j % 2) * 41
            y = 20 * j
            pts = [
                (x + rand(-2, 2), y - 19),
                (x + 40, y + rand(-1, 1)),
                (x, y + 19),
                (x - 40, y),
            ]
            c = tone(stone, U(0.92, 1.08))
            poly(c, *pts)
            path(tone(c, 1.22), *pts[:2])
            path(tone(c, 0.73), *pts[1:])
            path(tone(c, 1.1), pts[3], pts[0])
            for _ in range(rand(2, 7)):
                a = rand(-31, 31)
                b = rand(-14, 14)
                path(
                    tone(c, U(0.79, 1.18)), x + a, y + b, x + a + rand(1, 8), y + b - 1
                )
            if rand(0, 4) == 0:
                for k in range(3):
                    poly(
                        shade,
                        x - 40,
                        y,
                        x - 40 + rand(2, 10),
                        y - k,
                        x - 40 + rand(3, 10),
                        y + k,
                    )
    before = im.copy()
    if night:
        vault_seal()
    else:
        compass()
    im.paste(Image.blend(im, before, 0.24))
    for _ in range(75):
        x = rand(0, W)
        y = rand(100, H)
        a = U(0, 6.28)
        for i in range(rand(3, 13)):
            a += U(-0.9, 0.9)
            u = x + round(cos(a) * U(5, 15))
            v = y + round(sin(a) * U(4, 8))
            path(tone(stone, 1.13), x, y + 1, u, v + 1)
            path(tone(stone, 0.54), x, y, u, v)
            x, y = u, v
    # irregular patches of mineral stain, grass and lichen
    field = noise(16) * 0.36 + noise(4) * 0.23 + noise(1) * 0.12 + noise(0) * 0.05
    edge = np.maximum(abs(X - CX) / CX, abs(Y - 288) / 187)
    mask = np.clip((field + edge - 1.42) * 2.8, 0, 1)[:, :, None]
    fill = np.array(rgb("29373d" if night else "677242")) * (
        1 + noise(1)[:, :, None] * 0.17
    )
    im.paste(
        Image.fromarray(np.uint8(np.array(im) * (1 - mask * 0.84) + fill * mask * 0.84))
    )
    for i in range(1500):
        x = rand(0, W - 1)
        y = rand(100, 539)
        if field[y, x] + edge[y, x] > 1.45:
            grass(x, y)
    for i in range(950):
        x = rand(0, W - 1)
        y = rand(100, 539)
        if U(0, 1) > 0.15 + edge[y, x] ** 3:
            continue
        r = pick([1, 1, 1, 2, 2, 3, 5])
        oval(x + 2, y + 2, r, 1, tone(stone, 0.55))
        box(x, y, r * 2, r, pick([bronze, shade, stone]))
        path(light, x, y, x + r, y)


def grass(x, y):
    for _ in range(7):
        h = rand(2, 8)
        x += rand(-4, 4)
        path(pick(grasses), x, y, x + rand(-3, 3), y - h)
    if not night and rand(0, 6) == 1:
        box(x, y - h, 2, 2, pick(["f1bf42", "f6e5bb", "cb782f"]))


def block(x, y, w, h, c):
    # Cut stone lip, reflected light and chipped cornice
    box(x, y, w, h, tone(c, 0.55))
    box(x, y, w, h - 2, c)
    box(x, y, w, 1, tone(c, 1.42))
    box(x, y, 2, h - 1, tone(c, 1.19))
    box(x + w - 4, y + 1, 4, h - 1, tone(c, 0.67))
    for _ in range(int(w / 8)):
        box(x + rand(0, int(w) - 1), y, rand(1, 3), rand(1, 3), tone(c, U(0.65, 1.17)))


def column(x, y, w, height):
    c = stone
    for i in range(-w, w):
        t = (i + w) / (2 * w)
        l = 0.52 + 0.44 * sin(1 + t * 4) + 0.24 * (i % 6 == 0) - 0.14 * (i % 6 == 1)
        box(x + i, y - height, 1, height, tone(c, l + 0.14))
    for i in range(y - height, y - 25, 28):
        path(tone(c, 0.38), x - w, i, x + w, i)
        path(tone(c, 0.88), x - w, i + 1, x + w, i + 1)
    for off, r, h, k in [
        (28, 1.07, 5, bronze),
        (24, 1.23, 6, stone),
        (17, 1.33, 9, tone(c, 0.72)),
        (11, 1.53, 7, c),
        (5, 1.72, 6, c),
    ]:
        a = int(w * r)
        block(x - a, y - off, 2 * a, h, k)
    for off, r, h in [(0, 1.6, 6), (6, 1.34, 8), (14, 1.15, 5)]:
        a = int(w * r)
        block(x - a, y - height + off, 2 * a, h, stone)
    for i in [-1, 1]:
        path(gilt, x + i * w * 0.62, y - height + 16, x + i * w * 0.62, y - 25)
    gem(x, y - 38, 5, 10, shade)
    gem(x, y - 39, 3, 7, bronze)


def arch(x, y, w, h):
    # Pointed portal with carved, stepped archivolts
    for i in [-1, 1]:
        for depth, c in [
            (22, shade),
            (19, light),
            (17, stone),
            (12, shade),
            (10, stone),
            (7, light),
            (5, shade),
            (2, bronze),
            (0, gilt),
        ]:
            a = w + depth
            pts = [(x + i * a, y)]
            for j in range(21):
                t = j / 20
                pts.append(
                    (
                        x + i * a * (1 - t * t),
                        y - h + t * 0 + int(w * 1.35) * (1 - t) - depth,
                    )
                )
            path(tone(c, 1 if i > 0 else 0.8), *pts, w=4)
            if depth == 17:
                for j in range(2, 20, 3):
                    path(shade, pts[j], (pts[j][0] - i * 8, pts[j][1] + 4))
    gem(x, y - h - 7, 7, 18, gilt)
    gem(x, y - h - 7, 4, 12, bronze)


def flag(x, y, width, height):
    w = width
    h = height
    cloth = "711e30" if night else "14444d"
    for i in range(-w, w + 1):
        l = h - abs(i) * 0.67 - rand(0, 3)
        path(
            tone(cloth, 1 + 0.28 * cos(i * 0.54) + 0.1 * sin(i * 1.1)),
            x + i,
            y,
            x + i,
            y + l,
        )
        box(x + i, y + l - 5, 1, 2, gilt)
    for j in [-1, 1]:
        path(bronze, x + j * (w - 2), y, x + j * (w - 2), y + h - w * 0.67 - 3)
    yy = y + h * 0.58
    for i in range(12):
        a = i * pi / 6
        path(gilt, x, yy, x + cos(a) * w * 0.67, yy + sin(a) * w * 0.72)
    gem(x, yy, w * 0.31, w * 1.26, gilt)
    gem(x, yy, w * 0.17, w * 0.66, cloth)


def steps(x, y, w, n):
    for i in range(n):
        block(x - w, y, 2 * w, 6, tone(stone, 0.74))
        path(light, x - w, y + 1, x + w - 1, y + 1)
        for j in range(-w + rand(13, 49), w, 54):
            path(shade, x + j, y, x + j, y + 4)
        w += 5
        y += 6


def tree(x, y, w, warm=True):
    if night:
        return
    # Scaffolding, foliage shadow masses, and individual sun-facing leaf clusters
    colors = (
        ["101e2b", "162b35", "213947", "314b56", "446067", "71847e"]
        if night
        else ["38242b", "622527", "962e22", "c14a1d", "ed7722", "ffbd43"]
        if warm
        else ["192f31", "214039", "305443", "506537", "859035", "bfab45"]
    )

    def branch(x, y, a, r):
        end = x + cos(a) * r * 3, y + sin(a) * r * 3
        path("291e22", x, y, *end, w=max(1, int(r)))
        path("594033", x - r * 0.3, y, *end, w=max(1, int(r * 0.2)))
        if r > 2:
            for s in [-1, 1]:
                branch(*end, a + s * U(0.15, 0.83), r * 0.63)

    branch(x, y, -pi / 2, w / 6)
    for i in range(70):
        a = U(0, 6.28)
        r = U(0.12, 1.0)
        u = x + cos(a) * w * r
        v = y - w * 1.14 + sin(a) * w * r * 0.74
        z = rand(7, max(9, w // 3))
        oval(u, v, z * 0.82, z * 0.6, colors[rand(0, 1)])
        b = rand(1, 4)
        for _ in range(z * 4):
            f = U(0, 6.28)
            g = U(0, 1.15)
            xx = u + z * cos(f) * g
            yy = v + z * 0.74 * sin(f) * g
            k = min(4, max(0, int(b - (yy - v) * 2 / z - (xx - u) * 1.3 / z)))
            box(xx, yy, rand(2, 5), rand(1, 3), colors[k])
            if rand(0, 2):
                path(colors[k + 1], xx - 2, yy - 1, xx + 1, yy - 2)
            if rand(0, 2) == 0:
                box(xx + rand(-9, 9), yy + rand(-8, 8), 2, 1, colors[k + 1])


def backdrop():
    floor = im.crop((0, 100, W, H))
    for y in range(120):
        box(0, y, W, 1, tone("436285" if night else "ffe2ae", 0.86 + y * 0.0018))
    for j in range(3):
        c = (
            ["516585", "304463", "202e43"][j]
            if night
            else ["dcc695", "aaa481", "74857b"][j]
        )
        for x in range(W):
            y = (
                39
                + int(13 * sin(x * 0.05 + j) + 14 * noise(14)[0, x] + noise(1)[0, x])
                + j * 20
            )
            box(x, y, 1, 120, c)
        for _ in range(28):
            x = rand(0, W)
            w = rand(3, 10)
            y = rand(15, 76) + j * 12
            box(x, y, w, 120, c)
            poly(c, x, y, x + w * 0.5, y - w * 3, x + w, y)
            box(x + 1, y + 2, 1, 12, tone(c, 1.3))
    im.paste(floor, (0, 100))
    # gateway and arcades
    steps(CX, 86, 78, 8)
    for s in [-1, 1]:
        for i in range(6):
            x = CX + s * (148 + i * 112)
            for j in range(10):
                block(x - 58, j * 13, 116, 14, tone(stone, U(0.36, 0.6)))
            box(x - 32, 0, 64, 114, shade)
            for t in [-1, 0, 1]:
                u = x + t * 18
                box(u - 7, 0, 14, 100, accent)
                for yy in range(-8, 100, 18):
                    gem(u, yy, 7, 9, bronze)
                    gem(u, yy, 6, 8, shade)
                    gem(u, yy, 4, 6, accent)
                path(gilt, u - 8, 0, u - 8, 95)
            arch(x, 108, 32, 129)
            steps(x, 110, 40, 4)
            column(x + s * 56, 144, 16, 203)
            flag(x + s * 56, -17, 14, 107)
        column(CX + s * 94, 130, 19, 165)
        column(CX + s * 70, 113, 8, 148)
        for i in range(9):
            x = CX + s * rand(65, 102)
            y = rand(110, 135)
            block(x, y, rand(6, 15), rand(3, 8), tone(stone, U(0.61, 0.9)))
            grass(x, y)
    arch(CX, 92, 55, 111)
    if night:
        for i in range(8, 0, -1):
            box(CX - i * 6, 0, 12 * i, 86, tone("384779", 1.26 - i * 0.105))
        for r, c in [
            (27, "142237"),
            (24, bronze),
            (22, shade),
            (17, gilt),
            (16, "303956"),
        ]:
            oval(CX, 47, r, r, c)
        gem(CX, 47, 5, 23, accent)
    for i in range(94):
        x = rand(0, W)
        y = rand(129, 149)
        if abs(x - CX) > 115:
            grass(x, y)
    for s in [-1, 1]:
        x = CX + s * (CX - 45)
        column(x, 263, 25, 332)
        flag(x, 0, 19, 171)
        tree(CX + s * 359, 145, 67, False)
        tree(CX + s * 254, 89, 87)
        tree(CX + s * 476, 128, 83)
        tree(CX + s * 627, 189, 102)
        for i in range(21):
            x = CX + s * rand(CX - 98, CX - 1)
            y = rand(154, 245)
            block(x, y, rand(6, 22), rand(6, 11), tone(stone, U(0.55, 1)))
            grass(x, y)


def wreath():
    for s in [-1, 1]:
        for i in range(80):
            x = CX + s * rand(94, CX - 3)
            y = rand(125, 149)
            for _ in range(rand(2, 18)):
                u = x + rand(-17, 17)
                v = y + rand(-7, 5)
                oval(u, v, rand(3, 8), rand(2, 5), pick(grasses[:2]))
                grass(u, v)
        for i in range(50):
            x = CX + s * rand(80, CX - 5)
            for y in range(rand(3, 76)):
                x += rand(-1, 1)
                if i % 2:
                    box(x, y, 2, 2, grasses[0])
                if not rand(0, 2):
                    path(pick(grasses), x, y, x + rand(-4, 4), y + 3, w=2)
        for i in range(310):
            a = U(0, 1)
            x = CX + s * int(CX - 14 - 520 * a * a)
            y = rand(121, 469)
            if rand(0, 2) and y > 184 and y < 406:
                continue
            path(
                pick(grasses if night else ["872f18", "d77b29", "eabb50", "b35614"]),
                x,
                y,
                x + rand(1, 4),
                y - 1,
                w=rand(1, 2),
            )


def border():
    # Overlook above a chasm
    for x in range(W):
        b = round(509 - 123 * (abs(x - CX) / CX) ** 2)
        c = shade if night else "365a5c"
        box(x, b, 1, 145, tone(c, 0.56 + 0.42 * sin(x * 0.07) ** 2))
        box(x, b - 4, 1, 11, shade)
        box(x, b + 3, 1, 2, bronze)
        box(x, b - 5, 1, 2, light)
    for s in [-1, 1]:
        for i in range(21):
            x = CX + s * (CX + 10 - i * 26)
            y = round(509 - 123 * (abs(x - CX) / CX) ** 2)
            if i % 4 == 1:
                column(x, y, 13, rand(39, 81))
            else:
                block(x - 6, y - 19, 12, 18, stone)
                block(x - 13, y - 25, 27, 9, stone)
            for j in range(4):
                grass(x + rand(-12, 12), y - 2)
        tree(CX + s * 584, 537, 103)
        tree(CX + s * 439, 568, 93, False)
        tree(CX + s * 323, 592, 77)
        tree(CX + s * 189, 587, 53, False)
        column(CX + s * (CX - 23), 510, 26, 183)
        for i in range(12):
            x = CX + s * rand(65, 142)
            y = rand(481, 508)
            block(x, y, rand(4, 15), rand(5, 13), stone)
            grass(x, y)


def brazier(x, y):
    for r, h, c in [
        (16, 0, shade),
        (14, -3, bronze),
        (11, -6, stone),
        (8, -11, shade),
        (12, -23, bronze),
        (16, -27, shade),
        (15, -30, gilt),
    ]:
        box(x - r, y + h - 5, r * 2, 7, c)
        oval(x, y + h - 5, r, r * 0.28, tone(c, 1.3))
    for i in [-1, 1]:
        path(gilt, x + i * 9, y - 7, x + i * 5, y - 23, w=2)
    oval(x, y - 36, 12, 3, shade)
    for _ in range(14):
        u = x + rand(-10, 10)
        poly(
            pick(["ff7118", "ffbd49", "ffeba3"]),
            u - 4,
            y - 36,
            u + rand(-5, 5),
            y - rand(40, 56),
            u + 3,
            y - 36,
        )
    oval(x, y - 38, 7, 3, "fff9da")


def vault_seal():
    # Silver, interlocking heptagrams over the crypt's tessellated burial seal.
    for radius in (226, 219, 192, 185, 158, 135, 81, 62, 38):
        for dr, c in [(4, shade), (2, bronze), (0, shade), (-1, light)]:
            ring(CX, 292, radius + dr, c)
    for j in range(7):
        a = j * 2 * pi / 7 - pi / 2
        for shift in range(3):
            start = rp(176 - shift * 3, a)
            end = rp(176 - shift * 3, a + 6 * pi / 7)
            path([shade, bronze, light][shift], start, end, w=2)
        u, v = rp(172, a)
        for size, c in [
            (18, shade),
            (16, bronze),
            (12, shade),
            (10, "642536"),
            (5, "d76845"),
        ]:
            gem(u, v, size, size * 0.6, c)
        for k in range(13):
            angle = a + k * 0.069
            path(light, rp(197, angle), rp(210, angle))
            path(bronze, rp(198, angle), rp(rand(201, 215), angle + 0.024))
            if k % 2:
                path(gilt, rp(203, angle), rp(207, angle - 0.018))


def crypt_wall():
    # Mirrored funerary monuments and chain-hung votives
    for s in [-1, 1]:
        for n in range(4):
            x = CX + s * (204 + n * 112)
            for i in range(-2, 3):
                u = x + i * 8
                block(u - 5, 0, 10, 117 + abs(i) * 6, tone(stone, 0.57))
                for j in range(8):
                    gem(u, 6 + j * 15, 4, 7, shade)
            for j in [-1, 1]:
                poly(shade, x + j * 9, 87, x + j * 47, 22, x + j * 39, 82)
                for k in range(9):
                    a = x + j * 12
                    b = x + j * (48 - k * 3)
                    path(light, a, 78 + k * 3, b, 22 + k * 9, w=3)
                    path(shade, a, 79 + k * 3, b, 25 + k * 9, w=2)
            for k in range(-5, 6):
                poly(
                    tone(stone, 1 - k * 0.065),
                    x + k,
                    67,
                    x + k * 4,
                    124,
                    x + k * 4 + 5,
                    124,
                )
            poly(light, x - 17, 60, x, 51, x + 17, 60, x, 83)
            poly(shade, x - 13, 58, x, 40, x + 13, 58, x, 75)
            path(stone, x - 15, 60, x, 39, x + 16, 60, w=4)
            path(gilt, x - 15, 60, x, 39, x + 16, 60)
            path(shade, x, 76, x, 120, w=5)
            path(light, x, 78, x, 119, w=2)
            path(bronze, x - 12, 80, x + 12, 80, w=3)
            gem(x, 79, 4, 7, gilt)
            for j in range(3):
                block(x - 24 - 3 * j, 119 + j * 6, 48 + j * 6, 7, stone)
        for j in range(2):
            for i in range(116):
                x = CX + s * (70 + 5 * i)
                y = round(37 * sin(i * pi / 42) + i * 0.53 - 12 + j * 23)
                oval(x, y, 4, 3, shade)
                oval(x, y, 2, 1, bronze)
                path(light, x - 2, y - 2, x + 1, y - 2)
        for i in range(45):
            x = CX + s * rand(111, CX - 40)
            y = rand(123, 143)
            h = rand(4, 17)
            box(x, y - h, 3, h, "af9077")
            box(x, y - h, 1, h, "ecd4a0")
            gem(x + 1, y - h - 3, 1, 3, "fff899")
        for i in range(15):
            x = CX + s * rand(CX - 95, CX + 16)
            y = rand(365, 536)
            column(x, y, rand(6, 14), rand(40, 100))
        for j in range(30):
            x = CX + s * (170 + j * 17)
            y = round(527 - 137 * (abs(x - CX) / CX) ** 2)
            poly(shade, x - 7, y + 24, x, y - 46, x + 7, y + 24)
            path(light, x - 6, y + 24, x, y - 44)
            gem(x, y - 20, 4, 7, bronze)


def lightpass():
    # Cast arcade shadows across the flagged floor, and rake sunlight over the carving.
    color = np.array(im, dtype=float)
    field = (
        noise(3) * 0.035 + noise(0.72) * 0.045 + noise(0) * 0.042 + noise(21) * 0.055
    )
    m = Image.new("L", im.size)
    b = ImageDraw.Draw(m)
    for x, y, w, h in [(44, 262, 36, 320), (W - 48, 263, 27, 270)] + [
        (CX - 604 + i * 112, 144, 20, 140) for i in range(12) if i != 5
    ]:
        b.polygon(
            [
                (x - w, y),
                (x + w, y),
                (x + w + h, y + h * 0.68),
                (x - w + h, y + h * 0.68),
            ],
            160,
        )
        b.ellipse((x - w * 2, y - 13, x + w * 2, y + 12), 205)
    sh = np.asarray(m.filter(ImageFilter.GaussianBlur(2))) / 255.0
    sh *= np.clip((Y - 115) / 46, 0, 1)
    sh += np.clip(
        noise(13) * 0.18 + noise(2) * 0.08 + abs(X - CX) / 490 - 0.97, 0, 0.8
    )
    sh += np.exp(-abs(Y - 135) / 15) * 0.64
    x = (X - CX) / CX
    y = (Y - 268) / 270
    sh = np.clip(sh, 0, 1)
    color *= (1 + field)[:, :, None]
    color *= 1 - sh[:, :, None] * np.array([0.56, 0.43, 0.28])
    color += sh[:, :, None] * np.array([2, 10, 20])
    # Honeyed light and glacial moonlight
    beam = np.exp(-(((X - CX + 107 - Y * 0.46) / 201) ** 2)) * np.exp(
        -(((Y - 194) / 296) ** 2)
    )
    color *= 1 + beam[:, :, None] * np.array(
        [0.05, 0.10, 0.27] if night else [0.16, 0.10, 0.01]
    )
    color += beam[:, :, None] * np.array([6, 12, 18] if night else [15, 10, 4])
    color *= np.clip(1.11 - 0.34 * (x * x + y * y), 0.35, 1)[:, :, None]
    for u, v, r in [
        (CX, 43, 89),
        (CX - 310, 116, 49),
        (CX + 310, 116, 49),
        (CX - 576, 315, 57),
        (CX + 576, 315, 57),
        (CX - 220, 423, 47),
        (CX + 220, 423, 47),
    ]:
        g = np.exp(-((X - u) ** 2 + (Y - v) ** 2) / (r * r))
        bright = (
            ([38, 69, 105] if night else [67, 53, 20]) if u == CX else [116, 53, 8]
        )
        color += g[:, :, None] * bright
    color += np.maximum(0, gaussian_filter(color, (3, 3, 0)) - 157) * 0.26
    Image.fromarray(np.uint8(np.clip(color, 0, 255))).save(
        "art/" + ("crypt" if night else "garden") + ".png"
    )


def palette(dark):
    global night, rng, gauss, rand, pick, U, im, d
    global stone, light, shade, bronze, gilt, accent, grasses
    night = dark
    random.seed(246 + night)
    rng = np.random.default_rng(998 + night)
    gauss = {}
    rand = random.randint
    pick = random.choice
    U = random.uniform
    im = Image.new("RGB", (W, H))
    d = ImageDraw.Draw(im)
    if night:
        stone, light, shade, bronze, gilt, accent = (
            "38404e",
            "798797",
            "151625",
            "725141",
            "c99251",
            "9e2836",
        )
        grasses = ["1a2128", "272a33", "353b42", "4f4550"]
    else:
        stone, light, shade, bronze, gilt, accent = (
            "aa9d82",
            "dcc79b",
            "49443c",
            "946136",
            "e7be68",
            "277f81",
        )
        grasses = ["303e2b", "536036", "72803e", "a49949"]


if __name__ == "__main__":
    for dark in [False, True]:
        palette(dark)
        pave()
        backdrop()
        wreath()
        border()
        if night:
            crypt_wall()
        for x, y in [
            (CX - 310, 156),
            (CX + 310, 156),
            (CX - 576, 355),
            (CX + 576, 355),
            (CX - 220, 463),
            (CX + 220, 463),
        ]:
            brazier(x, y)
        lightpass()
