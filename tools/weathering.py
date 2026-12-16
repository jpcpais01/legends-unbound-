"""Small-scale wear drawn into the ground and the foot of the architecture."""
from random import Random
from math import sin, cos, tau
from PIL import Image, ImageDraw

def palette(night):
    stone='111421 232436 41455b 585e75 818693 aebbbc' if night else '1c1c24 423631 695747 907861 b09871 e3c690'
    moss='14252e 273a3d 3e5353 647168 9a9c77' if night else '1a2924 36412a 545b29 899039 c0b75a'
    return tuple(['#'+c for c in row.split()] for row in (stone,moss))


def growth(draw,x,y,rng,night,size):
    # Compact clumps of stonecrop with a broken, sun-facing edge.
    _,m=palette(night)
    for i in range(size):
        u=x+rng.randint(-size,size)
        v=y+rng.randint(-2,2)
        h=rng.randint(2,size+3)
        tip=(u+rng.randint(-4,3),v-h)
        draw.line([(u,v),tip],m[0],3)
        draw.line([(u,v-1),tip],m[rng.randint(1,3)],2)
        draw.line([tip,(tip[0]-1,tip[1]+1)],m[rng.randint(3,4)])


class Footing:
    """Work in plan coordinates. The renderer projects these with the walls."""
    def __init__(self, im, night, seed):
        self.pen = ImageDraw.Draw(im, 'RGBA')
        self.rng = Random(seed)
        self.stone, self.moss = palette(night)
        self.night = night

    def seam(self, path):
        # A cool crevice right under the foot. The wider penumbra is
        # already painted separately by each map's lighting pass.
        for w, a in [(27, 21), (15, 36), (8, 63), (4, 97)]:
            self.pen.line(path, (21, 17, 35, a), w, joint='curve')

    def block(self, a, b, c, d):
        # A worn sandstone tread with a cut corner, chipped nosing and
        # small pits. a,b run along the inner joint, c,d along the lip.
        pen, rng, stone = self.pen, self.rng, self.stone
        def at(u, v):
            return tuple(round((i*(1-u)+j*u)*(1-v)+(k*u+l*(1-u))*v)
                         for i,j,k,l in zip(a,b,c,d))
        corners = [at(.06,0), b, at(1,.86), at(.94,1), at(.09,1), at(0,.84), at(0,.1)]
        pen.polygon(corners, stone[rng.choice([3,4,4,5])]+'dc', stone[1]+'e3')
        pen.line([at(.06,.14),at(.91,.14)],stone[5]+'bb')
        pen.line([at(.06,.79),at(.93,.79)],stone[2]+'dc',2)
        pen.line([at(.08,.65),at(.91,.65)],'#fff0c7ca' if not self.night else '#ccd6e5ad')
        for _ in range(7):
            u,v = rng.uniform(.11,.84),rng.uniform(.14,.81)
            pen.line([at(u,v),at(u+.1,v)],rng.choice(stone[1:])+'9c',rng.randint(1,2))
        if not rng.randrange(3):
            u = rng.uniform(.22,.68)
            pen.line([at(u,1),at(u+.09,.66),at(u+.04,.44)],stone[1]+'d0')

    def stairs(self, point, half, rows, depth):
        # Extend the last step a little beyond each jamb.
        for j in reversed(range(rows)):
            w = half+6*j
            n = max(3,round(2*w/30))
            top, bottom = j*depth-2,(j+1)*depth
            if j == rows-1:
                self.seam([point(-w,bottom),point(w,bottom)])
            for i in range(n):
                u,v = round(w*(2*i/n-1)),round(w*(2*(i+1)/n-1))
                self.block(point(u,top),point(v,top),point(v,bottom),point(u,bottom))

    def pocket(self, x, y, size, bloom=False):
        # Broken soil patches spread beyond a few joints. Long trailing
        # runners, loose grit and windblown leaves dissolve the edge.
        pen, rng = self.pen, self.rng
        stone, leaf = self.stone, self.moss
        for _ in range(8):
            u,v = x+rng.randint(-size,size),y+rng.randint(-size,size)
            r = rng.randint(size//2,size+4)
            pen.ellipse((u-r,v-r,u+r,v+r),rng.choice((leaf[0],stone[1]))+'33')
        for _ in range(size*2):
            u = x+round(rng.triangular(-3*size,3*size))
            v = y+round(rng.triangular(-3*size,3*size))
            w = rng.choice([1,2,2,3,5,7])
            pen.line((u,v+2,u+w,v+1),stone[0]+'84',2)
            pen.line((u,v,u+w,v-1),rng.choice(stone[2:]+leaf[2:]),2)
            pen.line((u,v-1,u+w//2,v-2),stone[5]+'b2')
        for _ in range(size):
            t = rng.uniform(0,tau)
            length = rng.randint(size//2,2*size)
            for i in range(length,0,-5):
                u,v = round(x+i*cos(t)),round(y+i*sin(t))
                k = rng.choice([-1,1])*rng.randint(3,6)
                pen.polygon([(u,v+2),(u-2,v-2),(u+k,v-6),(u+k,v)],leaf[0]+'d2')
                tone = rng.choice([1,1,2,2,3])
                pen.polygon([(u,v),(u,v-3),(u+k,v-6),(u+k,v-3)],leaf[tone])
                pen.line((u,v-3,u+k,v-6),leaf[tone+1])
                if bloom and not rng.randrange(12):
                    pen.ellipse((u-3,v-4,u+3,v+1),'#802438')
                    pen.line((u-2,v-4,u+2,v-4),'#f05536',3)
                    pen.point((u,v-4),'#ffdf88')

    def beacon(self, x, y, z):
        # Pharos.polar places the lighthouse a hundred units behind
        # its door. The outermost course of the drum has radius 103.
        def polar(t,r):
            return round(x+r*z*sin(t)),round(y+z*(r*cos(t)-100))
        self.seam([polar(t*tau/96,114) for t in range(97)])
        for i in range(40):
            a,b = (i-.5)*tau/40,(i+.5)*tau/40
            self.block(polar(a,101),polar(b,101),polar(b,114),polar(a,114))
        self.seam([polar(t*tau/96,103) for t in range(97)])
        self.stairs(lambda u,v:(x+u,y+v+6),round(21*z),3,16)
        for t,size in [(-2.16,10),(-1.85,17),(-1.79,10),(-1.13,9),(-.98,15),
                       (-.85,7),(-.44,11),(.34,14),(.45,8),(.74,12)]:
            self.pocket(*polar(t,114),size,True)


def footings(im,land,props,bridges,origin,night):
    ox,oy = origin
    city = any(key=='minster' for key,_,_,_ in props)
    strand = any(key=='beacon' for key,_,_,_ in props)
    # Match the lowest course of the mesh, including the projecting
    # plinth of the watchmen. Deep naves have their pivot at the door.
    sizes = {'pillar':(34,-34,34), 'watchman':(77,-55,55), 'altar':(45,-36,36),
             'fire':(16,-16,16), 'mill':(98,-98,98), 'cider':(76,-76,76),
             'priory':(145,-408,0), 'chapel':(94,-340,0), 'minster':(205,-590,0),
             'lantern':(50,-99,0), 'gate':(160,-62,0), 'beacon':(103,-203,3)}

    # Gull Bridge ends at the edge of a compass. Keep the bronze points
    # and the inlaid borders of the Strand shrines and gate free of debris.
    inlays = [(u+ox,v+oy,71 if key=='gate0' else 68) for key,u,v,_ in props
              if strand and key in ('gate0','altar0')]
    def reserve(x,y,w,rear,front):
        # Preserve bank faces and shallows even where the footing projects
        # beyond the shore. Only copy patches that touch water or inlay.
        box = (max(0,x-w-100),max(0,y+rear-100),
               min(im.width,x+w+100),min(im.height,y+front+100))
        a,b,c,d = box
        mask = land[b:d,a:c]
        plates = [(u-a,v-b,r) for u,v,r in inlays
                  if a-r<u<c+r and b-r<v<d+r]
        if not plates and mask.all(): return
        keep = Image.fromarray(~mask)
        pen = ImageDraw.Draw(keep)
        for u,v,r in plates:
            pen.ellipse((u-r,v-r,u+r,v+r),1)
        return im.crop(box),box,keep

    for key,u,v,z in props:
        kind = key.rstrip('0123456789_')
        if kind not in sizes: continue
        x,y = u+ox,v+oy
        w,rear,front = [round(k*z) for k in sizes[kind]]
        bank = reserve(x,y,w,rear,front)
        f = Footing(im,night,8923+x+im.width*y)
        if kind == 'beacon':
            f.beacon(x,y,z)
        elif kind == 'gate':
            for side in (-1,1):
                f.seam([(x+side*a,y+b) for a,b in [(60,-58),(60,0),(160,0),
                                                      (160,-38),(131,-38),(131,-62)]])
                for a,b,size in [(76,4,8),(153,2,13),(165,-30,7)]:
                    f.pocket(x+side*a,y+b,size)
        else:
            f.seam([(x-w,y+rear),(x-w,y+front),(x+w,y+front)])
            if kind in ('mill','cider','priory','chapel','minster','lantern'):
                if kind in ('mill','cider','priory'):
                    def door(i,j):
                        return (x-w-j,y+i) if key=='cider0' else (x+i,y+front+j)
                    f.stairs(door,round(z*(35 if kind=='mill' else 30)),
                             3 if kind=='priory' else 2,14)
                for side in (-1,1):
                    f.pocket(x+side*w,y+front+6,f.rng.randint(10,16),True)
                for j in range(rear+24,front-27,51):
                    if key=='cider0' and abs(j)<60: continue
                    if f.rng.randrange(4):
                        f.pocket(x-w-8,y+j,f.rng.randint(6,15),True)
                if kind in ('priory','minster'):
                    for i in (-.56,-.44,.47,.77):
                        f.pocket(x+round(i*w),y+17,f.rng.randint(7,14),True)
            else:
                f.pocket(x-w,y+front,min(10,w//3))
                if w>20: f.pocket(x+w-4,y+front,6)
        if bank: im.paste(*bank)

    for start,end,center in bridges:
        for x,sign in [(start+ox,-1),(end+ox,1)]:
            y = center+oy
            f = Footing(im,night,125+x+im.width*y)
            bank = reserve(x,y,90,-108,108)
            # Relief's gilded sill projects 20 onto the bank. Retain the
            # processional inlay in Aurelis and feather out the last row.
            if not city:
                f.seam([(x+sign*20,y-64),(x+sign*20,y+64)])
                for i in range(3):
                    a,b = x+sign*(20+i*19),x+sign*(39+i*19)
                    for j in range(-2,3):
                        if i and f.rng.randrange(4)<i: continue
                        c,d = y+26*j-13,y+26*j+13
                        f.block((a,c),(a,d),(b,d),(b,c))
            for side in (-1,1):
                edge = 99 if side==1 else 77
                f.seam([(x,y+side*edge),(x+sign*48,y+side*edge),
                        (x+sign*48,y+side*66)])
                f.pocket(x+sign*48,y+side*edge,12)
                f.pocket(x+sign*72,y+side*74,7)
            if bank: im.paste(*bank)


def creepers(im,width,night):
    d=ImageDraw.Draw(im)
    rng=Random(76+width)
    _,m=palette(night)
    for end,sign in [(16,1),(width+16,-1)]:
        for i in range(28):
            x=end+sign*rng.randint(-9,33)
            v=rng.randint(143,149)
            for j in range(rng.randint(3,32)):
                u=round(x+sin(j*.37)*1.6)
                if im.getpixel((u,v+j))[3]==0: break
                d.point((u,v+j),m[0])
                if rng.randrange(3)==0:
                    k=rng.choice((-2,2))
                    d.line([(u,v+j),(u+k,v+j-2)],m[rng.randint(1,3)],2)
                    d.point((u+k,v+j-2),m[4])
