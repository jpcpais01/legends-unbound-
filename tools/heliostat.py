"""Carved sun mirrors, fountains and lanterns of Aurelis.

Stone courses are projected directly from the street plan. The mirror sits on
trunnions, with its own bearing. Animated details use these same construction
points in heliostat.gd.
"""
from math import cos, sin, tau
from random import Random

from PIL import Image, ImageDraw


STONE = '201c32 403348 665363 867076 a78778 c8ab89 e5c499 f5deaf fff3cf'.split()
BRASS = '231827 481e26 733528 9b5130 b86e33 e79b37 f7c45e ffe497 fff9da'.split()
COPPER = '14192b 1c2236 213945 2d515c 3c6b72 4c9188 68b2a1 a2ceae e9edbb'.split()
GLASS = '512438 a64a2c e97e29 ff9725 ffb23f ffce5f ffdb73 fff4ad ffffe4'.split()
RED = '321a2e 6b2131 b3382f ed6049'.split()
INK = STONE[0]

def mix(p, q, t):
    return tuple(a*(1-t)+b*t for a,b in zip(p,q))


class Carving:
    def __init__(self):
        self.image = Image.new('RGBA', (240, 304))
        self.pen = ImageDraw.Draw(self.image)
        self.rng = Random(711)

    def xy(self, p):
        return 120+round(p[0]), 209+round(p[1])

    def line(self, c, pts, w=1):
        self.pen.line([self.xy(p) for p in pts], '#'+c, w)

    def poly(self, c, pts):
        self.pen.polygon([self.xy(p) for p in pts], '#'+c)

    def gem(self, center, r, hues):
        x, y = center
        for radius, color in [(r+2, INK), (r+1, BRASS[6]), (r, hues[2])]:
            self.poly(color, [(x-radius, y), (x, y-1.4*radius), (x+radius, y), (x, y+1.4*radius)])
        self.poly(hues[6], [(x-r, y), (x, y-r), (x, y+r)])
        self.line(hues[8], [(x-r+1, y), (x, y-r)])

    def crop(self):
        # Restrict the weathering to the large flats. Clustered pigment
        # variations leave the small engraving and the edges crisp.
        chip = Random(5555)
        patch = self.image.load()
        for _ in range(5000):
            x,y = chip.randrange(216)+12,chip.randrange(252)+33
            c = patch[x,y]
            if not c[3] or c[:3]==(255,249,218):
                continue
            shift = chip.choice([-16,-13,-10,8,11,14])
            tint = tuple(min(255,max(0,k+shift)) for k in c[:3])+(255,)
            for dx,dy in [(0,0),(1,0),(2,0),(0,1)]:
                if patch[x+dx,y+dy]==c:
                    patch[x+dx,y+dy]=tint
        box = self.image.getbbox()
        assert 0 < box[0] and 0 < box[1] and box[2] < 240 and box[3] < 304
        return self.image.crop(box), box[0]-120, box[1]-209

    @staticmethod
    def point(q, r, h):
        x, y = r*cos(q), r*sin(q)
        return x+.8125*y, -.625*x+.75*y-h

    def ring(self, radius, h, count=8):
        return [self.point((j-.5)*tau/count, radius, h) for j in range(count)]

    def course(self, r, h, top, material=STONE, flare=None, count=8, tiled=False):
        """One flared drum, its facets painted from far to near."""
        roof = r if flare is None else flare
        bottom, upper = self.ring(r, h, count), self.ring(roof, top, count)
        order = sorted(range(count), key=lambda j: self.point(j*tau/count, 1, 0)[1])
        for j in order:
            k = (j+1) % count
            facet = [bottom[j], bottom[k], upper[k], upper[j]]
            tone = round(4.5-1.9*self.point(j*tau/count, 1, 0)[0])
            self.poly(material[tone], facet)
            if top-h>=6 and material!=GLASS:
                self.line(material[max(0,tone-2)],facet[2:4],3)
                self.line(material[max(1,tone-1)],
                          [mix(facet[0],facet[3],.1),mix(facet[1],facet[2],.1)])
            if material==COPPER and top-h>12 and r<12:
                for u in [.25,.75]:
                    self.line(material[tone-1],
                              [mix(facet[0],facet[1],u),mix(facet[3],facet[2],u)])
            self.line(material[max(0, tone-3)], facet[:2])
            self.line(material[min(8, tone+1)], facet[1:3])
            self.line(material[1], [facet[-1],facet[0]])
        self.poly(material[6], upper)
        if tiled:
            for j, a in enumerate(upper):
                b = upper[(j+1) % count]
                n = max(1,round(r/18))
                hub = (0,-top)
                for step in range(n):
                    left,right = mix(a,b,step/n),mix(a,b,(step+1)/n)
                    col = 6+round(-left[0]/(1.7*r))+self.rng.choice([0,0,-1])
                    self.poly(material[col], [left,right,hub])
                    self.line(material[3], [left,hub])
                    self.line(material[min(8,col+1)], [mix(left,right,.13),hub])
            self.poly(material[3],self.ring(r-5,top,count))
            trim = self.ring(r-6,top,count)
            self.line(material[8],trim+[trim[0]])
        self.line(material[1], upper+[upper[0]])
        for j in range(count):
            if self.point(j*tau/count,1,0)[0] < .6:
                self.line(material[8], [upper[j],upper[(j+1)%count]])

    def pedestal(self, r, height):
        self.course(r, 0, 5, tiled=True)
        self.course(r-4, 5, 9, tiled=True)
        self.course(r-9, 9, height-4, COPPER)
        for i in [2,3,4]:
            x,y = self.point(i*tau/8., .924*(r-9), (height+5)*.5)
            left,right = self.ring(r-9,15)[i:i+2]
            self.line(BRASS[5],[left,right])
            for k in [-1,1]:
                a = mix(left,right,.5+k*.19)
                b = mix(left,right,.5+k*.36)
                self.line(COPPER[7],[a,(b[0],b[1]+4),b])
            self.gem((x,y), 2, BRASS)
        self.course(r-7, height-4, height-1, BRASS)
        self.course(r-4, height-1, height+4, tiled=True)


def mirror():
    a = Carving()
    a.pedestal(40, 26)
    a.course(25, 30, 36, STONE, 18)
    a.course(16, 36, 44, COPPER)
    a.course(18, 44, 47, BRASS)
    a.course(13, 47, 53, COPPER, 7)
    a.course(6, 53, 73, BRASS)
    a.line(BRASS[8],[(-2,-49),(-2,-66)])
    a.gem((0,-42),4,COPPER)
    # A forked cradle with gilt trunnions and two vermilion votive ribbons.
    for sign in (-1,1):
        x, y = sign*49, -105-sign*15
        bow = [(sign*13,-37),(sign*32,-48),(x,y+32),(x,y)]
        for col,w in [(INK,10),(COPPER[4],7),(BRASS[5],4),(BRASS[8],1)]:
            a.line(col,bow,w)
        a.gem((sign*31,-48),3,BRASS)
        a.poly(INK,[(x-7,y),(x+7,y),(x+7,y+49),(x,y+43),(x-7,y+49)])
        a.poly(RED[2],[(x-5,y),(x+5,y),(x+5,y+46),(x,y+40),(x-5,y+46)])
        a.line(RED[3],[(x-4,y),(x-4,y+43)])
        a.line(RED[1],[(x+4,y),(x+4,y+43)],2)
        a.line(BRASS[6],[(x-5,y+32),(x,y+37),(x+5,y+32)])
        a.line(RED[1],[(x,y+6),(x,y+22)],2)
        a.gem((x,y+27),2,BRASS)

    def face(r,q,depth=0):
        u,v = r*cos(q), r*sin(q)
        return .94*u-depth, -105-.29*u+v-depth*.73

    def disc(r, color, depth=0):
        a.poly(color,[face(r,i*tau/96,depth) for i in range(96)])

    # A sunburst of twelve swept double bevels and twelve shorter spurs.
    disc(45,INK,6)
    disc(43,COPPER[4],5)
    for i in range(24):
        t = i*tau/24
        length = 50 if i%2 else (69 if i%6==0 else 61)
        tip = face(length,t)
        ridge = face(length-7,t+.052)
        root = face(40,t)
        left = [face(41,t-.117),face(48,t-.044),tip]
        right = [tip,face(length-8,t+.099),face(41,t+.12)]
        a.poly(INK,left+right)
        a.poly(BRASS[5],left+[ridge,root])
        a.poly(BRASS[2],[root,ridge]+right)
        a.line(BRASS[8], [root,ridge,tip])
        if i%2==0:
            a.line(BRASS[7],right)
            a.gem(face(47,t),2,COPPER)
    for r,c in [(45,INK),(44,BRASS[6]),(43,BRASS[3]),(41,COPPER[1]),(35,BRASS[6]),
                (34,BRASS[2]),(33,INK),(32,COPPER[3])]:
        disc(r,c)
    # Etched minute scale and inlaid enamel around the polished blue glass.
    for i in range(72):
        t = i*tau/72
        a.line(BRASS[5 if i%3 else 7],[face(40,t),face(37 if i%3 else 35,t)])
        if i%6==0:
            a.gem(face(39,t),2,GLASS if i%18==0 else COPPER)
    for x in range(-30,31):
        for y in range(-41,42):
            u,v = x/.94,y+.29*x/.94
            if u*u+v*v > 31**2:
                continue
            glow = .48 + .13*cos(.13*x+.047*y) + .25*sin(.047*y-.014*x)
            streak = x*.71+y
            if -23 < streak < -15 or -11 < streak < -9:
                glow += .24
            if -4 < streak < 21:
                glow -= .12
            ramp = '102339 183b55 215674 217a8a 37a0a5 77c5bf b9e0ca fdf4bd'.split()
            a.pen.point(a.xy((x,y-105)),'#'+ramp[max(0,min(7,int(8*glow)))])
    for n in [7,11,22,28]:
        ring = [face(n,i*tau/80.) for i in range(81)]
        a.line(COPPER[2] if n in [11,28] else BRASS[7], ring)
    for i in range(8):
        t = i*tau/8
        end = face(26 if i%2==0 else 17,t)
        left = [face(7,t-.43),end,face(5,t)]
        right = [face(7,t+.43),end,face(5,t)]
        a.poly(BRASS[7],left)
        a.poly(BRASS[3],right)
        a.line(BRASS[8],left[:2])
    a.gem((0,-105),6,BRASS)
    return a.crop()


def water(a, radius, h):
    # The lower bowl has a submerged mosaic and a broken reflection of
    # the central brass standard, seen through the moving surface.
    a.poly(COPPER[1],a.ring(radius+2,h))
    boundary = a.ring(radius,h)
    a.poly('237681',boundary)
    for j in range(8):
        p,q = boundary[j],boundary[(j+1)%8]
        a.poly(['2c747a','439694','4eaba4','48a39e','328e91','23727b','27647a','225573'][j],
               [p,q,(0,-h)])
    for i in range(7):
        path = a.ring(radius*(.26+.1*i),h)
        a.line(['226979','3b948e','69b6ab'][i%3],path+[path[0]])
    if radius>40:
        # The shadow falls towards the far right wall of the basin.
        for r,ox,oy,c in [(27,23,-7,'23566a'),(24,22,-7,'1f475d')]:
            path = [(x+ox,y+oy) for x,y in a.ring(r,h)]
            a.poly(c,path)
        for j in range(8):
            q = j*tau/8
            p = a.point(q,46,h)
            for side in (-1,1):
                n = a.point(q+.08*side,36,h)
                a.line('5ca59a',[p,n])
    for _ in range(round(radius*4.3)):
        r,t = a.rng.uniform(.13,.88)*radius,a.rng.random()*tau
        x,y = a.point(t,r,h)
        c = a.rng.choice(['337984','327c83','54a8a3','7dc8b5','a1ddd0'])
        if y>-h and abs(x)<r*.22+3: c = a.rng.choice(['61594f','9a845b','edd183'])
        a.line(c,[(x,y),(x+min(5,r*.13),y)])


def basin():
    a = Carving()
    a.course(77,0,4,tiled=True)
    a.course(74,4,8)
    a.course(70,8,19,COPPER)
    for j in [2,3,4]:
        q = j*tau/8
        for i in range(-2,3):
            p = a.point(q+i*.139,65,13)
            a.gem(p, 2 if i else 3, COPPER if i else BRASS)
    a.course(71,19,21,BRASS)
    a.course(74,21,26,tiled=True)
    water(a,64,26)
    a.course(24,26,32,STONE,20)
    a.course(18,32,37,BRASS)
    a.course(14,37,54,COPPER,10)
    a.course(12,54,57,BRASS,16)
    a.course(16,57,68,STONE,30)
    a.course(30,68,73,COPPER,32)
    a.course(33,73,77,BRASS)
    water(a,28,77)
    a.course(13,77,81,BRASS,9)
    a.course(7,81,96,COPPER,6)
    a.course(7,96,108,STONE,17)
    a.course(17,108,112,BRASS,18)
    water(a,14,112)
    a.course(6,112,118,COPPER,3)
    a.gem((0,-122),4,BRASS)
    # The copper outlets are also the anchors of the five waterfall jets.
    for j in [1,2,3,4,5]:
        q = j*tau/8
        x,y = a.point(q,30,71)
        a.gem((x,y),4,COPPER)
        a.line(COPPER[1],[(x-1,y),(x+1,y)],2)
    for j in [2,3,4]:
        x,y = a.point(j*tau/8.,13,43)
        a.gem((x,y),2,BRASS)
    return a.crop()


def lamp():
    a = Carving()
    a.course(15,0,6,tiled=True)
    a.course(12,6,13,COPPER,9)
    a.course(9,13,16,BRASS)
    a.course(7,16,30,COPPER,4)
    a.course(7,27,30,BRASS,6)
    a.course(6,30,36,COPPER,4)
    a.course(7,36,39,BRASS,5)
    a.course(5,39,73,COPPER,4)
    a.course(7,72,75,BRASS,6)
    a.course(5,75,86,COPPER,6)
    a.course(7,84,87,BRASS,6)
    for sign in [-1,1]:
        arc = [(0,-66),(sign*9,-76),(sign*13,-88),(sign*20,-94)]
        a.line(INK,arc,5)
        a.line(BRASS[5],arc,2)
        a.gem((sign*11,-80),2,BRASS)
    # Four traceried faces around a tapered, amber glass lantern.
    a.course(8,86,94,COPPER,16,count=4)
    a.course(18,94,97,BRASS,count=4)
    a.course(15,97,127,GLASS,18,count=4)
    low = a.ring(15,97,4)
    high = a.ring(18,127,4)
    for j in [1,2]:
        p,q = low[j],low[j+1]
        r,t = high[j],high[j+1]
        def pane(u,v):
            return tuple((a0*(1-u)+b*u)*(1-v)+(c*(1-u)+d*u)*v for a0,b,c,d in zip(p,q,r,t))
        for u in [0,.5,1.]:
            a.line(COPPER[1],[pane(u,0),pane(u,1)],3 if u!=.5 else 1)
        for u in [0,.5]:
            a.line(BRASS[2],[pane(u,.59),pane(u+.25,.91),pane(u+.5,.59)],2)
            a.line(GLASS[8],[pane(u+.1,.16),pane(u+.1,.61)])
        a.gem(pane(.5,.4),2,GLASS)
    a.course(21,127,132,BRASS,count=4)
    a.course(21,132,158,COPPER,3,count=4)
    eaves = a.ring(21,132,4)
    tip = (0,-158)
    for j in [1,2]:
        p,q = eaves[j:j+2]
        tone = 3 if j==1 else 5
        for row in range(1,6):
            left,right = mix(p,tip,row/6),mix(q,tip,row/6)
            a.line(COPPER[tone-2],[left,right])
            for u in ([.25,.75] if row%2 else [.5]):
                mark = mix(left,right,u)
                a.line(COPPER[tone-1],[mark,mix(mark,tip,.16)])
                a.line(COPPER[tone+1],[(mark[0]+1,mark[1]),mix(mark,tip,.16)])
    for p in eaves[1:]:
        a.line(BRASS[6],[p,tip])
        a.gem(p,2,BRASS)
    a.gem((0,-159),4,BRASS)
    a.line(INK,[(0,-163),(0,-173)],3)
    a.line(BRASS[7],[(0,-163),(0,-173)])
    a.gem((0,-169),1,BRASS)
    return a.crop()


def ornaments():
    return {'mirror':mirror(), 'basin':basin(), 'lamp':lamp()}
