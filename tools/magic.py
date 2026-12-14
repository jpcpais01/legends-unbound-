"""Bake combat sprites at world pixel resolution, from geometry alone."""

import json
from math import sin, cos, pi, tau, sqrt
from random import Random
from PIL import Image, ImageDraw, ImageColor

tiles = []


def ink(hexes):
    return [ImageColor.getrgb("#" + s) + (255,) for s in hexes.split()]


FIRE = ink("511325 962022 df3220 ff681d ffa21c ffda4c fff498 ffffe5")
FROST = ink("112849 1a4781 1e6cab 2ea8e8 60e1ff a4faff e1fffd ffffff")
GALE = ink("123a5e 1667ac 129bc0 33eccc 85fff6 c8fff2 e7ffff ffffff")
STAR = ink("291940 532279 8630c7 bf4aff fa8fff ffc7fb fff4fa ffffff")
WATER = ink("0b3847 06677a 058eaa 12cda9 63f4d0 b3ffe7 ecfffd ffffff")
SUN = ink("562034 a3461a d77a15 ffac22 ffd151 ffe992 fffbbb ffffff")
STEEL = ink("493447 8c5440 c48052 f5ad68 fee79d fff1bd ffffe8 ffffff")
BLOOD = ink("310d24 710f29 b31423 ec2531 ff6044 ffab67 ffe0a2 ffffff")


def frame(name, size, anchor):
    global im, d, rng
    im = Image.new("RGBA", size)
    d = ImageDraw.Draw(im)
    tiles.append((name, im, anchor))
    rng = Random(len(tiles) * 107)


def polar(p, a, r):
    return (p[0] + r * cos(a), p[1] + r * sin(a))


def ray(p, q, w, c):
    x, y = p
    u, v = q
    length = max(0.1, ((u - x) ** 2 + (v - y) ** 2) ** 0.5)
    dx, dy = (v - y) * w / length, (x - u) * w / length
    d.polygon([(x + dx, y + dy), q, (x - dx, y - dy)], c)


def glint(p, r, pal):
    x, y = p
    for i in range(4):
        size = r * (1 if i % 2 else 0.75)
        for k, scale in [(3, 1), (6, 0.72), (7, 0.39)]:
            ray(p, polar(p, pi * i / 2, size * scale), size * 0.17 * scale, pal[k])
    d.rectangle((x - 1, y - 1, x + 1, y + 1), pal[7])


def flame(i):
    frame("flame", (80, 104), (40, 98))
    # A rising flow field pulls the tips apart into hot curls and drifting cinders.
    t = i * tau / 16
    for y in range(96):
        h = y / 96
        for x in range(-39, 40):
            u = x + sin(y * 0.11 - t) * h * 12 + sin(y * 0.22 - t * 2 + x * 0.15) * 3
            f = 1.0 - h * 1.52 - abs(u) / 33
            f += (0.14 + 0.23 * h) * sin(
                u * 0.32 + sin(t + y * 0.14) * 1.3 - y * 0.092 + t
            )
            f += 0.13 * sin(u * 0.59 + y * 0.25 - t * 2) + 0.087 * cos(
                u * 0.73 + y * 0.41 - 3 * t
            )
            if f < 0 or y < abs(x) * 0.105 + 2 * sin(x * 0.31 + t):
                continue
            k = sum(f > q for q in [0.025, 0.065, 0.16, 0.28, 0.44, 0.68, 0.94])
            im.putpixel((x + 40, 98 - y), FIRE[k])
    for j in range(21):
        u = (i / 16 + j * 0.317) % 1
        x = 40 + sin(j * 3.59) * 31 * (1 - u * 0.48) + sin(t + j) * 6
        y = 87 - u * 83
        ray((x, y), (x + sin(t + j) * 2, y - 2 - 5 * (1 - u)), 1, FIRE[3 + j % 4])


def crystal(i):
    frame("ice", (104, 116), (52, 108))
    # Facets share a cool shaded side, with a bright edge toward the sky.
    for j, (x, lean, w, h) in enumerate(
        [
            (29, -14, 10, 42),
            (72, 19, 10, 53),
            (51, 3, 17, 99),
            (42, -18, 11, 63),
            (63, 12, 12, 34),
            (27, -14, 6, 17),
        ]
    ):
        h *= rng.uniform(0.77, 1.04)
        lean += rng.randint(-8, 8)
        y = 103 + j
        a = (x + lean, y - h)
        b = (x + lean * 0.67 - w, y - h * 0.61)
        c = (x + lean * 0.67 + w * 0.74, y - h * 0.70)
        e = (x + lean * 0.58 + 2, y - h * 0.52)
        f = (x - w * 0.72, y)
        g = (x + w * 0.64, y - 1)
        tip = (x + 1, y + 3)
        p = FROST
        d.polygon([a, c, g, tip, f, b], p[0])
        for pts, k in [
            ([a, b, e], 5),
            ([a, c, e], 3),
            ([b, f, tip, e], 3),
            ([c, g, tip, e], 1),
            ([e, g, tip], 2),
            ([b, e, f], 4),
            ([e, f, tip], 2),
            ([a, b, (e[0] - 4, e[1] - 7)], 6),
        ]:
            d.polygon(pts, p[k])
        d.line([f, b, a, c], p[6])
        d.line([a, e, tip], p[5])
        d.line([e, c], p[4])
        for m in range(4):
            q = rng.uniform(0.14, 0.66)
            pt = (e[0] * (1 - q) + tip[0] * q, e[1] * (1 - q) + tip[1] * q)
            ray(pt, (pt[0] + w * 0.46, pt[1] - h * 0.12), 1, p[3 + m % 3])
    for j in range(29):
        x, y = rng.randint(15, 86), rng.randint(104, 111)
        d.polygon(
            [
                (x - 4, y),
                (x + rng.randint(-6, 6), y - rng.randrange(2, 10)),
                (x + 3, y),
            ],
            FROST[rng.randrange(2, 7)],
        )


def split(a, b, w):
    if w < 1.6:
        return [a, b]
    mid = (
        (a[0] + b[0]) / 2 + rng.uniform(-w, w),
        (a[1] + b[1]) / 2 + rng.uniform(-w * 0.54, w * 0.54),
    )
    return split(a, mid, w * 0.56)[:-1] + split(mid, b, w * 0.56)


def lightning(i, pal, name):
    frame(name, (124, 212), (62, 209))
    path = split((62 + rng.randint(-32, 32), 1), (62, 208), 34)
    for j in [17, 27, 42, 50]:
        x, y = path[j]
        pts = split((x, y), (x + rng.choice([-1, 1]) * 41, min(y + 65, 207)), 10)
        d.line(pts, pal[2], 3)
        d.line(pts, pal[5], 1)
    for w, k, a in [(13, 2, 70), (8, 3, 125), (5, 4, 255), (3, 6, 255), (1, 7, 255)]:
        d.line(path, pal[k][:3] + (a,), w, joint="curve")
    glint(path[43], 11, pal)


def fracture(pal, name):
    frame(name, (144, 86), (72, 43))
    for j in range(11):
        a = j * 2.4
        r = rng.randint(46, 66)
        pts = split((72, 43), (72 + cos(a) * r, 43 + sin(a) * r * 0.53), 9)
        d.line(pts, (34, 17, 31, 168), 4)
        d.line(pts[:13], pal[1], 3)
        d.line(pts[:10], pal[3], 2)
        d.line(pts[:6], pal[5])
    for j in range(70):
        x, y = polar((72, 43), rng.random() * tau, rng.uniform(14, 65))
        y = (y - 43) * 0.49 + 43
        d.rectangle(
            (x, y, x + rng.choice([1, 2]), y + 1),
            rng.choice([pal[3], (40, 23, 32, 175)]),
        )


def spark(pal, name):
    # Tapered shards follow the force of the impact and drop under gravity.
    for i in range(8):
        frame(name, (112, 96), (56, 48))
        t = i / 8
        rng = Random(87)
        p = (56,48)
        for j in range(16):
            a = rng.uniform(-1.34,1.34) + (pi if j%4 == 0 else 0)
            r = rng.uniform(19,49)
            travel = .16+.81*(1-(1-t)**2)
            end = polar(p,a,r*travel)
            start = polar(p,a,r*max(0,travel-.45*(1-t)))
            drop = 14*t*t
            tip = (end[0],end[1]+drop)
            root = (start[0],start[1]+drop*.6)
            ray(root,tip,2.2*(1-t),pal[3])
            ray(root,tip,1.25*(1-t),pal[6])
        if i < 3:
            for a in (.95, .95+pi, -.6, -.6+pi):
                ray(p,polar(p,a,(29 if a>0 else 16)*(1-2*t)),3-i,pal[7])


def trail(pal, name):
    # Three distinct moving profiles and a ragged flame tongue. No ball
    # at the leading end, even on the first frame of a projectile.
    for i in range(6):
        frame(name, (124,48), (108,24))
        for side in (-1,1):
            for j in range(3):
                pts = []
                for x in range(7+j*12,102):
                    t = x/102
                    ripple = sin(t*11+i*tau/6+j*2)+.55*cos(t*25-i*tau/3)
                    y = 24+side*(1+j*3+ripple*(1-t)*(10 if name=="blaze" else 6))
                    pts.append((x,y))
                d.line(pts,pal[2+j][:3]+(75+j*38,),3)
                d.line(pts[-50:],pal[4+j],1)
            if name=="hex":
                d.polygon([(108,24),(78,24+side*13),(86,24+side*3),(55,24)],pal[2])
                d.line([(70,24+side*5),(85,24+side*9),(108,24)],pal[5],2)
            elif name=="comet":
                d.polygon([(111,24),(87,24+side*9),(68,24)],pal[4])
                d.line([(78,24),(88,24+side*7),(111,24)],pal[6],2)
            elif name=="pierce":
                ray((74,24+side*6),(114,24),3,pal[5])
            else:
                for j in range(8):
                    x = rng.randint(55,93)
                    ray((x,24+side*rng.randint(1,9)),(x-rng.randint(9,43),24+side*rng.randint(6,19)),4,pal[2+j%4])
        ray((96,24),(13,24),4,pal[4])
        ray((87,24),(111,24),4,pal[6])
        d.line([(49,24),(108,24)],pal[7],2)


def arrow():
    frame("arrow", (98, 15), (96, 7))
    ray((76, 7), (0, 7), 4, (255, 192, 60, 162))
    d.line([(27, 7), (89, 7)], SUN[0], 3)
    d.line([(26, 6), (90, 6)], SUN[6])
    for s in [-1, 1]:
        for j in range(3):
            x = 23 + j * 4
            d.polygon(
                [(x, 7), (x - 7, 7 + s * 5), (x, 7 + s * 4), (x + 5, 7)], SUN[2 + j]
            )
        d.polygon([(97, 7), (78, 7 + 7 * s), (81, 7)], SUN[0])
        d.polygon([(95, 7), (81, 7 + 5 * s), (84, 7)], SUN[5 if s < 0 else 3])
    d.line([(54, 7), (97, 7)], SUN[7])


def arc(pal, name, i):
    # The long strands separate near the tail, leaving gaps in the stroke.
    frame(name, (158, 226), (33, 113))
    t = i * tau / 6
    for j in range(7):
        a0 = -1.52 + j * 0.049
        pts = []
        back = []
        for v in range(128):
            u = v / 127
            a = a0 + 2.56 * u
            wobble = sin(a * 14 - j + t) + 0.6 * sin(a * 31 - t * 2)
            r = 104 - j * 3.5 + wobble * (1 - u) * 2
            width = 0.6 + sin(u * pi) ** 0.65 * (3 + 7 * u + 1.6 * wobble) * (
                1 if j < 3 else 0.22
            )
            pts.append(polar((33, 113), a, r))
            back.append(polar((33, 113), a, r - width))
        k = [1, 3, 5, 7, 5, 3, 4][j]
        d.polygon(
            pts + back[::-1], pal[k][:3] + ([164, 242, 255, 255, 220, 172, 140][j],)
        )
    for j in range(36):
        a = rng.uniform(-1.6, 0.96)
        r = rng.uniform(74, 114)
        ray(
            polar((33, 113), a, r),
            polar((33, 113), a - 0.13, r - 6),
            rng.uniform(0.4, 1.4),
            pal[rng.randrange(3, 8)],
        )


def breaker(i, front):
    # Rasterize strips around a projected cylindrical surface. Split the two
    # halves for depth sorting. The near side is lower to keep the hero visible.
    frame("surf" if front else "swell", (344, 184), (172, 68 if front else 158))
    phase = i * tau / 10
    sign = 1 if front else -1
    base = 68 if front else 158
    for j in range(600):
        a = pi * j / 599
        theta = a * sign
        flow = theta * 6 - phase
        ripple = cos(flow * 3 + 2 * sin(theta * 13 + phase))
        wave = (0.5 + 0.5 * cos(flow + sin(theta * 9 + phase) * 0.72)) ** 2.5
        h = (8 + wave * 31 + 4 * ripple + 3 * cos(theta * 38 - phase * 3)) * (
            0.88 if front else 1.16
        )
        x, y = cos(a), sign * sin(a) * 0.56
        r = 141 + 4 * ripple
        foot = (172 + r * x, base + r * y)
        d.line([(172 + x * (r - 5), base + y * (r - 5)), foot], (0, 51, 70, 121), 5)
        for k in range(16):
            u = k / 15
            rho = r - 7 + u * 12 + sin(u * pi) * ripple * 3
            q = (172 + rho * x + sin(theta) * 3 * u, base + rho * y - h * u)
            luma = u + 0.14 * ripple + 0.07 * sin(8 * u + flow * 4)
            idx = min(6, max(0, int(luma * 5)))
            if k > 12:
                idx = 4 + (j + i + k) % 3
            d.line([foot, q], WATER[idx][:3] + (150 + k * 7,), 3)
            foot = q
        if j % 3 == 0:
            s = rng.uniform(1, 3)
            d.ellipse(
                (q[0] - s, q[1] - s, q[0] + s, q[1] + s), WATER[rng.randint(4, 7)]
            )
            if h > 16:
                dx, dy = rng.uniform(-6, 6), rng.uniform(4, 15)
                d.line(
                    [(q[0] + dx, q[1] - dy), (q[0] + dx + 1, q[1] - dy + 2)],
                    WATER[6],
                    rng.choice([1, 2]),
                )
        if j % 2 == 0:
            rx = 147 + rng.uniform(-4, 7)
            x1, y1 = 172 + rx * x, base + rx * y
            d.line([(x1 - 3, y1), (x1 + 2, y1)], WATER[rng.randint(2, 6)], 1)


def ring(name, pal, i):
    frame(name, (256, 256), (128, 128))
    center = (128, 128)
    void = name == "rift"
    if void:
        for j in range(115, 1, -1):
            d.ellipse(
                (128 - j, 128 - j, 128 + j, 128 + j),
                (19, 7, 36, int(211 - 118 * (j / 115) ** 2)),
            )
    for j in range(38):
        a = j * 2.4
        r = 120 - j * (2.5 if void else 0.97)
        points = []
        tail = []
        for n in range(92):
            u = n / 91
            theta = a + u * (2.13 if void else 1.24)
            w = sin(u * pi) * (0.8 + 3 * sin(j) ** 2)
            radial = (
                r
                - 12 * u
                + sin(theta * 13 + i * tau / 6) * 1.5
                + cos(theta * 24 + j) * 1.1
            )
            points.append(polar(center, theta, radial))
            tail.append(polar(center, theta, radial - w))
        d.polygon(points + tail[::-1], pal[[3, 5, 1, 4, 6, 2][j % 6]][:3] + (204,))
    if void:
        for j in range(5):
            a = j * 1.25 + i * 0.06
            pts = split(polar(center, a, 27), polar(center, a - 0.6, 116), 17)
            d.line(pts, pal[3], 4)
            d.line(pts, pal[6], 1)
    for j in range(144):
        a = j * 2.4
        r = rng.uniform(47 if void else 89, 127)
        x, y = polar(center, a, r)
        d.rectangle((x, y, x + 1, y + 1), pal[rng.randrange(3, 8)])


def sun():
    frame("crown", (258, 258), (129, 129))
    p = (129, 129)
    for r in [47, 54, 93, 97, 109, 111]:
        d.ellipse((129 - r, 129 - r, 129 + r, 129 + r), outline=SUN[1], width=3)
        d.ellipse((129 - r, 129 - r, 129 + r, 129 + r), outline=SUN[6], width=1)
    for j in range(24):
        a = tau * j / 24
        for sign in [-1, 1]:
            q = [
                polar(p, a, 47),
                polar(p, a + 0.105 * sign, 62),
                polar(p, a, 107 if j % 2 == 0 else 85),
            ]
            d.polygon(q, SUN[3 if sign > 0 else 5], outline=SUN[1])
            d.line(q, SUN[6])
        glint(polar(p, a, 111), 13 if j % 2 == 0 else 6, SUN)


def pack():
    atlas = Image.new("RGBA", (2048, 2048))
    x = y = h = 0
    table = {}
    for name, pic, pivot in sorted(tiles, key=lambda item: -item[1].height):
        box = pic.getbbox()
        cut = pic.crop(box)
        if x + cut.width >= atlas.width:
            x = 0
            y += h + 2
            h = 0
        assert y + cut.height <= atlas.height, (name, y)
        atlas.paste(cut, (x, y))
        table.setdefault(name, []).append(
            [x, y, *cut.size, box[0] - pivot[0], box[1] - pivot[1]]
        )
        x += cut.width + 2
        h = max(h, cut.height)
    atlas.crop((0, 0, 2048, y + h)).save("art/magic.png")
    with open("art/magic.json", "w") as out:
        json.dump(table, out, separators=(",", ":"))
    print(len(tiles), "combat sprites, sheet height", y + h)


for i in range(16):
    flame(i)
for i in range(8):
    crystal(i)
    lightning(i, STAR, "thunder")
    lightning(i, GALE, "bolt")
for i in range(6):
    for p, n in [(STEEL, "slash"), (BLOOD, "rend"), (FROST, "cleave"), (FIRE, "spin")]:
        arc(p, n, i)
    ring("rift", STAR, i)
    ring("foam", WATER, i)
for p, n in [(SUN, "flash"), (GALE, "shock"), (STAR, "burst"), (BLOOD, "wound")]:
    spark(p, n)
for p, n in [(STAR, "comet"), (BLOOD, "hex"), (GALE, "pierce"), (FIRE, "blaze")]:
    trail(p, n)
for p, n in [(FIRE, "scorch"), (FROST, "crack"), (STAR, "scar")]:
    fracture(p, n)
for i in range(10):
    breaker(i, False)
    breaker(i, True)
sun()
arrow()
pack()
