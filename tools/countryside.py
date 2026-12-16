"""Small-scale painting shared by the Cider Road and the Sunmeads."""
from random import Random

import numpy as np
from PIL import ImageDraw


def cartway(soil, road, gauge, roll, patch, grit):
    # The rain-dark cut inside each wheel track catches light on its
    # raised lip. Hard ground breaks the groove into short impressions.
    lane = road < gauge + 16
    p, g, r = patch[lane], grit[lane], roll[lane]
    d = road[lane] - gauge + 5*r + 3*p + 1.6*g
    wear = np.clip(.73 + .59*r - .54*p, .22, 1)
    width = 3.8 + 2.4*p + 2*g
    depth = np.clip((width+2 - abs(d))/4, 0, 1)
    cut = (d < -1) & (d > -width)
    rim = (d > width) & (d < width+1.6)
    # A strip of stubble survives between the wheels.
    grass = np.clip((-d-gauge*.46+6*g+9*p)/6, 0, 1)*np.clip(.22+r-p*.3, 0, .66)
    color = soil[lane]
    color += (np.array([121, 127, 53], 'f') - color)*grass[:, None]
    color *= (1 + wear*(.16*rim - .22*depth - .11*cut))[:, None]
    soil[lane] = color


def flint(pen, x, y, w, wet):
    # Broken facets. In plan the lit face is at negative y and the
    # long axis runs SE, so stones read roughly horizontal on screen.
    h = max(1, w//2)
    tilt = (x+y) % (w+1)
    peak = x + w//2 - tilt
    if wet:
        shade, face, top, glint = '#0c465b4c', '#164f5667', '#61b59765', '#cbffcd86'
    else:
        shade, face, top, glint = '#502d3137', '#6944318c', '#e4bb83cb', '#fff1b7c9'
    left, right = (x-w,y-tilt), (x+w,y+tilt)
    pen.line((x-w,y-tilt+2,x+w,y+tilt+2), shade, h+2)
    pen.polygon([left,(peak,y-h-1),right,(x+h,y+h+1),(x-h,y+h)], face)
    pen.polygon([left,(peak,y-h-2),(x+h,y-h),right,(x,y)], top)
    pen.line([left,(peak,y-h-2),(x+h,y-h)], glint)


def tuft(pen, x, y, h, wind, straw):
    dark, leaf, edge = (('#5b332590','#b87d2be2','#ffda65e4') if straw else
                        ('#193a3283','#669237ce','#c4d958cf'))
    if not straw and wind < 0:
        dark, leaf, edge = '#213c337a','#578446dd','#a9ce69c5'
    pen.line((x-5,y-2,x+4,y+4), dark, 3)
    for dx, dy in [(-5, 2), (0, 0), (5, 4)]:
        a, b = x + (h+dx)//2 + wind, y - h + dy
        pen.polygon([(x-2,y),(a,b),(x+2,y+2)], dark)
        pen.line((x,y-1,a,b), leaf, 2)
        pen.line(((x+a)//2,(y+b)//2-1,a,b-1), edge)


def margins(im, edge, alpha, path, patch, harvest=False):
    """Eroded shoulders, shallows and the low sward under moving grass."""
    rng = Random(3791 if harvest else 4349)
    r = rng.randint
    width, height = im.size
    pen = ImageDraw.Draw(im, 'RGBA')
    for _ in range(43000):
        x, y = r(28,width-29), r(28,height-29)
        p, d, a = path[y,x], edge[y,x], alpha[y,x]
        if a < 255:
            # Little gravel bars under water, with short broken ripples.
            if a < 132 or patch[y,x] < -.12 or r(0,2)==0:
                continue
            for k in range(r(3,8)):
                i, j = x+r(-18,18), y+r(-11,11)
                if alpha[j,i] < 255:
                    flint(pen, i, j, r(2,8), True)
            if a > 188:
                pen.line((x-9,y-7,x,y,x+7,y+5),'#d4ffdcaa',2)
                pen.line((x+4,y,x+9,y+4),'#f5ffdeba')
        elif d > 0 and (d < 13 or p > .36):
            if d > 13 and r(0,10 if p > .78 else 1):
                continue
            for k in range(r(2,5)):
                i, j = x+r(-13,13), y+r(-9,9)
                if edge[j,i] > 0:
                    flint(pen, i, j, r(2,6) if k == 0 else r(1,3), False)
        elif d > 0 and (p > .1 or d < 40 or (not harvest and patch[y,x] > -.12)):
            wind = r(-3,4)
            for k in range(r(2,5)):
                i = x+r(-16,16)
                j = y+(i-x)//2+r(-5,5)
                if path[j,i] > .55 or edge[j,i] < 0:
                    continue
                tuft(pen, i, j, r(5,11), wind, harvest and d > 75)
                # Reeds gain a russet seed spike near the water.
                if d < 40 and k == 0:
                    pen.line((i,j,i+11,j-15),'#47562e')
                    pen.line((i+10,j-14,i+14,j-19),'#623420',3)
                    pen.line((i+10,j-15,i+13,j-19),'#f1ae49')


def blossom(pen, x, y, h, color):
    pen.line((x-h//2,y+h,x,y),'#273c29d0',2)
    pen.polygon([(x-h//2,y+h),(x+3,y+4),(x,y+4)],'#a5b749')
    if h <= 5:
        pen.line((x-1,y,x+1,y+1),'#603025d0',3)
        pen.line((x-1,y-2,x+1,y-1),color,2)
        return
    pen.line((x-2,y,x+2,y+2),'#603025d0',4)
    pen.line((x-2,y-2,x+2,y),color,3)
    pen.line((x-1,y+1,x+1,y-2),color,3)
    pen.line((x-2,y-2,x,y-3),'#fffac086')
    pen.point((x,y),'#ffbd38')


def orchard(im, edge, road, court):
    # Bands of apple petals and speedwell underneath the orchard trees.
    rng = Random(232)
    r = rng.randint
    pen = ImageDraw.Draw(im, 'RGBA')
    width, height = im.size
    for _ in range(1800):
        x, y = r(60,width-61), r(60,height-61)
        if edge[y,x] < 38 or road[y,x] < 79 or court[y,x] > .08:
            continue
        color = rng.choice(['#f8eaca','#fff2c7','#fa9f93','#afa2fa','#e87068'])
        for k in range(r(6,19)):
            i = x+r(-34,34)
            j = y+(i-x)//2+r(-12,12)
            blossom(pen, i, j, r(4,10), color)
