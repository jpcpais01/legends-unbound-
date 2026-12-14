"""Orthographic sprite baker. Coordinates are local right, forward and height.
Each visible equipment slot is packed independently to avoid baking permutations.
"""

from PIL import Image, ImageDraw
from math import sin, cos, pi, hypot, atan2
import json
from pathlib import Path

art = Path("art")


def pal(s):
    return ["#" + a for a in s.split()]


iron = pal("0e1119 191d2a 28313e 414858 737e87 b1bcc1 e8e4d7")
silver = pal("10121c 212838 394559 667385 98a8af d9dcd2 fff4de")
gold = pal("1b1416 43281d 75472c ac763b d4a04a ffd278 fff1ac")
blood = pal("180f19 3a111c 611623 922029 c4312c e65436 ff9061")
blue = pal("0a1120 131d31 193045 225370 33859a 84d2cf dbfcdf")
wine = pal("150e20 281331 461843 713263 9f547d d48da0 eec7bd")
hide = pal("120f14 241920 3a2828 5a3931 80523c af8060 ddb185")
bone = pal("180f13 322022 624036 946b50 bf9867 e8ce94 fff0cd")
green = pal("0b1417 142325 244043 415956 677a68 9fa782 e1cc91")
ink = iron[0]
tiles = []


def clear(large=False):
    global im, d
    im = Image.new("RGBA", (256, 256) if large else (160, 160))
    d = ImageDraw.Draw(im)


def pack():
    b = im.getbbox()
    assert b and b[0] > 0 and b[1] > 0 and b[2] < im.width and b[3] < im.height, b
    tiles.append((im.crop(b), b[0] - im.width//2, b[1] - (182 if im.width==256 else 134)))


def dot(p, c, r=0, h=None):
    x, y = p
    h = h if h != None else r
    d.ellipse((x - r, y - h, x + r, y + h), c) if r or h else d.point(p, c)


def line(c, *p, w=1):
    d.line(p, c, w, joint="curve")


def poly(c, *p):
    d.polygon(p, c)


def add(p, x, y):
    return round(p[0] + x), round(p[1] + y)


def mix(a, b, t):
    return round(a[0] + (b[0] - a[0]) * t), round(a[1] + (b[1] - a[1]) * t)


def pin(p, r, palette):
    x, y = p
    for i in range(r):
        poly(
            palette[min(i, 6)],
            (x - r + i, y),
            (x, y - r + i),
            (x + r - i, y),
            (x, y + r - i),
        )
    dot(p, palette[6])


def rod(p, q, r, t, m, bright=0):
    # Light-faceted tapered cross sections with a cold edge opposite the sun.
    u = q[0] - p[0]
    v = q[1] - p[1]
    l = max(hypot(u, v), 1)
    a, b = -v / l, u / l
    if a + 0.42 * b > 0:
        a, b = -a, -b

    def at(pt, w):
        return add(pt, a * w, b * w)

    poly(m[0], at(p, r), at(q, t), at(q, -t), at(p, -r))
    for f, g, k in [
        (-0.86, 0.8, 1),
        (-0.48, 0.76, 2),
        (0.08, 0.72, 3),
        (0.45, 0.72, 4),
        (0.59, 0.68, 5),
    ]:
        poly(
            m[max(1, min(6, k + bright))],
            at(p, r * f),
            at(q, t * f),
            at(q, t * g),
            at(p, r * g),
        )
    if r > 3:
        line(m[3], at(p, -r * 0.84), at(q, -t * 0.84))


def joint(p, r, h, m, n=0):
    x, y = p
    for a, b, k in [
        (1, 1, 0),
        (0.84, 0.9, 1),
        (0.72, 0.79, 2),
        (0.6, 0.64, 3),
        (0.47, 0.44, 4),
        (0.28, 0.21, 5),
    ]:
        u = round(x - (1 - a) * r * 0.47)
        v = round(y - (1 - b) * h * 0.62)
        dot((u, v), m[min(6, max(0, k + n)) if k else 0], round(r * a), round(h * b))
    if r >= 4:
        line(
            m[6 + n if n < 0 else 6],
            add(p, -r * 0.61, -h * 0.5),
            add(p, -r * 0.1, -h * 0.72),
        )


def horn(pts, r, m):
    for i in range(len(pts) - 1):
        rod(
            pts[i],
            pts[i + 1],
            r * (1 - i / (len(pts) - 1)),
            r * (1 - (i + 1) / (len(pts) - 1)),
            m,
        )


def proj(x, y, z):
    return round(im.width//2 + x*C + y*S), round((182 if im.width==256 else 134) + .5*(y*C-x*S) - z)


VIEWS = 16
# Frames 0, 3, 6, 8 (contact), 11, 15, 20 and 24. Torso rotation and
# lean lead a pair of wrist targets in local right, forward and up axes.
# The arm solver below limits reach and finds the elbow in three dimensions.
REST = (0, 0, 17, 7, 45, -17, 7, 45)
BEATS = (0, 3, 6, 8, 11, 15, 20, 24)
ACTIONS = {
    "cut": [REST,
        (-.56,-4, 25,-10,71, -9,21,59),
        (-.12, 4, 28, 12,75,-18,14,62),
        ( .47,10,  7, 39,59,-23,-7,54),
        ( .90,12,-16, 29,45,-19,-22,53),
        ( .57, 6,-10, 18,41,-21,-13,46),
        ( .21, 1, 10, 14,40,-18, 3,43), REST],
    "return": [REST,
        ( .72,-3, -9, 18,43,-17,-15,56),
        ( .56, 4, -5, 33,47,-21,-13,51),
        ( .28, 9,  9, 39,60,-23,-10,48),
        (-.52, 5, 34, 15,79,-10, 21,59),
        (-.61, 0, 31, -8,77, -8, 22,58),
        (-.13,-2, 24,  0,54,-15, 15,50), REST],
    "drive": [REST,
        (-.68,-7, 17,-17,56, -5,25,66),
        (-.06, 3, 13,  6,61,-13,18,62),
        ( .68,13,  5, 47,57,-25,-14,49),
        ( .72,15,  4, 48,55,-22,-22,53),
        ( .34, 8, 10, 25,53,-22, -9,48),
        (-.16,-1, 21,  1,55,-11, 15,57), REST],
    "sweep": [REST,
        (-.85,-5, 20,-20,61, -4,22,58),
        (-.21, 1, 37,  7,65,-13,17,56),
        ( .58, 9, 10, 41,56,-23, -8,48),
        (1.03,11,-18, 28,52,-19,-23,56),
        ( .84, 6,-16, 15,58,-16,-22,54),
        ( .31, 1,  5, 19,48,-19, -2,47), REST],
    "hew": [REST,
        (-.50,-6, 17, -8,87, -7,11,76),
        ( .04, 2, 15, 17,89, -4,17,79),
        ( .49,11,  7, 40,57, -1,27,56),
        ( .72,15,  0, 33,39, -8,20,45),
        ( .45,11,  1, 25,38,-15,12,44),
        (-.09, 1, 20, 12,46,-18, 5,45), REST],
    "cast": [REST,
        (-.73,-5, 25,-11,76, -6,21,58),
        (-.14, 1, 24, 10,83,-12,21,65),
        ( .45, 8,  7, 39,63,-21,-10,49),
        ( .63, 7, -2, 34,57,-23,-15,47),
        ( .13, 1,  9, 24,66,-16, 9,53),
        (-.25,-3, 23,  3,63,-10,15,59), REST],
    "draw": [REST,
        ( .22, 1, 12, 25,62, -3,19,62),
        ( .79,-1,  5, 36,71, -4, 0,71),
        ( .97, 0,  3, 41,70, -5, -8,70),
        ( .99,-3,  4, 37,72,-12,-21,74),
        ( .75,-1,  9, 32,65,-18,-17,62),
        ( .19, 1, 16, 17,51,-19,  0,51), REST],
}


def action_pose(clip, frame):
    keys = ACTIONS[clip]
    i = next(i for i in range(len(BEATS)-1) if frame <= BEATS[i+1])
    u = (frame-BEATS[i]) / (BEATS[i+1]-BEATS[i])
    a, b = keys[i], keys[i+1]
    prev, after = keys[max(0, i-1)], keys[min(len(keys)-1, i+2)]
    return [x + .5*u*((y-p) + u*(2*p-5*x+4*y-q + u*(3*(x-y)+q-p)))
            for p,x,y,q in zip(prev,a,b,after)]


def attack_arm(side):
    global wrist_depth
    # Match the shoulder in torso(). Bend out and down, including when
    # the projected hand passes directly in front of the shoulder.
    root = (side*13*cos(twist), side*13*sin(twist)+lean*.8, 70)
    target = action[2:5] if side==1 else action[5:8]
    axis = [x-y for x,y in zip(target,root)]
    length = max(.01,hypot(*axis))
    axis = [x/length for x in axis]
    reach = min(31.,length)
    hand = [x+a*reach for x,a in zip(root,axis)]
    pole = (side*.72, -.56, -1.)
    parallel = sum(x*y for x,y in zip(pole,axis))
    bend = [x-parallel*y for x,y in zip(pole,axis)]
    radius = (15.6**2-(reach*.5)**2)**.5 / max(.05,hypot(*bend))
    mid = [(x+y)*.5+r*radius for x,y,r in zip(root,hand,bend)]
    if side==1:
        wrist_depth = round(hand[1]*C-hand[0]*S, 2)
    return proj(*mid), proj(*hand)


CLIPS = {"idle":32, "walk":16, "jog":16, "run":20, **dict.fromkeys(ACTIONS,25)}
MOB_CLIPS = {"run": 24, "idle": 16, "strike": 25, "recoil": 9}


def pose(view, clip, f, count, mob=False):
    global action, billow
    global \
        S, \
        C, \
        stride, \
        lift, \
        bob, \
        drift, \
        slash, \
        run, \
        attack, \
        lean, \
        phase, \
        twist, \
        mode, \
        extension, \
        wind, \
        follow, \
        effort
    C, S = round(cos(view * pi / 8), 8), round(sin(view * pi / 8), 8)
    mode = clip
    run = clip in ("walk", "jog", "run")
    attack = not run and clip != "idle"
    phase = f * 2 * pi / count
    stride = sin(phase) * (0.50 if clip == "walk" else 1.0) if run else 0
    lift = cos(phase) if run else 0
    t = f / (count - 1)
    wind = extension = follow = 0.0
    if attack:
        # Draw the shoulder back, drive through the wrist, then let the
        # counterbalancing arm trail the hips on the way back.
        def ease(a, b):
            u = max(0, min(1, (t - a) / (b - a)))
            return u * u * (3 - 2 * u)

        wind = ease(0, 0.16) * (1 - ease(0.16, 0.33))
        extension = ease(0.135, 1 / 3) * (1 - ease(0.39, 0.84))
        follow = ease(0.32, 0.54) * (1 - ease(0.55, 1.0))
    slash = extension - 0.56 * wind + 0.22 * follow
    twist = 0.18 * stride + (0.52 if clip != "return" else -0.52) * (
        wind - 0.47 * extension - follow
    )
    if mode in ("drive", "cast", "draw"):
        twist = -0.33 * slash
    lean = (3 if clip == "walk" else 8 if run else 0) + slash * (
        12 if clip == "drive" else 8
    )
    # The hero's weight transfer and bounce are applied to all layers together
    # at runtime. The baked foot poses are for monsters and inventory portraits.
    bob = (
        0
        if run
        else (sin(phase) * 0.9 if not attack else -2 * wind - 3 * extension - follow)
    )
    billow = 0.
    if attack and not mob:
        action = action_pose(clip, f)
        twist, lean = action[:2]
        bob = 0  # The hip solver supplies compression at runtime.
        # The hem and plume lag the shoulders, then settle past center.
        billow = action_pose(clip, max(0, f-4))[0] - twist
        phase = t*2*pi
    if run and not mob:
        # The shoulder on the leading leg travels back as the pelvis turns.
        effort = {"walk": 0., "jog": .5, "run": 1.}[mode]
        stride = sin(phase + .23 * effort) * (.5 + .5 * effort)
        twist = -0.24 * stride
        lean = 3 + 4 * effort + 0.7 * sin(2 * phase)
    if not mob and clip == "idle":
        bob = 0  # Breath is continuous in the renderer.
    if mob:
        # A committed strike peaks at frame 15. The recovery returns both
        # hands to their idle positions without replaying the windup.
        if run:
            bob = 1.85 * cos(phase * 2) - 1.1
            twist = -.23 * stride
            lean = 5 + cos(phase * 2)
        elif clip == "strike":
            wind = ease(0, .39) * (1 - ease(.4, .59))
            extension = ease(.4, .625) * (1 - ease(.64, .93))
            follow = ease(.59, .77) * (1 - ease(.77, 1))
            twist = .61*wind - .33*extension - .45*follow
            slash = extension - .75*wind + .35*follow
            lean = 9*slash
            bob = -5*wind - 2*extension - 5*follow
        elif clip == "recoil":
            wind = 0
            follow = 0
            extension = 0
            slash = -sin(pi * (.25 + .75*t)) * (1-t)**.5
            twist = .45 * slash
            lean = 15 * slash
            bob = 4 * slash
        else:
            twist = .045*sin(phase)
            lean = .85*sin(phase)
    drift = sin(phase) * 2 + 4 + follow * 3 + billow*4


def torso(x, y, z, wrist=False):
    global wrist_depth
    a = twist * max(0, min(1, (z - 43) / 24))
    x, y = x * cos(a) - y * sin(a), x * sin(a) + y * cos(a) + lean * (z - 42) / 35
    if wrist:
        wrist_depth = round(y * C - x * S, 2)
    return proj(x, y, z + bob)


def boot(ankle, m):
    # Heel, instep, ball and toe in local floor coordinates. The sole
    # sits flat at z=0. Stack foreshortened plates over the leather welt.
    def at(x, y, z):
        return add(ankle, C * x + S * y, 6 + 0.5 * (C * y - S * x) - z)

    sections = [(-4, 3), (-2, 4), (5, 4), (9, 3), (10, 2)]

    def slab(profile, z, color):
        poly(
            color,
            *(
                at(side * w, y, z)
                for side in (-1, 1)
                for y, w in (profile if side == 1 else reversed(profile))
            ),
        )

    slab(sections, 0, ink)
    slab(sections, 1, hide[2])
    slab(sections, 2, ink)
    slab(sections, 3, m[2])
    # Draw the heel last in rear views. Keep the pointed ridge on the
    # front of each plate, even when the light catches the opposite edge.
    plates = [(-1, 7, 4), (2, 6, 4), (5, 5, 4), (8, 4, 3)]
    for y, h, w in plates if C >= 0 else reversed(plates):
        q = at(0, y, h)
        a, b = at(-w, y, h - 2), at(w, y, h - 2)
        r = at(0, y + 2, h - 1)
        poly(m[1], a, q, b, at(0, y + 3, 3))
        line(ink, a, r, b, w=2)
        line(m[4], a, q, b)
        line(m[3], a, r, b)
        dot(add(q, -1, 0), m[5])
    if C < 0:
        line(m[3], at(-3, -3, 4), at(3, -3, 4))


def thigh_plate(hip, knee):
    rod(hip, knee, 7, 5, iron)
    q = add(mix(hip, knee, .54), S * 3, 0)
    line(iron[4], add(q, -2, -4), add(q, 0, 3), add(q, 2, -3))
    line(hide[2], add(q, -4 - 2*S, C*2), add(q, 3 - 2*S, -C*2), w=2)
    dot(add(q, S, C), gold[4])


def greave(knee, ankle, m):
    calf = mix(knee, ankle, 0.32)
    rod(knee, calf, 5, 5, m)
    rod(calf, ankle, 5, 4, m)
    ridge = 3.6 * S
    line(m[5 if C > 0 else 3], add(calf, ridge, -2), add(ankle, ridge * .7, -4))
    if m == blue:
        horn([add(calf, 0, 2), add(calf, -S * 8, -8 + 4*C)], 3, silver)
    for t, w in [(0.29, 5), (0.85, 4)]:
        q = mix(knee, ankle, t)
        line(ink, add(q, -w, 0), add(q, 0, 1), add(q, w, 0), w=3)
        line(gold[3], add(q, 1 - w, 0), add(q, 0, 1), add(q, w - 1, 0))
        dot(add(q, -3*C, S*2), gold[5])


def kneecap(p, m):
    joint(p, 5, 5, m, -1)
    if C < -0.5:
        line(m[1], add(p, -4, -S*2), add(p, 4, S*2), w=2)
        dot(add(p, 4*S, C), gold[4], 1)
        return
    q = add(p, 3.5 * S, -2*C)
    top = add(q, 0, -5 if m == iron else -7)
    a, b = add(q, -4, 0), add(q, 4, 0)
    tip = add(q, 0, 4)
    poly(m[1], a, top, b, tip)
    poly(m[4], a, top, tip)
    poly(m[3], q, top, b, tip)
    line(m[5], a, top, q)
    line(gold[4], a, tip, b)
    dot(add(q, -1, -1), m[6])
    dot(add(p, S*4, C*4), gold[5])


def legs(kind, foe=False):
    m = [iron, silver, gold, blue][kind] if not foe else hide
    for s in [1, -1] if S > 0 else [-1, 1]:
        # Enemy stance travels linearly against the body's displacement.
        # The toe clears the ground only on the recovery half of the step.
        t = (phase / (2 * pi) + (0.25 if s == 1 else 0.75)) % 1.0
        step = (
            (2 * (2 * t) ** 2 * (3 - 4 * t) - 1 if t < 0.5 else 3 - 4 * t) if run else 0
        )
        rise = max(0, lift * s) ** 1.4 * 10
        hip = proj(s * 5, 0, 45 + bob)
        knee = proj(s * 7, 4 + step * 12 + rise * 0.76, 25 + rise * 0.42 + bob)
        u = s * (6 if run else 10)
        v = step * 14 + s * (2 if run else 4 + max(0, slash) * 4) - rise * 0.5
        ank = proj(u, v, 6 + rise)
        toe = proj(u + s * 2, v + 7, 2 + rise)
        if not foe:
            thigh_plate(hip, knee)
            greave(knee, ank, m)
            boot(ank, m)
            kneecap(knee, m)
            continue
        rod(hip, knee, 6, 4, hide)
        rod(knee, ank, 5, 3, m)
        rod(ank, toe, 4, 3, m)
        joint(toe, 3, 2, m)
        for t in [0.14, 0.27, 0.73, 0.85]:
            q = mix(knee, ank, t)
            line(ink, add(q, -3, 0), add(q, 3, 0))
            line(hide[4], add(q, -3, -1), add(q, 1, 0))
        joint(knee, 5, 4, m)


def mantle(kind):
    m = [blood, blue, wine, green, iron][kind]

    stream = (5 + 8 * effort if run else 0) + 11 * follow + 3*abs(billow)

    def pt(i, j):
        wave = sin(i * 1.5 + phase - j * 3.5)
        # Anchor the collar to the moving shoulders, and let the hem trail
        # along the local backward axis. Project both edges through the same
        # basis so the cloth never turns inside out at a rear diagonal.
        width = 10 + j * (14 if kind != 2 else 16)
        hem = [7*abs(i), 9*i*i, 9*abs(sin(i*pi*2)), 10*abs(cos(i*pi*3)), 15*(1-abs(i))][kind]
        x = i * width - j*j*(3 + drift + stride*3) + wave*j*3
        x += 10*j*j*billow
        y = -6 - j*(23 + stream) - j*j*(6-15*i*i) + wave*3*j
        z = 72 - j*(61-stream) + j*j*(hem + wave*5 + 3*abs(sin(i*14)))
        return torso(x, y, z) if z >= 42 else proj(x, y, z + bob)

    # Adjacent panels share edges. Project the cloth grid only once.
    cloth = [[pt(i/12-1, j/6) for j in range(7)] for i in range(25)]
    for idx in range(24):
        for k in range(6):
            t = k / 6
            a, b, c, e = (
                cloth[idx][k], cloth[idx+1][k],
                cloth[idx+1][k+1], cloth[idx][k+1],
            )
            col = int(2.6 + sin(idx * 1.17 + t * 1.2 + stride * 0.3) * 1.12 - 0.68 * t)
            poly(m[max(1, col)], a, b, c, e)
            if idx in [1, 22]:
                line(gold[3], a, e)
            if k == 5:
                line(gold[3], mix(a, e, 0.68), mix(b, c, 0.68))
                line(m[0], e, c)
                if idx % 3 == 0:
                    poly(m[2], e, add(e, -2, idx % 7), c)
    if C < -.15:
        q = pt(0, .39)
        trim = [gold, silver, wine, gold, silver][kind]
        for side in (-1, 1):
            wing = pt(.39*side, .31)
            line(trim[2], wing, q, pt(0, .74), w=3)
            line(trim[5], wing, q, pt(0, .74))
            if kind in (1, 3):
                for j in range(3):
                    line(trim[4], pt(0, .43+j*.08), pt(.24*side, .36+j*.08))
        pin(q, 6, trim)
        pin(q, 3, [blood, blue, silver, green, wine][kind])


def arm(s, m, kind):
    global free_hand
    shoulder = torso(s * 13, 0, 70)
    if run:
        # The elbow leads and the forearm follows. Keep a little more flex
        # in the carrying arm so the wrist doesn't swing through the breastplate.
        # Bring the elbows back and fold the forearms as the stride opens.
        # The hands peak just before landing, then drive through on push-off.
        upper = -.16 - .24 * effort - s * (.31 + .34 * effort) * sin(phase - .1 + .34 * effort)
        flex = .66 if s == 1 else .48
        # The loaded wrist trails the elbow, then lifts at the end of the swing.
        lag = .59 if s == 1 else .36
        lower = flex + (1.13 - flex) * effort - s * (.39 + .23 * effort) * sin(phase - lag + .34 * effort)
        y = lean * .8 - s * 2.6 * stride + 14 * sin(upper)
        z = 70 - 14 * cos(upper)
        elbow = torso(s * 16, y, z)
        hand = torso(s * 18, y + 14 * sin(lower), z - 14 * cos(lower), wrist=s == 1)
    else:
        elbow = torso(s * 16, 1, 56)
        hand = torso(s * 17, 7, 45, wrist=s == 1)
    if attack:
        elbow, hand = attack_arm(s)
    rod(shoulder, elbow, 5, 4, iron)
    joint(elbow, 4, 4, m)
    rod(elbow, hand, 5, 3, m)
    for t in [0.18, 0.29, 0.72]:
        q = mix(elbow, hand, t)
        line(gold[3], add(q, -3, 0), add(q, 3, 1))
    joint(hand, 4, 4, hide)
    for j in range(3):
        line(m[4], add(hand, -3, j - 2), add(hand, 0, j - 1))
    for i in [2, 1, 0]:
        q = add(shoulder, s * i * C, i * 3 - S*s*i)
        joint(q, 8 + min(2, kind) - i, 6, m)
        line(gold[4], add(q, -6, 1), add(q, -1, 4), add(q, 6, 2))
        dot(add(q, -5, 0), gold[6])
    if kind in (2, 4):
        for i in range(2):
            horn(
                [
                    add(shoulder, s * C * (3 + i * 3), -2),
                    add(shoulder, s * C * (9 + i * 4) - S * 6, -13 + i * 3 - s*S*3),
                ],
                3,
                gold if kind == 2 else silver,
            )
    if kind == 3:
        for i in range(3):
            horn([shoulder, add(shoulder, -S*10 + C*s*11, -9+i*5)], 3, blood)
    pin(add(shoulder, -2, 0), 3, gold)
    if s == -1:
        free_hand = (hand[0] - 80, hand[1] - 134)
    return hand


def body(kind):
    m = [iron, silver, green, blood, wine][kind]
    behind = 1 if S*cos(twist)-C*sin(twist) > .05 else -1
    wrist = arm(behind, m, kind)
    # overlapping lames, tabard, harness and belt
    for s in [-1, 1]:
        rod(torso(s * 6, 0, 46), torso(s * 10, 3, 31), 6, 7, m)
        for i in range(4):
            p = torso(s * (7 + i), 5, 44 - i * 3)
            line(gold[3], add(p, -4, 0), add(p, 1, 2), add(p, 5, 0))
    if C > 0:
        rod(torso(0, 7, 48), torso(-drift, 9, 25), 4, 5, blood)
    rod(torso(0, 0, 46), torso(0, 0, 69), 10, 14, m)
    for i in range(5):
        q = torso(0, 0, 48 + i * 3)
        line(ink, add(q, -9, -1), add(q, 0, 2), add(q, 9, -1), w=2)
        line(m[4], add(q, -9, -1), add(q, 0, 2), add(q, 7, 0))
    joint(torso(0, 0, 66), 13, 10, m)
    for s in [-1, 1]:
        q = torso(0, 8, 66)
        line(gold[2], q, torso(s * 10, 5, 72), w=3)
        line(gold[5], q, torso(s * 10, 5, 72))
        line(gold[4], torso(0, 8, 61), torso(s * 10, 5, 66))
    if kind in (3, 4):
        for side in (-1, 1):
            for j in range(3):
                line(gold[4] if kind == 3 else silver[5], torso(side*(9-j), 7, 66-j*3),
                     torso(0, 9, 60-j*3), w=2)
    pin(torso(0, 9, 66), 4, gold)
    if kind in (3, 4):
        pin(torso(0, 9, 66), 3, blue if kind == 3 else wine)
    for i in range(2):
        p = torso(0, 0, 44 + i * 4)
        line(hide[1], add(p, -11, 0), add(p, 10, 1), w=4)
        line(hide[4], add(p, -10, -1), add(p, 8, 0))
        for j in range(-9, 9, 4):
            dot(add(p, j, 0), gold[5])
    pin(torso(0, 6, 46), 4, gold)
    near = arm(-behind, m, kind)
    for i in range(3):
        q = torso(0, 0, 75 - i * 2)
        line(blood[2 + i], add(q, -10, -1), add(q, 0, 2), add(q, 9, -1), w=2)
    return wrist if behind == 1 else near


def helm(kind):
    m = [silver, iron, gold, wine][kind]
    p = torso(0, 1, 84)
    # The crest follows the rear of the helm in all sixteen views.
    if kind != 2:
        for i in range(6):
            plume = [blood, blue, gold, wine][kind]
            line(plume[1+i%4], torso(0, -2, 90), torso(0, -6, 98+i*.6),
                 torso(-2, -14, 100+i*.6), torso(-4, -20, 96+i-stride*3),
                 torso(-5-drift, -25-stride*3, 86+i*2-stride*5+8*run), w=2)
    joint(p, 7, 9, m)
    for s in [-1, 1]:
        a = torso(s * 6, 0, 84)
        if kind == 1:
            for j in range(3):
                horn([a, torso(s*10, -5, 90-j*2), torso(s*(13-j), -12, 100-j*5)], 3, silver)
        elif kind == 2:
            for j in range(2):
                horn([a, torso(s*(9+j*3), -1, 88), torso(s*(7+j*6), -3, 98-j*3)], 3, gold)
            pin(torso(0, 6, 90), 3, blood)
        else:
            horn([a, torso(s*10, -2, 89), torso(s*(12 if not kind else 8), -5, 95+kind*3)],
                 2 if not kind else 4, gold if not kind else wine)
    if C >= -0.1:
        u = add(p, S * 5, 1)
        l = add(p, -6 + max(S, 0) * 5, 0)
        r = add(p, 6 + min(S, 0) * 5, 0)
        poly(m[1], l, r, add(u, 0, 8))
        line(ink, l, add(u, 0, 1), r, w=3)
        line(gold[5], add(l, 0, -2), add(u, 0, -1), add(r, 0, -2))
        line(gold[4], add(u, 0, -7), add(u, 0, 7))
        for i in [-1, 1]:
            dot(add(u, i * 2, 1), blue[6])
            line(m[4], add(u, i * 4, 2), add(u, i, 6))
    if C > -0.1:
        pin(add(p, S * 4, -4), 3, gold)
    else:
        line(gold[3], add(p, -6, 2), add(p, 0, 4), add(p, 6, 2))
        line(m[4], add(p, 0, -6), add(p, 0, 3))


def foil(k):
    # All handles share the pixel (80,100).
    x = 80
    if k == 5:
        line(bone[5], (73, 51), (73, 145))
        for s in [-1, 1]:
            horn(
                [(92, 99), (89, 99 + s * 21), (77, 99 + s * 32), (73, 99 + s * 48)],
                5,
                gold,
            )
            horn([(90, 99 + s * 7), (95, 99 + s * 18), (83, 99 + s * 30)], 3, iron)
        pin((92, 99), 5, blue)
        return
    line(ink, (x, 33), (x, 138 if k in [2, 4] else 113), w=5)
    line(hide[4], (x - 1, 33), (x - 1, 137 if k in [2, 4] else 112))
    for i in range(89, 111, 3):
        line(gold[3], (79, i), (81, i + 1))
    pin((80, 112), 4, gold)
    if k < 3:
        h = [88, 88, 50][k]
        b = [4, 6, 5][k]
        tip = [27, 22, 12][k]
        poly(
            ink,
            (80, tip),
            (81 + b, tip + 14),
            (80 + b, h),
            (80, h + 3),
            (80 - b, h),
            (79 - b, tip + 14),
        )
        for s in [-1, 1]:
            poly(
                silver[5 if s == -1 else 2],
                (80, tip + 2),
                (80 + b * s, tip + 14),
                (80 + s * (b - 1), h),
                (80, h + 1),
            )
            line(
                silver[6], (80, tip + 2), (80 + b * s, tip + 14), (80 + s * (b - 1), h)
            )
            horn([(80, h), (80 + s * 10, h - 1), (80 + s * 15, h - 7)], 4, gold)
        line(blue[5] if k else gold[4], (80, tip + 12), (80, h - 2))
        if k == 1:
            for j in range(4):
                pin((80, 48 + j * 8), 3, blue)
        pin((80, h), 6, gold)
        pin((80, h), 3, blue)
    elif k == 3:
        horn([(80, 48), (80, 23)], 5, iron)
        for s in [-1, 1]:
            poly(
                iron[1],
                (80, 41),
                (80 + s * 18, 32),
                (80 + s * 23, 49),
                (80 + s * 18, 70),
                (80 + s * 11, 58),
                (80, 54),
            )
            line(
                silver[5], (80 + s * 18, 33), (80 + s * 22, 49), (80 + s * 18, 68), w=3
            )
            line(gold[4], (80, 46), (80 + s * 14, 40), (80 + s * 14, 55), (80, 52))
        pin((80, 49), 7, gold)
    else:
        for s in [-1, 1]:
            horn([(80, 55), (80 + s * 11, 36), (80 + s * 7, 17)], 5, gold)
        pin((80, 35), 10, wine)
        pin((80, 35), 5, silver)


def held_weapon(k, view):
    """Project the equipped item around the wrist, including its narrow edge."""
    theta = view * pi / 8
    forward, depth = sin(theta), cos(theta)
    pivot = (80, 100)
    relic = k >= 6
    k %= 6
    if k == 5:
        # The limbs stay upright as the bow turns edge-on. Store both tips
        # for the live string, which moves independently during the draw.
        tips = []
        for side in (-1, 1):
            def limb(reach, h):
                return add(pivot, -forward * reach + depth * side * h * .14,
                           side * h - depth * reach * .5)
            tip = limb(18, 45)
            tips.append([tip[0] - 80, tip[1] - 100])
            horn([pivot, limb(2, 19), limb(14, 34), tip], 5, gold)
            horn([limb(3, 10), limb(-4, 20), limb(10, 31)], 3, silver)
            line(gold[5], limb(-2, 9), limb(0, 18), limb(12, 34))
            if relic:
                for j in range(3):
                    horn([limb(3, 9+j*5), limb(-9, 15+j*6), limb(-12, 27+j*7)], 3, silver)
                pin(limb(0, 20), 5, gold)
                pin(limb(0, 20), 3, blood)
                horn([limb(14, 33), limb(6, 43), tip], 3, blood)
            else:
                pin(limb(3, 21), 3, blue)
            dot(tip, gold[6], 1)
        pin(pivot, 5, blood if relic else blue)
        return [0, tips, 0]

    # Different carrying angles for short, long and top-heavy silhouettes.
    # Carry the tip outside the shoulder silhouette in rear three-quarter views.
    yaw = theta + [.97, .98, .93, 1., .99][k]
    side, away = sin(yaw), cos(yaw)
    side *= 1 + .85 * away**4
    elevation = [.63, .67, .42, .78, 1.24][k]
    angle = atan2(side, elevation - away * .32)
    reach = 1 - (.34 if away > 0 else .18) * away**2
    width = .6 + .4 * abs(side)

    def at(x, h):
        return add(pivot, x * cos(angle) + h * reach * sin(angle),
                   x * sin(angle) - h * reach * cos(angle))

    tail = -36 if k in (2, 4) else -13
    base = [13, 14, 50, 51, 60][k]
    rod(at(0, tail), at(0, base + 3), 3, 3, hide)
    line(gold[4], at(-1, tail), at(-1, base))
    for h in range(-9, 11, 3):
        line(gold[3], at(-2, h), at(2, h + 1))
    pin(at(0, tail), 4, gold)
    if relic:
        # Each relic has a different profile in addition to its own inlay.
        if k == 0:  # Nightglass, a split obsidian crescent
            for sign in (-1, 1):
                w = sign*width
                horn([at(0, 11), at(16*w, 12), at(13*w, 25)], 4, wine)
                horn([at(0, 13), at(7*w, 33), at(8*w, 58), at(0, 73)], 5, iron)
                line(wine[5], at(3*w, 17), at(9*w, 46), at(0, 72))
            for h in (15, 29, 42, 55):
                pin(at(0, h), 4 if h == 15 else 2, blood)
        elif k == 1:  # Emberfang, a saw-tooth blade with a molten fuller
            for sign in (-1, 1):
                w = sign*width
                poly(iron[2], at(0, 10), at(8*w, 22), at(7*w, 61), at(0, 77))
                for h in range(19, 62, 10):
                    horn([at(4*w, h), at(11*w, h+1), at(6*w, h+12)], 3, blood)
                horn([at(0, 13), at(14*w, 18), at(18*w, 10)], 5, gold)
                line(gold[5], at(2*w, 16), at(4*w, 49), at(0, 74))
            line(blood[5], at(0, 17), at(0, 68), w=3)
            pin(at(0, 15), 6, blood)
        elif k == 2:  # Stormspire, forked lightning
            line(blue[5], at(0, -31), at(0, 81), w=2)
            for sign in (-1, 1):
                w = sign*width
                horn([at(0, 40), at(10*w, 51), at(13*w, 70)], 4, silver)
                horn([at(0, 48), at(5*w, 60), at(0, 84)], 4, blue)
                line(blue[6], at(0, 64), at(7*w, 54), at(11*w, 65))
            for h in (37, 45, 54):
                pin(at(0, h), 4, gold)
        elif k == 3:  # Starfall, a long hooked crescent around a suspended star
            for sign in (-1, 1):
                w = sign*width
                horn([at(0, 51), at(17*w, 53), at(21*w, 39), at(12*w, 28)], 7, wine)
                horn([at(20*w, 48), at(15*w, 64), at(7*w, 72)], 5, silver)
                line(wine[6], at(20*w, 39), at(14*w, 53), at(0, 51))
            pin(at(0, 51), 10, gold)
            pin(at(0, 51), 7, wine)
            pin(at(0, 69), 4, wine)
        else:  # Winterbloom, a crystal flower
            line(blue[4], at(0, -30), at(0, 59), w=2)
            for j in range(8):
                x, y = sin(j*pi/4)*width, cos(j*pi/4)
                horn([at(0, 62), at(x*11, 62+y*11), at(x*20, 62+y*20)], 5, blue)
                line(silver[6], at(x*8, 62+y*8), at(x*17, 62+y*17))
            pin(at(0, 62), 9, silver)
            pin(at(0, 62), 6, blue)
    elif k < 3:
        tip = [71, 74, 84][k]
        w = [4, 6, 5][k] * width
        for sign in (-1, 1):
            edge = sign * w
            face = 5 if sign * side < 0 else 2
            poly(ink, at(0, tip), at(edge + sign, tip - 14),
                 at(edge + sign, base), at(0, base - 2))
            poly(silver[face], at(0, tip - 2), at(edge, tip - 14),
                 at(edge, base), at(0, base))
            line(silver[6], at(0, tip - 2), at(edge, tip - 14), at(edge, base))
            wing = sign * (10 if k == 2 else 16) * width
            horn([at(0, base), at(wing * .68, base + sign * away * 3),
                  at(wing, base + 7 + sign * away * 5)], 4, gold)
        line(blue[5] if k else gold[4], at(0, tip - 12), at(0, base))
        if k == 1:
            for h in range(25, 55, 9):
                pin(at(0, h), 3, blue)
        pin(at(0, base), 6, gold)
        pin(at(0, base), 3, blue)
    elif k == 3:
        horn([at(0, 52), at(0, 76)], 5, iron)
        for sign in (-1, 1):
            w = sign * width
            points = [at(0, 59), at(w * 18, 68), at(w * 23, 51),
                      at(w * 18, 30), at(w * 11, 42), at(0, 46)]
            poly(iron[1], *points)
            poly(iron[4 if sign * side < 0 else 2], *points[1:5])
            line(silver[5], *points[1:4], w=3)
            line(gold[4], at(0, 54), at(w * 14, 60), at(w * 14, 45), at(0, 48))
        pin(at(0, 51), 7, gold)
        pin(at(0, 51), 4, blood)
    else:
        for sign in (-1, 1):
            horn([at(0, 45), at(sign * 12 * width, 64),
                  at(sign * 8 * width, 80 + sign * away * 3)], 5, gold)
        pin(at(0, 65), 10, wine)
        pin(at(0, 65), 5, silver)
    if k == 4:
        # Keep the actual crystal centre in grip space, after pixel rounding.
        gem = at(0, 62 if relic else 65)
        return [angle, [], round(reach * (82 if relic else 80), 3), [gem[0]-80, gem[1]-100]]
    return [angle, [], round(reach * ([73, 77, 84, 72, 82] if relic else [71, 74, 84, 76, 80])[k], 3)]


def skull(p, m, s=1):
    joint(p, 7 * s, 8 * s, m)
    if C < -0.1:
        return
    q = add(p, S * 5 * s, 2 * s)
    for k in [-1, 1]:
        if k * S < -0.91:
            continue
        eye = add(q, k * 3 * s, -s)
        dot(eye, ink, 3 * s, 2 * s)
        line(blood[5], eye, add(eye, k * 2, -1), w=s)
        dot(eye, gold[6])
        line(m[5], add(q, k * s, 0), add(q, k * 5 * s, -4 * s))
    line(ink, add(q, 0, s), add(q, 0, 3 * s), w=2 * s)
    for k in range(-2, 3):
        line(m[5], add(q, k * s, s * 4), add(q, k * s, 6 * s + abs(k) % 2))


def husk():
    # Sun-cursed infantry with broken mail and exposed ribs
    legs(0, True)
    h = torso(0, 9, 65)
    rod(torso(0, 0, 42), h, 8, 11, hide)
    for i in range(5):
        q = mix(torso(0, 1, 45), h, 0.15 * i + 0.1)
        line(bone[3], add(q, -8, -2), q, add(q, 7, -2))
        dot(q, blood[4], 1)
    for s in [-1, 1]:
        p = torso(s * 11, 8, 64)
        swing = -s * stride
        elbow = torso(s * (17+wind*5), 1+10*swing+19*s*slash, 48+wind*16+extension*7)
        x = s*(16+5*wind)-14*extension-13*follow
        y = 18+15*swing+s*(23*slash-3*wind)
        z = 34+wind*31+extension*13+3*abs(stride)+3*follow
        claw = torso(x, y, z)
        rod(p, elbow, 4, 3, hide)
        rod(elbow, claw, 4, 3, bone)
        joint(p, 8, 6, iron)
        line(hide[4], add(p, -6, 2), add(p, 1, 6), add(p, 6, 2))
        for j in range(3):
            q0 = mix(elbow, claw, 0.12 + j * 0.123)
            line(bone[4], add(q0, -2, 0), add(q0, 2, 1))
        if s == 1:
            def hook(h, curve=0):
                return torso(x+curve, y+h*(.38+.54*extension), z+h*(.83-.64*extension))
            u = hook(12)
            rod(hook(-9), u, 2, 2, hide)
            horn([u, hook(23, 5), hook(33), hook(36, -7)], 5, iron)
            line(silver[5], hook(14, 3), hook(23, 7), hook(33))
            pin(u, 3, blood)
        for i in range(3):
            u = add(p, s * i * 2, 0)
            horn([u, add(u, s * (5 + i * 2), -12 + i * 4)], 3, bone)
            u = add(claw, s * i * 2, 0)
            horn([u, add(u, s * 2, 6), add(u, -s * 3, 11 - i)], 2, bone)
        horn([add(h, s * 4, -3), add(h, s * 9, -10), add(h, s * 7, -18)], 4, hide)
        rod(torso(s * 4, 2, 46), torso(s * 8 - 4, 2, 23 + 5 * s), 6, 1, blood)
    head = torso(0, 16, 65)
    skull(head, bone)
    for n in range(-2, 3):
        horn([add(head, 2 * n, -4), add(head, n * 3, -12 - abs(n * 2))], 2, iron)
    if C < 0:
        for i in range(-2, 3):
            line(
                hide[1],
                add(head, 2 * i, -5),
                add(head, 4 * i, 9),
                add(head, 5 * i - 2, 16 - abs(i) * 2),
                w=2,
            )
        for j in range(6):
            pin(torso(0, -2, 65 - j * 3), 2, bone)


def wings():
    # Project each finger of the wing around a moving elbow. During a
    # dive the wings tuck back and the talons reach ahead of the chest.
    flap = sin(phase) if run else .33*sin(phase) + wind*.75 - extension
    spread = 1 - .41*extension - .12*abs(flap)
    for s in ([1,-1] if S>0 else [-1,1]):
        def wing(x, z):
            reach = x / 61
            fold = (13 + 36*extension + 12*max(0, flap))*reach**2
            return proj(s*x*spread, 8*sin(reach*pi)-fold, -z+reach*flap*27+bob)
        root = wing(3, -34)
        wrist = wing(29, -53-8*cos(phase))
        tips = [wing(x,y) for x,y in [(61,-40),(52,-24),(40,-16),(30,-10),(21,-15),(6,-23)]]
        for i in range(5):
            a = tips[i]
            b = tips[i + 1]
            mid = mix(mix(a, b, 0.5), wrist, 0.24)
            poly(blood[1], wrist, a, mid, b, root)
            poly(blood[2 + i % 2], wrist, mix(a, wrist, 0.19), mid, mix(b, wrist, 0.25))
            line(blood[4], mid, mix(wrist, b, 0.86), wrist)
        for a in tips:
            horn([wrist, mix(wrist, a, 0.68), a], 3, iron)
        horn([root, wing(16, -38 + stride * 5), wrist, add(wrist, s * 2, -9)], 5, iron)
        line(bone[4], root, wrist, tips[0])
        horn([wing(3, -26), proj(s*10, 4+extension*21, 16), proj(s*6, 11+extension*28, 8+extension*7)], 4, iron)
    joint(proj(0, 0, 33), 8, 13, iron)
    h = proj(0, 5+extension*15, 41+bob-10*extension)
    skull(h, hide)
    for i in [-1, 1]:
        horn([add(h, 4 * i, -2), add(h, i * 11, -15)], 4, bone)


def oracle():
    m = blood
    for i in range(-9, 10):
        x = i * 1.35
        p = torso(x * 0.46, 0, 55)
        q = add(
            torso(x*1.51-drift, -12*(1-(i/10)**2)-9*run, 5+abs(i)+sin(i*4+phase)*6),
            0,
            0,
        )
        a = add(q, 4 * sin(phase + i * 0.1), 0)
        poly(m[1 + i % 3], p, a, add(q, 5, -4))
        if i % 4 == 0:
            line(gold[3], p, a)
    rod(torso(0, 0, 67), torso(0, 0, 28), 12, 12, m)
    for i in range(-2, 3):
        line(
            m[2 + i % 2],
            add(torso(0, 2, 63), i * 4, 0),
            add(torso(0, 6, 14), i * 6 - drift, 0),
            w=3,
        )
    for s in [-1, 1]:
        p = torso(s * 12, 0, 63)
        x, y, z = s*(22+wind*5-12*extension), 11+21*slash+3*s*stride, 51+wind*19+extension*7
        q = torso(x,y,z)
        rod(p, q, 5, 5, bone)
        rod(p, add(q, -3, 25), 9, 2, m)
        for j in range(3):
            joint(add(p, 0, -3 * j), 7, 4, gold if j == 1 else iron)
        if s == 1:
            def staff(h, side=0):
                return torso(x+side, y+h*(.12+.58*slash), z+h*(1-.28*extension))
            rod(staff(-39), staff(30), 2, 3, gold)
            for i in [-1,1]:
                horn([staff(25), staff(33, i*8), staff(47, i*5)], 3, gold)
            gem = staff(36)
            pin(gem, 7, blood)
    for j in range(3):
        line(
            gold[3 + j],
            torso(-10, 0, 66 - j),
            torso(0, 5, 54 - 2 * j),
            torso(10, 0, 66 - j),
        )
    for j in [-1, 1]:
        p = torso(j * 12, 0, 66)
        horn([p, add(p, j * 4, -10), add(p, j * 4, -19)], 3, gold)
        for i in range(4):
            line(gold[3], add(p, j * i, -2), add(p, j * (6 + i), 12 + i))
    h = torso(0, 1, 75)
    joint(h, 11, 13, m)
    poly(m[3], add(h, -8, -5), add(h, 0, -17), add(h, 8, -4))
    if C >= -0.1:
        u = add(h, S * 6, 1)
        poly(ink, add(u, -7, 4), add(u, 0, -8), add(u, 7, 4), add(u, 0, 10))
        line(gold[4], add(u, -8, 4), add(u, 0, -9), add(u, 8, 4))
        for i in [-1, 1]:
            dot(add(u, 2 * i, 0), gold[6], 1)
    return [gem[0]-128, gem[1]-182]


def sovereign():
    legs(2)
    h = torso(0, 5, 81)
    rod(torso(0, 0, 43), torso(0, 0, 70), 13, 21, iron)
    for i in range(-4, 5):
        horn(
            [
                torso(i * 3, 5, 51),
                torso(i * 4, 6, 36),
                torso(i * 5 - drift, 3, 9 + abs(i * 5)),
            ],
            5,
            green if i % 2 else hide,
        )
    for i in range(4):
        joint(torso(0, 1, 53 + i * 4), 16 + i, 8, iron)
        line(
            gold[4],
            torso(-14, 1, 52 + i * 4),
            torso(0, 8, 48 + i * 4),
            torso(14, 1, 52 + i * 4),
        )
    for s in [-1, 1]:
        p = torso(s * 21, 0, 69)
        q = torso(s*(28+5*wind), s*(15*slash-8*stride), 48+wind*19+extension*8)
        x = s*(30+wind*4)-22*extension-26*follow
        y = 12+s*(24*slash-12*stride)
        z = 32+wind*34+extension*15+6*abs(stride)
        a = torso(x,y,z)
        rod(p, q, 9, 7, hide)
        rod(q, a, 9, 6, iron)
        joint(a, 7, 7, iron)
        for n in range(-2, 3):
            rod(add(a, n * 2, -2), add(a, n * 2 - 1, 6 - abs(n)), 2, 1, bone)
        for j in range(3):
            joint(add(p, s * j, 6 - j * 4), 13, 9, green)
            line(
                gold[4],
                add(p, -10, 5 - j * 4),
                add(p, 1, 11 - j * 4),
                add(p, 10, 7 - j * 4),
            )
            pin(add(p, 0, 6 - j * 4), 4, gold)
            horn(
                [add(p, s * 5, 1 - j * 4), add(p, s * (19 - j * 4), -7 - j * 8)],
                4,
                bone,
            )
        # Forking stag crown
        def antler(width, height):
            return torso(s*width, 5-height*.29, 81+height)
        b = antler(18,13)
        horn([antler(5,0),b,antler(24,23),antler(22,39)],5,bone)
        horn([b,antler(13,30)],3,bone)
        horn([antler(21,20),antler(35,26),antler(39,36)],3,bone)
        horn([antler(26,22),antler(30,32)],2,bone)
        if s == 1:
            def mace(h):
                arc = .18+1.24*extension+.85*follow-.64*wind
                return torso(x-.52*h*follow, y+h*sin(arc), z+h*cos(arc))
            rod(mace(-22),mace(54),4,4,gold)
            q = mace(49)
            joint(q, 11, 15, iron)
            for i in range(8):
                horn([q, add(q, 18 * cos(i * pi / 4), 24 * sin(i * pi / 4))], 5, gold)
            pin(q, 7, blood)
    pin(torso(0, 8, 64), 9, gold)
    pin(torso(0, 8, 64), 5, blood)
    skull(h, bone, 2)
    for i in range(-4, 5):
        horn(
            [add(h, i * 2, -6), add(h, i * 2, -13), add(h, i * 3, -18 - (i % 2) * 6)],
            3,
            gold,
        )
        if i % 2 == 0:
            pin(add(h, i * 2, -11), 3, blood)
    if C >= -0.1:
        u = add(h, S * 8, 6)
        for j in range(-4, 5):
            horn(
                [
                    add(u, j * 2, 0),
                    add(u, j * 2, 9),
                    add(u, j * 2 - 3, 24 - abs(j) * 4),
                ],
                3,
                bone,
            )
        for i in [-1, 1]:
            line(blood[5], add(u, i * 3, -4), add(u, i * 8, -7), w=2)
            dot(add(u, i * 4, -5), gold[6])
    else:
        rod(add(h, -4, -8), add(h, -7, 34), 7, 4, iron)


def build():
    import numpy as np

    hands = []
    for v in range(VIEWS):
        for clip, count in CLIPS.items():
            for f in range(count):
                pose(v, clip, f, count)
                for fn, n in [(legs, 4), (body, 5), (mantle, 5), (helm, 4)]:
                    for style in range(n):
                        clear()
                        if fn == legs:
                            # Only portraits, item icons and dash echoes need full leg art.
                            pose(v, "idle", 0, 8)
                            q = fn(style)
                            pose(v, clip, f, count)
                        else:
                            q = fn(style)
                        if fn == body and style == 0:
                            hands.append([q[0] - 80, q[1] - 134, wrist_depth, *free_hand])
                        pack()
    oracle_gems = []
    enemies = len(tiles)
    for fn in [husk, wings, oracle, sovereign]:
        for v in range(VIEWS):
            for clip, count in MOB_CLIPS.items():
                for f in range(count):
                    pose(v, clip, f, count, mob=True)
                    clear(large=True)
                    anchor = fn()
                    if fn == oracle and clip == "strike":
                        oracle_gems.append(anchor)
                    pack()
    weapons = len(tiles)
    for i in range(12):
        clear()
        if i < 6:
            foil(i)
        else:
            angle, tips, *_ = held_weapon(i, 2 if i != 11 else 4)
            if tips:
                line(bone[5], *[add((80, 100), *v) for v in tips])
            im.paste(im.rotate(angle * 180/pi, center=(80, 100)))
        pack()

    held = len(tiles)
    grips = []
    for k in range(12):
        for v in range(VIEWS):
            clear()
            grips.append(held_weapon(k, v))
            # Fingers wrap across the grip, with the pommel visible below.
            joint((80, 100), 4, 4, hide)
            for i in range(-2, 3, 2):
                line(iron[4], (77, 100 + i), (81, 101 + i))
            pack()

    # Continuous leg rig. All pieces have the same local origin at (80,100).
    # Vertical long bones are 21 px from pivot to pivot. Boot toes are
    # projected separately so a planted boot never rotates with the shin.
    limbs = len(tiles)
    p = (80, 100)
    q = (80, 121)
    for v in range(VIEWS):
        clear()
        pose(v, "idle", 0, 8)
        thigh_plate(p, q)
        pack()
    for m in [iron, silver, gold, blue]:
        for part in (greave, kneecap, boot):
            for v in range(VIEWS):
                clear()
                pose(v, "idle", 0, 8)
                if part == greave:
                    part(p, q, m)
                else:
                    part(p, m)
                pack()

    # Each texel stores a single palette index. Deduplicate identical pieces
    # (especially legs and helmets) without sharing their attachment offsets.
    colors = sorted({c for piece, _, _ in tiles for _, c in piece.getcolors()})
    assert colors[0] == (0, 0, 0, 0) and len(colors) <= 256
    palette = Image.new("RGBA", (256, 2))
    palette.putdata(colors)
    # Row two stores polish and the painted facet level. Metal picks up
    # the sharp core of a beam, while dyed cloth keeps a diffuse response.
    materials = {}
    for ramp, polish in [(iron, 210), (silver, 255), (gold, 243), (blue, 148),
                         (green, 66), (bone, 59), (hide, 20), (blood, 14), (wine, 18)]:
        for i, swatch in enumerate(ramp):
            materials[tuple(bytes.fromhex(swatch[1:]))] = (polish, round(255*i/6), 0, 255)
    for i, color in enumerate(colors[1:], 1):
        palette.putpixel((i, 1), materials[color[:3]])
    palette.save(art / "palette.png")
    lookup = np.zeros(1 << 24, dtype=np.uint8)
    for i, (r, g, b, a) in enumerate(colors):
        lookup[(r << 16) + (g << 8) + b] = i

    def save_page():
        ix = np.array(atlas.crop((0, 0, 4096, y + h + 1)).convert("RGB"), np.uint32)
        pixels = lookup[(ix[:, :, 0] << 16) + (ix[:, :, 1] << 8) + ix[:, :, 2]]
        Image.fromarray(pixels).save(art / f"figures{page}.png")
        print("Page", page, pixels.shape)

    atlas = Image.new("RGBA", (4096, 4096))
    boxes = [None] * len(tiles)
    seen = {}
    x = y = h = 1
    page = 0
    for i, (piece, u, v) in sorted(enumerate(tiles), key=lambda p: -p[1][0].height):
        key = (piece.size, piece.tobytes())
        if key not in seen:
            if x + piece.width + 1 > 4096:
                y += h + 2
                x = 1
                h = 0
            # The actor shader reserves 4096-square textures for RGBA glyphs.
            if y + piece.height + 1 >= 4096:
                y -= previous_h + 2
                h = previous_h
                save_page()
                page += 1
                atlas = Image.new("RGBA", (4096, 4096))
                x = y = h = 1
            atlas.paste(piece, (x, y))
            seen[key] = (x, y, page)
            x += piece.width + 2
            h = max(h, piece.height)
            previous_h = h
        left, top, index = seen[key]
        boxes[i] = [left, top, piece.width, piece.height, u, v, index]
    save_page()
    data = dict(
        boxes=boxes,
        hands=hands,
        enemies=enemies,
        oracle_gems=oracle_gems,
        weapons=weapons,
        held=held,
        grips=grips,
        limbs=limbs,
        views=VIEWS,
        hero_clips=CLIPS,
        mob_clips=MOB_CLIPS,
        pages=page + 1,
    )
    (art / "frames.json").write_text(json.dumps(data, separators=(",", ":")) + "\n")
    print(len(tiles), "parts", len(seen), "unique", len(colors), "colors")


if __name__ == "__main__":
    build()
