"""Draw the Night Courier in the plane of the ruins. No imported artwork."""
from math import sin, cos, atan2, asin, hypot, pi, tau, sqrt
from random import Random
from PIL import Image, ImageDraw
from pathlib import Path
import sys
import edgework
WEAPON=0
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
        line(11,b(15,.16),b(20,-.41),b(33,0),b(20,.44),b(15,.16))
        line(13,b(19,-.45),b(25,-.27))
        line(26,b(17,0),b(28,0))
        for z in [20,29,34]:point(b(z,-.08),28)
        line(27 if lit else 29,b(14,-.4),b(17,-.9),b(24,-.76))
        point(b(21,.03),17)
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
READY=(23,18,50,.51,.28,-.35,0.)
ATTACK=[
 [(0,*READY),(.095,4,22,47,1.31,.10,.34,-3),(.19,-7,26,39,2.25,-.28,.88,-6),
  (.245,5,32,34,1.86,-.30,.72,-5),(.30,26,25,36,1.20,-.26,.15,1),
  (.345,39,15,41,.51,-.14,-.38,6),(.38,46,3,48,0,0,-.82,9),
  (.426,41,-10,57,-.72,.23,-1.16,11),(.49,23,-22,64,-1.54,.56,-1.37,10),
  (.595,7,-24,67,-2.14,.86,-1.53,7),(.7,12,-16,61,-1.94,.97,-1.17,5),
  (.84,22,7,48,-.31,.93,-.62,1.6),(.94,18,15,42,.36,.46,-.20,.2),(1,*READY)],
 [(0,*READY),(.1,22,-4,63,-.52,1.10,-.58,-1),(.2,8,-17,69,-1.94,.84,-1.36,-4),
  (.255,15,-18,64,-1.91,.54,-1.40,-4),(.302,28,-19,59,-1.27,.39,-1.29,-1),
  (.345,41,-10,61,-.58,.15,-1.01,5),(.38,45,2,57,0,0,-.63,7),
  (.45,30,26,42,1.02,-.26,.16,10),(.518,6,34,39,1.93,-.31,.74,8),
  (.62,-8,27,42,2.32,-.22,.96,6),(.78,-1,22,42,1.89,.1,.79,3),
  (.92,14,18,44,.68,.39,.11,.5),(1,*READY)],
 [(0,*READY),(.10,6,27,51,1.47,.37,.57,-3),(.205,-2,25,55,2.66,.14,1.50,-7),
  (.268,5,35,54,2.46,.06,1.23,-4),(.316,26,26,40,1.42,.022,.42,3),
  (.38,46,2,39,0,0,-.76,14),(.446,26,-26,39,-1.54,-.012,-1.61,15),
  (.53,-8,-26,49,-2.72,.24,-2.09,12),(.64,0,-22,59,-2.75,.72,-1.83,9),
  (.76,16,-14,57,-1.72,.92,-1.12,6),(.88,24,7,49,-.1,.69,-.38,2),(1,*READY)],
 # Reversal. Turn back into the strike from the left hip. The point
 # passes through deck level, chest height, then over the right shoulder.
 [(0,*READY),(.08,19,3,44,-.16,.02,-.64,-3),(.172,3,-14,34,-1.72,-.36,-1.48,-6),
  (.217,1,-17,30,-2.16,-.37,-1.61,-6),(.27,12,-19,29,-1.69,-.35,-1.42,-3),
  (.327,37,-12,32,-.79,-.32,-1.06,9),(.38,49,2,43,.0,.01,-.72,16),
  (.428,39,19,59,.62,.44,-.25,18),(.488,32,25,73,1.23,.79,.22,14),
  (.565,26,22,82,1.46,1.23,.46,9),(.657,19,23,71,1.58,1.1,.54,6),
  (.772,9,23,56,1.99,.23,.53,4),(.895,20,20,41,.79,.07,-.04,1),(1,*READY)]
]
FAN=[
 (0,*READY),(.116,8,26,52,1.14,.47,.35,-5),
 (.202,2,28,61,1.49,.86,.73,-9),(.26,10,26,61,1.29,.94,.46,-7),
 (.335,34,11,54,.54,.42,-.34,4),(.4,48,1,52,.0,.0,-.87,11),
 (.478,40,4,52,-.092,.07,-.95,9),(.56,30,7,56,-.11,.36,-.72,5),
 (.692,18,16,56,.29,.61,-.3,1),(.85,17,23,48,.66,.23,.09,-1),(1,*READY)]
NOVA=[
 (0,*READY),(.082,13,22,47,1.02,.58,-.16,-5),
 (.16,16,10,79,.87,1.31,-.34,-5),(.267,19,6,102,.6,1.86,-.27,-1),
 (.327,25,5,97,.21,1.24,-.38,1),(.406,38,5,68,.08,.19,-.71,7),
 (.48,34,5,47,.0,-.83,-.76,13),(.55,29,6,41,.0,-.93,-.7,12),
 (.625,30,6,52,.0,-.87,-.64,10),(.72,26,11,62,.17,-.39,-.49,4),
 (.823,24,16,63,.22,.52,-.31,1),(.921,20,19,56,.52,.53,-.23,-1),(1,*READY)]
# Raise the blade from its hanging run carry into a ready stance and back.
# Recoil is a free reaction. World simulation may leave this clip for any
# action without waiting for the sword to come back down.
RECOIL=[
 (0,*READY),(.12,14,16,56,.41,.69,-.19,-3),(.28,9,13,57,-.06,1.24,.04,-6),
 (.43,13,11,52,-.19,1.10,-.01,-5),(.74,19,16,46,.39,.59,-.24,-1),(1,*READY)]
# A short fencing pass. Throw the empty hand forward and let the sword
# stretch the line of the back before it comes up from the landing.
DODGE=[
 (0,*READY),(.089,16,24,39,.94,.18,-.21,1),
 (.183,3,28,32,1.56,-.06,.21,4),
 (.27,-8,26,34,2.38,-.13,.53,7),
 (.414,-15,21,41,2.98,.0,.73,10),(.55,-16,19,44,3.01,.028,.76,9),
 (.66,-14,22,37,2.63,-.056,.63,7),
 (.75,-1,25,29,1.88,-.11,.34,4),
 (.842,15,26,31,1.22,.0,-.01,2),
 (.923,23,21,39,.72,.24,-.36,0),(1,*READY)]


def passing_leg(t,side,stagger,spread):
    # Compress, drive the front knee past the belt, stretch the heel
    # towards the landing, then let the ankle roll under the ribs.
    if side==1:
        track=[(0,stagger,0,0),(.09,stagger-4.,2.,.14),
               (.224,8.,13.,.32),(.387,11.,19.,.5),
               (.51,23.,15.,.26),(.635,34.,8.,-.18),(.723,36.,.0,-.21),
               (.82,28.,.0,.07),(.93,stagger+1.,.0,.02),(1,stagger,0,0)]
    else:
        track=[(0,-stagger,0,0),(.119,-24.,.0,.46),
               (.264,-27.,4.,.89),(.417,-32.,10.,1.18),
               (.548,-31.,14.,1.12),(.72,-26.,10.,.79),
               (.851,-22.,2.,.37),(.937,-stagger-1.,.0,.09),(1,-stagger,.0,.0)]
    f,h,pitch=ease_keys(track,t)
    r=spread+(11.-spread)*pulse(t,.0,.37,1.)
    return f,side*r,max(0.,h),pitch


def stroke(n,t):
    """Body choreography of the chain and the reversal. The two hand positions,
    torso coil, weight transfer and support-foot pivot change together.
    t is shared with the collision sweep and the trail at export time.
    """
    if WEAPON:return edgework.action(WEAPON,n,t,sys.modules[__name__])
    wind=pulse(t,.0,.20,.37)
    load=pulse(t,.22,.46,.985)
    strike=pulse(t,.23,.38,.77)
    plant=smooth((t-.14)/.237)*(1-smooth((t-.67)/.33))
    toe=pulse(t,.10,.264,.378)
    leave=pulse(t,.65,.79,.99)
    sling=.18*wind+.95*pulse(t,.20,.53,1.)
    brace=0.
    if n==0:
        # Draw from the outside hip, rolled forward onto the right foot.
        fall=.31*wind+.23*load
        pitch=.46*load
        step=33.
        landing=7*toe+4*leave
        off=8.*wind
        height=3.5*wind
        hip=.19*wind-.17*load
        free=6.7+23*wind-26*load
        out=-16-7*wind-12*load
        elbow=48+2*wind+2*load
        twist=-.27*load
        head=.05*wind-.07*load
    elif n==1:
        # A tight rising pivot, left hand guarding the ribs, leading into
        # a backhand cut with a dipped shoulder and a compact recovery.
        heave=pulse(t,.05,.335,.60)
        fall=-.38*heave+.39*pulse(t,.38,.57,.99)
        pitch=.64*load
        step=25.
        landing=3*toe+5*leave
        off=7*wind+8*load
        height=5*wind+8*pulse(t,.31,.492,.635)
        hip=-.49*wind+.52*load
        free=6.7+8*wind-19*load
        out=-16-5*wind-16*load
        elbow=48+12*wind+3*load
        twist=.31*heave
        head=-.19*heave+.1*load
    elif n==2:
        # Coil into a deep, two-handed finishing cut. Unweight the
        # back heel and turn through the strike before coming upright.
        fall=.47*wind+.76*pulse(t,.22,.43,.915)
        pitch=.78*load
        step=40.
        landing=10*toe+7*leave
        off=4*wind+3*load
        height=4*wind+4*pulse(t,.38,.57,.78)
        hip=.71*wind-.82*load
        free=6.7+5*wind-15*load
        out=-16-9*wind-14*load
        elbow=48+8*wind+8*load
        twist=-.29*strike
        head=.17*wind+.04*load
        brace=smooth((t-.01)/.135)*(1.-smooth((t-.42)/.24))
    else:
        # Keep low until just before contact, extend the back ankle and
        # let the left hand open behind as the right follows the blade.
        wind=pulse(t,.0,.225,.47)
        load=pulse(t,.24,.393,.805)
        fall=.81*wind+.22*load-.585*pulse(t,.409,.564,.888)
        pitch=.79*pulse(t,.23,.438,.89)
        step=42.
        plant=smooth((t-.155)/.225)*(1.-smooth((t-.593)/.407))
        landing=12*toe+7*leave
        off=6*wind+9*pulse(t,.31,.544,.75)
        height=4*wind+13*pulse(t,.27,.437,.632)
        hip=-.49*wind+.47*pulse(t,.33,.51,.89)
        free=6.7+16*wind-34*pulse(t,.27,.451,.934)
        out=-16-4.*wind-12.*load
        elbow=48+4*wind-9*load+9*pulse(t,.44,.667,.89)
        twist=-.48*wind+.52*pulse(t,.38,.547,.892)
        head=.14*wind-.21*pulse(t,.29,.546,.854)
        sling=wind*.51+pulse(t,.24,.462,1.)
        brace=smooth((t-.046)/.088)*(1.-smooth((t-.27)/.12))
    # Keep every component in the hand-off. Re-evaluating the stance
    # on the following stroke causes a visible one-frame foot switch.
    return (*ease_keys(ATTACK[n],t),wind,load,sling,fall,pitch,step,plant,
            landing,off,height,hip,free,out,elbow,twist,head,brace,
            pulse(t,.14,.36,.78),1.-smooth(t/.20)+smooth((t-.78)/.22))


def segue(n,t):
    # The outgoing wrist keeps its velocity for the first few frames.
    # A gentle extension of the grip prevents the blade from folding
    # through the shoulder during the change of direction.
    a=stroke(n,CONTACT+(1.-CONTACT)/3.+t*.056)
    b=stroke(n+1,.19-(1.-t)*.048)
    mix=smooth(t)
    path=[v+(u-v)*mix for v,u in zip(a,b)]
    path[2]+=sin(t*pi)*(3.6 if n==0 else .7)
    path[13]+=sin(t*pi)*2.1
    return path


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


def foot_cycle(t,amount):
    # The contact segment is linear. Heel strike, toe off, recovery and reach
    # are not evenly spaced. A run has two flight intervals, a walk has none.
    extent=18.5+3.*amount
    contact=2.*extent/(64.69+(121.47-64.69)*amount)
    if t<contact:
        u=t/contact
        return extent*(1-2*u),0,.41*smooth((u-.69)/.31)-.18*(1-smooth(u/.15))
    u=(t-contact)/(1-contact)
    return ease_keys([(0,-extent,0,.41),(.135,-extent-5,4+6*amount,.53+.3*amount),
        (.31,-12-7*amount,9+13*amount,.6+.38*amount),
        (.51,-1,10+12*amount,.56),(.73,12+5*amount,7+6*amount,-.02),
        (.906,extent+2,3,-.24),(1,extent,0,-.18)],u)


def gait(t,amount,c,s):
    step,height,pitch=foot_cycle(t,amount)
    projected=hypot(c,.685*s)
    # Match the stride distance used to advance the live animation. A
    # rising foot can swing sideways. A planted foot must stay in its lane.
    length=1.-.17*(.685*s/projected)**2
    return step*(length/projected),height,pitch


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


def travel_grip(t,run,s,c):
    """Undelayed twist drives the shoulders, the point follows later."""
    beat=t*tau
    stride=cos(beat+.06)
    lag=cos(beat-.53)
    # When running upstage the hilt can otherwise line up with the
    # waist. Let the fist drop beside the hip as the shoulder extends.
    far=max(0.,-c)*max(0.,s)
    lift=43.+3.45*lag+run*(.12-2.95*stride-10.*far)+1.55*sin(2*beat)
    forward=(15-8.8*stride)*(1.-run)+(-8.1-9.2*stride-12.*far)*run
    lateral=17.8+1.4*sin(beat-.5)+run*3.
    yaw=(.598+.192*lag)*(1.-run)+(2.945+.119*cos(beat-.45))*run
    # On a three-quarter descent, draw the elbow back and tuck the
    # fist in. The blade follows the flank past the right shoulder.
    behind=smooth((s-.33)/.413)*smooth((-c-.286)/.263)
    yaw+=.378*behind*run
    forward-=14.9*behind*run
    lateral-=12.*behind*run
    pitch=(.154-.138*lag)*(1.-run)+(-.082+.113*sin(beat-.65))*run-.245*sin(run*pi)
    if WEAPON==1:
        yaw-=.224*(1.-run)
        pitch-=.164*(1.-run)
        pitch+=.087*run
    if WEAPON==2:
        yaw+=.36*(1.-run)
        pitch+=.24*(1.-run)
        pitch-=.065*run
    twist=(.32+.17*run)*stride+.09*run
    return forward,lateral,lift,yaw,pitch,twist,2.05*sin(beat+.67)


def slant(yaw,up,a,guard,run,travel):
    # Raise the point clear of the mask on the forward and rear diagonals.
    s,c=sin(a),cos(a)
    narrow=max(0,2*s*c)**2
    yaw+=guard*(1.-run)*(.3*s*s-.29*c*s-narrow*(.49+.10*travel))
    up+=guard*(1.-run)*(.11*sin(a+yaw)-.11*narrow)
    toward=smooth((s-.14)/.72)
    across=smooth((c+.54)/.25)
    yaw+=run*(.15*s*s-.36*s*c-toward*across*(.69-1.42*min(0,c)))
    up-=run*(.21*s*s+toward*(.11+.12*max(0,-c))+.19*(1-across)*max(s,0))
    up-=.37*run*max(0.,-2.*c*s)*smooth(s/.61)
    if WEAPON:
        # Keep a free lane beside the mask. Only the guard and idle
        # hand may compensate for the camera, never a contact pose.
        yaw,up=edgework.parade(WEAPON,yaw,up,a,guard,run,travel,DENSITY>1)
    if DENSITY==1 and guard>0.:
        # Clear the far shoulder before turning to walk uphill.
        slope=smooth((-s-.49)/.311)*smooth((-c-.23)/.25)
        quarter=smooth((s-.85)/.1)*smooth(c/.26)
        settle=guard*(1.-run)
        if WEAPON==0:
            yaw+=settle*(.4*quarter+slope*(.93+.055*travel))
            up-=settle*(.094*quarter+.122*slope)
        elif WEAPON==1:
            yaw+=settle*(slope*(1.374-.133*travel)-.249*quarter)
            up+=settle*slope*(.537-.174*travel)
        else:
            yaw+=settle*slope*.152*travel
    return yaw,up


# Clip frames that replace the beginning of each action when it is
# launched from a sprint. The active edge and release keys stay identical.
MOVES=(0,1,2,3,'dash','fan','nova')
STEPS=(4,5,5,5,3,4,5)
OFFSET=(2,0,0,0,0,0,0)
RATE=(.038,.038,.038,.038,1./11,1./15,1./25)


def overstep(t,run,travel,stagger,spread,side,s,c):
    """Project a foot on its return to stance. Keep one leg supporting
    the pelvis while the other recovers instead of sliding both together.
    """
    step,h,pitch=gait((t+(.5 if side<0 else 0))%1,run,c,s)
    lateral=6.15*side+1.4*cos(t*tau+.06)*min(1.,h*.1)
    if travel<1.:
        gap=hypot(step-stagger*side,lateral-spread*side)
        support=1 if t<.5 else -1
        # The free foot comes home first. The last foot rolls onto its
        # toe before following. Both retain the height of the live cycle.
        amount=clamp(1.34*travel-(.34 if support!=side else 0.))
        step=stagger*side+(step-stagger*side)*amount
        lateral=spread*side+(lateral-spread*side)*amount
        h=amount*h+(sin(pi*amount)**2)*min(6.,gap*.24)
        pitch=pitch*amount+(.22 if side<0 else -.1)*sin(pi*amount)
    return step,lateral,h,pitch



# A relaxed blade trails the hip. The heavy back of Stormkeel pulls
# down on the wrist. The stiffer estoc can be held farther from the boot.
REST=32
EASED=(0,4,5,6)
CARRY_BACK=[
    (-11.,17.2,40.,2.83,-.34),
    (-13.,18.5,42.,2.74,-.30),
    (-10.,19.5,39.,2.88,-.414),
]


def resting_grip(s,c,breath,rock):
    hf,hr,lift,yaw,up=CARRY_BACK[WEAPON]
    rear=smooth((-c-.26)/.298)*smooth((s-.07)/.49)
    low=smooth((s-.47)/.41)*(1.-rear)
    lift+=1.29*breath+.4*rock-3.1*rear
    # Draw back the elbow behind the descending shoulder. In this
    # quarter-turn the near pauldron otherwise hides hilt AND tip.
    hf+=2.6*rock-12.*rear
    hr+=1.27*breath-11.*rear
    yaw+=.09*rock-.62*low+.48*rear-.163*low*smooth(-c/.27)
    up+=.053*breath-.078*rear-.036*low
    return hf,hr,lift,yaw,up


def salute(base,amount,s,c,breath=.0,rock=.0):
    end=resting_grip(s,c,breath,rock)
    hf,hr,lift,yaw,up=[q+(p-q)*amount for q,p in zip(base,end)]
    hr+=15.*sin(amount*pi)
    return hf,hr,lift,yaw,up



def paint(angle,state,phase,shade=None,glove=None):
    global im,d
    if isinstance(state,str) and state.startswith("link"):
        # Use the exact same contact frames at the ends of the bridge.
        if phase<=0.:return paint(angle,int(state[-1]),CONTACT+(1.-CONTACT)/3.,shade)
        if phase>=1.:return paint(angle,int(state[-1])+1,CONTACT*.5,shade)
    im=Image.new("P",(320*DENSITY,352*DENSITY),0)
    d=ImageDraw.Draw(im)
    # This inverse projection keeps the ray at contact parallel to the
    # requested screen heading, including the oblique compass positions.
    elevation=.685
    a=atan2(sin(angle)/elevation,cos(angle))
    s,c=sin(a),cos(a)
    if shade:shade.begin(c,s,elevation)
    def proj(f,y,z):return f*c-y*s,(f*s+y*c)*elevation-z
    def depth(p):return p[0]*s+p[1]*c
    def plus(p,q):return v(p,*q)

    # A running entry uses the same rig as its grounded counterpart.
    # Interpolate targets first, solve the two-bone chains only once.
    uncoil=False
    at_ease=state=='rest'
    rest_phase=phase*tau if at_ease else .0
    if at_ease:
        phase=.25
        state='kindle'
    through=state=='through'
    if through:
        # The last five steps carry the original stride through the
        # foot plant. The final cel shares a silhouette with run key 4.
        if phase>=1.:return paint(angle,'run',4./28.,shade)
        entry=phase
        phase=(7.+4.*entry)/11.
        state='dash'
        runner=4./28.-.211*(1.-entry)
        blend=smooth((phase-.572)/.395)
    arriving=isinstance(state,tuple)
    if arriving:
        action_index,support=state
        uncoil=support==2
        if uncoil and phase==0.:return paint(angle,'rest',0.,shade)
        state=MOVES[action_index]
        entry=phase
        runner=.071+.5*support+entry*.152
        phase=(OFFSET[action_index]+entry*STEPS[action_index])*RATE[action_index]
        blend=0. if uncoil else 1.-smooth(entry)
    elif not through:
        blend=0.
    getting=isinstance(state,str) and state.startswith("step")
    transition=isinstance(state,str) and state.startswith('carry')
    transfer=isinstance(state,str) and state.startswith('link')
    run=float(state[-1])/7 if transition else float(state=='run')
    travel=float(state[-1])/3 if getting else float(transition or bool(run) or state=='walk')
    greeting=state=='kindle'
    dash=state=='dash'
    swing=isinstance(state,int)
    spell=state in ('fan','nova','recoil')
    pose=swing or spell or dash or transfer
    beat=phase*tau
    breath=sin(beat) if state=='idle' else 0
    if at_ease:breath=.92*sin(rest_phase)
    rock=.5*(1.-cos(rest_phase))
    stride=cos(beat+.06) if travel else 0
    waiting=READY if greeting else (READY,edgework.RILL,edgework.KEEL)[WEAPON]
    hf,hr,lift,yaw,up,twist,drive=waiting
    wind=lunge=stream=dip=0.
    sway=-.5+1.12*breath
    cut=swing or transfer
    turn=hip_turn=nod=brace=0.
    guard=1.-smooth(phase/.20)+smooth((phase-.78)/.22) if pose else 1.
    if pose:
        if cut:
            action=stroke(state,phase) if swing else segue(int(state[-1]),phase)
            (hf,hr,lift,yaw,up,twist,drive,wind,lunge,stream,dip,heel_angle,
             lead,plant,foot_z,heel,heel_z,hip_turn,free,side,height2,turn,
             nod,brace,velocity,guard)=action
            if transfer:beat=(.57+.62*phase)*tau
            up+=.07*cos(a)*sin(yaw)*velocity
        else:
            track=DODGE if dash else FAN if state=='fan' else RECOIL if state=='recoil' else NOVA
            arm_time=min(.58,phase) if through else phase
            if dash and arriving:
                # The running hand is already behind the hip. Carry it
                # directly over the back step, clear of the leading heel.
                arm_time=.27
                guard=0.
            hf,hr,lift,yaw,up,twist,drive=ease_keys(track,arm_time)
            if WEAPON:
                amount=1.-smooth(phase/.102)+smooth((phase-.837)/.163)
                arm=(hf,hr,lift,yaw,up,twist)
                hf,hr,lift,yaw,up,twist=[k+amount*(target-p) for k,target,p in zip(arm,waiting,READY)]
            wind=pulse(phase,.0,.20,.37)
            lunge=pulse(phase,.22,.46,.985)
            stream=.18*wind+.95*pulse(phase,.20,.53,1.)
            if dash:
                wind=.63*pulse(phase,.0,.13,.31)
                lunge=pulse(phase,.062,.36,.91)
                dip=.59*pulse(phase,.0,.157,.341)+.56*lunge+.98*pulse(phase,.5,.75,1.)
                stream=1.1*pulse(phase,.03,.429,1.)
                # Narrow the rear arc at the far shoulder only when
                # that projection would hide the point in the cowl.
                wide=max(0.,s)**2
                bank=smooth((c+.58)/.44)
                lift+=11.*max(0.,c)*lunge
                yaw+=stream*(.24*s*s-.15*s*c-.79*wide*bank+.32*(1.-bank)*max(0.,s))
                up+=stream*(.23*max(0.,c)-.16*s*s-.13*max(0.,-s*c))
                nod=.24*lunge+.19*dip
                turn=-.16*lunge+.11*dip
                drive+=1.44*lunge
                # When running away, let the blade hang clear of the
                # chasing knee instead of foreshortening both into one.
                yaw-=.45*lunge*max(0.,-s)**2
                hr+=3.8*lunge*max(0.,-s)
                half_left=smooth((s-.33)/.413)*smooth((-c-.286)/.263)
                behind=half_left*(1. if arriving else pulse(phase,.147,.276,.858))
                hf-=11.5*behind
                hr-=18.8*behind
                yaw+=(.39+.32*(1.-smooth((phase-.265)/.146)))*behind
                up-=.237*behind
                # A shallower arc keeps the point out of the hood
                # before changing flanks.
                inside=smooth((s-.3)/.483)*smooth((-c+.021)/.271)*(1.-half_left)
                yaw-=.553*inside*lunge
                up-=.186*inside*lunge
                hr+=5.84*inside*lunge
            if state=='recoil':
                wind=pulse(phase,.0,.25,.93)
                lunge=0.
                stream=.36*wind
                dip=.37*wind
                nod=-.23*wind
                brace=.61*wind
            if state=='fan':
                # Gather behind the right shoulder, send the leading
                # hand out, and let the recoil fold the elbow back.
                wind=pulse(phase,.0,.217,.34)
                lunge=pulse(phase,.236,.423,.839)
                dip=.41*wind+.42*lunge
                stream=.93*pulse(phase,.226,.47,.846)
                hip_turn=.3*wind-.43*lunge
                turn=.086*wind-.12*lunge
                nod=-.107*wind+.23*lunge-.13*pulse(phase,.49,.59,.78)
                lift+=8.*max(0.,c)*wind
                yaw+=wind*(.19*s-.55*max(0.,-c))
                # Keep the edge readable as the forearm draws back
                # directly towards the viewer.
                carry=max(.0,s)**3*pulse(phase,.42,.673,.97)
                yaw+=.42*carry
                up-=.37*carry
                hr+=3.*carry
                yaw-=.35*max(.0,c)**3*wind
            if state=='nova':
                # Both hands join on the grip. The trailing knee loads
                # under a raised sword before the weight drives down.
                wind=pulse(phase,.054,.244,.391)
                lunge=pulse(phase,.291,.51,.952)
                dip=.59*pulse(phase,.0,.085,.182)+.80*pulse(phase,.346,.53,.852)
                brace=smooth((phase-.047)/.172)*(1.-smooth((phase-.692)/.20))
                hip_turn=-.14*wind-.39*lunge
                lean_side=max(0.,-s)**3
                side_lane=(1. if c>=-.11 else -1.)*lean_side
                hr+=7.*wind+9.*side_lane*lunge
                yaw+=.47*side_lane*lunge
                nod=-.25*wind+.40*lunge
                stream=1.04*pulse(phase,.091,.378,.906)
                turn=-.12*wind+.13*lunge
        sway+=1.84*twist+2.35*wind-2.85*lunge
    elif travel:
        own=travel_grip(phase,run,s,c)
        rest=(*waiting[:6],-.5)
        hf,hr,lift,yaw,up,twist,sway=[q+(p-q)*travel for p,q in zip(own,rest)]
    else:
        hf+=1.46*cos(beat-.15)
        lift+=1.34*breath+.66*sin(beat*2-.5)
        yaw+=.066*cos(beat-.42)
        up+=.082*sin(beat-.8)
        twist+=.061*sin(beat-.47)
    yaw,up=slant(yaw,up,a,guard,run,travel)
    if DENSITY==1 and guard>0.:
        if WEAPON==1:
            hf-=1.9*guard*(1.-travel)
            lift-=.9*guard*(1.-travel)
        # Bring the pommel out beside the hood, taking the weight
        # closer to the hip for the two straight blades.
        forward=smooth((-s-.49)/.311)*smooth((-c-.23)/.25)*guard*(1.-run)
        hf-=forward*((9.,16.,3.)[WEAPON]*(1.-travel)+3.*travel)
        hr+=forward*((7.,13.,3.)[WEAPON]*(1.-travel)+6.5*travel)
        lift-=forward*((5.,8.,1.)[WEAPON]*(1.-travel)+3.*travel)
    if transition:
        # Lead with the elbow as the blade passes the far shoulder.
        # Keep the inside wrist clear even at a held half-stick jog.
        arc=max(0.,-sin(a+yaw))**2*smooth((-c-.20)/.25)
        arc*=sin(run*pi)**.41
        arc*=1.-smooth((-s-.52)/.283)
        back=smooth((.39-s)/.49)
        lift+=4.65*arc
        hf+=(2.-6.*back-5.*smooth((run-.20)/.63)*(1.-back))*arc
        hr+=(2.3*back-.7)*arc
        # The point drops a fraction later than the hand on the last
        # half-step, clearing the trailing shoulder on the way down.
        late=(.273+.096*stride)*smooth((run-.694)/.163)
        up+=(.47+(.461+late)*max(.0,s)+.162*smooth(-s/.5))*arc
    if not cut:
        free=(6.7+3.3*travel)-24*lunge+stride*(14+6*run)*travel+wind*11
        side=-16-6*(lunge+wind*.62)
        height2=48-4*travel+6*(lunge+wind*.62)+max(0,stride)*travel*(9+6*run)+breath*1.07
        if state=='fan':
            free,side,height2=ease_keys([(0,6.7,-16,48),(.192,31,-13,56),
                (.30,28,-19,52),(.43,-12,-27,46),(.57,-9,-24,42),
                (.77,4,-21,39),(1,6.7,-16,48)],phase)
        if dash:
            free,side,height2=ease_keys([
                (0,6.7,-16,48),(.164,21,-24,37),(.33,36.,-18,47.),
                (.493,41.,-12,54.),(.67,32,-14,47),
                (.78,22.,-18.,31.),(.93,8,-17.,43.),(1,6.7,-16,48)],phase)
    if greeting:
        # The right hand takes the edge away from the animal. Shift
        # weight onto the lead foot first, then offer the empty hand.
        lower=smooth((phase-.279)/.349)
        caress=smooth((phase-.65)/.35)
        reach_out=smooth((phase-.271)/.387)
        yield_arm=smooth(phase/.25)
        brace=0.
        if WEAPON and yield_arm<1.:
            rest=edgework.RILL if WEAPON==1 else edgework.KEEL
            hf+=rest[0]-READY[0]
            hr+=rest[1]-READY[1]
            lift+=rest[2]-READY[2]
            yaw+=rest[3]-READY[3]
            up+=rest[4]-READY[4]
        hf,hr,lift,yaw,up=salute((hf,hr,lift,yaw,up),yield_arm,s,c,breath,rock)
        lift-=11.*lower
        twist+=(.24-twist)*yield_arm+.27*lower+.09*caress
        nod=.23*yield_arm+.24*lower+.086*caress
        drive=2.75*lower-3.1*pulse(phase,.238,.335,.455)+1.2*caress
        sway+=1.36*lower
        free=6.7+40.5*reach_out+4.75*caress
        side=-16.+7.75*reach_out+1.4*caress
        height2=48.+4.4*sin(pi*reach_out)+.4*reach_out-1.6*caress
        beat*=.83
        if at_ease:
            beat+=rest_phase
            # Exhale into the supporting hip. The off arm swings in a
            # smaller arc than the laden wrist. Both boots stay planted.
            sway-=1.51*breath+1.23*rock
            drive-=2.2*rock
            free+=3.86*breath-1.6*rock
            side-=1.64*rock
            height2-=2.1*breath+2.6*rock
            twist-=.119*breath+.04*rock
            nod+=.072*sin(2.*rest_phase)-.14*rock
            turn+=.062*breath
    if uncoil:
        # A first cut, a step, a fan or a ground strike can start from
        # low guard without visiting the high, forward pointing idle.
        u=1.-smooth(entry)
        hf,hr,lift,yaw,up=salute((hf,hr,lift,yaw,up),u,s,c)
        if state=='nova':
            lift+=10.*sin(entry*pi)
            up+=.56*sin(entry*pi)
        twist+=(.24-twist)*u
        sway+=(-.5-sway)*u
        free+=(6.7-free)*u
        side+=(-16.-side)*u
        height2+=(48.-height2)*u
        nod+=(.23-nod)*u
        drive*=1.-u
        lunge*=1.-u
        turn*=1.-u
        dip*=1.-u
        brace*=1.-u
        stream*=1.-u
        wind*=1.-u
    if blend:
        form=travel_grip(runner,1.,s,c)
        ty,tu=slant(form[3],form[4],a,1.,1.,1.)
        old=(*form[:3],ty,tu,*form[5:])
        goal=(hf,hr,lift,yaw,up,twist,sway)
        hf,hr,lift,yaw,up,twist,sway=[v+(u-v)*blend for u,v in zip(old,goal)]
        # Clear the far shoulder before a backhand. Never rotate through
        # the torso just because the rear path has a shorter angle.
        if state in (1,3,'nova'):
            lift+=sin(entry*pi)*(13. if state==1 else 6.)
            up+=sin(entry*pi)*(.68 if state==3 else .34)
        ts=cos(runner*tau+.06)
        free+=(10+20*ts-free)*blend
        side+=(-16.-side)*blend
        height2+=(44+max(0,ts)*15.-height2)*blend
        drive*=1.-blend
        turn*=1.-blend
        nod*=1.-blend
        brace*=1.-blend
        stream*=1.-blend
        dip*=1.-blend
        wind*=1.-blend
        lunge*=1.-blend
    strain=lunge+wind*.62
    lean=4.35+travel*1.15+run*7.4+dip*13.8+8*lunge-5.*wind
    if cut:lean-=dip*6.8
    elif state=='recoil':lean-=11.*wind
    elif dash:lean+=4.5*lunge+3.*wind
    rise=43.6+1.74*travel-4.5*strain-12.4*dip+breath*.56
    if at_ease:lean-=1.8*rock
    if greeting:
        # Rest on the trailing knee. The final eight cels are a small
        # returnable caress from just above the nose to the near ear.
        lean+=9.9*lower+2.25*caress
        rise-=21.45*lower+.6*caress
        dip=.35*lower
    if dash:rise+=4.*lunge-2.63*dip
    if state=='nova':
        rise+=14.4*wind
        lean-=2.2*wind
    if state=='fan':lean+=3.8*lunge-4.1*wind
    if travel:rise+=travel*(-1.35-1.42*run)*cos(2*beat-1.43)
    if blend:
        run=blend
        rise+=(45.34-2.77*cos(2*runner*tau-1.43)-rise)*blend
        lean+=(12.9-lean)*blend
        # The coat keeps travelling after the shift in body weight.
        beat+=atan2(sin(runner*tau-beat),cos(runner*tau-beat))*blend
    hip=proj(drive,sway,rise)
    neck=(drive+lean,sway*.48,rise+26.2-3.5*strain-7*dip+breath*.75-run*2.5)
    shoulder=proj(*neck)
    skull=(neck[0]+1.3+strain*4+run*2.75,neck[1],
           neck[2]+13.8+(.67*cos(2*beat-1.5)*(travel+blend)))
    head=proj(*skull)
    if shade:shade.body((drive,sway,rise),neck,skull,stream,beat,run)
    legs=[]
    arms=[]
    leg_angle=(-.17*stride)*travel+(.47*twist+hip_turn)*(1.-travel)
    if blend:leg_angle+=(-.17*ts-leg_angle)*blend
    # Open a fencer's stagger into a wider lateral plant as the near leg
    # turns between the camera and its partner. Commit that lead leg to
    # the lunge and let the off foot roll onto its toes.
    side_on=smooth((abs(s)-.53)/.30) if c*s>=0 else 0
    stagger=17.4-13.0*side_on
    spread=10.+5.35*side_on+2.25*abs(s)**8
    if c*s<0:stagger-=3.66*abs(s)
    else:
        near=smooth(abs(s)/.5)*(1.-side_on)
        spread-=near*1.65
        stagger+=near*4.62
    # In a three-quarter thrust the lead boot would land directly in
    # line with the support knee. Displace both foot targets in the
    # plane of the deck, then solve the bent legs in their new planes.
    opening=0.
    if cut:
        sign=1 if stagger*c-spread*s>=0 else -1
        fx=2.*stagger+(lead-stagger)*plant-heel+(17.-stagger)*lunge
        fy=2.*spread+4.*(lunge+wind)+hip_turn*13.
        width=sign*(fx*c-fy*s)
        oblique=smooth((s*c-.23)/.17)*smooth((abs(s)-.52)/.25)
        away=oblique if s<0 else 0.
        opening=sign*max(0.,19.+(9.+8.*oblique)*lunge-width)
    for j in [1,-1]:
        base=(drive-sin(leg_angle)*j*5.2,sway+5.25*j*cos(leg_angle),rise)
        h=proj(*base)
        lateral=spread*j
        if travel:
            step,lateral,height,pitch=overstep(phase,run,travel,stagger,spread,j,s,c)
        else:
            height=0
            step=stagger*j
            pitch=0
            if pose:
                if cut:
                    if j==1:
                        step+=(lead-stagger)*plant
                        height=foot_z
                        pitch=-.05*foot_z
                        lateral+=4.*lunge+hip_turn*7
                    else:
                        pitch=heel_angle
                        step+=heel-(17.-stagger)*lunge
                        lateral-=4*wind+hip_turn*6.
                        height=heel_z
                    offset=opening*(.66 if j==1 else -.34)
                    step+=c*offset
                    lateral-=s*offset
                    if j==1:
                        tuck=away*lunge*21.
                        step+=s*tuck
                        lateral+=c*tuck
                    elif s>0:
                        step+=s*oblique*3*lunge
                        lateral+=c*oblique*3*lunge
                elif state=='recoil':
                    step-=4.*wind
                    if j==1:
                        pitch=-.34*wind
                        height=2.5*wind
                elif dash:
                    step,lateral,height,pitch=passing_leg(phase,j,stagger,spread)
                    lateral+=max(0.,-s)*j*lunge*4.8
                elif state in ('nova','fan'):
                    # Give the free knee and the trailing ankle separate
                    # paths. Both settle into the stance before release.
                    if state=='nova':
                        stretch=smooth((phase-.194)/.253)*(1.-smooth((phase-.697)/.26))
                        if j==1:
                            height=23.*pulse(phase,.107,.269,.453)+5.*pulse(phase,.69,.829,.959)
                            step+=stretch*(35.-stagger)
                            lateral+=5.*lunge
                            pitch=.31*wind-.19*pulse(phase,.31,.405,.478)
                        else:
                            height=11.*pulse(phase,.149,.296,.507)
                            pitch=.87*wind+.49*lunge
                            step+=5.*wind-(19.-stagger)*lunge
                            lateral-=2.6*wind+2.*lunge
                    elif j==1:
                        step+=(36.-stagger)*smooth((phase-.154)/.233)*(1.-smooth((phase-.591)/.322))
                        height=13.4*pulse(phase,.083,.237,.389)+6.4*pulse(phase,.62,.739,.917)
                        lateral+=5.9*lunge
                        pitch=-.28*pulse(phase,.221,.319,.393)
                    else:
                        pitch=.66*lunge
                        step+=3.6*wind-(21.-stagger)*lunge
                        lateral-=4.2*wind
                    # Separate the heels in a foreshortened thrust.
                    if c*s>.0:
                        lane=smooth((abs(s)-.536)/.265)
                        slanting=lane*max(.0,(20.-((36.+19.)*abs(c)-28.*abs(s)))*.54)
                        lateral+=j*lunge*slanting*.59
                        step-=j*lunge*slanting*.81
        if greeting:
            plant=smooth((phase-.243)/.223) if j==1 else lower
            step+=((22.2 if j==1 else -18.)-step)*plant
            lateral+=(j*10.4-lateral)*plant
            height=7.*sin(pi*plant) if j==1 else 4.1*plant
            pitch=(.22*sin(pi*plant) if j==1 else .82*plant)
        if blend:
            before=overstep(runner,1.,1.,stagger,spread,j,s,c)
            after=step,lateral,height,pitch
            step,lateral,height,pitch=[p+(q-p)*blend for p,q in zip(after,before)]
            if not through:height+=3.*sin(pi*blend)
        foot=proj(step,lateral,height)
        posture=.41 if j==1 else 1.05-.49*lunge
        posture+=(.23-posture)*(travel+blend)
        knee=joint(base,(step,lateral,height+6),(1,posture*j,.10),22.45)
        if greeting and j<0:
            rest=(3.66,-11.75,5.25)
            knee=tuple(k+lower*(p-k) for p,k in zip(rest,knee))
        k=proj(*knee)
        if shade:shade.leg(base,knee,(step,lateral,height),pitch)
        legs.append((h,k,foot,pitch,.5*depth(knee)+.5*depth((step,lateral,0))))
        upper=(neck[0]-sin(twist)*j*10.65,neck[1]+cos(twist)*j*10.65,neck[2]+j*(twist*1.63+turn*11.))
        if j==1:
            grip=(drive+hf,hr,lift)
            grip=reach(upper,grip)
            length=edgework.LENGTHS[WEAPON]
            # Keep the actual tip out of the deck. The Sunburst plunge
            # sinks the blade progressively to its rune, then draws it out.
            if state=="nova" and up<-.1:
                length=min(length,grip[2]/-sin(up))
            else:
                up=max(up,-asin(clamp((grip[2]-2.75)/length)))
            stroke_axis=(cos(yaw)*cos(up)*length,sin(yaw)*cos(up)*length,length*sin(up))
            if state=='nova':
                # The point bites the floor and remains planted through
                # the second compression of the elbows. Widen the lane
                # on upstage strikes to clear the back of the helmet.
                weight=smooth((phase-.384)/.093)*(1.-smooth((phase-.601)/.123))
                target=(80.-15.*lean_side,4.+44.*side_lane,.0)
                stroke_axis=tuple(k+weight*(b-h-k) for k,b,h in zip(stroke_axis,target,grip))
            blade=proj(*stroke_axis)
            whole_tip=tuple(g+l for g,l in zip(grip,stroke_axis))
            if shade:shade.blade(grip,whole_tip)
            if hypot(*blade)<24. and not (state=='nova' and weight>.99):
                k=24./max(.01,hypot(*blade))
                blade=blade[0]*k,blade[1]*k
            tip=plus(proj(*grip),blade)
            sword_hand=proj(*grip)
            fist=grip
            h_ground=v(sword_hand,0,grip[2])
            # Foreshortening the glint cannot extend gameplay reach.
            t_ground=proj(whole_tip[0],whole_tip[1],0)
        else:
            target=(drive+free,side,height2)
            if brace>0.:
                axis=(cos(yaw)*cos(up),sin(yaw)*cos(up),sin(up))
                if state=='nova':
                    axis=tuple(v/max(1.,hypot(*stroke_axis)) for v in stroke_axis)
                target=tuple(t+(k-8.6*d-t)*brace for t,k,d in zip(target,fist,axis))
            grip=reach(upper,target)
            if greeting and not at_ease and glove is not None:
                # Palm centre as drawn on screen plus the actual height.
                glove.append(list(map(round,(*proj(*grip),grip[2]))))
        pole=(-1.,-.77,-.32) if greeting and j<0 else (-1.,.52*j,-.85)
        elbow=joint(upper,grip,pole,18.6)
        if shade:shade.arm(upper,elbow,grip)
        weight=depth(upper)*.33+depth(elbow)*.3+depth(grip)*.37-depth(neck)
        arms.append((j,proj(*upper),proj(*elbow),proj(*grip),weight))
    def arm(j,p,e,h,weight):
        segment(p,e,5.7,4.75)
        limb(e,h,5)
        elbow_wrap=frame(e,atan2(h[1]-e[1],h[0]-e[0]))
        if hypot(e[0]-h[0],e[1]-h[1])>9:
            g=elbow_wrap
            poly(8,g(0,-4),g(4,-5),g(9,0),g(4,5),g(0,4),b=1)
            line(10,g(1,-4),g(5,0),g(1,4))
            line(11,g(3,-4),g(7,0),g(3,4))
            point(g(5,0),12)
            if j==1:point(g(4,0),26)
        pauldron(p,j,s,twist)
        if j==1:
            roll=.29+1.03*sin(a+yaw)*.49+.54*twist+.82*wind-.4*lunge
            light=swing and .245<=phase<.61
            if WEAPON: (edgework.reed if WEAPON==1 else edgework.keel)(sys.modules[__name__],h,tip,roll,light)
            else:steel(h,tip,roll,light)
            f=frame(h,atan2(tip[1]-h[1],tip[0]-h[0]))
            poly(8,f(-5,-3),f(2,-4),f(4,1),f(1,5),f(-5,3),b=0)
            for x in [-3,-1,1]:
                line(11,f(x,-2),f(x,1))
                point(f(x,2),8)
            line(12,f(0,-3),f(3,-2),f(3,0))
        elif greeting:
            g=lambda x,y:v(h,x*c-y*s,(x*s+y*c)*elevation+.19*x)
            poly(8,g(-3,-4),g(3,-3),g(8,-2),g(7,3),g(2,4),g(-3,3),b=0)
            for x in [2,4,6]:
                line(10,g(x,-2.62),g(x+.6,-.6),g(x,2.4))
                point(g(x,1),12)
            line(12,g(-2,-2.57),g(1,-2.85))
            point(g(1,-.5),27)
    coattails(hip,c,s,stream,beat,twist,run,False)
    for h,k,p,pitch,z in sorted(legs,key=lambda l:l[-1]):
        segment(h,k,7.3,5.6)
        g=frame(h,atan2(k[1]-h[1],k[0]-h[0]))
        line(4,g(3,4),g(10,4),g(13,2))
        line(1,g(8,-5),g(12,5))
        line(9,g(9,-4),g(13,5))
        point(g(11,2),11)
        segment(k,v(p,0,-6),5.7,4.3,True,True)
        shoe(p,pitch,c,s)
        circ(k,5,34,0)
        line(35,v(k,-3,1),v(k,0,3),v(k,3,1))
        line(10,v(k,-3,0),v(k,0,2),v(k,3,0))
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
    hood(head,a+.09*twist,c*(.038+.13*run+.21*dip+.13*lunge-.1*wind-.035*breath+nod),strain)
    knot=v(head,-9*c,8-s*5)
    return rgba(im),tip,sword_hand,knot,h_ground,t_ground


def rgba(image):
    image.putpalette([x for col in pal for x in col],rawmode="RGBA")
    return image.convert('RGBA')
# Store only the visible strips. The scarf is a separate strip of sky attached
# to the collar at runtime. It can keep its own momentum across animation cuts.
STATES=([('idle',40),('walk',28),('run',28),(0,26),(1,26),(2,26),(3,26),
         ('dash',12),('fan',16),('nova',26)]
        +[('carry'+str(i),12) for i in range(1,7)]
        +[('step1',12),('step2',12),('link0',9),('link1',9),('recoil',9)]
        +[((action,foot),count) for foot in range(2) for action,count in enumerate(STEPS)]
        +[('through',5),('kindle',33),('rest',REST)]
        +[((action,2),STEPS[action]) for action in EASED])


def at_time(state,n,j):
    if isinstance(state,int):
        return CONTACT*j/10 if j<=10 else CONTACT+(1-CONTACT)*(j-10)/(n-11)
    cyclic=state in ('idle','walk','run','rest') or str(state).startswith(('carry','step'))
    return j/n if cyclic or isinstance(state,tuple) else j/(n-1)


def atlas():
    # Keep one source of truth for the game, portraits, contacts and shade.
    import folio
    from vestments import loom
    loom(pal)
    folio.build(ROOT/'art')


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
    atlas()
