"""Plan-space flagstones. The bevel, the wear and the plants share the same joints."""
from random import Random

import numpy as np
from PIL import Image, ImageDraw


# Local stone, a darker replacement course, soil in the joints, shade and light moss.
STONE = {
    'strand':   ('dbcaad c7b598 c8baa6 e0cdae d3b99a c6b39a', '948475', '736353', '515933', 'a4ac52'),
    'rillhaven':('d7b78b c6a787 e2c79e c5a782 d0ad87 ddc19d', '987451', '73533e', '55632f', 'adb952'),
    'reach':    ('948771 807965 8e8063 a49579 92846d 897e6b', '6f6455', '453e34', '343d24', '8b933e'),
    'vault':    ('44495c 505467 393d50 414759 49495e 46485a', '323648', '1d202d', '1d353a', '648383'),
}


def hue(code):
    return tuple(bytes.fromhex(code))


def tone(color, gain):
    return tuple(min(255, round(v*gain)) for v in color)


def flag(draw, x, y, w, h, color, moss, damp, rng):
    """Cut corners, shallow spalls, mineral bedding and isolated deep fractures."""
    r, choice = rng.randint, rng.choice
    a, b, c, d = (r(1, 4) for _ in range(4))
    right, foot = x+w-2, y+h-2
    # The return is darker on the two faces turned from the sky.
    face = [(x, y+a), (x+a, y), (right-b, y), (right, y+b), (right, foot-c),
            (right-c, foot), (x+d, foot), (x, foot-d)]
    draw.polygon(face, color)
    draw.line(face[3:7], tone(color, .72))
    draw.line([face[-1]]+face[:3], tone(color, 1.17))
    draw.line([(x+d+1, foot-1), (right-c, foot-1)], tone(color, .89))
    # Broad patches in the grain, never a repeated stamp.
    for _ in range(r(1, 4)):
        u, v = r(x+4, right-10), r(y+3, foot-4)
        t = r(5, min(22, right-u-3))
        draw.polygon([(u,v), (u+t//2,v-2), (u+t,v+r(-2,1)), (u+t//3,v+2)],
                     tone(color, rng.uniform(.91, 1.06)))
    for _ in range(r(1, 5)):
        u, v = r(x+4, right-9), r(y+4, foot-4)
        draw.line([(u,v), (u+r(1,5),v+choice((0,0,-1)))], tone(color, choice((.81,.91,1.12))))
    for _ in range(r(0, 3)):
        u = r(x+5, right-8)
        side = choice((-1, 1))
        v = y if side==1 else foot
        p = [(u,v), (u+2,v+side*r(1,3)), (u+r(4,8),v)]
        draw.polygon(p, tone(color,.65))
        draw.line(p, tone(color,1.1 if side==-1 else .82))
    if r(0, 6)==0:
        u = r(x+10, right-10)
        v = y
        crack = [(u,v)]
        direction = choice((-1,1))
        while v<foot:
            u = min(right, max(x, u+r(-4,7)*direction))
            v = min(foot, v+r(3,8))
            crack.append((u,v))
            if u in (x,right) or (v>y+8 and r(0,3)==0): break
        draw.line([(i+1,j) for i,j in crack],tone(color,1.19))
        draw.line(crack,tone(color,.58))
    if damp and r(0,3):
        # A runner follows a joint, then crosses the bevel in little islands.
        u = r(x+4, right-10)
        for _ in range(r(4,11)):
            i, j = u+r(-6,10), foot+r(-3,3)
            radius = r(1,4)
            draw.ellipse((i-radius,j-2,i+radius,j+2),moss[0])
            draw.line([(i-radius,j),(i,j-1),(i+1,j-1)],moss[1])
            if not r(0,3): draw.line([(i,j),(i+2,j-5)],moss[1])


def surface(x, y, base, paving, region):
    """Keep slab faces coherent. Loose edge stones sink into the local soil."""
    colors, repair, grout, leaf, tip = STONE[region]
    palette = [hue(c) for c in colors.split()]
    moss = (hue(leaf), hue(tip))
    rng = Random(1073+list(STONE).index(region))
    h, w = paving.shape
    image = Image.new('RGB',(w,h),hue(grout))
    draw = ImageDraw.Draw(image)
    # Courses run across the plan, with occasional narrow rows of headers.
    j = int(y[0,0]) % 33 - 33
    while j<h:
        header = not rng.randint(0,6)
        height = rng.randint(17,21) if header else rng.randint(25,36)
        i = int(x[0,0]) % 59 - 60
        while i<w:
            width = rng.randint(25,38) if header else rng.randint(34,74)
            window = paving[max(0,j):j+height, max(0,i):i+width]
            if i+width>0 and window.size and window.max()>.035:
                cover = window.mean()
                damp = cover<.83 or rng.randrange(15)==0
                color = rng.choice(palette) if rng.randrange(15) else hue(repair)
                color = tone(color,rng.uniform(.945,1.045))
                if not header and rng.randrange(8)==0:
                    # Small squared repairs set in a bed of older slabs.
                    split = height//2
                    flag(draw,i,j,width,split,color,moss,damp,rng)
                    flag(draw,i,j+split,width,height-split,rng.choice(palette),moss,damp,rng)
                else:
                    flag(draw,i,j,width,height,color,moss,damp,rng)
            i += width
        j += height
    # Powdered stone collects in hollows. A broken vein crosses several
    # flags from the same quarry, visible mostly where the face is worn.
    quarry = np.random.default_rng(5993)
    def bed(x_step, y_step):
        noise = quarry.random((h//y_step,w//x_step),dtype=np.float32)-.5
        return np.asarray(Image.fromarray(noise).resize((w,h),Image.Resampling.BICUBIC))
    thin, wide = bed(10,3), bed(27,18)
    # Keep the peak memory bounded on the 4096-wide maps.
    stone = np.asarray(image)
    for start in range(0,h,192):
        rows = slice(start,start+192)
        vein = thin[rows]+wide[rows]
        gain = 1.+.085*vein-.06*(vein<-.51)+.038*(vein>.48)
        weight = paving[rows]
        weight = np.clip(weight+weight*(1.-weight)*vein*1.72,0.,1.)
        base[rows] += (stone[rows]*gain[...,None]-base[rows])*weight[...,None]
    return base


def verge(im, paving, land, region, dune=None):
    """Gather fallen chips, thyme and sedge into pockets along the boundary."""
    rng = Random(26061+list(STONE).index(region))
    r, pick = rng.randint, rng.choice
    draw = ImageDraw.Draw(im, 'RGBA')
    night = region=='vault'
    foliage = ('#24313e','#395054','#687d78','#94ada2') if night else (
               '#344125','#657234','#959d46','#cbbb62')
    stone = hue(STONE[region][0][:6])
    h,w = paving.shape
    # Sample the boundary at a low resolution and draw slightly across it.
    cells = paving[::4,::4]
    sites = np.argwhere((cells>.05)&(cells<.96)&land[::4,::4])
    for j,i in sites[::6 if region=="strand" else 10]:
        x,y = int(i)*4+r(-3,3), int(j)*4+r(-3,3)
        if not (16<x<w-16 and 16<y<h-16): continue
        sandy = dune is not None and dune[y,x]<.6
        if r(0,3) or sandy:
            for _ in range(r(1,4)):
                u,v = x+r(-11,11),y+r(-5,5)
                if not land[v,u]: continue
                a,b = r(2,6),r(1,3)
                draw.ellipse((u-1,v,u+a+1,v+b+1),(28,21,29,106))
                draw.polygon([(u,v+1),(u+1,v-1),(u+a-2,v-1),(u+a,v+b-1),(u+1,v+b)],
                             tone(stone, rng.uniform(.72,1.02))+(178,))
                draw.line((u,v+1,u+1,v-1,u+a-2,v-1),tone(stone,1.11)+(151,))
            if not sandy or r(0,6): continue
        if not land[y,x]: continue
        draw.ellipse((x-8,y-2,x+10,y+5),(28,24,18,65))
        for _ in range(r(5,12)):
            u, v = x+r(-9,9), y+r(-4,4)
            end = u+r(-5,6), v-r(2,9)
            draw.line([(u,v),end],foliage[0]+'bd',3)
            draw.line([(u,v-1),end],pick(foliage[1:3]),2)
            draw.point(end,foliage[3])
