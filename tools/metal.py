"""Engraved brass bezels, icon and skill medallions."""

from draw import gold, iron, silver, blue, blood
from PIL import Image, ImageDraw
from math import hypot, atan2, sin, cos, pi
from functools import lru_cache
import random


@lru_cache(None)
def rgb(c):
    return tuple(bytes.fromhex(c[1:]))


def tint(c, w):
    return tuple(min(255, round(i * w)) for i in rgb(c))


def p(x, y):
    return (80 + x, 80 + y)


def poly(c, *pts):
    d.polygon([p(x, y) for x, y in pts], c)


def line(c, *pts, w=1):
    d.line([p(x, y) for x, y in pts], c, w)


def diamond(x, y, r, h, c):
    poly(c, (x - r, y), (x, y - h), (x + r, y), (x, y + h))


def point(a, r):
    return r * cos(a), r * sin(a)


def bezel(kind):
    # polished bevel, fluted outer rim and a finely milled inner wire
    rng = random.Random(554)
    for x in range(-78, 79):
        for y in range(-78, 79):
            a = atan2(y, x)
            r = hypot(x, y)
            if r > 75:
                continue
            v = 0.62 + 0.32 * cos(a + 2.25) + 0.38 * cos(4 * a + 2) + 0.18 * cos(9 * a)
            v = max(0.18, v) + rng.random() * 0.13
            if r < 61:
                c = ["#17262b", "#162026", "#261c1a", "#123542", "#541f10", "#0e1014"][
                    kind
                ]
                k = 0.85 + sin(a * 5 + r * 0.14) * 0.09 + sin(r * 0.3 + a * 8) * 0.04
                color = tint(c, (1.9 - r / 46) * k + rng.random() * 0.16)
            else:
                shade = [
                    gold[4],
                    gold[2],
                    iron[1],
                    iron[0],
                    iron[4],
                    iron[2],
                    iron[3],
                    iron[1],
                    gold[4],
                    gold[3],
                    gold[5],
                    gold[1],
                    iron[1],
                    iron[0],
                    iron[0],
                ][int(r - 61)]
                color = tint(shade, v + 0.25)
            im.putpixel(p(x, y), color)
    for i in range(72):
        a = i * pi / 36
        line(gold[3] if i % 3 == 0 else iron[4], point(a, 65), point(a, 68))
    for i in range(4):
        a = i * pi / 2
        for s in [-1, 1]:
            for k in range(4):
                b = a + s * 0.09 * k
                poly(gold[1], point(b, 64), point(b, 76), point(b + s * 0.24, 74 - k))
                line(gold[4], point(b, 68), point(b, 75), point(b + s * 0.2, 74 - k))
        x, y = point(a, 70)
        diamond(x, y, 7, 9, gold[1])
        diamond(x, y, 6, 7, gold[4])
        diamond(x, y, 4, 5, iron[0])
        diamond(x, y, 2, 3, gold[5])


def wings(x, y, sign, m):
    for j in range(7):
        b = x + sign * (18 + j)
        v = y + j * 5
        tip = (x + sign * (62 - j * 4), y - 26 + j * 10)
        poly(
            m[1], (x, v), (b, v - 5), tip, (tip[0] - sign * 4, tip[1] + 11), (b, v + 5)
        )
        line(m[4], (x, v), (b, v - 5), tip)
        line(m[5], (b, v - 4), (b + (tip[0] - b) * 0.59, v + (tip[1] - v) * 0.6))


def crest():
    for s in [-1, 1]:
        wings(0, -29, s, gold)
    diamond(0, 0, 24, 58, iron[0])
    diamond(0, 0, 22, 55, gold[4])
    diamond(0, 0, 20, 50, iron[2])
    for s in [-1, 1]:
        poly(
            silver[5 if s == -1 else 2],
            (0, -35),
            (s * 18, -20),
            (s * 15, 12),
            (s * 7, 23),
            (0, 28),
        )
        poly(iron[4 if s == -1 else 1], (0, -27), (s * 14, -19), (s * 10, 8), (0, 21))
        poly(iron[0], (0, -2), (s * 18, -11), (s * 11, 0), (s * 3, 3), (0, 27))
        line(gold[4], (0, -3), (s * 15, -11), (s * 23, -28), w=3)
        line(gold[6], (0, -4), (s * 16, -12), (s * 23, -28))
        for i in range(3):
            line(iron[0], (s * (5 + i * 3), 5 - i), (s * (4 + i * 3), 17 - i * 3))
        line(blue[5], (s * 4, 0), (s * 10, -4))
    diamond(0, -9, 4, 39, gold[4])
    diamond(0, -10, 2, 31, gold[6])
    diamond(0, -16, 5, 8, iron[0])
    diamond(0, -16, 3, 6, blood[5])


def surge():
    for i in range(3):
        x = 10 * i - 25
        y = 16 * i + 9
        for k in range(4):
            line(
                blue[2 + k],
                (x - 12, y + 7),
                (x - 4, y - 15 - k),
                (x + 18, y - 38 - k),
                (x + 50, y - 53 - k),
                w=3,
            )
        line(
            "#efffff",
            (x - 12, y + 8),
            (x, y - 16),
            (x + 20, y - 37),
            (x + 48, y - 53),
            w=2,
        )
        diamond(x + 16, y - 36, 2, 10, blue[6])


def nova():
    for i in range(16):
        a = i * pi / 8
        poly(
            gold[4],
            point(a - 0.2, 23),
            point(a, 54 if i % 2 == 0 else 34),
            point(a + 0.2, 23),
        )
        line(gold[6], point(a, 20), point(a, 49 if i % 2 == 0 else 30))
    for r, c in [(25, gold[6]), (22, blood[1]), (18, gold[4]), (15, blood[1])]:
        d.ellipse((80 - r, 80 - r, 80 + r, 80 + r), c)
    diamond(0, 0, 10, 17, gold[6])
    diamond(0, 0, 6, 11, blood[2])


sheet = Image.new("RGBA", (960, 160))
for k in range(6):
    im = Image.new("RGBA", (160, 160))
    d = ImageDraw.Draw(im)
    bezel(k)
    if k == 0:
        crest()
        icon = Image.new("RGB", (160, 160), "#0c1015")
        icon.paste(im, (0, 0), im)
        icon.resize((320, 320), Image.Resampling.NEAREST).save("art/icon.png")
    if k == 3:
        surge()
    if k == 4:
        nova()
    sheet.paste(im, (k * 160, 0))
sheet.save("art/seals.png")
