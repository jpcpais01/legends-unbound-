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
def shoe(p,angle):
    f=frame(p,angle)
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
def hood(p,s,ang):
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
        off=round(max(0,1-s)*7)
        g=lambda x,y:f(off+x*(1-off*.055),y)
        poly(0,g(-9,0),g(1,-4),g(8,-1),g(7,8),g(2,11),g(-7,8))
        poly(4,g(-7,5),g(3,3),g(7,4),g(3,9),g(-4,7))
        line(7,g(2,4),g(6,4),g(4,6))
        line(16,g(-4,5),g(3,6),g(0,8))
        line(12,g(-8,0),g(0,-4),g(8,-1))
        line(27,g(-6,1),g(-2,2),g(0,2),w=2)
        line(17,g(-4,1),g(-1,2))
        if off<7:line(28,g(4,2),g(6,1))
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
    jewel(f(-8,6))
def tail(p,t,run,s,blast):
    # A strip of night sky, pleated and tapered, driven by two waves.
    n=99
    xs=[]
    for i in range(n):
        u=i/(n-1)
        a=tau*(u*1.36-t)
        h=6+5*u+sin(a+.46)*2-10*smooth((u-.83)/.18)
        x=-(67+27*run+33*blast)*u
        y=(13*run+20*blast-6)*-u+sin(a)*u*12+5*sin(u*3.6-t*tau)*u-6*u-s*12*u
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
# Phase, wrist azimuth and height, extension, lift, body twist and reach.
READY=[.41,.84,23,48,-.17,0]
ATTACK=[
 [(0,*READY),(.16,1.94,.98,20,69,.9,-4),(.267,1.32,.68,29,60,.35,1),(.38,0,0,40,47,-.5,7),(.50,-1.34,-.48,34,40,-.99,10),(.62,-1.87,-.25,28,40,-.84,7),(.84,-.61,-.12,26,37,-.43,3),(1,*READY)],
 [(0,*READY),(.145,-1.51,-.45,25,40,-.78,-3),(.25,-1.12,-.39,29,39,-.61,-2),(.38,0,0,40,48,.2,7),(.52,1.6,.89,32,73,.61,6),(.64,2.1,1.12,23,73,.9,3),(.85,1.25,1.01,23,58,.28,2),(1,*READY)],
 [(0,*READY),(.14,1.57,.14,26,44,.96,-5),(.25,1.88,.21,27,42,1.0,-6),(.32,1.12,.12,32,44,.33,1),(.38,0,0,39,47,-.52,10),(.49,-1.76,-.07,36,49,-1.36,12),(.63,-2.14,.36,28,51,-1.05,9),(.83,-.2,.36,27,48,-.28,3),(1,*READY)]
]
def paint(a,state,phase):
    global im,d
    im=Image.new("P",(320,255),0)
    d=ImageDraw.Draw(im)
    s,c=sin(a),cos(a)
    def proj(f,y,z):
        return f*c-y*s,(f*s+y*c)*.59-z
    def add(p,delta):return v(p,*delta)
    def P(p,f,y,z):return add(p,proj(f,y,z))
    run=state=='run'
    dash=state=='dash'
    swing=state in (0,1,2)
    if swing:
        yaw,up,reach,lift,twist,drive=ease_keys(ATTACK[state],phase)
        # On the profile pass the blade rises over the temple before
        # cutting down across the body. Keep it clear of the view axis.
        if state==0:
            up+=.49*pulse(phase,.01,.19,.38)-.57*pulse(phase,.38,.53,.82)
        elif state==1:
            up-=.59*pulse(phase,.0,.16,.38)-.52*pulse(phase,.38,.54,.79)
        else:
            up-=.28*pulse(phase,.02,.22,.38)-.26*pulse(phase,.38,.54,.84)
        up-=s*.15*pulse(phase,.26,.38,.63)
        wind=pulse(phase,.0,.149,.27)
        lunge=pulse(phase,.15,.41,.88)
        strain=lunge+wind*.46
        stream=.21*wind+.9*pulse(phase,.17,.48,.96)
    else:
        swing=wind=lunge=strain=0
        yaw,up,reach,lift,twist,drive=READY
        stream=0
    if not run and not dash:
        quiet = 1.-smooth(phase/.14)+smooth((phase-.84)/.16) if swing else 1.
        yaw-=.9*s*quiet
        up-=.16*max(0,s)*quiet
    beat=phase*tau
    stride=sin(beat)
    breath=sin(beat) if state=='idle' else 0
    if run:
        reach+=6-9*stride
        lift+=4-9*stride+cos(beat)*3
        twist-=.46*stride
        yaw=2.86+.12*stride
        up=-.14+.15*cos(beat)
        drive=2.
    if dash:
        reach=28
        lift=38
        twist=.42
        yaw=2.86
        up=-.22
        drive=8
        stream=1.6
    lean=3+run*7+dash*15+strain*8
    hip=proj(drive,0,43-6*strain-13*dash-3*run*cos(beat*2+.38))
    shoulder=P(hip,lean,0,25-2*strain-5*dash+breath*1.1)
    head=P(shoulder,2+strain*3,0,14)
    legs=[];arms=[]
    for j in [1,-1]:
        out=j
        h=P(hip,j*twist*2.,6*j,0)
        step=14
        if run:
            step=27.*stride
            height=max(0,cos(beat)*j)*17
            pitch=clamp(-j*stride+.3)*.65*clamp(height/5)
        elif dash:
            step=27
            height=8.-j*4
            pitch=.9 if j<0 else -.28
        else:
            height=0
            step+=15*strain
            pitch=0
        foot=proj(j*step,9*j,height)
        foot=v(foot,(8+5*strain)*j*s*s*s*s,0)
        ankle=v(foot,0,-6)
        k=mix(h,ankle,.5)
        k=P(k,5+5*strain+(8+6*j*cos(beat))*run+dash*6,j*1.,run*height*.22)
        legs.append((h,k,foot,pitch,j*(step*s+7*c)))
        shoulder_p=P(shoulder,-j*twist*6,j*7,j*twist*1.8)
        if j==1:
            turn=yaw*(.63 if swing else .08)
            if dash: turn=2.64
            if run: turn=.8+.42*stride
            hand=proj(drive+reach*cos(turn),reach*sin(turn)+9*(1-lunge),lift+breath*1.2)
            elbow=mix(shoulder_p,hand,.51)
            elbow=P(elbow,-6*(1-lunge)-2,5,(-6+strain*4))
            blade=proj(cos(yaw)*cos(up)*66,sin(yaw)*cos(up)*66,sin(up)*66)
            if hypot(*blade)<23:
                blade=(blade[0],23* (1 if blade[1]>=0 else -1))
            tip=add(hand,blade)
            weight=s*(reach*cos(turn)-lean)+c*(9+reach*sin(turn))
        else:
            free=18-56*lunge+stride*run*24+wind*9
            if dash:free=-16
            hand=P(hip,free,-12,10+3*strain+max(0,stride)*run*13+breath)
            elbow=P(mix(shoulder_p,hand,.5),-1-3*run,-4,-7)
            weight=s*(free-lean)-13*c
        arms.append((j,shoulder_p,elbow,hand,weight))
    def arm(j,p,e,h,weight):
        segment(p,e,5,4)
        limb(e,h)
        circ(p,8,2,0,7)
        circ(v(p,0,-1),7,4,0,5)
        line(6,v(p,-6,-2),v(p,-2,-5),v(p,3,-5),v(p,6,-3))
        line(11,v(p,-7,-1),v(p,1,4),v(p,7,0))
        jewel(v(p,2,0),3)
        if j==1:
            steel(h,tip)
            circ(h,4,9,0)
            for x in [-2,0,2]:
                line(11,v(h,x,-2),v(h,x,-1))
                point(v(h,x,1),8)
    def skirt():
        for j in (-1,1):
            F=frame(v(hip,3*j,0),.09*s+lean*.012+twist*.31)
            x=-11+10*j-6*run-strain*8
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
        shoe(p,pitch)
        circ(k,5,3,0)
        line(14,v(k,-3,-1),v(k,2,-3),v(k,4,0))
        line(16,v(k,1,-3),v(k,3,-2))
        point(v(k,3,1),11)
    tail_phase=phase
    for a0 in arms:
        if a0[-1]<0:arm(*a0)
    skirt()
    if s>-.7:tail(v(head,-7,7),tail_phase,run,s,stream)
    mantle(hip,atan2(shoulder[0]-hip[0],hip[1]-shoulder[1]),s<-.5)
    for a0 in arms:
        if a0[-1]>=0:arm(*a0)
    if s<=-.7:tail(v(head,-7,7),tail_phase,run,s,stream)
    hood(head,.95*s,.11*run+.17*dash+.15*strain-.04*breath)
    return rgba(im),tip
def rgba(image):
    image.putpalette([x for col in pal for x in col],rawmode="RGBA")
    return image.convert('RGBA')
def contact():
    ref=Image.new('RGB',(5*240,5*169),'#474145')
    for j,(state,t) in enumerate([('idle',0),('run',.15),(0,.38),(1,.54),('dash',.11)]):
        for i in range(5):
            image,tip=paint((i-2)*pi/4,state,t)
            pos=i*240+120-160,j*169+132-180
            ref.paste(image,pos,image)
    ref.save("/dev/shm/star/hero.png")
if __name__=="__main__" and "contact" in sys.argv:contact()

def atlas():
    import json
    sprites=[]
    defs=[]
    for i in range(-4,5):
        for state,n in [('idle',16),('run',20),(0,17),(1,17),(2,17),('dash',8)]:
            for j in range(n):
                t=j/(n-1) if isinstance(state,int) else j/n
                if isinstance(state,int):
                    t=.38*t/.375 if t<=.375 else .38+.62*(t-.375)/.625
                image,tip=paint(i*pi/8,state,t)
                x,y,r,b=image.getbbox()
                if min(x,y,image.width-r,image.height-b)<2:
                    print("clip",i,state,j,x,y,r,b)
                sprites.append((len(sprites),im.crop((x,y,r,b))))
                defs.append([0,0,r-x,b-y,x-160,y-180,round(tip[0]),round(tip[1])])
    x=y=2;rh=0
    sheet=Image.new("P",(3600,5200))
    for k,image in sorted(sprites,key=lambda x:-x[1].height):
        if x+image.width+2>sheet.width:
            x=2
            y+=rh+3
            rh=0
        rh=max(rh,image.height)
        sheet.paste(image,(x,y))
        defs[k][:2]=[x,y]
        x+=image.width+3
    sheet=sheet.crop((0,0,sheet.width,y+rh+2))
    print("SIZE",sheet.size)
    sheet.putpalette([x for col in pal for x in col[:3]],rawmode="RGB")
    sheet.save(ROOT/'art/hero.png',transparency=0,optimize=True)
    (ROOT/'art/hero.json').write_text(json.dumps(defs,separators=(',',':')))
if __name__=="__main__" and "contact" not in sys.argv:atlas()
