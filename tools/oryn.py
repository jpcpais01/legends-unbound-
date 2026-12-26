"""Oryn, last navigator of the Dawn.

The skin is painted in coordinates along the spine. Cast parallel rays
through elliptical sections to hide the far eye, gill marks and crown
as the creature turns. The left and right membranes are independent
textured surfaces. The in-game rig moves the leading and trailing edges
at different times and projects a second set of points onto the stones.
"""
from math import sin,cos,pi,tau,sqrt
import numpy as np
from random import Random
from PIL import Image,ImageDraw
from scipy.ndimage import binary_dilation
import atelier as a
from atelier import (BRASS, GLACIER, BONE, EMBER, INDIGO, SILVER, INK, RUBY, ART,
                     Frame, palette, VELVET, dot, poly, line, trunk, talon, off, bez, curve, crystal, diamond, roundel)

SEA=palette('1c153c 211c4a 2b2f6d 2e5189 437aa8 7ec4dc d4fefb')
DEEP=palette('120e28 171038 201b4a 372c6f 4d4a90 7571bc a8c3f6')
CELESTIAL=palette('1a1654 292974 3542a6 416bd9 389aef 59f8ff e9ffff')
MOON=palette('261934 43345a 6b5378 837898 b49bac e7d1c8 fffede')
CORAL=palette('3b1538 661342 98284b df3955 ff8760 ffd580 fff5cb')
PEARL=palette('2b1f48 423566 675786 8278b5 a5a5d4 c1e5f7 e8f8ff')
IRON=palette('19132a 241632 3d2541 5e3a58 755a67 a77d77 edc29a')


def color(pal,k):
    return np.array([list(bytes.fromhex(c)) for c in pal],np.uint8)[np.rint(k).astype(np.int32).clip(0,7)]


def silhouette(f):
    # Nose is blunt and flat. The widest section arches behind the eyes.
    t=np.clip((77.-f)/193.,0.,1.)
    tip=np.minimum(1.,np.sqrt(t*10.6))
    taper=np.minimum(1.,4.7*np.sqrt(1.-t))
    w=(8.+29.*(1.-t)**1.39+18.*np.sin(np.pi*t**.79))*tip*taper
    z=(5.+20.*(1.-t)+9.*np.sin(np.pi*t**.74))*tip*taper
    h=-8.+14.*np.sin(np.pi*(t+.016))**2-6.*t
    return w,z,h


def body(j):
    frame=Frame(j.slot*.5)
    # Front to back at a half-pixel spacing. Use a smaller tight rectangle
    # after each intersection, keeping the complete table under two MiB.
    yy,xx=np.mgrid[-117:105,-131:132].astype('f')
    fy=yy.reshape(-1)
    fx=xx.reshape(-1)
    unresolved=np.arange(fx.size)
    front=np.full_like(fy,-260.)
    df=frame.s
    dl=frame.c
    sections=np.linspace(-118.,79.,1971,dtype='f')
    parameters=silhouette(sections)
    for z in np.arange(124.,-124.,-.63):
        x=fx[unresolved]
        f=dl*x+df*z
        side=df*x-dl*z
        high=z*a.FORESHORTEN-fy[unresolved]
        n=np.maximum(0,(10*(118.+f)).astype('i')).clip(0,len(sections)-1)
        radius=parameters[0][n]
        height=parameters[1][n]
        center=parameters[2][n]
        inside=(((side*height)**2+((high-center)*radius)**2)<(radius*height)**2)
        front[unresolved[inside]]=z
        unresolved=unresolved[~inside]
    front=front.reshape(xx.shape)
    valid=front>-180.
    f=xx*dl+front*df
    y=front*dl-xx*df
    z=front*a.FORESHORTEN-yy
    radius,h,z0=silhouette(f)
    w=y/np.maximum(radius,1.)
    u=(z-z0)/np.maximum(h,1.)
    t=(77.-f)/193.
    # Tangents to the plates and a strip of cold light on the shoulder.
    slope=-.64*w-.34*t+.33*u
    levels=(3.42+1.79*u+slope*1.14+.43*np.sin(10.*w-t*2)-.76*t)
    rgb=color(SEA,levels)
    def paint(where,pal,k):
        nonlocal rgb
        rgb=np.where(where[...,None],color(pal,k),rgb)
    paint(u<-.11,MOON,4.6+.81*levels-1.6*abs(u))
    lip=-.06-.18*np.sin(t*7.)
    paint(abs(u-lip)<.086,DEEP,2.+levels*.37)
    paint((u-lip<.04)&(u>lip),MOON,levels+.72)
    # Cream whalebone ridges rise into a deep blue dorsal saddle.
    width=.41+.28*np.sin(t*3.)+.09*np.cos(18.*t)
    distance=abs(w)/np.maximum(.3,width)
    paint((distance<1.38)&(u>.04),DEEP,levels*.8)
    paint((abs(distance-1.1)<.051)&(u>.18),PEARL,levels+.7)
    paint((distance<.98)&(u>.16),SEA,levels*.89+.19*np.sin(42.*t))
    paint((distance<.71)&(u>.26),DEEP,levels*.89)
    paint((abs(w)<.103)&(u>.43),SEA,levels-.7)
    paint((abs(w)<.032)&(u>.43),CELESTIAL,levels+.45)
    root=(t+.082*(abs(w)**1.39))
    jolt=np.mod(root*14.,1.)
    rows=(u>.29)&(t>.324)&(abs(w)>.11)&(t<.87)&(abs(w)<.88)
    paint((jolt<.18)&rows,DEEP,2.2+levels*.14)
    paint((jolt>.76)&rows,SEA,levels+.43)
    paint((jolt>.81)&(jolt<.91)&rows&(abs(w)<.5),CELESTIAL,5.)
    paint((abs(t-.19+.112*w*w)<.009)&(u>.27),SEA,levels+.98)
    paint((abs(t-.21+.12*w*w)<.006)&(u>.27),BONE,levels+.17)
    paint((abs(t-.08+.09*w*w)<.011)&(u>.27),DEEP,2.)
    paint((abs(t-.09+.1*w*w)<.004)&(u>.27),CELESTIAL,6.)
    # Eyes sit in their own curved recess. A narrow bright iris glances
    # towards the prow with a warm glint distinct from the icy wing lights.
    eye=np.sqrt(((f-49.)/8.14)**2+((z-3.-.14*(f-49.))/6.34)**2)
    for r,pal,k in [(1.74,DEEP,2),(1.39,SEA,5),(1.13,DEEP,1),(.89,BRASS,5),(.72,CORAL,6)]:
        paint((eye<r)&(abs(w)>.46),pal,k)
    paint((((f-50.)/3.6)**2+((z-3.)/5.1)**2<1.)&(abs(w)>.52),DEEP,1)
    paint((((f-53.)/2.5)**2+((z-5.3)/2.4)**2<1.)&(abs(w)>.51),BONE,7)
    # The front of the mouth bends round the snout instead of staying
    # painted across the profile while Oryn turns away.
    mouth=z+9.-2.4*w*w
    paint((f>61.)&(abs(mouth)<2.64),DEEP,1)
    paint((f>63.)&(abs(mouth+2.6)<1.07),PEARL,7)
    for k in range(4):
        slit=30.-k*5.7+(z+4)*.28+.022*(z+4)**2
        test=(z<7.-k*.78)&(z>-12.-k*1.06)&(abs(w)>.73)
        paint(test&(abs(f-slit)<1.76),DEEP,1)
        paint(test&(abs(f-slit+.86)<.62),GLACIER,5)
    for k in range(13):
        px=51.-10.7*k
        for sign in (-1,1):
            t0=(77.-px)/193.
            spot=((f-px)/max(1.46,2.92-1.28*t0))**2+((w-sign*(.53+.09*sin(k*1.5)))*15.)**2
            paint((spot<1.41)&(u>.41),SEA,3)
            paint((spot<1.)&(u>.41),CELESTIAL,7 if k%3 else 6)
    mat=np.zeros((*yy.shape,4),np.uint8)
    mat[binary_dilation(valid)]=[*bytes.fromhex(INK),255]
    mat[valid,:3]=rgb[valid]
    mat[valid,3]=255
    im=Image.fromarray(mat)
    a.img.paste(im,(a.ANCHOR[0]-131,a.ANCHOR[1]-117),im)
    # The crest rakes backwards, with a bright white ridge at each tip.
    for sign in frame.order:
        for i in [3,2,1,0]:
            f=-56+16*i
            x,y=frame(f,sign*(6+i),15.+i*4.3)
            u,v=frame(f-23.-i*4,sign*(17+i),26.+i*7)
            w,h=frame(f-11,sign*(15+i),26.+i*4)
            q,t=(x,y),(u,v)
            b=frame(f-32,sign*12,9+i*4)
            end=frame(f-7,sign*10,9+i*4)
            c=off(a.mid(t,b),5*frame.c,1)
            arc=curve(q,(w,h),t)
            post=curve(t,c,b)
            poly(DEEP[2],*arc,*post,end,edge=INK)
            poly(SEA[3],*arc,*post[:3],a.mid(b,end),end)
            line(SEA[6],*arc,w=2)
            line(CELESTIAL[7],*arc[4:])
            line(SEA[1],q,t)
            line(SEA[5],a.mid(end,b,.66),*post[4::-1])
            dot(SEA[6],a.mid(q,t,.67),1)
    for sign in frame.sides(-.27):
        for i in range(3):
            p=frame(31.-i*13,sign*28.,13.+i*2.)
            q=frame(16.-i*13,sign*37.,18.+i*2.)
            t=frame(4.-i*16,sign*44.,23.+i*2.)
            trunk(SEA,(*p,3.8),(*q,4.2),(*t,.2),hard=True)
            line(PEARL[6],p,q,t)
            dot(CELESTIAL[7],q,1.3)



def collar(j,release=0):
    """The girdle has its own projection. Shattering a pin removes its
    matching spur while the eye of the lock always stays on the spine."""
    p=Frame(j.slot*.5)
    def circle(t,f=12.,dr=0.):
        return p(f,(47.+dr)*cos(t),(29.+dr)*sin(t)+3.)
    def hoop(strip,f,rad,w,pattern,ribs=False):
        for k,r,i in pattern:
            line(k,*[circle(t,f,rad+r) for t in strip],w=max(1,int(i*w)))
        if ribs:
            for t in strip[2:-1:4]:
                x,y=circle(t,f,rad+3.)
                dot(INK,(x,y),1.85)
                dot(BRASS[5],(x,y-.8),1.)
                dot(BRASS[7],(x-1,y-.9))
    # Forward-facing portion of three nested hoops. A slight flare
    # towards the front leaves the ray's eye and gills uncovered.
    surface=[j*pi/49. for j in range(50) if .723*sin(j*pi/49.)+p.c*cos(j*pi/49.)>-.12]
    if p.c>0:surface=surface[::-1]
    frame=[(INK,-.81,1.1),(IRON[3],0.,.78),(IRON[1],1.3,.55),(IRON[5],2.7,.32),(BRASS[5],3.,.12)]
    edge=[(INK,0,1.12),(BRASS[3],1,.82),(BRASS[5],2,.57),(BRASS[6],2.82,.21)]
    hoop(surface,10.,2.,24.,frame)
    for k in (-1,1):
        hoop(surface,11.+k*9.,2.,6.,edge,True)
    # The outer prongs break off one by one, the centre barb last.
    for sign in p.order:
        if (sign==-1 and release>=1) or (sign==1 and release>=2):continue
        for i in [0,1,2]:
            t=p(12.+i*2.,sign*(36.-8.*i),20.+5.*i)
            b=p(6.-i*4.,sign*(55.-12.*i),34.+9.*i)
            c=p(-23.-i*9.,sign*(76.-18.*i),39.+12.*i)
            line(INK,t,b,c,w=7)
            trunk(BRASS,(*t,9.-i),(*b,7.-.51*i),(*c,.2),hard=True)
            line(IRON[1],t,b,a.mid(b,c,.74),w=2)
            line(BRASS[6],off(t,-2,-3),off(b,-2,-4),c)
            crystal(CORAL,off(b,0,-1),off(c,1,-1),4.6-.41*i)
            roundel(IRON,EMBER,t,5,6)
    # Six separate plates hold the active rune high above the clasp.
    base=p(20,0,29)
    for k in p.order:
        t,b,c=p(6,23*k,36),p(19,13*k,42),p(38,21*k,34)
        poly(IRON[3],base,t,b,c,edge=INK,l=2)
        line(BRASS[5],t,b,c,w=3)
        line(BRASS[6],off(t,0,-2),off(b,0,-2),off(c,0,-2))
    t=p(-8,0,59)
    crystal(IRON,p(20,0,30),t,11)
    crystal(EMBER,p(19,0,34),p(-1,0,56),6.5)
    halo=p(20,0,48)
    for k in range(12):
        t=tau*k/12.+p.angle*.05
        r=21.4 if k%3 else 25.
        q=off(halo,cos(t)*14.,sin(t)*15.)
        tip=off(halo,cos(t)*r,sin(t)*r)
        crystal(BRASS,q,tip,4.)
    for r,k in [(18,0),(16,5),(15,3),(13,6),(12,1)]:
        dot(BRASS[k],halo,r,r*1.04)
    for k in range(9):
        t=tau*k/9.
        dot(BRASS[7],off(halo,cos(t)*14.,sin(t)*14.),1.1)
    for r,k in [(11,1),(10,2),(9,3),(7,4),(5,5)]:
        dot(EMBER[k],halo,r)
    h=off(halo,0,-1)
    line(INK,off(h,-4,-1),off(h,4,-1),w=2)
    for k in range(4):
        t=k*pi/2.
        u,v=cos(t),sin(t)
        poly(EMBER[6],h,off(h,2.4*v,-2.4*u),off(h,u*10.,v*10.),off(h,-2.4*v,2.4*u))
    dot(EMBER[7],h,3.8,4.7)


def natural(j):collar(j,0)


def lobe(j,s):
    p=Frame(j.slot*.5)
    def at(t,i):
        # The lobe rolls back on itself at the tip, leaving a luminous
        # inner edge. The muscles rise just beyond the feeding fold.
        h=15.*t*t-5.*sin(t*3.1)
        w=11.*(1-t)**.56+.9
        return p(t*57.-1.,s*(9.*sin(t*4.29)+6.*t+w*i),h+w*i*cos(t*5.)*.77)
    def lip(k):return [at(i/32,k) for i in range(33)]
    poly(MOON[3],*lip(-1),*lip(1)[::-1],edge=INK,l=2)
    for u,v,pal,k in [(-.87,.74,SEA,3),(-.56,.74,SEA,4),(-.08,.82,SEA,5),
                      (.45,.83,PEARL,6),(-.73,-.42,DEEP,2)]:
        poly(pal[k],*lip(u),*lip(v)[::-1])
    line(SEA[6],*lip(.72),w=2)
    line(CELESTIAL[7],*lip(.78)[:24])
    line(CELESTIAL[6],*lip(-.24)[5:],w=2)
    line(INK,*lip(1))
    for k in range(5):dot(CELESTIAL[7],at(.15+k*.133,.19),1.3)
    q=at(.94,0)
    dot(SEA[7],q,1.7)
    dot(CELESTIAL[7],off(q,0,-1))


def with_lobes(j):
    frame=Frame(j.slot*.5)
    def horn(sign):
        old=a.ANCHOR
        x,y=frame(57.,sign*29.,-6.)
        a.ANCHOR=round(old[0]+x),round(old[1]+y)
        lobe(j,sign)
        a.ANCHOR=old
    if frame.s<.84:horn(frame.order[0])
    if frame.s<-.22:horn(frame.order[1])
    body(j)
    if frame.s>=.84:horn(frame.order[0])
    if frame.s>=-.22:horn(frame.order[1])


def streamers(out):
    """The two banner-like fins carry different navigation marks.
    The ray turns on a metre of slack. Paint on the strip itself so
    the marks stay registered when the ribbon twists and straightens."""
    for side in range(2):
        ink=Image.new('RGBA',(234,27))
        d=ImageDraw.Draw(ink)
        def p(*numbers):
            return [(x,y+13) for x,y in zip(numbers[::2],numbers[1::2])]
        def path(col,w,*numbers):
            d.line(p(*numbers),fill='#'+col,width=w)
        def fill(col,*numbers):
            d.polygon(p(*numbers),fill='#'+col)
        upper=p(0,-10, 21,-9, 48,-7, 91,-5, 144,-4, 176,-3, 194,-4,
                202,-8, 209,-11, 222,-5, 233,-1)
        lower=[(x,26-y) for x,y in upper[::-1]]
        rim=upper+lower
        d.polygon(rim,fill='#'+DEEP[1])
        d.line(rim,fill='#'+INK,width=1)
        path(SEA[3],2,0,-8,43,-5,123,-3,175,-2,195,-2)
        path(DEEP[4],2,0,8,42,5,123,3,179,2,195,2)
        path(PEARL[5],1,0,-8,54,-5,82,-4,122,-4,165,-3,187,-3)
        path(CELESTIAL[4],1,0,8,46,5,87,4,125,4,169,3)
        path(CELESTIAL[4],4,0,0,199,0)
        path(CELESTIAL[5],2,0,0,201,0)
        path(CELESTIAL[6],1,0,0,201,0)
        for i in range(7):
            x=22+26*i+side*7
            t=-1 if (i+side)%2 else 1
            r=5-int(i*.461)
            fill(DEEP[1],x-8,0,x,-r,x+9,0,x,r)
            fill(CELESTIAL[4],x-7,0,x,-r+1,x+6,0,x,r-1)
            path(PEARL[6],1,x-5,0,x,-t*(r-1),x+6,0)
            path(PEARL[7],3,x-1,0,x+1,0)
            path(CELESTIAL[6],1,x-13,0,x-10,0)
        for sign in (-1,1):
            t=sign if side else -sign
            path(CELESTIAL[5],2,192,0,210,9*t,231,0)
            path(PEARL[6] if t<0 else SEA[6],1,194,0,210,8*t,231,0)
            path(CELESTIAL[3],1,197,0,210,6*t,226,0)
            path(PEARL[7],1,207,8*t,209,9*t,215,7*t)
        fill(DEEP[1],197,0,210,-6,226,0,210,6)
        fill(BRASS[3],198,0,210,-5,224,0,210,5)
        fill(BRASS[6],203,0,210,-4,220,0,210,4)
        hand=CORAL if side else CELESTIAL
        fill(hand[4],204,0,210,-3,218,0,210,3)
        path(hand[6],3,208,0,213,0)
        path(PEARL[7],1,205,0,216,0)
        path(PEARL[7],1,210,-3,210,2)
        path(BRASS[6],1,229,0,233,0)
        out.paste(ink,(4+side*242,245))



def membrane():
    """Two hand-drawn constellations, stretched over the flight muscles.
    This is the flat skin before posing. A small guard band catches the
    soft edge of the projection when the last fin turns away."""
    size=242
    out=Image.new("RGBA",(size*2,size+34))
    for j in (0,1):
        sea,deep=SEA,DEEP
        v,u=np.mgrid[0:234,0:234]/233.
        m=(u+.127*v*v+.061*np.sin(v*3.1))**1.05
        tide=np.sin(m*47.+1.1*u)
        curl=np.cos(27.*m+4.*np.sin(v*2.7))
        k=4.23-.63*u-.82*v+.46*tide+.28*curl+.74*np.cos(u*6.-v*2.)
        lit=color(SEA,k)
        def band(mask,pal,values):
            nonlocal lit
            lit=np.where(mask[...,None],color(pal,values),lit)
        trim=.248+.172*u+.035*np.sin(u*19)
        band(v>trim,DEEP,k-.37)
        band((v-trim>.021)&(v-trim<.071),CELESTIAL,k+.12)
        band((v-trim>.046)&(v-trim<.052),PEARL,k+1.94)
        band((v-trim<.162)&(v-trim>.14),SEA,k)
        band(v>.73-.133*np.cos(u*7.9),SEA,k)
        band(v>.867,CELESTIAL,k+.57)
        band(v>.924,MOON,k+1.93)
        band((v>.949)&(v<.971),DEEP,k-.14)
        band(v>.983,DEEP,2.)
        band((v>.04)&(v<.19),PEARL,k+.28)
        band(v<.085,sea,k+1.)
        band(v<.052,CELESTIAL,k+1.7)
        band(v<.019,sea,1.)
        band(v<.008,DEEP,1.)
        band((v>.019)&(v<.032),CELESTIAL,7.)
        band((v>.1)&(v<.117),PEARL,6.)
        band((v>.195)&(v<.208),sea,k-2.7)
        arc=m*9+v*.63+.071*np.sin(u*4.4)
        band((arc%1<.044)&(v>.49)&(v<.82),SEA,k+.56)
        band((arc%1>.924)&(v>.46)&(v<.86),DEEP,k-1.1)
        band((arc%1>.7)&(arc%1<.8)&(v>.65)&(v<.854),PEARL,k+.62)
        # A scale-shaped row of photophores along the wing joint.
        im=Image.fromarray(lit)
        d=ImageDraw.Draw(im)
        def q(i,v):return round(i*233),round(v*233)
        def c(h):return '#'+h
        def pin(t,y,w,h,paint):
            d.ellipse((q(t-w,y-h),q(t+w,y+h)),c(paint))
        def lens(x,y,r,shade=CELESTIAL):
            for f,pal,k in [(1.3,DEEP,1),(1.,shade,4),(.77,shade,5),(.42,shade,6)]:
                pin(x,y,f*r,f*r*1.35,pal[k])
            pin(x-.003,y-.004,.19*r,.36*r,shade[7])
        def plot(a,b,d1,e,d2,col,w):
            d.line([q(a,b),q(d1,e),q(d2[0],d2[1])],c(col),w)
        random=Random(73+j*47)
        for i in range(193):
            x=random.uniform(.04,.97)
            y=random.uniform(.28,.95)
            w=random.choice([.0011,.0017,.0021,.0029])
            pin(x,y,w,w*1.32,random.choice([PEARL[5],PEARL[6],CELESTIAL[4],CELESTIAL[5]]))
        # One wing carries a little crescent of seven stars. The other
        # echoes it as a long ocean wave, joined by hairline filaments.
        if j:chain=[(.04,.36),(.12,.45),(.19,.62),(.31,.59),(.39,.71),(.467,.58),(.6,.64),(.68,.69),(.78,.52),(.93,.68)]
        else:chain=[(.05,.4),(.14,.55),(.223,.49),(.284,.69),(.417,.72),(.49,.65),(.58,.68),(.68,.57),(.77,.54),(.87,.64)]
        d.line([q(x,y) for x,y in chain],c(DEEP[1]),4)
        d.line([q(x,y) for x,y in chain],c(SEA[5]),2)
        d.line([q(x,y) for x,y in chain],c(PEARL[5]),1)
        for i,(x,y) in enumerate(chain):
            r=.026 if i in (3,6,8) else .0141
            if (i+j)%3==0:
                for k in range(4):
                    d.line([q(x,y),q(x+r*2.27*cos(k*pi/2.),y+r*2.97*sin(k*pi/2.))],c(PEARL[6]),2)
            lens(x,y,r,BRASS if (i+j)%5==0 else CELESTIAL)
        for i in range(11):
            x=.08+.0787*i
            y=.238+.142*x+.033*sin(x*18.)
            lens(x,y,.017+.009*sin(x*8.34))
        for i in range(6):
            x=.032+i*.149
            path=[q(x+.086*t*t,.208*t) for t in (i/20. for i in range(21))]
            d.line(path,c(PEARL[4]),2)
            d.line(path,c(SEA[4]),1)
        for i in range(14):
            x=.04+i*.065
            y=.773-.08*sin(x*4.9)
            pin(x,y,.0091,.021,SEA[5])
            pin(x,y,.0041,.014,CELESTIAL[7])
        out.paste(im,(4+j*size,4))
    streamers(out)
    out.save(ART/'starfins.png',compress_level=8)


def fetter(j):
    # Alternating links turn through a quarter turn.
    x=4.18 if j.slot==0 else 2.96
    def p(i,r=1.):return 8.29*r*cos(i*tau/32),x*r*sin(i*tau/32)
    for k,r,w in [(0,1.08,4),(1,.92,3),(4,.93,2)]:
        line(IRON[k],*[p(i,r) for i in range(33)],w=w)
    line(PEARL[6],*[p(i,1.13) for i in range(17,26)])
    line(CELESTIAL[5],*[p(i,.8) for i in range(2,12)])
    dot(PEARL[7],p(27),1)


def shaft(j):
    t=j.slot*tau/8.
    poly(DEEP[2],(-65,0),(-29,4),(-20,11),(0,0),(-18,-10),(-27,-5),edge=INK)
    for sign in (-1,1):
        c=(-19.,sign*7.7*cos(t))
        crystal(BRASS,(-4.,0.),c,4.)
        q=off(c,-23.,sign*4.1*sin(t))
        line(CELESTIAL[6],q,c,(-7.,0.),w=2)
        dot(PEARL[7],c,1.42)
    crystal(CELESTIAL,(-33.,0.),(25.,0.),7.8,.67)
    line(CELESTIAL[7],(-27.,-.71),(-8.,1.),(20.,0.),w=2)
    roundel(BRASS,CORAL,(-7.,0.),5,6)


def make():
    cabinet=a.Cabinet()
    cabinet.slot("body",body,32)
    for i in range(3):cabinet.slot("collar"+str(i),lambda j:collar(j,i),32)
    for i in (-1,1):cabinet.slot("lobe"+str(i),lambda j:lobe(j,i),32)
    cabinet.slot("chain",fetter,2)
    cabinet.slot("bolt",shaft,8)
    cabinet.publish("oryn",1873)
    membrane()


if __name__=="__main__":
    make()
