"""Build the pixel-painted architecture and split oak canopies.

World axes are right, down and toward the viewer. The second coordinate
already includes the fixed camera pitch. Depth remains live until rendering.
Faces are wound in painter order within each prop, then sorted by the game
with actors and the rest of the scenery at their original ground anchors.
"""
from math import cos, sin, pi
from pathlib import Path
from random import Random
import struct
import numpy as np
from PIL import Image, ImageDraw
import ancients
import sanctuary as s
import wilds
from cathedral import Cathedral, INK, METAL

W = 2176
images, models = {}, {}
STONE, LEFT, RIGHT, LEAVES, SILK, BARK, UNDER, SPANDREL = range(8)


def model(name):
    global faces
    assert name not in models
    models[name] = faces = []


def material(name, im):
    assert name not in images
    images[name] = im
    return name


def capture(name, draw, rect):
    wilds.begin()
    draw()
    return material(name, s.im.crop(rect))


def quad(texture, points, shade=1., kind=STONE, uv=None, flex=0.):
    if uv is None:
        w, h = images[texture].size
        uv = [(0, 0), (w, 0), (w, h), (0, h)]
    faces.append((texture, points, uv, shade, kind, flex))


def front(tex, x, y, z, shade=1., kind=STONE, flex=0.):
    w, h = images[tex].size
    quad(tex, [(x,y,z),(x+w,y,z),(x+w,y+h,z),(x,y+h,z)], shade, kind, flex=flex)


def prism(x, top, bottom, radius, depth, side, lid, z=None, pitch=.29):
    # Ground datum lies halfway between the front and back edges. The
    # front carving is drawn separately so it can overhang the stone.
    if z is None:
        z = depth*.5
    rear = z-depth
    rise = pitch*depth
    for sign, kind, light in [(-1, LEFT, 1.07), (1, RIGHT, .65)]:
        u = x+sign*radius
        quad(side, [(u,top,z),(u,top-rise,rear),(u,bottom-rise,rear),(u,bottom,z)], light, kind)
    if lid:
        quad(lid, [(x-radius,top-rise,rear),(x+radius,top-rise,rear),
                   (x+radius,top,z),(x-radius,top,z)],1.08)


def panels(k, mason):
    # Fluting on the returns has a lower spatial frequency than the
    # facade, so the gold lines stay distinct at very oblique angles.
    c, g = mason.stone, METAL
    rng = Random(501+k)
    def flank():
        for i in range(32):
            shade = [1,3,5,4,3,3,2,1][i%8]
            s.box(i,0,1,160,c[shade])
        for y in range(0,160,27):
            s.box(0,y,32,1,c[0])
            s.box(0,y+1,32,1,c[5])
            for _ in range(4):
                s.box(rng.randrange(32),y+rng.randrange(3,25),2,2,c[rng.randrange(2,5)])
        for u in [0,28]:
            for j in range(4):
                s.box(u+j,0,1,160,[INK,g[4],g[2],INK][j])
        for y in [13,147]:
            s.gem(16,y,8,11,INK)
            s.gem(16,y,6,9,g[4])
            s.gem(16,y,4,6,c[1])
            s.gem(16,y,2,4,mason.jewel[2])
    flank_tex = capture('flank%d'%k,flank,(0,0,32,160))
    def molding():
        for j, v in enumerate([0,5,7,5,4,3,2,1,0,5,3,2,1,0]):
            s.box(0,j,48,1,c[v])
        for x in range(2,48,7):
            s.box(x,3,3,4,c[1])
            s.box(x,3,2,2,c[6])
        s.box(0,9,48,1,g[4])
    trim = capture('molding%d'%k,molding,(0,0,48,14))
    def paving():
        s.box(0,0,64,32,c[4])
        for j in range(3):
            s.d.rectangle((j,j,63-j,31-j),outline=s.rgb([c[0],c[7],c[5]][j]))
        for y in (10,21):
            s.box(3,y,58,1,c[2])
            s.box(3,y+1,58,1,c[6])
        for x in [15,43]:
            s.box(x,2,1,8,c[2])
            s.box(x+6,11,1,10,c[2])
            s.box(x,22,1,9,c[2])
    lid = capture('lid%d'%k,paving,(0,0,64,32))
    return flank_tex,trim,lid


def architecture(k):
    s.palette(bool(k))
    m = Cathedral(k)
    side, trim, lid = panels(k,m)
    bed = Image.new("RGBA",(57,13))
    brush = ImageDraw.Draw(bed)
    for r in range(5):
        brush.ellipse((2*r,r,56-2*r,12-r),fill=(15,12,25,40+29*r))
    bed_tex = material("bed%d"%k,bed)
    for i, h in enumerate([89,166,210]):
        key = 'pillar%d_%d'%(k,i)
        model(key)
        # Isolate the hanging pennant from a fully painted fluted shaft.
        def carve():
            if i==2:
                m.shaft(210,400,21,h)
                m.finial(210,185,14,67)
                for sign in (-1,1):
                    m.finial(210+sign*24,186,6,32)
            else:
                m.ruin(210,400,i)
            m.weather()
        cap = [133,274,285][i]
        tex = capture(key,carve,(161,400-cap,260,404))
        prism(0,-h+8,-14,22,41,side,lid,22)
        prism(0,-11,1,33,53,trim,lid,22)
        prism(0,-23,-10,27,45,trim,lid,22)
        prism(0,-h+5,-h+23,27,44,trim,lid,22)
        prism(0,-h-2,-h+7,34,53,trim,lid,22)
        # Bed the carving in a contact shadow on top of the capital.
        front(bed_tex,-28,-h-14,6)
        # The sculpted upper section sits behind the projecting cornice.
        cut = cap-h-2
        # Shape the relief around the hood and set the wings back.
        # The thin broken stone on the lowest ruin has less relief.
        xs = [-49,-27,-14,-6,6,14,27,50]
        depths = [[0,2,7,10,9,8,2,0],
                  [-14,-9,4,13,13,4,-9,-14],
                  [-5,-4,1,11,11,1,-4,-5]][i]
        for j,(a,b) in enumerate(zip(xs,xs[1:])):
            u,v = depths[j:j+2]
            quad(tex,[(a,-cap-4,u),(b,-cap-4,v),(b,-h-6,v),(a,-h-6,u)],
                 uv=[(a+49,0),(b+49,0),(b+49,cut),(a+49,cut)])
        quad(tex,[(-49,-h-2,22),(50,-h-2,22),(50,4,22),(-49,4,22)],
             uv=[(0,cut),(99,cut),(99,cap+4),(0,cap+4)])
        if i==2:
            cloth = capture('banner%d'%k,lambda: m.banner(210,200,124),(180,196,241,331))
            for j in range(15):
                a, b = 9*j, 9*(j+1)
                quad(cloth,[(-30,a-195,24),(31,a-195,24),(31,b-195,24),(-30,b-195,24)],
                     1.07,SILK,[(0,a),(61,a),(61,b),(0,b)],(a/135,b/135))
    for name in ['watchman','gate','altar','chest','fire']:
        key = name+str(k)
        model(key)
        im,x,y = wilds.sprites[key]
        tex = material(key,im)
        if name=='gate':
            # Buttresses and the stone throat behind the portcullis.
            for sign in (-1,1):
                prism(sign*141,-166,-10,19,44,side,lid,0)
                prism(sign*96,-176,-1,29,60,side,lid,0)
                prism(sign*96,-23,1,35,62,trim,lid,0)
                u = sign*60
                quad(side,[(u,-165,0),(u,-182,-58),(u,-17,-58),(u,0,0)],.49,
                     RIGHT if sign<0 else LEFT)
            front(tex,x,y,0)
        elif name=='watchman':
            prism(0,-58,0,64,62,side,lid,20)
            prism(0,-18,1,75,70,trim,lid,20)
            # Wings and halo sit behind the hood, chains and robe.
            def point(u,v):
                depth = 19-min(1.,max(0.,(abs(u)-34)/61))*41*min(1.,-v/112)
                return u,v,depth
            xs = [x,-86,-53,-31,30,53,86,x+im.width]
            ys = [y,-200,-118,-59,0,y+im.height]
            for a,b in zip(xs,xs[1:]):
                for lo,hi in zip(ys,ys[1:]):
                    q = [(a,lo),(b,lo),(b,hi),(a,hi)]
                    quad(tex,[point(u,v) for u,v in q],uv=[(u-x,v-y) for u,v in q])
        elif name=='altar':
            prism(0,-7,1,45,56,trim,lid,17)
            prism(0,-26,-6,32,42,trim,lid,17)
            prism(0,-69,-25,14,27,side,lid,17)
            # A raised solar dial, flanked by swept stone wings.
            xs = [x,-36,-18,-9,9,18,36,x+im.width]
            depths = [-12,-3,14,21,21,14,-3,-12]
            for j,(a,b) in enumerate(zip(xs,xs[1:])):
                u,v = depths[j:j+2]
                quad(tex,[(a,y,u),(b,y,v),(b,-48,17),(a,-48,17)],
                     uv=[(a-x,0),(b-x,0),(b-x,-48-y),(a-x,-48-y)])
            low = y+im.height
            quad(tex,[(x,-48,17),(x+im.width,-48,17),(x+im.width,low,17),(x,low,17)],
                 uv=[(0,-48-y),(im.width,-48-y),(im.width,im.height),(0,im.height)])
        elif name=='chest':
            prism(0,-29,0,28,30,trim,lid)
            front(tex,x,y,15)
        else:
            prism(0,-18,-3,15,20,trim,lid)
            front(tex,x,y,10)


def oaks():
    for k in range(10):
        key = 'oak%d'%k
        model(key)
        wilds.begin()
        def split():
            box = s.im.getbbox()
            tex = material(key,s.im.crop(box))
            front(tex,box[0]-210,box[1]-400,0,1.,BARK)
            wilds.begin()
        ancients.oak(k,split)
        x,y,u,v = s.im.getbbox()
        tex = material('leaves%d'%k,s.im.crop((x,y,u,v)))
        # Gently convex crown, anchored at its low branches. The limbs
        # underneath are complete, including behind gaps in the foliage.
        def point(i,j):
            depth = 13+39*sin(pi*i/8)*sin(pi*j/5)
            return x-210+i*(u-x)/8,y-400+j*(v-y)/5,depth
        for i in range(8):
            for j in range(5):
                q = [(i,j),(i+1,j),(i+1,j+1),(i,j+1)]
                quad(tex,[point(*xy) for xy in q],1.,LEAVES,
                     [(a*(u-x)/8,b*(v-y)/5) for a,b in q])


def outcrops(k):
    # A cluster has the same root and footprint as its navigation blocker.
    # Split each boulder into a crown and three chipped, pitched facets.
    c = Cathedral(k).stone
    rng = Random(231+k)
    def face():
        for j in range(24):
            s.box(0,j,32,1,c[4 if j<17 else 3])
        for x,y in [(2,8),(21,15),(16,19),(10,2),(27,3)]:
            s.box(x,y,4,1,c[5])
            s.box(x,y+1,3,1,c[3])
        s.path(c[6],0,0,31,0)
        s.path(c[2],0,23,31,23)
        s.path(c[2],8,0,9,6,14,9,12,16)
        s.path(c[5],9,1,10,5,15,9)
    rock = capture('stone%d'%k,face,(0,0,32,24))
    def moss():
        s.box(0,0,32,18,c[5])
        colors = (['294238','4d643e','7b8843','b7a256'] if k==0 else
                  ['1c2438','303747','415571','688397'])
        for j in range(42):
            x,y = rng.randrange(30),rng.randrange(10)
            s.box(x,y,rng.randrange(2,7),rng.randrange(2,6),rng.choice(colors[0:3]))
            s.box(x,y,2,1,rng.choice(colors[2:]))
        s.path(c[7],0,17,31,17)
    top = capture('lichen%d'%k,moss,(0,0,32,18))
    for j in range(5):
        key = 'rock%d_%d'%(k,j)
        model(key)
        im,dx,dy = wilds.sprites[key]
        for x,y,r,h,z in [(-.44,-.16,.38,.76,-10),(.32,-.24,.47,.86,-7),
                          (-.13,-.04,.60,1.,2),(.56,.08,.33,.62,9),(-.58,.13,.29,.45,14)]:
            x = dx+im.width*(x*.5+.5)
            y = y*im.height
            r *= im.width*.49
            h *= -dy*rng.uniform(.78,1.)
            def pt(u,v,depth):
                return x+u*r, y-v*h+depth*.23,z+depth
            a = pt(-.76,.94,-6)
            b = pt(.39,1.,-9)
            d = pt(-.38,.79,7)
            e = pt(.62,.72,4)
            l = pt(-1,.03,-2)
            f = pt(-.52,0,10)
            g = pt(.95,.12,-1)
            q = pt(.41,.04,10)
            quad(rock,[b,e,q,g],.48)
            quad(rock,[a,d,f,l],.94)
            quad(rock,[d,e,q,f],.75)
            quad(top,[a,b,e,d],1.09)


def viaducts(k):
    # A segmented barrel vault recedes from the existing front arch.
    # Repaint its lip last so that the soffit shows only in the opening.
    s.palette(bool(k))
    m = Cathedral(k)
    c = m.stone
    def voussoir():
        for j in range(52):
            s.box(0,j,16,1,c[4 if j<6 else 3 if j<21 else 2])
        for j in (0,15,32,49):
            s.box(0,j,16,1,c[0])
            s.box(0,j+1,16,1,c[5])
        s.box(0,0,1,52,c[0])
        s.box(1,0,1,52,c[6])
    arch = capture('vault%d'%k,voussoir,(0,0,16,52))
    def rail():
        # Pierced brass parapet above the far curb.
        for x in range(0,151,15):
            s.path(INK,x,16,x,9,x+7,2,x+15,9,x+15,16,w=3)
            s.path(METAL[4],x,16,x,9,x+7,2,x+15,9,x+15,16)
            s.gem(x+7,6,2,4,METAL[5])
        for i,col in enumerate((INK,c[7],METAL[4],c[1])):
            s.box(0,i,150,1,col)
        for x in [0,75,149]:
            m.finial(x,18,3,17)
    balustrade = capture('rail%d'%k,rail,(0,0,150,18))
    for i,(start,end,y) in enumerate(wilds.REGIONS[k]['bridges']):
        width = end-start
        key = 'span%d_%d'%(k,i)
        model(key)
        span = wilds.bridge(width,k)
        # Recessed masonry and raised gilded voussoirs follow the curve
        # of each opening. Keep transparent pixels in the live channel.
        pixels = span.load()
        for v in range(158,211):
            for u in range(16,16+width):
                if pixels[u,v][3]:
                    row = (v-158)//9
                    if (v-158)%9==0 or (u+row*13)%26==0:
                        pixels[u,v] = (*s.tone(pixels[u,v][:3],.72),255)
        face = material(key,span.crop((0,139,width+33,232)))
        n = round(width/150)
        for j in range(n):
            a,b = round(j*width/n),round((j+1)*width/n)
            cx = (a+b)//2
            def inner(t,z):
                return cx+cos(t)*((b-a)*.5-17),130-sin(t)*40+z*.25,z
            for u in range(20):
                lo,hi = u*pi/20,(u+1)*pi/20
                quad(arch,[inner(lo,0),inner(hi,0),inner(hi,-50),inner(lo,-50)],
                     .86-.29*sin(lo),UNDER)
            for x in (a,b):
                if x==a and j: continue
                prism(x,87,143,12,43,'molding%d'%k,None,0)
            quad(balustrade,[(a,-89,0),(b,-89,0),(b,-71,0),(a,-71,0)])
        front(face,-16,59,0,1.04,SPANDREL)


def pack():
    # Keep two texels of clear border for filtered edge samples.
    atlas = Image.new("RGBA",(W,4096))
    x,y,row = 2,2,0
    origins = {}
    for key,im in sorted(images.items(),key=lambda entry:-entry[1].height):
        if x+im.width+2>W:
            y += row+4
            x,row = 2,0
        assert y+im.height+2<=atlas.height
        atlas.paste(im,(x,y))
        origins[key]=(x,y)
        row=max(row,im.height)
        x+=im.width+4
    h = y+row+2
    atlas.crop((0,0,W,h)).save('art/relief.png')
    with Path('art/relief.meshbin').open('wb') as f:
        f.write(struct.pack('<I',len(models)))
        for key,items in models.items():
            pos,uv,colors = [],[],[]
            for texture,points,coords,shade,kind,flex in items:
                x,y = origins[texture]
                for i,((u,v,z),(a,b)) in enumerate(zip(points,coords)):
                    # The canvas renderer transports the third coordinate
                    # alongside tint. A depth step is half a world pixel.
                    weight = flex[i//2] if isinstance(flex,tuple) else flex
                    pos.append((u,v))
                    uv.append(((x+a)/W,(y+b)/h))
                    colors.append((round(128+z*2),round(160*shade),kind*32+round(weight*31),255))
            f.write(struct.pack('<I',len(key))+key.encode()+struct.pack('<I',len(pos)))
            assert np.min(colors)>=0 and np.max(colors)<=255
            for array,dtype in [(pos,'<f4'),(uv,'<f4'),(colors,'u1')]:
                f.write(np.asarray(array,dtype=dtype).tobytes())
    print(len(models),'scenery meshes,',sum(map(len,models.values())),'faces,',W,'x',h,'texels')


if __name__=='__main__':
    wilds.make_props()
    oaks()
    for area in range(2):
        architecture(area)
        viaducts(area)
        outcrops(area)
    pack()
