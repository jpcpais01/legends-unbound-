"""Oblique pixel architecture for the Sunmeads. Heights are in actor pixels."""
from math import cos, sin, pi
from random import Random
import weathering
from PIL import Image, ImageDraw

INK, OAK, EDGE, BRASS, GOLD = '211b2a','553337','a56641','d69241','ffde88'


def shade(c, n):
    return tuple(max(0,min(255,a+n)) for a in bytes.fromhex(c))


class Building:
    def __init__(self):
        self.im = Image.new('RGBA',(480,780))
        self.pen = ImageDraw.Draw(self.im)
        self.rng = Random(935)
        self.origin = (240,632)

    def xy(self,x,y,h):
        return round(self.origin[0]+x+y*.8125), round(self.origin[1]-.625*x+.75*y-h)

    def put(self, name, table):
        for s in range(2):
            r=98 if name=="mill" else 76
            f=self.face(s,r)
            for _ in range(24):
                u=self.rng.randint(-r+8,r-8)
                if not s and abs(u)<39: continue
                x,y=f(u,self.rng.randint(0,6))
                weathering.growth(self.pen,x,y,self.rng,False,self.rng.randint(4,12))
        b = self.im.getbbox()
        table[name] = self.im.crop(b),b[0]-self.origin[0],b[1]-self.origin[1]

    def fill(self, c, pts, delta=0):
        self.pen.polygon(pts,shade(c,delta))

    def stroke(self,c,pts,w=1):
        self.pen.line(pts,shade(c,0),w)

    def face(self,side,r,at=0):
        # The local horizontal coordinate increases from the left to the
        # right corner on either facade. Adjacent walls share the same seam.
        def pos(u,h):
            return self.xy(at-r,u,h) if side==0 else self.xy(at+u,r,h)
        return pos

    def course(self,r,h,depth,c,at=0,slab=True):
        if slab:
            for x in range(-r,r,22):
                for y in range(-r,r,22):
                    pts=[self.xy(at+min(u,r),min(v,r),h) for u,v in [(x,y),(x+22,y),(x+22,y+22),(x,y+22)]]
                    self.fill(c,pts,self.rng.randint(0,20))
                    self.stroke(OAK,pts[:3])
        for side in range(2):
            f=self.face(side,r,at)
            pts=[f(-r,h),f(r,h),f(r,h-depth),f(-r,h-depth)]
            self.fill(c,pts,-39*side)
            self.stroke(INK,pts[2:])
            self.stroke(GOLD if c==BRASS else 'ebc997' if not side else EDGE,pts[:2])

    def masonry(self,r,bottom,top,at=0):
        for side in range(2):
            f=self.face(side,r,at)
            self.fill(INK,[f(-r,bottom),f(r,bottom),f(r,top),f(-r,top)])
            for j,h in enumerate(range(bottom,top,13)):
                u=-r
                while u<r:
                    v=min(r,u+self.rng.randint(19,38))
                    t=min(top,h+13)
                    c=['c5a27c','73616a'][side]
                    self.fill(c,[f(u,h+1),f(v-1,h+1),f(v-1,t),f(u,t)],self.rng.randint(-18,15)-int(t>top-18)*29)
                    self.stroke(['e9cb96','a38a85'][side],[f(u,t),f(v-1,t)])
                    for _ in range((v-u)//5):
                        a=self.rng.randint(u,v-1)
                        b=self.rng.randint(h,t)
                        self.stroke(self.rng.choice(['99705b','e9bf88'] if not side else ['473a4a','947880']),[f(a,b),f(min(v,a+3),b)])
                    u=v

    def opening(self,f,x,b,rise,r,door=False):
        def arc(radius):
            return [f(x+radius*cos(i*pi/20),b+rise+radius*sin(i*pi/20)) for i in range(21)]
        for size,c in [(r+9,INK),(r+7,'deb47b' if door else EDGE),(r+5,'96705b'),(r+2,INK),(r,'452633' if door else '202131')]:
            self.fill(c,[f(x+size,b)]+arc(size)+[f(x-size,b)])
        outer,inner=arc(r+8),arc(r+2)
        for n in range(0,21,2):
            self.stroke(INK,[outer[n],inner[n]])
        self.stroke('ffe4a0',outer[8:])
        for u in range(1-r,r,6 if door else 5):
            top=b+rise+int((r*r-u*u)**.5)
            if door:
                self.stroke(INK,[f(x+u,b),f(x+u,top)],2)
                self.stroke(EDGE,[f(x+u+1,b),f(x+u+1,top)])
            else:
                self.stroke('cf7432',[f(x+u,b+2),f(x+u,top-3)],3)
                self.stroke('ffdf80',[f(x+u,b+6),f(x+u,top-6)])
        for h in [b+rise*.33,b+rise*.86]:
            self.stroke(INK,[f(x-r,h),f(x+r,h)],5 if door else 2)
            if door:
                for u in range(-r+4,r,8):
                    self.stroke(BRASS,[f(x+u,h+1),f(x+u+1,h+1)],2)
        if door:
            a,d=f(x+16,b+45)
            self.pen.ellipse((a-4,d-4,a+4,d+4),'#201827','#e7ac55',2)
        self.stroke(INK,[f(x-r-9,b-2),f(x+r+9,b-2)],5)
        self.stroke(GOLD,[f(x-r-9,b),f(x+r+9,b)],2)

    def garden(self,f,u,v,length):
        # Flowering ivy clings to the cool sides of the timber joints.
        rng=Random(u*135+v)
        for j in range(5):
            n=rng.randrange(9,length)
            x=u+rng.randint(-6,6)
            for i in range(n):
                x+=rng.randint(-1,1)
                a,b=f(x,v-i)
                self.pen.point((a,b),'#393021')
                if i%2: continue
                sign=rng.choice((-1,1))
                self.fill('172726',[(a-3,b),(a+4*sign,b-2),(a+2*sign,b+6),(a-3,b+2)])
                self.fill(rng.choice(['576738','90843b','3d572d','879345']),[(a-2,b),(a+4*sign,b-2),(a+2*sign,b+4)])
                self.stroke('bbac58',[(a-2,b),(a+1,b-1)])
                if rng.randrange(9)==0:
                    self.pen.ellipse((a-2,b-2,a+2,b+1),'#aa3326')
                    self.pen.point((a,b-1),'#ffe190')

    def roof(self,r,b,h,at=0):
        self.course(r,b,9,OAK,at)
        peak=self.xy(at,0,b+h)
        # Receding courses of slate. Each row terminates on the two hips.
        for side in range(2):
            a,c=self.face(side,r,at)(-r,b),self.face(side,r,at)(r,b)
            def tile(t,q):
                return tuple(round((u*(1-q)+v*q)*(1-t)+w*t) for u,v,w in zip(a,c,peak))
            self.fill(INK,[a,c,peak])
            count=max(5,h//8)
            for i in range(count):
                high,low=(i+1)/count,i/count
                m=max(1,int(r*(1-low)/7))
                for j in range(m):
                    l,rr=j/m,(j+1)/m
                    pts=[tile(low,l),tile(low,rr),tile(high,rr),tile(high,l)]
                    self.fill(['405163','2c2a43'][side],pts,self.rng.randint(-12,13))
                    self.stroke('1d1b2b',pts[:3])
                    if not (i+j)%3:
                        self.stroke('61757a' if not side else '494562',[tile(low+.35/count,l),tile(low+.35/count,(rr+l)*.5)])
                    if (i+j)%4==2:
                        self.stroke('222337',[tile(low+.6/count,l),tile(low+.66/count,rr)])
                    self.stroke(['819593','52485e'][side],[tile(low+.14/count,l),tile(low+.14/count,rr)])
            for p in (a,c):
                self.stroke(INK,[p,peak],6)
                self.stroke(BRASS,[p,peak],3)
                self.stroke(GOLD,[p,peak])
        for w,c in [(5,INK),(3,BRASS),(1,GOLD)]:
            self.stroke(c,[peak,self.xy(at,0,b+h+32)],w)
        x,y=peak
        self.fill(BRASS,[(x,y-14),(x-6,y-23),(x,y-39),(x+6,y-23)])
        self.stroke(GOLD,[(x,y-15),(x-5,y-23),(x,y-39)])


def mill(table):
    a=Building()
    a.masonry(94,0,168)
    for h in [10,23,156,169]:
        a.course(98,h,10,'8b6754',slab=False)
    for s in range(2):
        f=a.face(s,94)
        if s==0:
            a.opening(f,0,4,80,32,True)
        else:
            for x in [-42,42]:
                a.opening(f,x,62,43,12)
    # A corbelled gallery supports the two timber and limewash storeys.
    for s in range(2):
        f=a.face(s,94)
        g=a.face(s,119)
        for u in [-92,-60,60,92]:
            for c,w in [(INK,10),(OAK,7),(EDGE,2)]:
                a.stroke(c,[f(u,110),g(u,178)],w)
    a.course(119,181,14,OAK)
    a.course(120,184,5,EDGE)
    for s in range(2):
        f=a.face(s,78)
        def beam(p,q):
            for c,w in [(INK,10),(OAK if s==0 else '3f2732',7),(EDGE if s==0 else '80503c',2)]:
                a.stroke(c,[f(*p),f(*q)],w)
        for b in [184,287]:
            a.fill(['daba8c','89716a'][s],[f(-78,b),f(78,b),f(78,b+103),f(-78,b+103)])
            for _ in range(360):
                x,h=a.rng.randrange(-78,72),b+a.rng.randrange(102)
                a.stroke(['bf986e','70585a'][s],[f(x,h),f(x+4,h)])
            for k in (-1,1):
                beam((k*78,b),(k*78,b+103))
                beam((k*68,b+4),(k*30,b+82))
                beam((k*30,b),(k*30,b+103))
            beam((-78,b+99),(78,b+99))
            a.opening(f,0,b+21,41,13)
    for s in range(2):
        f=a.face(s,118)
        for u in range(-118,119,12):
            a.stroke(INK,[f(u,184),f(u,222)],5)
            a.stroke(EDGE,[f(u,184),f(u,222)],2)
        for h in (191,216,224):
            a.stroke(INK,[f(-118,h),f(118,h)],5)
            a.stroke('d59656',[f(-118,h+2),f(118,h+2)],2)
    # Castellated corbels and bolted iron brackets pick out the gallery.
    for s in range(2):
        f=a.face(s,118)
        for u in (-116,-60,0,60,116):
            for c,w in [(INK,8),(OAK,5),(EDGE,2)]:
                a.stroke(c,[f(u,183),f(u,236)],w)
            for c,w in [(INK,6),(BRASS,4),(GOLD,2)]:
                a.fill(c,[f(u,233-w),f(u+w,233),f(u,233+w),f(u-w,233)])
        for k in (-1,1):
            a.garden(f,k*81,207,48)
        g=a.face(s,78)
        for u in range(-73,77,18):
            a.stroke(INK,[g(u,377),g(u,395)],7)
            a.stroke(EDGE,[g(u-2,381),g(u-2,390)],3)
        a.garden(a.face(s,94),63 if not s else -69,132,75)
    a.roof(95,393,132)
    # Hammered copper pennon and compass finial.
    x,y=a.xy(0,0,550)
    a.fill(INK,[(x,y-8),(x+50,y-15),(x+37,y-6),(x+43,y+1),(x,y+5)])
    a.fill('934532',[(x+2,y-7),(x+46,y-14),(x+34,y-6),(x+40,y),(x+2,y+3)])
    a.stroke(GOLD,[(x,y-7),(x+45,y-14)])
    a.fill(GOLD,[(x+10,y-4),(x+18,y-9),(x+26,y-6),(x+18,y-1)])
    for c,w in [(INK,33),(OAK,26),(EDGE,8)]:
        a.stroke(c,[a.xy(-78,0,380),a.xy(-115,0,380)],w)
    a.put('mill',table)


def belfry(table):
    a=Building()
    a.masonry(70,0,22)
    a.course(76,25,9,'aa8061')
    for x in (61,-61):
        a.masonry(17,21,219,x)
        for h in (32,48,162,200,215):
            a.course(21,h,9,'88604b',x,False)
        a.course(22,213,3,BRASS,x,False)
        a.roof(22,222,56,x)
    for w,c in [(21,INK),(15,OAK),(6,EDGE)]:
        a.stroke(c,[a.xy(-61,0,181),a.xy(61,0,181)],w)
    # A narrow pitched canopy on a ridge beam above the swinging bell.
    for sign in (-1,1):
        a.fill('49303b',[a.xy(77*sign,y,h) for y,h in [(-33,232),(33,232),(0,309)]])
    for j in range(10):
        p=lambda x,i: a.xy(x,34-i*3.4,238+i*7)
        for x in range(-78,78,13):
            pts=[p(x,j),p(x+13,j),p(x+13,j+1),p(x,j+1)]
            a.fill('41465b',pts,a.rng.randint(-12,10))
            a.stroke(INK,pts[:3])
    for x in [-78,78]:
        for y in [-34,34]:
            a.stroke(BRASS,[a.xy(x,y,238),a.xy(x,0,308)],5)
            a.stroke(GOLD,[a.xy(x,y,238),a.xy(x,0,308)])
        a.stroke(BRASS,[a.xy(x,0,308),a.xy(x,0,337)],4)
    for h,y in [(238,34),(308,0)]:
        a.stroke(OAK,[a.xy(-80,y,h),a.xy(80,y,h)],10)
        a.stroke(GOLD,[a.xy(-80,y,h),a.xy(80,y,h)],2)
    for x in (-62,60):
        f=a.face(1,18,x)
        a.fill('681a31',[f(-11,155),f(11,155),f(11,47),f(0,60),f(-11,47)])
        a.stroke('ae242c',[f(0,154),f(0,63)],10)
        for h,w,c in [(24,9,GOLD),(17,6,BRASS),(11,4,'307680')]:
            a.fill(c,[f(0,113+h),f(w,113),f(0,113-h),f(-w,113)])
    for u in (-61,61):
        a.garden(a.face(0,17,u),-12,145,67)
    a.put('belfry',table)
