"""Draw the Night Courier in the plane of the ruins. No imported artwork."""
from math import sin, cos, atan2, hypot, pi, tau, sqrt
from random import Random
from PIL import Image, ImageDraw
from pathlib import Path
import sys
ROOT=Path(__file__).resolve().parents[1]
# Violet-black contour, hammered brass, amethyst silk, reflected starlight.
colors="090713 181023 241630 392348 533264 79508d 946bb1 cca3df 34202e 633641 9e5751 d89061 f2c783 fff2b0 4d475d 8a8295 cfcad2 fffff1 322257 39267e 5832a2 8040c8 b963ee eda0fc fcdefd 1b6193 1f9ce0 43eafa 77ffff 143163 9c296c f555b0".split()
pal=[(0,0,0,0)]+[tuple(bytes.fromhex(c))+(255,) for c in colors]
def v(p,x,y): return p[0]+x,p[1]+y
def mix(p,q,t):return p[0]+t*(q[0]-p[0]),p[1]+t*(q[1]-p[1])
def xy(p):return round(p[0]+160),round(p[1]+180)
def point(p,k): d.point(xy(p),k+1)
def line(k,*ps,w=1):d.line([xy(p) for p in ps],k+1,w,joint='curve')
def poly(k,*ps,b=None): d.polygon([xy(p) for p in ps],fill=k+1,outline=b+1 if b!=None else None)
def circ(p,r,k,b=None,ry=None):
    if ry==None:ry=r
    x,y=xy(p)
    d.ellipse((x-r,y-ry,x+r,y+ry),k+1,outline=b+1 if b!=None else None)
def jewel(p,r=3):
    x,y=p
    poly(10,(x,y-r),(x+r-1,y),(x,y+r),(x-r+1,y),b=0)
    line(12,v(p,-1,0),v(p,0,-r+1),v(p,1,0))
    point(p,27)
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
def shoe(p,angle,c,s):
    toe=frame(p,angle*c)
    def f(x,y):return toe(x*(.41+.59*abs(c))*(-1 if c<0 else 1),y+max(0,x)*s*.35)
    poly(8,f(-4,-8),f(3,-9),f(5,-5),f(10,-4),f(11,-1),f(7,0),f(-5,0),b=0)
    line(0,f(-4,-2),f(8,-2))
    line(10,f(-4,-6),f(0,-5),f(3,-6))
    line(12,f(4,-4),f(7,-4))
    point(f(-3,-6),12)
    line(5,f(-5,-5),f(-5,-1))
def mantle(p,ang,back):
    f=frame(p,ang)
    # Fitted cuirass, separate articulated gorget, girdle and sash.
    poly(2,f(-10,-29),f(6,-30),f(12,-25),f(10,-15),f(7,-8),f(9,3),f(-9,4),f(-12,-19),b=0)
    poly(4,f(-8,-27),f(7,-28),f(10,-24),f(7,-18),f(-1,-14),f(-9,-17))
    poly(5,f(1,-25),f(9,-26),f(9,-21),f(4,-17),f(2,-19))
    line(7,f(7,-26),f(10,-25),f(10,-23))
    for j in range(3):
        y=-22+j*5
        line(1,f(-10,y),f(3,y+5),f(9,y+2),w=2)
        line(10 if not j else 5,f(-10,y),f(3,y+5),f(9,y+2))
        point(f(4,y+4),12 if not j else 7)
    line(9,f(-7,-27),f(7,-7),w=3)
    line(11,f(-6,-27),f(8,-7))
    if back:jewel(f(0,-19),5)
    poly(8,f(-10,-7),f(9,-9),f(9,-3),f(-10,-1),b=0)
    line(11,f(-9,-6),f(8,-8))
    for x in [-7,-2,4,7]:point(f(x,-4-x*.1),12)
    jewel(f(4,-5))
    circ(f(-8,-2),3,9,0)
    point(f(-8,-3),12)
def hood(p,s,ang,c):
    f=frame(p,ang)
    # Pointed, quilted hood with a slit of reflected sky.
    poly(2,f(-13,6),f(-10,-7),f(-4,-12),f(4,-11),f(10,-7),f(12,0),f(10,9),f(-5,11),b=0)
    poly(18,f(-11,1),f(-9,-6),f(-4,-10),f(4,-10),f(9,-6),f(10,-1),f(-6,4))
    poly(20,f(-8,-6),f(-4,-10),f(3,-10),f(9,-5),f(10,-2),f(2,-6))
    line(21,f(-8,-7),f(-4,-10),f(3,-10),f(8,-7))
    line(6,f(-3,-10),f(1,-10),f(5,-8))
    for i in range(3):
        line(19,f(-10+i*4,-5),f(-5+i*4,-3),f(0+i*4,2))
    for j in range(3):
        line(1,f(-10+4*j,-4-j),f(-7+4*j,-4-j),f(-3+4*j,0-j))
        line(20,f(-10+4*j,-5-j),f(-7+4*j,-5-j),f(-3+4*j,-1-j))
        point(f(-7+4*j,-5-j),6)
    line(22,f(-10,-5),f(-11,0),f(-12,3))
    if s>-.7:
        off=round(c*8.6)
        g=lambda x,y:f(off+x*(1-abs(off)*.055),y)
        poly(0,g(-9,0),g(1,-4),g(8,-1),g(7,8),g(2,11),g(-7,8))
        poly(4,g(-7,5),g(3,3),g(7,4),g(3,9),g(-4,7))
        line(7,g(2,4),g(6,4),g(4,6))
        line(16,g(-4,5),g(3,6),g(0,8))
        line(12,g(-8,0),g(0,-4),g(8,-1))
        line(27,g(-6,1),g(-2,2),g(0,2),w=2)
        line(17,g(-4,1),g(-1,2))
        if abs(off)<7:line(28,g(4,2),g(6,1))
        jewel(g(0,-4),3)
        line(11,f(-9,-2),g(-8,0),g(-6,7))
        line(15,g(6,6),g(4,8))
    else:
        line(5,f(0,-9),f(6,-6),f(9,-1))
        line(10,f(-9,3),f(2,1),f(10,4))
        jewel(f(2,2))
    poly(3,f(-13,5),f(-7,8),f(3,10),f(10,8),f(8,13),f(-1,15),f(-12,10),b=0)
    line(21,f(-10,7),f(-3,11),f(6,11))
    line(23,f(3,11),f(8,10))
    jewel(f(round(-8*c),6))
def tail(p,t,run,s,blast,c):
    # A strip of night sky, pleated and tapered, driven by two waves.
    n=99
    xs=[]
    for i in range(n):
        u=i/(n-1)
        a=tau*(u*1.36-t)
        h=6+5*u+sin(a+.46)*2-10*smooth((u-.83)/.18)
        x=-(67+27*run+27*blast)*u*(c+.27*s*s)+s*8*sin(a)*u
        x-=s*s*(19*sin(u*pi)+9*sin(a+.45)*u)
        y=(13*run+20*blast-6)*-u+sin(a)*u*12+5*sin(u*3.6-t*tau)*u-6*u-s*(26+13*run)*u
        xs.append((v(p,x,y),h))
    for i,(q,h) in enumerate(xs):
        u=i/(n-1)
        ink=25 if u<.25 else 19 if u<.5 else 18 if u<.72 else 3
        line(1,v(q,0,-h-1),v(q,0,h+1),w=2)
        line(ink,v(q,0,-h),v(q,0,h),w=2)
        line(27 if u<.23 else 26 if u<.46 else 20 if u<.63 else 2,v(q,0,-h*.13),v(q,0,h*.78),w=2)
        point(v(q,0,h),26 if u<.4 else 21)
        point(v(q,0,-h),31 if .4<u<.87 else 22)
    rng=Random(72)
    for i in range(52):
        q,h=xs[rng.randrange(9,97)]
        f=v(q,0,h*rng.uniform(-.86,.86))
        c=rng.choice([17,28,21,22,23])
        if i%11==0:
            line(22,v(f,-1,0),v(f,1,0))
            line(22,v(f,0,-1),v(f,0,1))
        point(f,c)
def steel(p,q):
    f=frame(p,atan2(q[1]-p[1],q[0]-p[0]))
    l=hypot(q[1]-p[1],q[0]-p[0])
    line(0,f(-14,0),f(8,0),w=6)
    line(9,f(-12,0),f(9,0),w=3)
    jewel(f(-12,0))
    poly(19,f(9,-4),f(l-10,-3),f(l+2,0),f(l-6,4),f(15,5),f(8,2),b=0)
    poly(22,f(11,-2),f(l-9,-2),f(l,0),f(15,2))
    line(27,f(10,3),f(l-8,3),f(l,0),w=3)
    line(17,f(13,2),f(l-8,2),f(l,0))
    line(24,f(17,-2),f(l-9,-2))
    for j in [-1,1]:
        poly(11,f(5,0),f(4,9*j),f(11,14*j),f(10,8*j),f(16,6*j),f(11,2*j),b=0)
        line(13,f(6,j),f(6,8*j),f(10,12*j))
        line(12,f(13,5*j),f(22,0))
    jewel(f(8,0),5)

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
# Local coordinates are forward, right, and elevation. The sword hand
# stays on the same anatomical side for the entire turn.
# Phase, grip (f,r,z), azimuth, elevation, shoulder turn, weight transfer.
READY=(17,16,44,.53,.27,-.10,0)
ATTACK=[
 [(0,*READY),(.13,8,24,55,1.52,.62,.40,-3),(.22,16,29,60,1.53,.39,.45,-2),
  (.31,32,20,55,.93,.12,-.06,2),(.38,43,2,49,0,0,-.68,6),
  (.48,32,-17,43,-1.23,-.13,-1.,8),(.61,16,-19,42,-1.87,-.08,-1.08,7),
  (.77,22,-7,44,-.89,.19,-.74,4),(.93,18,12,43,.58,.41,-.18,.5),(1,*READY)],
 [(0,*READY),(.12,18,-6,39,-.83,-.18,-.60,-1),(.23,14,-20,38,-1.82,-.26,-1.,-2),
  (.31,33,-16,42,-1.04,-.15,-.91,2),(.38,43,2,49,0,0,-.53,6),
  (.49,26,28,63,1.36,.63,.37,8),(.63,9,24,70,2.2,1.09,.61,6),
  (.80,14,20,55,1.33,.81,.24,3),(1,*READY)],
 [(0,*READY),(.12,7,23,50,1.47,.38,.38,-2),(.23,-4,30,51,2.53,.14,1.03,-6),
  (.30,18,29,51,1.86,.04,.62,-2),(.38,43,2,48,0,0,-.56,8),
  (.47,21,-24,49,-1.65,.03,-1.27,11),(.60,4,-21,56,-2.36,.45,-1.37,8),
  (.74,17,-16,57,-1.74,.81,-1.01,5),(.88,23,6,46,.13,.69,-.38,1),(1,*READY)]
]
def joint(start,end,axis,length):
    # Equal length two-bone chain. Resolve the elbow/knee on the plane
    # specified by the pole, before projecting it onto the sprite.
    d=[b-a for a,b in zip(start,end)]
    r=max(.001,sum(k*k for k in d))
    dot=sum(x*y for x,y in zip(axis,d))/r
    ortho=[x-dot*y for x,y in zip(axis,d)]
    k=sqrt(max(0,length**2-r/4)/max(.001,sum(a*a for a in ortho)))
    return tuple(a+b*.5+m*k for a,b,m in zip(start,d,ortho))

def gait(t,run):
    # Constant ground speed during stance, heel release then toe clearance.
    contact=.36 if run else .56
    extent=21 if run else 18
    if t<contact:
        u=t/contact
        return extent*(1-2*u),0,.38*smooth((u-.71)/.29)-.17*(1-smooth(u/.17))
    u=(t-contact)/(1-contact)
    return ease_keys([(0,-extent,0,.38),(.16,-extent-3,13 if run else 5,.88 if run else .56),
        (.40,-10,21 if run else 9,.62),(.68,15 if run else 10,13 if run else 7,.01),
        (.9,extent+2,3,-.24),(1,extent,0,-.17)],u)

def paint(a,state,phase):
    global im,d
    im=Image.new("P",(320,255),0)
    d=ImageDraw.Draw(im)
    s,c=sin(a),cos(a)
    def proj(f,y,z):
        return f*c-y*s,(f*s+y*c)*.61-z
    def depth(p): return p[0]*s+p[1]*c
    def add(p,delta):return v(p,*delta)
    def P(p,f,y,z):return add(p,proj(f,y,z))
    run=state=='run'
    travel=run or state=='walk'
    dash=state=='dash'
    swing=isinstance(state,int)
    beat=phase*tau
    breath=sin(beat) if state=='idle' else 0
    stride=cos(beat+.35) if travel else 0
    hf,hr,lift,yaw,up,twist,drive=READY
    wind=lunge=stream=0
    sway=1.3*breath
    if swing:
        hf,hr,lift,yaw,up,twist,drive=ease_keys(ATTACK[state],phase)
        wind=pulse(phase,.0,.19,.36)
        lunge=pulse(phase,.17,.43,.96)
        stream=.2*wind+.9*pulse(phase,.19,.51,.98)
        # Keep the cutting arc clear of the legs in both profiles.
        up-=s*.22*pulse(phase,.26,.38,.58)
    elif travel:
        lag=cos(beat-.31)
        hf=12-12*stride+run*(2-4*stride)
        hr=16+2*sin(beat)
        lift=40+3*lag+run*(4-4*stride)+1.8*sin(2*beat)
        twist=.42*stride
        yaw=.76+.26*lag+run*.16
        up=.14-.14*lag+run*.08
        sway=2.1*sin(beat+.67)
    elif dash:
        hf,hr,lift,yaw,up,twist,drive=-8,21,37,2.76,-.12,.42,8
        stream=1.22
    else:
        hf+=1.3*cos(beat)
        lift+=1.5*breath
        yaw+=.053*cos(beat-.45)
        up+=.058*sin(beat-.8)
    # Open the guard when the camera looks along the cutting edge.
    guard=1.-smooth(phase/.20)+smooth((phase-.78)/.22) if swing else 1.
    if not dash:
        # A lower, narrower guard on the forward diagonal keeps the
        # grip on the right, with the point clear of the head and knees.
        narrow=max(0,2*s*c)**2
        yaw+=guard*(.51*s*s-.29*c*s-narrow*(.73 if travel else .58))
        up+=guard*(.18*sin(a+yaw)-.16*narrow)
    strain=lunge+wind*.46
    lean=3+travel*2+run*5+dash*14+strain*7
    rise=43-6*strain-13*dash+breath*.59
    if travel: rise+=(-1.6-1.6*run)*cos(2*beat-1.3)
    hip=proj(drive,sway,rise)
    neck=(drive+lean,sway*.5,rise+25-2*strain-5*dash+breath*.77)
    shoulder=proj(*neck)
    head=P(shoulder,2+strain*3,0,14+(.8*cos(2*beat-1.5) if travel else 0))
    legs=[];arms=[]
    for j in [1,-1]:
        base=(drive+j*stride*2.7,sway+5*j,rise)
        h=proj(*base)
        if travel:
            step,height,pitch=gait((phase+(.5 if j<0 else 0))%1,run)
        elif dash:
            step=27*j
            height=8.-j*4
            pitch=.9 if j<0 else -.28
        else:
            height=0
            step=12*j
            pitch=0
            if swing:
                if j==1:
                    step+=14*smooth((phase-.16)/.21)*(1-smooth((phase-.65)/.33))
                    height=5*pulse(phase,.13,.26,.37)+3*pulse(phase,.63,.79,.99)
                else:
                    pitch=.28*lunge
        lateral=(6 if travel else 9)*j
        foot=proj(step,lateral,height)
        knee=joint(base,(step,lateral,height+6),(1,.16*j,0),21.6)
        k=proj(*knee)
        legs.append((h,k,foot,pitch,.5*depth(knee)+.5*depth((step,lateral,0))))
        upper=(neck[0]-sin(twist)*j*10,neck[1]+cos(twist)*j*10,neck[2]+j*twist*1.6)
        if j==1:
            grip=(drive+hf,hr,lift)
            # Retain foreshortening. Shift a nearly end-on blade slightly
            # outboard so the guard never turns inside out at the camera.
            dx=cos(yaw)*cos(up)*70
            dy=sin(yaw)*cos(up)*70
            blade=proj(dx,dy,70*sin(up))
            if hypot(*blade)<24:
                k=24/max(.1,hypot(*blade))
                blade=(blade[0]*k,blade[1]*k)
            tip=add(proj(*grip),blade)
            sword_hand=proj(*grip)

        else:
            free=8-24*lunge+stride*(15+6*run)+wind*9
            if dash:free=-16
            grip=(drive+free,-14-6*strain,41+4*strain+max(0,stride)*travel*(10+8*run)+breath)
        elbow=joint(upper,grip,(-1,.50*j,-.89),18.1)
        weight=depth(upper)*.33+depth(elbow)*.3+depth(grip)*.37-depth(neck)
        arms.append((j,proj(*upper),proj(*elbow),proj(*grip),weight))
    def arm(j,p,e,h,weight):
        segment(p,e,5,4)
        limb(e,h)
        circ(p,8,2,0,7)
        circ(v(p,0,-1),7,4,0,5)
        line(6,v(p,-6,-2),v(p,-2,-5),v(p,3,-5),v(p,6,-3))
        line(11,v(p,-7,-1),v(p,1,4),v(p,7,0))
        if j==1:
            jewel(v(p,2,0),3)
            steel(h,tip)
            f=frame(h,atan2(tip[1]-h[1],tip[0]-h[0]))
            poly(9,f(-5,-3),f(2,-4),f(4,1),f(1,5),f(-5,3),b=0)
            for x in [-3,-1,1]:
                line(11,f(x,-2),f(x,1))
                point(f(x,2),8)
            line(12,f(0,-3),f(3,-2),f(3,0))
    def skirt():
        for j in (-1,1):
            F=frame(v(hip,3*j,0),.09*s+lean*.012+twist*.31)
            x=(-11-6*run-strain*8)*c+10*j
            y=15+6*j+3*run*sin(beat+j)
            poly(18,F(-8,-3),F(6,-6),F(12,5),F(9,12),F(x,y),F(x+3,y-5),b=0)
            poly(4,F(-6,1),F(6,-1),F(8,6),F(x+4,y-2))
            line(11,F(9,4),F(6,10),F(x+3,y-1))
            line(10,F(8,7),F(6,9),F(x+6,y-2))
            line(6,F(-5,5),F(x+5,y-6))
            jewel(F(1,5),3)
    for h,k,p,pitch,z in sorted(legs,key=lambda l:l[-1]):
        segment(h,k,7,5)
        segment(k,v(p,0,-6),5,4,True,True)
        shoe(p,pitch,c,s)
        circ(k,5,3,0)
        line(14,v(k,-3,-1),v(k,2,-3),v(k,4,0))
        line(16,v(k,1,-3),v(k,3,-2))
        point(v(k,3,1),11)
    tail_phase=phase if not travel else phase-.11
    for a0 in arms:
        if a0[-1]<0:arm(*a0)
    skirt()
    if s>-.7:tail(v(head,-7*c,7),tail_phase,run,s,stream,c)
    mantle(hip,atan2(shoulder[0]-hip[0],hip[1]-shoulder[1]),s<-.5)
    for a0 in arms:
        if a0[-1]>=0:arm(*a0)
    if s<=-.7:tail(v(head,-7*c,7),tail_phase,run,s,stream,c)
    hood(head,.95*s,c*(.11*run+.17*dash+.15*strain-.04*breath),c)
    return rgba(im),tip,sword_hand
def rgba(image):
    image.putpalette([x for col in pal for x in col],rawmode="RGBA")
    return image.convert('RGBA')
def atlas():
    import json
    sprites=[]; defs=[]
    for i in range(16):
        for state,n in [('idle',20),('walk',24),('run',24),(0,23),(1,23),(2,23),('dash',8)]:
            for j in range(n):
                t=j/n
                if isinstance(state,int):
                    t=.38*j/8 if j<=8 else .38+.62*(j-8)/14
                image,tip,grip=paint(i*pi/8,state,t)
                x,y,r,b=image.getbbox()
                assert min(x,y,image.width-r,image.height-b)>=2,(i,state,j,x,y,r,b)
                sprites.append((len(sprites),im.crop((x,y,r,b))))
                defs.append([0,0,r-x,b-y,x-160,y-180,*map(round,tip+grip),0])
    def save(sheet,number,h):
        sheet=sheet.crop((0,0,sheet.width,h))
        print("SIZE",number,sheet.size)
        sheet.putpalette([x for col in pal for x in col[:3]],rawmode="RGB")
        sheet.save(ROOT/'art'/('hero'+(str(number) if number else '')+'.png'),transparency=0,optimize=True)
    x=y=2;rh=0;number=0
    sheet=Image.new("P",(4032,4096))
    for k,image in sorted(sprites,key=lambda x:-x[1].height):
        if x+image.width+2>sheet.width:
            x=2
            y+=rh+3
            rh=0
        if y+image.height+2>sheet.height:
            save(sheet,number,y-1)
            number+=1
            x=y=2
            sheet=Image.new("P",(4032,4096))
        rh=max(rh,image.height)
        sheet.paste(image,(x,y))
        defs[k][:2]=[x,y]
        defs[k][-1]=number
        x+=image.width+3
    save(sheet,number,y+rh+2)
    (ROOT/'art/hero.json').write_text(json.dumps(defs,separators=(',',':')))
if __name__=="__main__":atlas()
