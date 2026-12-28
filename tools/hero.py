"""Palette, star embroidery and brushes for the painted dance vignette.

The live rig and the cover use jointwork, raiment and blades.
"""
from math import sin, cos, atan2, hypot, pi, sqrt
from random import Random
from PIL import Image, ImageDraw
from pathlib import Path
ROOT=Path(__file__).resolve().parents[1]
# Violet-black contour, hammered brass, amethyst silk, reflected starlight.
colors="090713 181023 241630 392348 533264 79508d 946bb1 cca3df 34202e 633641 9e5751 d89061 f2c783 fff2b0 4d475d 8a8295 cfcad2 fffff1 322257 39267e 5832a2 8040c8 b963ee eda0fc fcdefd 1b6193 1f9ce0 43eafa 77ffff 143163 9c296c f555b0 ef6199 19182b 2c2540 493a65 78599a".split()
pal=[(0,0,0,0)]+[tuple(bytes.fromhex(c))+(255,) for c in colors]
def v(p,x,y): return p[0]+x,p[1]+y
def mix(p,q,t):return p[0]+t*(q[0]-p[0]),p[1]+t*(q[1]-p[1])
ORIGIN=(160,216)
DENSITY=1
def xy(p):return round((p[0]+ORIGIN[0])*DENSITY),round((p[1]+ORIGIN[1])*DENSITY)
def point(p,k): d.point(xy(p),k+1)
def line(k,*ps,w=1):
    width=round(w*DENSITY)
    if DENSITY>1 and w==1 and k not in (0,1,2,18):width=1
    d.line([xy(p) for p in ps],k+1,max(1,width),joint='curve')
def poly(k,*ps,b=None):
    d.polygon([xy(p) for p in ps],fill=k+1,outline=b+1 if b!=None else None,
              width=DENSITY if b in (0,1) else 1)
def circ(p,r,k,b=None,ry=None):
    if ry==None:ry=r
    x,y=xy(p)
    r*=DENSITY
    ry*=DENSITY
    d.ellipse((x-r,y-ry,x+r,y+ry),k+1,outline=b+1 if b!=None else None,width=DENSITY)
def jewel(p,r=3):
    x,y=p
    poly(10,(x,y-r),(x+r-1,y),(x,y+r),(x-r+1,y),b=0)
    line(12,v(p,-1,0),v(p,0,-r+1),v(p,1,0))
    point(p,27)
    if DENSITY>1:
        poly(25,v(p,0,-r*.55),v(p,r*.4,0),v(p,0,r*.5),v(p,-r*.4,0),b=1)
        line(26,v(p,-r*.22,0),v(p,0,-.34*r),v(p,.22*r,0))
        point(p,28)
def clamp(t):return max(0,min(1,t))
def smooth(t):
    t=clamp(t)
    return t*t*(3-2*t)
def pulse(t,l,m,h):return smooth((t-l)/(m-l))*(1-smooth((t-m)/(h-m)))
def frame(p,ang):
    c=cos(ang); s=sin(ang)
    return lambda x,y:v(p,c*x-s*y,s*x+c*y)

def segment(p,q,r,t,leather=False,braced=False):
    a=atan2(q[1]-p[1],q[0]-p[0])
    l=max(1.,hypot(q[1]-p[1],q[0]-p[0]))
    F=frame(p,a)
    h=-1 if cos(a)>=0 else 1
    f=lambda x,y:F(x*l,h*y)
    poly(8 if leather else 2,f(-.07,0),f(.08,-r),f(.42,-r-.6),f(1,-t),f(1.09,0),f(1,t),f(.25,r),f(.03,r),b=0)
    poly(9 if leather else 3,f(.15,0),f(.16,r-1),f(.43,r-1),f(.92,t-1),f(.61,0))
    line(10 if leather else 5,f(.21,r-1),f(.4,r-1),f(.6,r-2))
    if braced:
        for i in (.13,.36,.78):
            line(0,f(i,-t),f(i+.16,t))
            line(10,f(i+.05,-t),f(i+.19,t))
            line(12,f(i+.15,1),f(i+.19,t-1))
        line(7,f(.47,r-1),f(.68,t-1))
    else:
        line(1,f(.12,-r+1),f(.79,-t+1))
        line(4,f(.4,-1),f(.52,0),f(.68,-1))
def limb(p,q,r=4):
    segment(p,q,r,3,True,True)
    circ(q,4,8,0)
    line(11,v(q,-2,-1),v(q,1,-2),v(q,3,-1))
    line(9,v(q,-1,2),v(q,3,0))
    if DENSITY>1:
        # Knuckles follow the palm on the far, unarmed hand.
        for u in (-2.4,-.5,1.3):
            line(1,v(q,u,-.8),v(q,u+1,1.8))
            point(v(q,u,-1.7),11)
        line(6,v(q,-3,1),v(q,-1,3))
        point(v(q,1,3),12)
def shoe(p,angle,c,s):
    toe=frame(p,angle*c)
    def f(x,y):return toe(x*(.41+.59*abs(c))*(-1 if c<0 else 1),y+max(0,x)*s*.35)
    poly(8,f(-4,-8),f(3,-9),f(5,-5),f(10,-4),f(11,-1),f(7,0),f(-5,0),b=0)
    line(0,f(-4,-2),f(8,-2))
    line(10,f(-4,-6),f(0,-5),f(3,-6))
    line(12,f(4,-4),f(7,-4))
    point(f(-3,-6),12)
    line(5,f(-5,-5),f(-5,-1))
    # Heel spur and burnished toe cap. Near-polar views expose the toe
    # or the underside of the heel instead of shortening a side profile.
    if abs(c)<.43:
        side=1 if c>0 else -1
        g=frame(p,angle*.39*side)
        if s>0:
            poly(8,g(-5,-6),g(4,-6),g(5,1),g(3,4),g(-4,4),g(-5,2),b=0)
            line(10,g(-4,-2),g(0,-3),g(4,-2))
            line(14,g(-4,0),g(-2,-2),g(2,-2),g(4,0))
            line(11,g(-4,0),g(0,1),g(4,0))
            point(g(-2,-2),16)
        else:
            poly(8,g(-5,-7),g(5,-7),g(4,1),g(-4,1),b=0)
            line(1,g(-4,-1),g(4,-1))
            line(10,g(-3,-6),g(0,-4),g(3,-6))
            point(g(0,-4),12)
    else:
        line(6,f(7,-3),f(9,-3),f(9,-2))
        line(9,f(-4,-1),f(4,-1))
        line(11,f(-5,-4),f(-2,-4))
        point(f(-4,-4),12)
def cuirass(waist,neck,heading):
    """Faced leather lames wrap the torso. Seams, trim and glints travel around
    the ellipse rather than staying pinned to the same part of the shirt.
    """
    top=neck
    lean=atan2(top[0]-waist[0],waist[1]-top[1])
    F=frame(waist,lean)
    h=hypot(top[0]-waist[0],top[1]-waist[1])
    facing=sin(heading)
    front=cos(heading)
    rim=-1 if front>=0 else 1
    bias=abs(front)
    width=13.1-2.15*bias
    side=front*.63
    # Indigotin quilt under oxidised steel, seen between the articulated plates.
    poly(2,F(-8,4),F(-width,-h+6),F(-width+1,-h-2),F(width-3,-h-3),
         F(width,-h+4),F(8,3),b=0)
    for i in [3,2,1,0]:
        base=h*.75-.165*h*i
        w=width-i*.97
        x1=side*w
        height=6.-.4*i
        pts=[F(-w,-base-4),F(w-1,-base-4),F(w,-base+1),
             F(x1,-base+height),F(-w,-base+1)]
        poly(35 if i<2 else 3,*pts,b=0)
        poly(36 if i<2 else 4,F(-w+1,-base-3),F(x1,-base-2),F(x1,-base+height-2),
             F(-w+1,-base))
        line(6 if i%2 else 15,F(-w+1,-base+1),F(x1,-base+height-2),F(w-2,-base))
        line(1,F(-w,-base+2),F(x1,-base+height),F(w,-base+1))
        if i%2==0:
            line(11,F(-w+2,-base+1),F(x1,-base+height-1))
            point(F(x1-1,-base+height-2),13)
    # The courier's diagonal satchel sling is visible front and back.
    x0=width*(.72*facing-.31*front)
    x1=width*(-.7*facing+.17*front)
    line(1,F(x0,-h-2),F(x1,-5),w=5)
    line(9,F(x0,-h-2),F(x1,-5),w=3)
    line(11,F(x0-1,-h+1),F(x1-1,-5))
    jewel(F(.19*x0+.81*x1,-9),3)
    if abs(facing)>.26:
        bx=front*8*(1 if facing>0 else -1)
        p=F(bx,-h*.72)
        jewel(p,6 if facing<0 else 4)
        if facing<0:
            for j in [-1,1]:
                poly(11,v(p,0,1),v(p,j*8,-5),v(p,j*6,1),v(p,j,4),b=1)
                line(13,v(p,j*2,0),v(p,j*6,-3))
    # Layered ochre sash and a foreshortened belt with brass buckle.
    poly(30,F(-10,-8),F(10,-6),F(10,1),F(-10,1),b=0)
    line(32,F(-9,-7),F(0,-5),F(9,-5))
    poly(8,F(-10,-4),F(0,-2),F(10,-3),F(10,2),F(0,4),F(-10,2),b=0)
    line(10,F(-9,-3),F(-1,-1),F(8,-2))
    for j in range(5):point(F(j*4-8,1),12)
    if facing>=-.26:jewel(F(8*front,0),4)
    if abs(front)>.38 or facing>0:
        q=F(-8*facing,3)
        poly(9,v(q,-4,-1),v(q,3,-2),v(q,4,5),v(q,-3,6),b=0)
        line(11,v(q,-3,0),v(q,0,2),v(q,3,0))
        point(v(q,0,2),13)


def hood(p,a,tilt,focus):
    """A midnight cowl pulled over a three-piece mask. The point, far eye,
    brass ear guards and the shoulder fold have separate facing profiles."""
    f=frame(p,tilt)
    c=cos(a);s=sin(a)
    bias=1 if c>=0 else -1
    tip=-7*c
    point0=f(tip-4.8*c,-14.5)
    poly(2,f(-12,5),f(-12,-2),f(-8,-9),point0,f(2,-13),f(8,-10),f(12,-5),
         f(13,5),f(9,11),f(-6,13),b=0)
    poly(18,f(-11,3),f(-11,-1),f(-7,-8),point0,f(3,-12),f(10,-7),f(11,-1),
         f(5,1),f(1,6))
    poly(20,f(-10,-4),f(-5,-10),f(tip,-12),f(3,-12),f(9,-7),f(6,-6),f(-2,-8))
    # Long folded peak lying over the back of the hood.
    q=f(-15*c,-9+s*2)
    poly(18,q,f(-10*c,-4),f(-5*c,-1),f(0,-12),f(-9*c,-12),b=1)
    line(22,q,f(-8*c,-11),f(2,-12),f(7,-9))
    # The outer fold catches a rim of violet, the turn-under is indigo.
    if abs(c)>.34:
        poly(18,q,f(-10*c,-3),f(-9*c,-8),f(-4*c,-11),b=1)
        line(6,q,f(-9*c,-12),f(-5*c,-13),f(-2*c,-13))
        line(20,f(-9*c,-6),f(-3*c,-10),f(2*c,-11))
        line(21,f(-9*c,-5),f(-6*c,-8),f(-3*c,-9))
    line(21,f(-11,-4),f(-6,-9),f(0,-10))
    line(6,f(-9,-8),f(-5,-10),f(0,-11))
    line(23,f(-7,-10),f(-4,-11))
    if s>-.64:
        # Keep the mouth and eyes on the same side of the nose when turning.
        off=c*8.9
        g=lambda x,y:f(off+x*(1-abs(c)*.54),y+abs(c)*.6)
        poly(0,g(-10,0),g(-5,-4),g(1,-6),g(9,-2),g(10,5),g(3,12),g(-6,9))
        # Fold the edge of the brocade over the dark eye socket.
        for k in (-1,1):
            line(20,g(k*9,2),g(k*9,6),g(k*6,10))
            line(6,g(k*9,-3),g(k*10,3))
            if k*c<.5:
                line(11,g(k*10,0),g(k*7,4),g(k*6,8))
                point(g(k*10,1),12)
        poly(34,g(-7,1),g(8,1),g(6,7),g(0,11),g(-6,7))
        for side in (-1,1):
            if side*c>.81:continue
            u=-1 if side<0 else 1
            poly(0,g(0,-3),g(u*9,-3),g(u*7,4),g(u*2,4))
            line(25,g(u*8,-1),g(u*4,2),g(u*2,1),w=3)
            line(28,g(u*7,-1),g(u*4,1),g(u*2,1))
            point(g(u*4,0),17)
        poly(14,g(-7,4),g(0,2),g(8,4),g(4,8),g(0,11),g(-5,8),b=0)
        poly(15,g(0,3),g(7,4),g(3,7),g(0,8))
        line(16,g(-6,5),g(0,3),g(7,4))
        for k in (-1,1):
            line(1,g(2*k,6),g(k,9))
            line(6,g(k*5,5),g(k*3,7))
        poly(19,g(-11,-1),g(-8,-6),g(0,-10),g(8,-6),g(11,-1),g(0,-4),b=1)
        line(12,g(-10,0),g(-4,-3),g(0,-5),g(9,-1))
        line(13,g(0,-5),g(-4,-3))
        jewel(g(0,-5),3)
        if abs(c)>.34:
            line(11,f(-10*c,-4),g(-10*bias,0),g(-8*bias,7))
            point(g(-8*bias,3),13)
        line(21,g(-5,-6),g(0,-9),g(5,-6))
        point(g(-1,-8),22)
    else:
        for i in range(-1,2):
            line(19,f(-10+5*i,-1),f(-6+5*i,2),f(-5+4*i,6))
        line(21,f(-10,-4),f(-3,-8),f(3,-8),f(8,-5))
        line(22,f(-10,1),f(-11,6),f(-7,10))
        line(10,f(-10,4),f(2,7),f(11,3))
        x=-3*c
        line(4,f(x-6,-6),f(x-4,-3),f(x,0),f(x+7,-6))
        line(11,f(x-3,-3),f(x,1),f(x+3,-3))
        point(f(x,-3),26)
        line(12,f(x,1),f(x,8))
        jewel(f(x,4),4)
    # Near-side wing clasp.
    if abs(c)>.34:
        b=f(-4*c,1)
        poly(10,v(b,-9*bias,-6),v(b,-4*bias,-5),v(b,0,-1),v(b,1,3),
             v(b,-8*bias,-1),v(b,-4*bias,-1),b=0)
        line(12,v(b,-7*bias,-5),v(b,1*bias,2))
        point(v(b,-4*bias,-3),13)
        jewel(b,3)
    # A high storm collar, the scarf is simulated from its trailing knot.
    poly(18,f(-14,6),f(-7,8),f(0,11),f(12,7),f(11,12),f(4,14),f(-3,16),f(-13,10),b=0)
    line(21,f(-12,7),f(-3,12),f(3,12),f(10,9))
    line(26,f(-11,8),f(-6,11))
    line(22,f(2,13),f(9,11))
    jewel(f(round(-8*c),8))
    if abs(c)>.34:
        line(25,f(-11*c,7),f(-8*c,10),f(-6*c,10))
        point(f(-10*c,8),27)
    if DENSITY>1:
        # A pearl seam along the fold, and punched holes in the cheek iron.
        for j in range(5):
            point(f(-6+j*2.7,11.3+1.6*sin(pi*j/4)),26 if j%2 else 23)
        if s>-.64:
            for j in [-1,1]:
                line(15,g(3*j,6),g(1.7*j,8))
                line(35,g(3*j,5),g(1.3*j,7))
                point(g(5.5*j,4.6),17)
        line(6,f(1,-11.9),f(5,-11),f(8,-9))
        for x in range(-4,7,2):point(f(x,-10.25+.076*x*x),5)
        if abs(c)>.34:
            for j in range(3):
                line(9,v(b,-7*bias,-5+j*1.5),v(b,-4*bias,-3+j*1.3))
                point(v(b,-7*bias,-5+j*1.5),12)


def joint(start,end,axis,length):
    # Equal length two-bone chain. Resolve the elbow/knee on the plane
    # specified by the pole, before projecting it onto the sprite.
    d=[b-a for a,b in zip(start,end)]
    r=max(.001,sum(k*k for k in d))
    dot=sum(x*y for x,y in zip(axis,d))/r
    ortho=[x-dot*y for x,y in zip(axis,d)]
    k=sqrt(max(0,length**2-r/4)/max(.001,sum(a*a for a in ortho)))
    return tuple(a+b*.5+m*k for a,b,m in zip(start,d,ortho))

def coattails(hip,c,s,wind,beat,twist,run,front):
    # A divided coat of plum silk. The far panel passes behind the knees.
    for side in (-1,1):
        if (side*c>.08)!=front:continue
        origin=v(hip,-side*s*7,side*c*4)
        width=9+2*abs(s)
        drag=17+13*run+19*wind+side*2*cos(beat)
        dx=-drag*c-s*side*6+5*twist+sin(beat-side)*2
        dy=22-side*3-5*run-9*wind+2.35*sin(beat+side)-drag*s*.46
        # A long step lifts the split over the advancing knee.
        dy-=max(0,-s)*wind*14
        f=frame(origin,twist*.18)
        t=f(dx,dy)
        a,b=f(-width,-3),f(width*.71,-1)
        u=f(dx*.46-width,dy*.53)
        q=f(dx*.57+width*.62,dy*.51)
        poly(18,a,b,q,t,u,b=0)
        poly(20,a,f(2,2),f(dx*.48,dy*.51),v(t,-1,-3),u)
        line(6,a,f(dx*.63-width*.82,dy*.53),v(t,-1,-3))
        line(10,u,t,q)
        line(12,v(u,1,-1),v(t,0,-2),v(q,-1,-1))
        # A warm lining curls out at the split. The dark inlay is
        # deliberately broad enough to survive a small phone display.
        poly(4,f(-2,1),q,v(t,0,-2),v(q,-3,0))
        line(19,f(0,0),f(dx*.6+3,dy*.56))
        line(30,v(u,1,-2),v(t,0,-4),v(q,-1,-2))
        line(11,v(u,1,-1),v(t,0,-2),v(q,-1,-1))
        line(6,f(-4,1),f(dx*.34-3,dy*.41))
        point(f(dx*.42-2,dy*.56),12)
        point(v(t,0,-2),13)
        if DENSITY>1:
            line(18,f(-width+1,1),v(u,2,-1),v(t,0,-5),v(q,-1,-1))
            for j in range(4):
                point(v(mix(u,t,(j+.5)/4),0,-3),6)
            jewel(f(dx*.78,dy*.73),3)
            line(21,f(dx*.26,dy*.3),f(dx*.71,dy*.64))


def pauldron(p,j,bearing,angle):
    f=frame(p,.27*angle+.08*bearing)
    w=8 if j==1 else 7
    # Scalloped second lame behind the rim. A copper arc on the sword
    # shoulder houses a star sapphire, the left arm has a leather tie.
    poly(34,f(-w+1,2),f(-w+2,7),f(0,10),f(w,7),f(w-1,2),b=0)
    line(6,f(-w+2,5),f(0,8),f(w-1,5))
    line(11,f(-w+2,6),f(0,9))
    poly(34,f(-w-1,2),f(-w+1,-4),f(-4,-7),f(3,-7),f(w,-3),f(w+1,3),f(1,8),b=0)
    poly(36,f(-w+1,0),f(-w+2,-4),f(-3,-6),f(3,-5),f(w-1,-1),f(-1,3))
    line(7,f(-w+1,-3),f(-3,-6),f(2,-6))
    line(11,f(-w,1),f(1,6),f(w,1))
    line(12,f(-w+1,1),f(0,5))
    line(6,f(1,4),f(w,-1))
    if j==1:
        poly(35,f(-8,-2),f(-5,-6),f(3,-7),f(w-2,-3),f(0,4))
        line(11,f(-7,-3),f(-4,-6),f(3,-6),f(6,-3))
        line(6,f(0,3),f(4,-2),f(6,-2))
        line(12,f(-7,-2),f(-2,2),f(5,-3))
        jewel(f(-2,-1),4)
        line(26,f(-3,-1),f(-2,-3),f(-1,-1))
        point(f(-2,-1),28)
        point(f(-5,-4),13)
    else:
        line(4,f(-5,-2),f(0,2),f(5,-2))
        line(11,f(-4,-3),f(0,1),f(4,-3))
        point(f(0,1),12)
    if DENSITY>1:
        for i in (-1,1):
            line(15,f(i*5,-3),f(i*7,1),f(0,5))
            point(f(i*6,1),12)
            line(9,f(i*4,4.8),f(1,7))
        line(7,f(-6,-3),f(-5,-4),f(-2,-5))
        line(15,f(-6,2),f(-4,3))
        if j==-1:line(13,f(-3,-2),f(0,1),f(3,-2))


def silk():
    """Starcut's mantle. A small crown of stars sewn into the bias weave."""
    img=Image.new("RGBA",(152,32))
    pen=ImageDraw.Draw(img)
    rng=Random(882)
    sky=[(33,231,255),(43,183,255),(51,82,196),(47,26,129),(34,21,81),(60,23,92)]
    def ramp(u):
        a=clamp(u)*4.999
        l=int(a)
        return tuple(v+(w-v)*(a-l) for v,w in zip(sky[l],sky[l+1]))
    for x in range(152):
        u=x/151.
        warp=.41+.095*sin(u*13.+.8)-.089*cos(u*21.)
        spray=round(14.+4*sin(.091*x-.1)-3*cos(.14*x))
        for y in range(32):
            v=y/31.
            c=ramp(u+(v-warp)*.19+.04*sin(v*9+u*5))
            l=.67 if v<warp else 1.15
            if v<.23:l*=.73
            if .71<v<.81:l*=1.21
            dist=abs(y-spray)
            bloom=(0 if dist>8 else .22 if dist>5 else .53 if dist>=2 else .71)*sin(u*pi)
            hue=(44,36,95) if v<warp else (52,32,89)
            col=tuple(min(255,round(a*l+b*bloom)) for a,b in zip(c,hue))
            if y in (0,31):col=(21,11,45)
            if y==1:col=(225,114,252) if u>.47 else (157,133,255)
            if y==29:col=(71,233,255) if u<.56 else (195,66,201)
            if y==30:col=(69,30,123)
            pen.point((x,y),col)
    # Pinpricks are faint. The larger, irregularly spaced stars survive a
    # turn in projection without becoming isolated white flecks every frame.
    for i in range(74):
        xy=(rng.randrange(10,147),rng.randrange(4,28))
        pen.point(xy,rng.choice(('#6f53dc','#7c78dc','#a498e6','#82b0ff','#67d9ff')))
    path=[(25,11),(45,19),(59,12),(74,18),(93,9),(107,21),(123,16),(138,21)]
    for j,(x,y) in enumerate(path):
        size=[2,3,2,2,4,2,3,2][j]
        a,b=['#ffc2ff','#826af9'] if j%3!=1 else ['#cbfaff','#729eff']
        pen.line((x-size-2,y,x+size+2,y),b)
        pen.line((x,y-size-2,x,y+size+2),b)
        pen.polygon([(x-size,y),(x-1,y-1),(x,y-size-1),(x+1,y-1),(x+size,y),
                     (x+1,y+1),(x,y+size+1),(x-1,y+1)],a)
        pen.rectangle((x,y,x+1,y+1),'#fffae5')
        pen.point((x+4,y-4),a)
        pen.point((x-5,y+4),a)
    img.save(ROOT/'art/sky_silk.png')


if __name__=="__main__":
    silk()
