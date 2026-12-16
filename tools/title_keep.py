"""Stone, lead and gilt on the near face of the opening citadel."""
from math import cos, sin, tau
from random import Random

import numpy as np
from PIL import Image, ImageDraw


def embellish(image):
    # Work in the stage coordinates shared with the flags and lights in home.gd.
    stage = Image.new("RGBA", (960, 540))
    draw = ImageDraw.Draw(stage)
    rng = Random(3425)
    ink, night, slate, blue = '#171832', '#212242', '#36385a', '#555579'
    plum, clay, brass, gold = '#73465c', '#ba6455', '#ec9652', '#ffd87b'
    ivory = '#fff6b8'

    def line(color, *pts):
        draw.line(pts, fill=color)

    def shape(color, *pts):
        draw.polygon(pts, fill=color)

    def wall(color, x, y, u, v):
        draw.rectangle((x, y, u, v), fill=color)

    def arch(color, x, y, width, base):
        shape(color, (x-width, base), (x-width, y+width+2), (x-width+1, y+width-1),
              (x, y), (x+width-1, y+width-1), (x+width, y+width+2), (x+width, base))

    def pinnacle(x, tip, foot, rim):
        shape(ink, (x-2, foot), (x-1, tip+6), (x, tip), (x+2, foot))
        line(rim, (x, tip), (x-1, tip+6), (x-1, foot-2))
        line(slate, (x-2, tip+7), (x+2, tip+7))
        draw.point((x, tip-1), gold)

    def tower(x, tip, y, r, base):
        # A narrow sunlit face, a reflected violet plane and deep indigo on
        # the lee side. The projecting roof casts a diagonal across the stone.
        d = 1 if x > 605 else -1
        a, b = x-d*r, x+d*r
        edge, rim = (brass, gold) if y < 225 else (clay, brass)
        wall(night, x-r, y, x+r, base)
        shape(slate, (a, y), (x+d, y), (x+d, base), (a, base))
        shape(plum, (a, y), (a+3*d, y), (a+3*d, base), (a, base))
        line(edge, (a, y), (a, base))
        line(ink, (b-d, y), (b-d, base))
        shape(ink, (a, y), (b, y), (b, y+12), (a, y+2))
        for row in range(y+5, base-9, 17):
            for j in [-4, 0, 4]:
                u = x+j*d
                arch(ink, u, row, 1, row+7)
                light = rng.choice([blue, night, night, clay, brass, gold])
                line(light, (u, row+2), (u, row+6))
                if light in (brass, gold):
                    draw.point((u, row+6), ivory)
                    line(plum, (u+d, row+3), (u+d, row+6))
            v = row+10
            line(ink, (a-d, v), (b+d, v))
            line(blue, (a-d, v-1), (x, v-1))
            line(edge, (a-d, v-1), (a+2*d, v-1))

        # Folded metal roofs with flared eaves and a gilded ridge.
        shape(ink, (a-3*d, y), (a, y-6), (x, tip), (b, y-6), (b+3*d, y))
        shape('#33294e', (a-2*d, y-1), (x, tip), (x+2*d, y-1))
        shape('#754364', (a-2*d, y-1), (x, tip), (x-3*d, y-3))
        line(rim, (x, tip), (a, y-5), (a-3*d, y-1))
        line(plum, (x, tip+6), (x+2*d, y-3))
        line(edge, (a-3*d, y), (x, y))
        line(slate, (x+d, y), (b+3*d, y))
        for u in (x-4, x+4):
            shape(night, (u-2, y-1), (u, y-7), (u+2, y-1))
            line(blue, (u-2*d, y-2), (u, y-7))
            draw.point((u, y-3), edge)
        line(ink, (x, tip-7), (x, tip+2))
        line(brass, (x-2, tip+4), (x+1, tip+4))
        draw.point((x, tip-7), ivory)

    # Twin flying arches carry each end of the crossing. Leave the openings
    # transparent to the more distant roofs and sky.
    def flyer(x, y, length, d, rim):
        def points(*pts):
            return [(x+u*d, y+v) for u, v in pts]
        shape(night, *points((0, 0), (length, 19), (length, 32),
                             (length-4, 22), (length-10, 15), (3, 10), (0, 12)))
        line(ink, *points((0, 10), (4, 10), (length-10, 15),
                          (length-4, 22), (length, 32)))
        line(blue, *points((0, 2), (length, 21)))
        line(rim, *points((0, 0), (length, 19)))

    tower(632, 139, 155, 5, 226)
    tower(652, 139, 153, 6, 228)
    tower(642, 93, 119, 8, 201)
    for d in (-1, 1):
        pinnacle(642+d*9, 107, 123, brass if d < 0 else plum)
        shape(night, (642+d*11, 123), (642+d*8, 128), (642+d*7, 123))
        line(clay if d < 0 else slate, (642+d*11, 123), (642+d*9, 123))
        pinnacle(642+d*11, 132, 157, clay)
        flyer(641+d*9, 166, 25, d, brass)
        flyer(641+d*9, 184, 25, d, clay)
    tower(609, 178, 204, 8, 285)
    tower(678, 191, 217, 8, 293)

    # The west front, with narrow galleries below the rose.
    for d in (-1, 1):
        flyer(641+d*16, 208, 30, d, brass)
        flyer(641+d*16, 225, 30, d, clay)
    wall(night, 623, 195, 659, 293)
    wall(slate, 623, 195, 636, 270)
    shape('#272849', (620, 197), (641, 155), (662, 197))
    shape('#593951', (620, 197), (641, 155), (633, 196))
    arch(ink, 641, 176, 14, 271)
    arch(slate, 641, 181, 13, 242)
    arch(night, 641, 186, 12, 242)
    for d in (-1, 1):
        x = 641+17*d
        rim = brass if d < 0 else clay
        line(rim, (641, 155), (x+4*d, 197))
        line(plum, (641, 165), (x, 198))
        line(ink, (641, 168), (x, 201))
        wall(night, x-2, 193, x+2, 274)
        line(rim, (x-2, 193), (x-2, 251))
        line(blue, (x-1, 193), (x-1, 251))
        pinnacle(x, 169, 196, rim)
        for v in (197, 226, 242):
            line(ink, (x-3, v+1), (x+3, v+1))
            line(rim, (x-3, v), (x+1, v))
    pinnacle(641, 145, 164, gold)
    for x in range(631, 653, 5):
        arch(ink, x, 231, 2, 251)
        arch('#884451', x, 234, 1, 247)
        line(brass if x == 641 else clay, (x, 236), (x, 246))

    # Eight amber petals, turquoise leaf glass and a white-hot sunburst.
    def rose(radius, color):
        draw.ellipse((641-radius, 215-radius, 641+radius, 215+radius), fill=color)

    def ray(i, r):
        return 641+round(cos(i*tau/16)*r), 215+round(sin(i*tau/16)*r)

    rose(14, ink)
    rose(13, plum)
    rose(12, brass)
    rose(11, ink)
    for i in range(0, 16, 2):
        shape('#49abaa', ray(i+1, 6), ray(i+.6, 10), ray(i+1.4, 10))
        shape('#ff8835', ray(i, 2), ray(i-.7, 7), ray(i, 10), ray(i+.7, 7))
        line(gold, ray(i, 3), ray(i, 8))
    rose(4, '#a3383e')
    shape(ivory, *(ray(i, 6 if i%4 == 0 else 2) for i in range(0, 16, 2)))

    for spec in [(588, 222, 250, 7, 284), (699, 230, 247, 6, 286),
                 (577, 231, 256, 8, 296), (596, 205, 232, 8, 285),
                 (685, 226, 248, 8, 290), (722, 238, 266, 8, 299)]:
        tower(*spec)

    # Two terraces step down towards the lake. Corbels break the shadows
    # beneath each parapet, with light reaching only the outermost stones.
    def curtain(left, top, right, base):
        wall(night, left, top, right, base)
        wall(ink, left, top, right, top+4)
        line(clay, (left, top), (right, top))
        for x in range(left, right-2, 5):
            wall(slate, x, top-3, x+2, top)
            line(brass, (x, top-3), (x+2, top-3))
            line(slate, (x, top+1), (x, top+5))
            arch(ink, x+1, top+6, 2, base)
            if rng.randrange(3):
                line(rng.choice((plum, clay, brass)), (x+1, top+9), (x+1, top+12))

    curtain(587, 268, 689, 311)
    curtain(609, 290, 671, 322)
    for d in (-1, 1):
        flyer(638+30*d, 277, 30, d, clay)
        flyer(638+34*d, 295, 30, d, plum)
        u = 638+d*60
        wall(night, u-3, 295, u+3, 322)
        line(plum, (u-2, 295), (u-2, 322))
        line(clay, (u-3, 295), (u-3, 322))
        pinnacle(u, 277, 297, brass)
        for v in (296, 310, 321):
            line(slate, (u-4, v), (u+4, v))
            line(clay, (u-4, v), (u-1, v))
        # Battered bases carry the towers down onto the exposed rock.
        a = 639+d*28
        shape(ink, (a-7, 320), (a+7, 320), (a+11, 339), (a-11, 339))
        shape(slate, (a-7, 320), (a, 320), (a-6, 335), (a-11, 339))
        line(clay, (a-7, 320), (a-11, 339))
        line(plum, (a-9, 326), (a+8, 326))
        tower(a, 250 if d > 0 else 252, 273, 7, 321)
        # Long forked banners hang in the lee of the flanking turrets.
        shape('#861d3e', (a-3, 288), (a+3, 288), (a+3, 313),
              (a, 307), (a-3, 313))
        line('#dc4140', (a-2, 289), (a-2, 308))
        shape(brass, (a, 291), (a+2, 295), (a, 301), (a-2, 295))
        line(gold, (a, 293), (a, 297))
        line(brass, (a-4, 288), (a+4, 288))

    # Pointed portal with nested archivolts and carved voussoirs.
    arch(ink, 638, 253, 17, 322)
    arch(slate, 638, 258, 16, 320)
    arch(night, 638, 262, 15, 320)
    for x in (633, 638, 643):
        arch(ink, x, 270+abs(x-638), 2, 291)
        line(clay, (x, 274+abs(x-638)), (x, 287))
    pinnacle(638, 244, 265, brass)
    for d in (-1, 1):
        line(clay if d > 0 else brass, (638, 254), (638+16*d, 273))
        line(plum, (638, 261), (638+16*d, 280))
    tower(623, 276, 294, 6, 323)
    tower(653, 272, 294, 6, 323)
    for width, apex, color in [(12, 281, ink), (11, 285, plum), (10, 288, brass),
                               (9, 290, night), (8, 293, ink), (6, 296, '#da5633'),
                               (5, 298, '#ff9e38'), (4, 300, gold), (3, 303, ivory)]:
        arch(color, 638, apex, width, 321)
    for d in (-1, 1):
        x = 638+11*d
        line(brass, (x, 305), (x, 318))
        line(gold, (x-1, 305), (x+1, 305))
        line(clay, (x-2, 318), (x+2, 318))
        line(plum, (638, 286), (x, 298))
        for y in (307, 313, 318):
            line('#ffcd56', (638+6*d, y), (638+6*d, y+1))

    # The portal casts a broken reflection down the polished steps.
    shape(ink, (622, 322), (654, 322), (672, 353), (604, 353))
    for j in range(15):
        y = 321+2*j
        w = 9+j
        line(plum, (638-w, y), (638+w, y))
        offset = 638+rng.randint(-2, 2)
        line(clay, (offset-6, y), (offset+7, y))
        line(gold if j < 5 else brass, (offset-3, y), (offset+2, y))
    for d in (-1, 1):
        shape(night, (638+10*d, 321), (638+17*d, 321),
              (638+32*d, 353), (638+26*d, 353))
        line(clay, (638+10*d, 321), (638+26*d, 353))
        for j in range(3):
            x, y = 638+(14+5*j)*d, 325+j*10
            wall(ink, x-2, y-7, x+2, y+1)
            line(plum, (x-d, y-6), (x-d, y))
            line(clay, (x-3, y-7), (x+3, y-7))
            line(brass, (x, y-11), (x, y-8))
            draw.point((x, y-9), ivory)

    # The low causeways recede behind the city. Darker soffits turn
    # towards the viewer on the outer half of each arch.
    for x, y in ((494, 288), (786, 282)):
        for d in (-1, 1):
            def span(*pts):
                return [(x+u*d, y+v) for u, v in pts]
            shape(night, *span((0, 0), (31, 0), (31, 22), (26, 14), (16, 8),
                               (8, 14), (4, 21), (0, 26)))
            shape(ink, *span((16, 9), (24, 11), (29, 16), (30, 25), (26, 18)))
            line(plum, *span((2, 20), (7, 11), (16, 6), (27, 12), (31, 17)))
            line(clay, *span((3, 21), (8, 14), (16, 9)))
            line(ink, *span((2, 3), (30, 3)))
            line(plum, *span((2, 0), (29, 0)))
            for u in range(8, 29, 4):
                line(slate, *span((u, 1), (u, 4)))
        wall(night, x-3, y, x+3, y+49)
        line(plum, (x, y+8), (x, y+47))
        line(clay, (x+3, y+3), (x+3, y+37))
        for v in (5, 23, 40):
            wall(slate, x-4, y+v, x+4, y+v+1)
            line(clay, (x, y+v), (x+4, y+v))
        wall(night, x-4, y-5, x+4, y+3)
        line(brass, (x-4, y-5), (x+4, y-5))
        line(brass, (x, y-3), (x, y))
        pinnacle(x, y-17, y-6, brass)

    # A thin wash of reflected dawn over the high stonework. Keep the
    # atmospheric light on the painted pixels so the animated sky is intact.
    bounds = stage.getbbox()
    left, top, right, bottom = bounds
    y, x = np.ogrid[top:bottom, left:right]
    color = np.array(stage.crop(bounds))
    dawn = np.exp(-((x-605)/51)**2 - ((y-156)/60)**2)
    glow = np.exp(-((x-638)/19)**2 - ((y-314)/16)**2)
    wash = dawn[..., None]*[51, 22, 10] + glow[..., None]*[64, 21, 4]
    color[..., :3] = np.minimum(255, color[..., :3]+wash)
    panel = Image.fromarray(color)
    image.paste(panel, (300+left, 90+top), panel)
