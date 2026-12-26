"""Small-scale ink and paint brushes used to draw the parts of the Spire's inhabitants.

The iron, cloth, fur and scale palettes share an outline but have separate
shadow colours. Coordinates are relative to the joint. x points forward on
the animal, y to its right, z towards the sky.
"""
from pathlib import Path
import pigment
from math import cos, sin, hypot, pi, tau
from random import Random
from PIL import Image, ImageDraw
import json

ART=Path(__file__).resolve().parents[1]/'art'
ANCHOR=(224,240)
DENSITY=1
FORESHORTEN=.695
INK='0d0a19'
CHALK='fff8dc'


def palette(values):
    return [INK]+values.split()


# Interior shade, dark, half, colour, light, edge, glint.
PITCH=palette('181226 211b35 312949 443758 64537a 9385a0 e9cabb')
STEEL=palette('19172b 28273f 3a3b54 515674 8388a7 b9b7cb efe5ce')
VELVET=palette('200f29 341a37 542140 84344d b84458 f4795f ffc68b')
FUR=palette('1c132d 291c40 3b2b53 574270 81638b af8aa4 f6ceab')
FLESH=palette('201329 351c37 502746 7b405b ac616e e89381 ffd29e')
LEATHER=palette('251528 402338 633847 925444 bd7955 e5a661 ffd992')
BRASS=palette('2b1d2b 51313a 895147 b47448 de9c53 f6cb7e fff2b0')
STEAM=palette('302435 503a4b 70515a 9c6e5f cb9366 eab77a fff3b0')
SILVER=palette('211d35 33314e 545370 82829c b9b7bc e2dec8 fffae9')
BONE=palette('322138 543543 895352 b47965 daac7c f5d79e fff8df')
PLUM=palette('22122e 351748 542066 7e3095 a844be e684ed ffdefb')
ROYAL=palette('221232 342060 483283 6750b4 9272da bf98fa f4cfff')
VIOLET=palette('2d1443 471d72 7131a0 9b43d2 cf6bff ffa5ff fff1ff')
RUBY=palette('321128 671836 ac263f e93a4c ff684a ffab57 fff7b5')
EMBER=palette('3a1126 74202e b9322d f36127 ff9627 ffd56b fffff1')
INDIGO=palette('15152c 1a2346 293873 3c5a95 527dc6 81bdff b6eeff')
GLACIER=palette('11283a 163c58 155478 147fa1 20c5d6 5cfbff edfff5')
SEA=palette('122536 1b3946 245656 327571 61aba1 a2dec2 eeffce')
FEATHER=palette('151b36 263655 445578 6483a0 96b8c2 c7e7d4 feffde')
BARK=palette('201828 352534 4a3641 674b4e 876855 b5936b e7bb7f')
ASH=palette('171924 272931 40383f 5e504e 87735d bda570 f2cd8a')
MOSS=palette('161c28 223333 34473a 505f42 74874e a6b658 dede82')
LEAF=palette('0f2026 123337 1f5142 3a7851 75a35b bbcb65 f2ed98')
VOID=palette('150e26 24123b 371458 52207c 8029af bc4bda fa9fff')


def off(p,x=0,y=0):
    return p[0]+x,p[1]+y


def mid(a,b,w=.5):
    return a[0]+w*(b[0]-a[0]),a[1]+w*(b[1]-a[1])


def unit(a,b):
    x,y=b[0]-a[0],b[1]-a[1]
    d=hypot(x,y) or 1
    return x/d,y/d


def bez(a,b,c,t):
    return mid(mid(a,b,t),mid(b,c,t),t)


def curve(a,b,c,n=8):
    return [bez(a,b,c,i/n) for i in range(n+1)]


def tint(c):
    return '#'+c if isinstance(c,str) else c


def xy(p):
    return round(p[0]*DENSITY)+ANCHOR[0],round(p[1]*DENSITY)+ANCHOR[1]


def line(c,*pts,w=1):
    pen.line(list(map(xy,pts)),tint(c),width=int(w)*DENSITY if w>1 else int(w),joint='curve')


def dot(c,p,r=0,h=None,edge=None,l=1):
    x,y=xy(p)
    if r<.46:
        pen.point((x,y),tint(c))
        return
    h=(h if h is not None else r)*DENSITY
    r*=DENSITY
    pen.ellipse((round(x-r),round(y-h),round(x+r),round(y+h)),
                tint(c),outline=tint(edge) if edge else None,width=l)


def poly(c,*pts,edge=None,l=1):
    pen.polygon(list(map(xy,pts)),tint(c),outline=tint(edge) if edge else None,width=l)


def band(a,b,w=1.):
    x,y=unit(a,b)
    return lambda u,v:off(mid(a,b,u),-y*v*w,x*v*w)


def arc(c,at,rx,ry,a,b,w=1,tilt=0):
    x,y=at
    n=max(6,int((abs(rx)+abs(ry))*.57))
    line(c, *[(x+rx*cos(t),y+ry*sin(t)+tilt*cos(t))
              for t in (a+(b-a)*i/n for i in range(n+1))],w=w)


def organic(pal,at,w,h,lean=0,rough=1):
    """Paint a joint, with a chipped edge and a broken band of sky light."""
    x,y=at
    def p(i,j):
        return x+w*i-lean*j,y+h*j
    contour=[p(i,j) for i,j in [(-1,-.04),(-.83,-.63),(-.44,-.89),
                                 (.08,-1.),(.61,-.77),(.92,-.42),
                                 (1,.02),(.83,.57),(.46,.93),(-.11,1),
                                 (-.67,.75),(-.94,.39)]]
    poly(pal[1],*contour)
    poly(pal[2],*contour[:8],p(.34,.48),p(-.22,.78),p(-.64,.58))
    poly(pal[3],*contour[:6],p(.5,.12),p(.21,.17),
         p(-.04,.49),p(-.38,.35),p(-.72,.47))
    poly(pal[4],*contour[1:5],p(.38,-.24),p(-.22,-.08),p(-.51,.19),p(-.82,.12))
    line(pal[5],p(-.85,-.06),p(-.63,-.44),p(-.26,-.77),p(.22,-.81))
    line(pal[3],p(.71,.51),p(.42,.79),p(.11,.88))
    if rough:
        line(pal[5],p(-.52,-.1),p(-.32,-.34),p(-.22,-.33))
        line(pal[2],p(-.39,.19),p(-.29,.17),p(-.04,.29))
        dot(pal[5],p(-.22,-.16))
        dot(pal[6],p(-.52,-.49))
    line(pal[0],*contour,contour[0])


def trunk(pal,*nodes,grain=False,hard=False):
    """A tapered stroke with lit and shaded ridges around its section."""
    basis=[]
    for i,(x,y,r) in enumerate(nodes):
        dx,dy=unit(nodes[max(0,i-1)],nodes[min(i+1,len(nodes)-1)])
        basis.append((x,y,-dy*r,dx*r))
    def side(k):
        return [(x+u*k,y+v*k) for x,y,u,v in basis]
    l=1 if (basis[len(nodes)//2][2]+basis[len(nodes)//2][3]*.71)<0 else -1
    poly(pal[1],*side(1),*side(-1)[::-1])
    for a,b,col in [(-.73,.95,2),(-.45,.84,3),(.04,.77,4),(.45,.63,5)]:
        poly(pal[col],*side(a*l),*side(b*l)[::-1])
    if hard:
        line(pal[5],*side(.81*l))
        line(pal[3],*side(-.81*l))
    if grain:
        for i in range(len(nodes)-1):
            for k,col in [(-.61,1),(-.28,3),(.21,2),(.55,5)]:
                a=side(k*l)[i]
                b=side((k+.16*sin(k*9+i*3))*l)[i+1]
                line(pal[col],a,off(mid(a,b,.42),sin(k*8),cos(k*9+i)),b)
    line(pal[0],*side(1))
    line(pal[0],*side(-1))


def talon(pal,a,b,r,curve=0):
    dx,dy=unit(a,b)
    elbow=off(mid(a,b,.45),-dy*curve,dx*curve)
    bow=off(mid(elbow,b,.49),-dy*curve*.27,dx*curve*.27)
    trunk(pal,(*a,r),(*elbow,r*.73),(*bow,r*.39),(*b,0),hard=r>4)
    if r>2.9:
        line(pal[6],off(a,-r*.51,0),off(elbow,-r*.31,-.5),bow)


def crystal(pal,a,b,w,ridge=.7):
    f=band(a,b,w)
    z=[f(0,-.58),f(ridge,-1),f(1,.08),f(ridge+.1,.87),f(.08,.72)]
    poly(pal[2],*z)
    top=f(ridge,-.12)
    poly(pal[3],z[4],f(.05,.4),top,z[3])
    poly(pal[4],z[0],z[1],top,f(.04,.1))
    poly(pal[5],z[1],z[2],top)
    poly(pal[6],f(ridge+.06,-.41),z[2],top)
    poly(pal[4],z[2],z[3],top)
    line(pal[0],*z,z[0],w=2 if w>7 else 1)
    line(pal[6],f(.34,-.65),f(ridge,-.83),f(.91,-.23))
    line(pal[5],f(.13,.21),top,f(.91,.18))
    line(pal[3],f(.11,-.47),f(.34,-.52))
    dot(pal[7],f(ridge,-.7),.76 if w>8 else 0)


def diamond(pal,c,w,h,deep=False):
    x,y=c
    a,b,d,e=(x,y-h),(x+w,y),(x,y+h),(x-w,y)
    poly(pal[1] if deep else pal[3],a,b,d,e,edge=pal[0])
    poly(pal[6],a,(x-1,y),(x-w+1,y))
    poly(pal[4],a,(x+w-1,y),(x-1,y))
    poly(pal[2],(x-1,y),(x+w-1,y),d)
    line(pal[5],e,(x,y+h-1),b)
    line(pal[0],a,b,d,e,a)
    dot(pal[7],(x-1,y-1),.6 if w>6 else 0)


def eye(pal,at,width,side=1,brow=.36):
    x,y=at
    P=lambda a,b: (x+width*side*a,y+width*b)
    poly(INK,P(-1.36,-.72),P(.96,-1.16),P(1.45,-1.01),P(1.,.51),
         P(.03,.89),P(-1.36,.51))
    line(pal[3],P(-1.,-.3),P(-.18,.24),P(.91,-brow),w=4 if width>4 else 3)
    line(pal[5],P(-.83,-.18),P(-.18,.32),P(1,-brow),w=3 if width>4 else 2)
    line(pal[7],P(-.66,0),P(-.18,.24),P(.84,-brow))
    dot('fffff2',P(.0,.11),.78 if width>5 else 0)


def roundel(metal,jewel,at,w,h):
    dot(INK,at,w+1,h+1)
    dot(metal[5],at,w,h)
    dot(metal[1],at,w-1,h-1)
    arc(metal[6],at,w-1,h-1,pi*.13,pi*.92)
    diamond(jewel,at,max(2,w-2),max(3,h-2))


class Frame:
    def __init__(self,index,seed=0):
        self.slot=index
        self.angle=index*tau/16
        self.c,self.s=cos(self.angle),sin(self.angle)
        self.r=Random(seed+37)
        self.near=1 if self.c>0 else -1
        self.order=(-self.near,self.near)

    def __call__(self,f,r=0,h=0):
        return self.c*f-self.s*r,(self.s*f+self.c*r)*FORESHORTEN-h

    def depth(self,f,r=0,h=0):
        return self.s*f+self.c*r+.21*h

    def ordered(self,points):
        return sorted(points,key=lambda p:self.depth(*p[:3]))

    def ellipse(self,ang,u,v,h=0):
        return self(cos(ang)*u,sin(ang)*v,h)

    def facing(self,angle):
        return sin(angle+self.angle)

    def sides(self,threshold=-.27):
        for k in self.order:
            if k*self.c*.74+.67*self.s>=threshold:
                yield k

    def bridge(self,fn,lo,hi,num=16):
        return [fn(lo+i*(hi-lo)/num) for i in range(num+1)]


class Cabinet:
    def __init__(self):
        self.index={}
        self.cels=[]
        self.rooms={}

    def slot(self,name,fn,count=16):
        global img,pen
        assert name not in self.index,name
        self.index[name]=[len(self.cels),count]
        for j in range(count):
            img=Image.new("RGBA",(448,432))
            pen=ImageDraw.Draw(img)
            fn(Frame(j))
            box=img.getbbox()
            assert box,(name,j)
            x,y,r,b=box
            assert min(x,y,img.width-r,img.height-b)>=1,(name,j,box)
            cut=img.crop(box)
            self.cels.append((cut,[0,0,r-x,b-y,x-ANCHOR[0],y-ANCHOR[1]]))

    def publish(self,stem,wide=3936):
        x=y=2
        high=0
        order=sorted(self.cels,key=lambda c:(-c[0].height,-c[0].width))
        for im,bb in order:
            if x+im.width+2>wide:
                x=2
                y+=high+3
                high=0
            bb[0],bb[1]=x,y
            x+=im.width+3
            high=max(high,im.height)
        assert y+high+2<=4096,y+high
        out=Image.new("RGBA",(wide,y+high+2))
        for im,bb in order:out.paste(im,tuple(bb[:2]))
        pigment.publish(out,stem)
        info=dict(names=self.index,cels=[entry[1] for entry in self.cels])
        (ART/(stem+'.json')).write_text(json.dumps(info,separators=(',',':')))
        print("Painted",len(self.index),"parts",len(self.cels),"angles",out.size)
