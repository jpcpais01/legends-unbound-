"""Draw the Night Courier in the plane of the ruins. No imported artwork."""
from math import sin, cos, atan2, hypot, pi, tau, sqrt
from random import Random
from PIL import Image, ImageDraw
from pathlib import Path
import sys
ROOT=Path(__file__).resolve().parents[1]
# Violet-black contour, hammered brass, amethyst silk, reflected starlight.
colors="090713 181023 241630 392348 533264 79508d 946bb1 cca3df 34202e 633641 9e5751 d89061 f2c783 fff2b0 4d475d 8a8295 cfcad2 fffff1 322257 39267e 5832a2 8040c8 b963ee eda0fc fcdefd 1b6193 1f9ce0 43eafa 77ffff 143163 9c296c f555b0 ef6199 19182b 2c2540 493a65 78599a".split()
pal=[(0,0,0,0)]+[tuple(bytes.fromhex(c))+(255,) for c in colors]
def v(p,x,y): return p[0]+x,p[1]+y
def mix(p,q,t):return p[0]+t*(q[0]-p[0]),p[1]+t*(q[1]-p[1])
ORIGIN=(160,216)
# The gallery uses the same rig and a denser pen nib. It has its own
# highlights and stitching, which would turn to noise at combat scale.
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
    width=12.4-3*bias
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
    tip=-6*c
    point0=f(tip-4*c,-13)
    poly(2,f(-12,5),f(-12,-2),f(-8,-9),point0,f(2,-13),f(8,-10),f(12,-5),
         f(13,5),f(9,11),f(-6,13),b=0)
    poly(18,f(-11,3),f(-11,-1),f(-7,-8),point0,f(3,-12),f(10,-7),f(11,-1),
         f(5,1),f(1,6))
    poly(20,f(-10,-4),f(-5,-10),f(tip,-12),f(3,-12),f(9,-7),f(6,-6),f(-2,-8))
    # Long folded peak lying over the back of the hood.
    q=f(-14*c,-9+s*2)
    poly(18,q,f(-10*c,-4),f(-5*c,-1),f(0,-12),f(-9*c,-12),b=1)
    line(22,q,f(-8*c,-11),f(2,-12),f(7,-9))
    line(21,f(-11,-4),f(-6,-9),f(0,-10))
    line(6,f(-9,-8),f(-5,-10),f(0,-11))
    line(23,f(-7,-10),f(-4,-11))
    if s>-.64:
        # Keep the mouth and eyes on the same side of the nose when turning.
        off=c*8.9
        g=lambda x,y:f(off+x*(1-abs(c)*.54),y+abs(c)*.6)
        poly(0,g(-10,0),g(-5,-4),g(1,-6),g(9,-2),g(10,5),g(3,12),g(-6,9))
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
        line(11,f(-9,-4),g(-10,0),g(-8,7))
        point(g(-8,3),13)
    else:
        for i in range(-1,2):
            line(19,f(-10+5*i,-1),f(-6+5*i,2),f(-5+4*i,6))
        line(21,f(-10,-4),f(-3,-8),f(3,-8),f(8,-5))
        line(22,f(-10,1),f(-11,6),f(-7,10))
        line(10,f(-10,4),f(2,7),f(11,3))
        jewel(f(-3*c,4),4)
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


def steel(p,q,roll,lit):
    f=frame(p,atan2(q[1]-p[1],q[0]-p[0]))
    l=hypot(q[1]-p[1],q[0]-p[0])
    # The edge rolls into view as the right hand pronates into the cut.
    k=.32+.68*abs(cos(roll))
    breadth=(3.+1.68*k)*min(1,l/48)
    h=1 if cos(roll)>0 else -1
    def b(x,y):return f(x,y*h*breadth)
    line(0,f(-14,0),f(10,0),w=6)
    line(9,f(-12,0),f(9,0),w=3)
    for i in [-10,-7,-4,-1]:line(11,f(i-1,-1),f(i+1,1))
    jewel(f(-13,0),4)
    mid=10+(l-10)*.61
    poly(19,b(8,-.81),b(18,-1.02),b(mid,-.72),b(l-8,-.53),b(l+1,0),
         b(l-13,.74),b(19,1.),b(9,.83),b=0)
    poly(21,b(10,-.58),b(mid,-.64),b(l-3,-.25),b(19,.12))
    poly(26,b(17,0),b(l,0),b(l-13,.58),b(17,.92))
    line(27 if not lit else 28,b(11,.68),b(l-8,.43),b(l,0),w=2)
    line(17,b(15,.45),b(mid,.44),b(l,0))
    line(24,b(13,-.78),b(mid,-.53),b(l-9,-.38))
    if l>35:
        line(4,b(20,0),b(mid,0))
        line(23 if not lit else 17,b(24,-.26),b(mid,-.24))
        for z in [22,26,30]:point(b(z,-.18),28)
        if DENSITY>1:
            for n in range(3):
                x=20+n*6
                line(24,b(x,.0),b(x+2,-.26),b(x+5,.0),b(x+2,.26),b(x,.0))
                point(b(x+2,.0),28)
            line(17,b(38,.17),b(l-13,.07))
            line(4,b(25,.69),b(l-8,.41))
    for j in (-1,1):
        m=(.46+.54*k)*j
        poly(11,f(4,0),f(3,6*m),f(6,10*m),f(15,13*m),f(11,8*m),f(18,6*m),f(12,2*m),b=0)
        line(13,f(5,m),f(5,6*m),f(10,10*m))
        line(9,f(7,6*m),f(10,3*m),f(15,6*m))
        line(12,f(13,4*m),f(min(22,l-3),0))
    jewel(f(8,0),5)
    point(f(7,-1),17)


def ease_keys(keys,t):
    # Nonuniform Catmull-Rom interpolation through the contact poses.
    i=0
    while i<len(keys)-2 and t>keys[i+1][0]:i+=1
    k,j=keys[i:i+2]
    h=keys[max(0,i-1)]
    m=keys[min(i+2,len(keys)-1)]
    span=j[0]-k[0]
    u=clamp((t-k[0])/span)
    return [k[n]*(1-smooth(u))+j[n]*smooth(u)+u*(1-u)*((1-u)*(j[n]-h[n])*span/(j[0]-h[0])-u*(m[n]-k[n])*span/(m[0]-k[0])) for n in range(1,len(k))]
# All poses carry the weapon on the anatomical right. Coordinates relative to
# the pelvis: forward reach, lateral reach, elevation, yaw, pitch, torso, drive.
# The knuckles arrive slightly before the blade. Each cut passes through the
# locked heading at frame CONTACT, and leaves room on the other side to brake.
CONTACT=.38
READY=(16,18,42,.49,.21,-.06,0.)
ATTACK=[
 [(0,*READY),(.095,4,22,47,1.31,.10,.34,-3),(.19,-7,26,39,2.25,-.28,.88,-6),
  (.245,5,32,34,1.86,-.30,.72,-5),(.30,26,25,36,1.20,-.26,.15,1),
  (.345,39,15,41,.51,-.14,-.38,6),(.38,46,3,48,0,0,-.82,9),
  (.426,41,-10,57,-.72,.23,-1.16,11),(.49,23,-22,64,-1.54,.56,-1.37,10),
  (.595,7,-24,67,-2.14,.86,-1.53,7),(.7,12,-16,61,-1.94,.97,-1.17,5),
  (.84,22,7,48,-.31,.93,-.62,1.6),(.94,18,15,42,.36,.46,-.20,.2),(1,*READY)],
 [(0,*READY),(.1,22,-4,63,-.52,1.10,-.58,-1),(.2,8,-17,69,-1.94,.84,-1.36,-4),
  (.255,15,-18,64,-1.91,.54,-1.40,-4),(.302,28,-19,59,-1.27,.39,-1.29,-1),
  (.345,41,-10,54,-.58,.15,-1.01,5),(.38,46,3,49,0,0,-.65,8),
  (.45,30,26,42,1.02,-.26,.16,10),(.518,6,34,39,1.93,-.31,.74,8),
  (.62,-8,27,42,2.32,-.22,.96,6),(.78,-1,22,42,1.89,.1,.79,3),
  (.92,14,18,44,.68,.39,.11,.5),(1,*READY)],
 [(0,*READY),(.10,6,27,51,1.47,.37,.57,-3),(.205,-10,30,54,2.66,.14,1.46,-7),
  (.268,5,35,54,2.46,.06,1.23,-4),(.316,28,30,50,1.42,.022,.42,3),
  (.38,48,2,47,0,0,-.76,12),(.446,26,-29,46,-1.54,-.012,-1.61,14),
  (.53,-8,-26,49,-2.72,.24,-2.09,12),(.64,0,-22,59,-2.75,.72,-1.83,9),
  (.76,16,-14,57,-1.72,.92,-1.12,6),(.88,24,7,49,-.1,.69,-.38,2),(1,*READY)]
]
FAN=[
 (0,*READY),(.16,2,23,53,1.34,.83,.62,-6),(.235,8,24,56,1.14,.97,.56,-6),
 (.315,28,18,56,.41,.35,-.2,1),(.38,47,1,53,0.,0.,-.73,9),
 (.51,39,5,54,.05,.1,-.60,6),(.69,26,10,49,.24,.31,-.34,4),(1,*READY)]
NOVA=[
 (0,*READY),(.11,20,6,72,.25,1.23,-.33,1),(.245,23,3,83,.1,1.47,-.33,-2),
 (.32,30,6,76,.03,.87,-.47,0),(.38,36,4,56,.02,-.24,-.67,4),
 (.45,34,1,49,.0,-.83,-.74,9),(.535,27,2,46,.0,-.83,-.63,9),
 (.66,26,5,49,.12,-.63,-.6,6),(.865,21,15,46,.38,.38,-.2,2),(1,*READY)]
# Raise the blade from its hanging run carry into a ready stance and back.
DODGE=[
 (0,*READY),(.16,3,24,34,1.28,-.13,.37,4),
 (.34,-19,22,42,2.87,.08,.54,8),(.65,-21,23,47,2.98,.11,.43,9),
 (.84,-4,22,31,2.18,-.21,.43,6),(1,*READY)]


def joint(start,end,axis,length):
    # Equal length two-bone chain. Resolve the elbow/knee on the plane
    # specified by the pole, before projecting it onto the sprite.
    d=[b-a for a,b in zip(start,end)]
    r=max(.001,sum(k*k for k in d))
    dot=sum(x*y for x,y in zip(axis,d))/r
    ortho=[x-dot*y for x,y in zip(axis,d)]
    k=sqrt(max(0,length**2-r/4)/max(.001,sum(a*a for a in ortho)))
    return tuple(a+b*.5+m*k for a,b,m in zip(start,d,ortho))

def reach(shoulder,grip):
    v=[b-a for a,b in zip(shoulder,grip)]
    size=sqrt(sum(i*i for i in v))
    if size<.01:return grip
    extension=max(9.,min(size,37.1))
    return tuple(a+extension*b/size for a,b in zip(shoulder,v))


def foot_cycle(t,run):
    # The contact segment is linear. Heel strike, toe off, recovery and reach
    # are not evenly spaced. A run has two flight intervals, a walk has none.
    contact=.354 if run else .572
    extent=21.5 if run else 18.5
    if t<contact:
        u=t/contact
        return extent*(1-2*u),0,.41*smooth((u-.69)/.31)-.18*(1-smooth(u/.15))
    u=(t-contact)/(1-contact)
    return ease_keys([(0,-extent,0,.41),(.135,-extent-5,10 if run else 4,.83 if run else .53),
        (.31,-19 if run else -12,22 if run else 9,.98 if run else .6),
        (.51,-1,22 if run else 10,.56),(.73,17 if run else 12,13 if run else 7,-.02),
        (.906,extent+2,3,-.24),(1,extent,0,-.18)],u)


def gait(t,amount):
    if amount==0. or amount==1.:return foot_cycle(t,amount==1.)
    a,b=foot_cycle(t,False),foot_cycle(t,True)
    return tuple(i+(j-i)*amount for i,j in zip(a,b))


def coattails(hip,c,s,wind,beat,twist,run,front):
    # A divided coat of plum silk. The far panel passes behind the knees.
    for side in (-1,1):
        if (side*c>.08)!=front:continue
        origin=v(hip,-side*s*7,side*c*4)
        width=9+2*abs(s)
        drag=14+12*run+19*wind+side*2*cos(beat)
        dx=-drag*c-s*side*6+5*twist+sin(beat-side)*2
        dy=20-side*3-5*run-9*wind+3*sin(beat+side)-drag*s*.45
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
        line(4,f(0,0),f(dx*.6+3,dy*.56))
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
    poly(34,f(-w-1,2),f(-w+1,-4),f(-4,-7),f(3,-7),f(w,-3),f(w+1,3),f(1,8),b=0)
    poly(36,f(-w+1,0),f(-w+2,-4),f(-3,-6),f(3,-5),f(w-1,-1),f(-1,3))
    line(7,f(-w+1,-3),f(-3,-6),f(2,-6))
    line(11,f(-w,1),f(1,6),f(w,1))
    line(12,f(-w+1,1),f(0,5))
    line(6,f(1,4),f(w,-1))
    if j==1:
        jewel(f(-2,-1),4)
        point(f(-3,-2),13)
    if DENSITY>1:
        for i in (-1,1):
            line(15,f(i*5,-3),f(i*7,1),f(0,5))
            point(f(i*6,1),12)
            line(9,f(i*4,4.8),f(1,7))
        line(7,f(-6,-3),f(-5,-4),f(-2,-5))
        line(15,f(-6,2),f(-4,3))
        if j==-1:line(13,f(-3,-2),f(0,1),f(3,-2))


def paint(angle,state,phase):
    global im,d
    im=Image.new("P",(320*DENSITY,352*DENSITY),0)
    d=ImageDraw.Draw(im)
    # This inverse projection keeps the ray at contact parallel to the
    # requested screen heading, including the oblique compass positions.
    elevation=.685
    a=atan2(sin(angle)/elevation,cos(angle))
    s,c=sin(a),cos(a)
    def proj(f,y,z):return f*c-y*s,(f*s+y*c)*elevation-z
    def depth(p):return p[0]*s+p[1]*c
    def plus(p,q):return v(p,*q)
    def P(p,f,y,z):return plus(p,proj(f,y,z))

    transition=isinstance(state,str) and state.startswith('carry')
    transfer=isinstance(state,str) and state.startswith('link')
    run=float(state[-1])/5 if transition else float(state=='run')
    travel=transition or bool(run) or state=='walk'
    dash=state=='dash'
    swing=isinstance(state,int)
    spell=state in ('fan','nova')
    pose=swing or spell or dash or transfer
    beat=phase*tau
    breath=sin(beat) if state=='idle' else 0
    stride=cos(beat+.06) if travel else 0
    hf,hr,lift,yaw,up,twist,drive=READY
    wind=lunge=stream=dip=0.
    sway=1.08*breath
    if pose:
        if transfer:
            # Match both the ending and starting angles of the two strokes.
            # The weight first settles on the lead leg, then rebounds.
            turn=int(state[-1])
            q=smooth(phase)
            a0=ease_keys(ATTACK[turn],.57+phase*.065)
            a1=ease_keys(ATTACK[turn+1],.21-(1-phase)*.034)
            hf,hr,lift,yaw,up,twist,drive=[b+(e-b)*q for b,e in zip(a0,a1)]
            phase=.57+q*.17
        else:
            track=ATTACK[state] if swing else (DODGE if dash else FAN if state=='fan' else NOVA)
            hf,hr,lift,yaw,up,twist,drive=ease_keys(track,phase)
        wind=pulse(phase,.0,.20,.37)
        lunge=pulse(phase,.22,.46,.985)
        stream=.18*wind+.95*pulse(phase,.20,.53,1.)
        if transfer:
            wind=q
            lunge=(1.-q)*.85
            stream=.89-.63*q
        if dash:dip=pulse(phase,.0,.43,1.)
        if state=='nova':
            dip=.92*pulse(phase,.28,.5,1.)
            lift+=7*wind
        # The overhead sweep stays on the visible side of the silhouette.
        if swing:
            up+=.07*cos(a)*sin(yaw)*pulse(phase,.14,.36,.78)
        sway+=1.84*twist+2.35*wind-2.85*lunge
    elif travel:
        lag=cos(beat-.55)
        lift=39+3.1*lag+run*(2.5-2.5*stride)+1.55*sin(2*beat)
        hf=(10-11.5*stride)*(1.-run)+(-6-10.*stride)*run
        hr=16.5+1.6*sin(beat-.5)+run*3.
        yaw=(.61+.24*lag)*(1.-run)+(2.98+.11*cos(beat-.45))*run
        up=(.04-.16*lag)*(1.-run)+(-.08+.13*sin(beat-.65))*run-.24*sin(run*pi)
        twist=(.33+.14*run)*stride+.09*run
        sway=1.87*sin(beat+.67)
    else:
        hf+=1.46*cos(beat-.15)
        lift+=1.69*breath
        yaw+=.066*cos(beat-.42)
        up+=.079*sin(beat-.8)
        twist+=.058*sin(beat-.47)
    guard=1.-smooth(phase/.20)+smooth((phase-.78)/.22) if pose else 1.
    if not dash:
        # Keep the foil in the open on the forward and rear diagonals.
        narrow=max(0,2*s*c)**2
        yaw+=guard*(1.-run)*(.33*s*s-.29*c*s-narrow*(.59 if travel else .51))
        up+=guard*(1.-run)*(.14*sin(a+yaw)-.12*narrow)
        yaw+=run*(.12*s*s-.4*s*c-.36*max(0,s)**6)
        up-=run*.23*s*s
    strain=lunge+wind*.62
    lean=2.4+travel*2.35+run*7.7+dip*13.8+9*lunge-4.3*wind
    rise=45.4-5.7*strain-13.2*dip+breath*.56
    if travel:rise+=(-1.35-1.42*run)*cos(2*beat-1.43)
    hip=proj(drive,sway,rise)
    neck=(drive+lean,sway*.48,rise+26.2-3.5*strain-7*dip+breath*.75-run*2.5)
    shoulder=proj(*neck)
    head=P(shoulder,1.3+strain*4+run*2.75,0,13.8+(.67*cos(2*beat-1.5) if travel else 0))
    legs=[]
    arms=[]
    leg_angle=.52*twist if pose else -.17*stride
    for j in [1,-1]:
        base=(drive-sin(leg_angle)*j*5.2,sway+5.25*j*cos(leg_angle),rise)
        h=proj(*base)
        lateral=(5.65 if travel else 9.5)*j
        if travel:
            step,height,pitch=gait((phase+(.5 if j<0 else 0))%1,run)
            lateral+=1.4*stride
        else:
            height=0
            step=12*j
            pitch=0
            if pose:
                frontfoot=1 if state!=1 else -1
                if dash:
                    step=j*(12.+17*dip)
                    height=dip*(10.-j*5)
                    pitch=(.83 if j<0 else -.24)*dip
                elif j==1:
                    step+=(18 if frontfoot==1 else 9)*smooth((phase-.14)/.237)*(1-smooth((phase-.67)/.33))
                    height=6*pulse(phase,.10,.264,.378)+3.6*pulse(phase,.65,.79,.99)
                    if transfer:
                        step=12+15.2*(1.-q)
                        height=5.*sin(pi*q)
                    lateral+=3.8*lunge
                else:
                    pitch=.39*lunge
                    step+=12*wind-4*lunge
                    lateral-=4*wind
                    height=4.*wind
        if not travel and not dash:
            # At the two narrow three-quarter views an exact profile hides
            # one boot under the other. Open the stance through the hips.
            crouch=max(0.,1.-abs(12*c-9.5*s)/5.5)*(1.-.72*lunge)
            step-=j*7.1*crouch
            lateral+=j*3.55*crouch
        foot=proj(step,lateral,height)
        knee=joint(base,(step,lateral,height+6),(1,.19*j,.06),22.65)
        k=proj(*knee)
        legs.append((h,k,foot,pitch,.5*depth(knee)+.5*depth((step,lateral,0))))
        upper=(neck[0]-sin(twist)*j*10.65,neck[1]+cos(twist)*j*10.65,neck[2]+j*twist*1.63)
        if j==1:
            grip=(drive+hf,hr,lift)
            grip=reach(upper,grip)
            length=79.
            # The point meets the ground on the Sunburst plunge.
            if state=="nova" and up<-.1:
                length=min(length,grip[2]/-sin(up))
            blade=proj(cos(yaw)*cos(up)*length,sin(yaw)*cos(up)*length,length*sin(up))
            if hypot(*blade)<24.:
                k=24./max(.01,hypot(*blade))
                blade=blade[0]*k,blade[1]*k
            tip=plus(proj(*grip),blade)
            sword_hand=proj(*grip)
            h_ground=v(sword_hand,0,grip[2])
            t_ground=v(tip,0,grip[2]+length*sin(up))
        else:
            free=9-27*lunge+stride*(15+6*run)+wind*9
            if dash:free=-16*dip+10*(1-dip)
            aux=(-15-7*strain,42+6*strain+max(0,stride)*travel*(10+6*run)+breath*1.07)
            if state=='nova':
                # Guide the butt of the hilt on the plunge.
                clasp=pulse(phase,.01,.37,.98)
                free=free*(1-clasp)+(hf-6*cos(yaw)*cos(up))*clasp
                aux=(aux[0]*(1-clasp)+(hr-5)*clasp,aux[1]*(1-clasp)+(lift-6*sin(up))*clasp)
            grip=reach(upper,(drive+free,*aux))
        elbow=joint(upper,grip,(-1,.52*j,-.85),18.6)
        weight=depth(upper)*.33+depth(elbow)*.3+depth(grip)*.37-depth(neck)
        arms.append((j,proj(*upper),proj(*elbow),proj(*grip),weight))
    def arm(j,p,e,h,weight):
        segment(p,e,5.6,4.6)
        limb(e,h,5)
        pauldron(p,j,s,twist)
        if j==1:
            roll=.29+1.03*sin(a+yaw)*.49+.54*twist+.82*wind-.4*lunge
            steel(h,tip,roll,swing and .245<=phase<.61)
            f=frame(h,atan2(tip[1]-h[1],tip[0]-h[0]))
            poly(8,f(-5,-3),f(2,-4),f(4,1),f(1,5),f(-5,3),b=0)
            for x in [-3,-1,1]:
                line(11,f(x,-2),f(x,1))
                point(f(x,2),8)
            line(12,f(0,-3),f(3,-2),f(3,0))
    coattails(hip,c,s,stream,beat,twist,run,False)
    for h,k,p,pitch,z in sorted(legs,key=lambda l:l[-1]):
        segment(h,k,7.3,5.6)
        segment(k,v(p,0,-6),5.7,4.3,True,True)
        shoe(p,pitch,c,s)
        circ(k,5,34,0)
        line(15,v(k,-3,-1),v(k,2,-3),v(k,4,0))
        line(16,v(k,1,-3),v(k,3,-2))
        point(v(k,3,1),11)
        if DENSITY>1:
            line(15,v(k,-4,-1),v(k,-3,2),v(k,0,4),v(k,3,2))
            line(10,v(k,-3,1),v(k,-1,2),v(k,2,1))
            point(v(k,-1,0),12)
    for a0 in arms:
        if a0[-1]<0:arm(*a0)
    coattails(hip,c,s,stream,beat,twist,run,True)
    cuirass(hip,shoulder,a+twist)
    for a0 in arms:
        if a0[-1]>=0:arm(*a0)
    hood(head,a+.09*twist,c*(.13*run+.24*dip+.18*lunge-.1*wind-.035*breath),strain)
    knot=v(head,-9*c,8-s*5)
    return rgba(im),tip,sword_hand,knot,h_ground,t_ground


def rgba(image):
    image.putpalette([x for col in pal for x in col],rawmode="RGBA")
    return image.convert('RGBA')
# Store only the visible strips. The scarf is a separate strip of sky attached
# to the collar at runtime. It can keep its own momentum across animation cuts.
STATES=[('idle',24),('walk',28),('run',28),(0,26),(1,26),(2,26),('dash',12),('fan',16),('nova',26)]+[('carry'+str(i),14) for i in range(1,5)]+[('link0',9),('link1',9)]

def atlas():
    import json
    from sheets import Sheets
    atlas=Sheets(ROOT/'art/hero.png',width=4032,pal=pal,strip=21)
    for i in range(16):
        for state,n in STATES:
            for j in range(n):
                t=j/n if state in ('idle','walk','run') or str(state).startswith('carry') else j/(n-1)
                if isinstance(state,int):
                    t=CONTACT*j/10 if j<=10 else CONTACT+(1-CONTACT)*(j-10)/(n-11)
                image,tip,grip,knot,h_ground,t_ground=paint(i*pi/8,state,t)
                atlas.append(im,ORIGIN,list(map(round,tip+grip+knot+h_ground+t_ground)))
    poses=atlas.store()
    (ROOT/'art/hero.json').write_text(json.dumps(poses,separators=(',',':')))


def silk():
    """Unrolled weft of the courier's living star scarf."""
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
        for y in range(32):
            v=y/31.
            ridge=.44+sin(u*19+.25)*.15
            c=ramp(u+(v-ridge)*.19+.04*sin(v*9+u*5))
            l=.67 if v<ridge else 1.15
            if v<.23:l*=.73
            if .71<v<.81:l*=1.21
            col=tuple(min(255,round(a*l)) for a in c)
            if y in (0,31):col=(21,11,45)
            if y==1:col=(225,114,252) if u>.47 else (157,133,255)
            if y==29:col=(71,233,255) if u<.56 else (195,66,201)
            if y==30:col=(69,30,123)
            pen.point((x,y),col)
    for i in range(142):
        x=rng.randint(10,149)
        y=rng.randint(4,27)
        if i%15==1:
            pen.line((x-2,y,x+2,y),'#c57afd')
            pen.line((x,y-2,x,y+2),'#958ffe')
        pen.point((x,y),rng.choice(('#fff6ef','#ffbbff','#d89fff','#67d9ff')))
    img.save(ROOT/'art/sky_silk.png')


if __name__=="__main__":
    silk()
    atlas()
