"""Oblique pixel architecture for the Sunmeads. Heights are in actor pixels."""
from math import cos, sin, pi
from random import Random
import weathering
from PIL import Image, ImageDraw

INK, OAK, EDGE, BRASS, GOLD = '211b2a','553337','a56641','d69241','ffde88'


def shade(c, n):
    return tuple(max(0,min(255,a+n)) for a in bytes.fromhex(c))


class Building:
    def __init__(self,style=3):
        self.style = style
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
                if s == (0 if name == 'cider0' else 1) and abs(u)<39: continue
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
        # Set the glass back inside a bevel. A fan of hammered lead
        # sits over the transom, with smaller, uneven panes below it.
        def line(c,u,y,v,z,w=1):
            self.stroke(c,[f(x+u,b+y),f(x+v,b+z)],w)
        lit = ['ffcb62','ffe7a0','e69349','fff3bc']
        blue = ['517a80','8ba393','71b1ba','4b6076']
        glass = lit if (self.style+int(x>0))%3 else blue
        base = rise if door else rise-4
        for a in range(8):
            lo,hi=a*pi/8,(a+1)*pi/8
            def pane(t):
                return f(x+(r-2)*cos(t),b+rise+(r-2)*sin(t))
            pts = [f(x,b+base)]+[pane(lo+(hi-lo)*q/4) for q in range(5)]
            self.fill(glass[a%4],pts)
            self.stroke(INK,pts[:2],2)
        line(INK,-r,base,r,base,4)
        line(BRASS,-r,base+1,r,base+1)
        if door:
            for u in range(-r+2,r-2,5):
                self.fill(OAK,[f(x+u,b+3),f(x+u+4,b+3),f(x+u+4,b+base-3),f(x+u,b+base-3)],self.rng.randint(-9,12))
                line('a76740',u,4,u,base-3)
            for h in (12,base-12):
                line(INK,-r,h,r,h,6)
                line('7d6855',-r,h+2,r,h+2)
                for u in range(-r+4,r,8):
                    line(BRASS,u,h,u+1,h,2)
            line(INK,0,1,0,base,3)
            for size,c in [(12,INK),(10,BRASS),(8,'452333'),(5,GOLD)]:
                self.fill(c,[f(x+u,b+base*.53+v) for u,v in [(0,size),(size*.7,0),(0,-size),(-size*.7,0)]])
            for s in (-1,1):
                a,d=f(x+s*12,b+base*.52)
                self.pen.ellipse((a-3,d-3,a+3,d+4),'#201827','#d1904e',2)
                self.pen.point((a-1,d-3),'#ffedbf')
        else:
            for col in (-1,1):
                u=col*(r-2)
                for j in range(3):
                    y=3+(base-5)*j/3
                    z=3+(base-5)*(j+1)/3
                    self.fill(glass[(j+col)%4],[f(x+v,b+w) for v,w in [(0,y),(u,y),(u,z),(0,z)]],-15*j)
                    line('613a38',0,y,u,z)
                    line('613a38',0,z,u,y)
                    line(INK,0,y,u,y,2)
            line(INK,0,0,0,base,3)
            line(EDGE,-1,2,-1,base)
        for u in (-r-5,r+5):
            line(INK,u,1,u,rise,7)
            line('9a6950',u,1,u,rise,5)
            line('d3a877',u-1,2,u-1,rise)
            for y in (5,rise-3):
                line(INK,u-4,y,u+4,y,4)
                line('edc180',u-4,y+1,u+4,y+1)
        line(INK,-r-9,-3,r+9,-3,6)
        line('bc8b59',-r-9,-2,r+9,-2,3)
        line('ffe2a0',-r-9,0,r+9,0)

    def eaves(self,r,b):
        for side in range(2):
            f=self.face(side,r)
            for w,c in [(16,'553139'),(10,'342435'),(6,INK)]:
                self.fill(c,[f(-r,b),f(r,b),f(r,b-w),f(-r,b-w)])
            for u in range(-r+4,r,16):
                for c,width in [(INK,8),(OAK,5),(EDGE,2)]:
                    self.stroke(c,[f(u,b-14),f(u,b)],width)
                self.stroke('e1af71',[f(u-2,b-10),f(u+2,b-10)])

    def chimney(self,r,b,h):
        # Paired clay pots on a ringed brick stack. The base follows
        # the fall of the roof, with a folded lead apron on each side.
        cx,cy = [(24,46),(-43,-9),(-36,-12)][self.style]
        def p(u,v,z):
            return self.xy(cx+u,cy+v,b+z)
        def slate(u,v):
            return h*(1-max(abs(cx+u),abs(cy+v))/r)
        def course(t,z,depth,c):
            for side in range(2):
                def pt(u,v):
                    return p(-t,u,v) if not side else p(u,t,v)
                hi=[pt(-t,z),pt(t,z)]
                self.fill(c,hi+[pt(t,z-depth),pt(-t,z-depth)],-42*side)
                self.stroke('ddb28b' if not side else '916458',hi)
            self.fill('a87e6b',[p(x,y,z) for x,y in [(-t,-t),(t,-t),(t,t),(-t,t)]])
        for r0,tone in [(16,INK),(13,'56485a')]:
            self.fill(tone,[p(x,y,slate(x,y)) for x,y in [(-r0,-r0),(r0,-r0),(r0,r0),(-r0,r0)]])
        top=h+4
        for side in range(2):
            def wall(u,z):
                return p(-10,u,z) if not side else p(u,10,z)
            def floor(u):
                return slate(-10,u) if not side else slate(u,10)
            bottom=min(floor(10),floor(-10))
            for j in range(top,int(bottom)-7,-6):
                split=6 if ((top-j)//6)%2 else -5
                for l,q in [(-10,split),(split,10)]:
                    def stone(u,v):
                        return wall(u,max(floor(u),v))
                    pts=[stone(l,j),stone(q,j),stone(q,j-6),stone(l,j-6)]
                    self.fill('b26d51' if not side else '643846',pts,self.rng.randint(-13,15))
                    self.stroke('58333a',pts[:3])
                    self.stroke('d99673' if not side else '97604a',[stone(l+1,j-1),stone(q-1,j-1)])
        course(12,top-12,5,'85503f')
        course(14,top,9,'ba8262')
        course(15,top+3,4,'dfb685')
        # Clay flues sit in a recessed stone cap. The warm rim faces west.
        for r,tone in [(14,'ebbe84'),(12,'422b37'),(10,'805447')]:
            self.fill(tone,[p(x,y,top+4) for x,y in [(-r,-r),(r,-r),(r,r),(-r,r)]])
        for u in (6,-6):
            x,y=p(u,0,top+4)
            self.pen.ellipse((x-7,y-4,x+7,y+4),'#40232d')
            self.pen.rectangle((x-5,y-17,x+5,y),'#7f3834','#261b26')
            self.pen.line([(x-3,y-1),(x-3,y-17)],'#e09252',2)
            self.pen.line([(x+3,y-1),(x+3,y-17)],'#512635',2)
            for k,tone in [(4,'#402333'),(2,'#b26644'),(0,'#efb87a')]:
                self.pen.ellipse((x-7,y-21+k,x+7,y-13+k),tone)
            self.pen.ellipse((x-5,y-20,x+5,y-15),'#241d27','#8c4c39')

    def dormer(self,r,b,h,side):
        # The little gable rises on the slope opposite the chimney.
        f=self.face(side,r-15)
        u=0 if self.style else -5
        level=b+round(15*h/r)
        def p(x,y):
            return f(u+x,level+y)
        g=self.face(side,r-47)
        ridge=g(u,level+62)
        # Cheek and a swept copper roof, tucked into the main tiles.
        end = 1 if not side else -1
        self.fill('4e3133',[p(23*end,0),p(23*end,36),ridge])
        self.fill(INK,[p(-23,0),p(23,0),p(23,35),p(0,63),p(-23,35)])
        self.fill('b88761' if not side else '855052',[p(-20,2),p(20,2),p(20,34),p(0,59),p(-20,34)])
        self.opening(f,u,level+5,21,8)
        self.fill('344252',[p(27*end,32),ridge,p(0,66)])
        for k in range(1,6):
            self.stroke('506772',[p(4*k*end,62-5*k),ridge])
        for w,c in [(8,INK),(5,'95613f'),(2,GOLD)]:
            self.stroke(c,[p(-27,32),p(0,66),p(27,32)],w)
        self.stroke(GOLD,[p(0,66),ridge])
        self.stroke(INK,[p(-25,0),p(25,0)],6)
        self.stroke('cc9965',[p(-25,2),p(25,2)],2)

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
            colors=[('a95136','58333a'),('397772','28374d'),('866056','473743'),('4b6176','2c2d48')]
            base=colors[self.style][side]
            # Project staggered scales onto a continuous hip. Clip each
            # course against the hips so vertical joints never form rays.
            count=max(5,h//9)
            rng=Random(235+100*self.style+side)
            for i in reversed(range(count)):
                low,high=i/count,(i+1)/count
                def scale(t,q):
                    u=.5+(q-.5)/max(.0001,1-t)
                    return tile(t,max(0.,min(1.,u)))
                n=14
                for j in range(-1,n):
                    l=(j+(i%2)*.5)/n
                    rr=l+1/n
                    if rr<low*.5 or l>1-low*.5: continue
                    v=low+.23/count
                    edge=[scale(v,l),scale(low,l+.015),scale(low,rr-.015),scale(v,rr)]
                    pts=edge+[scale(high,rr),scale(high,l)]
                    color=rng.randrange(-11,14)+round(9*low)
                    self.fill(base,pts,color)
                    self.stroke('392330' if not side else '211d2b',edge)
                    self.stroke('51303a' if not side else '2b2332',[pts[0],pts[-1]])
                    self.pen.line([scale(low+.13/count,l+.014),scale(low+.13/count,rr-.014)],
                                  shade(base,color+(31 if not side else 18)))
                    if rng.randrange(4)==0:
                        self.pen.line([scale(v,l+.017),scale(low+.41/count,l+.03)],shade(base,color+24))
            for p in (a,c):
                for w,tone in [(7,INK),(5,'95613f'),(2,'e09c56'),(1,'ffe8a6')]:
                    self.stroke(tone,[p,peak],w)
            for w,tone in [(6,INK),(4,OAK),(1,'edbd71')]:
                self.stroke(tone,[a,c],w)
        if self.style<3:
            if self.style!=1: self.dormer(r,b,h,0 if not self.style else 1)
            self.chimney(r,b,h)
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
        # Enter from the south, clear of the sails on the west wall.
        if s==1:
            a.opening(f,0,4,88,32,True)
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
