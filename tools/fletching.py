"""Hand-paint spinning, cut-glass projectiles and flowing cinder tails.

The leading point is the collision mark. Draw in flight coordinates once,
then rotate around that point. All three of the player's crystal cuts can
pass through each other without hiding the narrow, darker side of the glass.
"""
from math import tau,pi,sin,cos
from random import Random

from PIL import Image,ImageDraw

import pigment

STEPS=24
W,H=144,58
X,Y=140,29
INKS=(
    # Soot and copper fire. Reflected lightning. Amber. Thorns. Malachite.
    '2e102d 691b34 9e1d30 f63319 ff782c ffe492 fffff4 733771',
    '091437 111b55 2560bc 18bfef 6fffe8 fffbaf fffff4 8f5cff',
    '351021 721833 c03f26 f87e28 ffe251 fff5be fffff4 f55367',
    '2d0b38 6b1054 a92286 f035b2 ff93e8 fff6b5 fffff4 7b31f4',
    '071829 182354 16707b 10c1a8 39ffe6 fde77d fffff4 558ded',
    # The central lancet, paired pearls and the two outside blades.
    '201049 3d198c 6b32d8 9775ff 6cfcff ffdd94 fffff4 e44cff',
    '231145 44155d 9032ba db48ed fabdff ffa575 fffff4 8b57ff',
    '171340 1e1b68 413bb3 659bfd b8feff db88fa fffff4 7b34fc',
)


def dart(index,k):
    image=Image.new('RGBA',(W,H))
    d=ImageDraw.Draw(image)
    palette=[tuple(bytes.fromhex(c)) for c in INKS[index].split()]

    def at(x,y):return round(X+x),round(Y+y)
    def line(i,*pts,w=1,o=255):
        d.line([at(*p) for p in pts],fill=palette[i]+(o,),width=w)
    def face(i,*pts,o=255):
        d.polygon([at(*p) for p in pts],fill=palette[i]+(o,))

    phase=k*tau/STEPS
    fire=index==0
    hero=index>=5
    main=index==5
    length=(44 if fire else 45 if hero else 39)+(10 if main else 0)
    reach=129 if main else 107 if hero else 94 if fire else 100
    # Native scale. No noise regenerated between frames.
    rng=Random(index+134)
    for j in range(8):
        sign=1 if j&1 else -1
        ul=rng.uniform(.49,.99)
        a,b=rng.uniform(.0,tau),rng.uniform(1.,4.)
        offset=rng.uniform(1.,14.)*sign
        gain=(.48 if hero else 1.)
        w=1.1 if j>1 else 2.45
        previous=None
        for n in range(25):
            u=n/24.
            x=-(.22*length+reach*.78*ul*(1.-u))
            center=gain*(offset*(1.-u)**1.39+sin(a+phase*2.-b*u*3.)*4.4*(1.-u))
            width=w*(.3+sin(pi*u))*(1.+.32*cos(3*u+phase*2.))
            upper=(x,center-width)
            lower=(x,center+width)
            if previous:
                face([2,3,7,5][j%4],previous[0],previous[1],lower,upper,o=[47,99,150][min(2,n//6)])
            previous=(upper,lower)
    # A thin collimated filament carries the brightest side out of
    # the broken tail into the long front bevel.
    for sign in (-1,1):
        a,b,c=-.94*reach,-.72*length,-.21*length
        face(2,(a,0),(b,6*sign),(c,0),o=150)
        face(3,(a,0),(b,3*sign),(c,0),o=215)
    line(4,(-reach*.84,0),(-12,0),o=215,w=2)
    line(6,(-length*1.35,0),(-9,0))
    for j in range(14):
        t=(k/STEPS+j*.61)%1.
        x=-reach*(.27+.71*t)
        r=(7. if hero else 18.)*(.56+.51*t)
        y=r*(.4+sin(.76*j)**2*.56)*sin(j*3.23+t*1.4)
        width=(6 if j%4 else 13)*sin(t*pi)
        line([5,4,3,7][j%4],(x,y),(x+width,y*.89),o=[47,150,215,99][int(t*4.)])
        if j%5==1 and .18<t<.86:
            line(6,(x,y-.83),(x,y+.83))
    if fire:
        # A clinker tumbles inside the flame. Roll a hooked copper barb
        # through two layers of flame instead of using a tinted crystal.
        for j in [-1,1]:
            tongues=[]
            for n in range(23):
                u=n/22.
                x=-7-68*u
                h=(10.+4.*sin(phase*2.-u*12.+j))*sin(pi*u**.49)
                tongues.append((x,j*h))
            face(3,(-9,0),*tongues,(-39,0))
            line(4,(-19,j*9),(-44,j*(4+2.*sin(phase))),(-65,j*3),w=2)
        face(0,(-1,0),(-15,-10),(-27,-9),(-35,-1),(-22,11),(-13,9))
        face(4,(-3,0),(-14,-8),(-25,-8),(-33,-1),(-21,9),(-13,8))
        face(2,(-5,0),(-22,-7),(-31,0),(-20,7))
        for j in range(5):
            f=phase+j*tau/5.
            if sin(f)<-.6:continue
            u,v=-17+7*cos(f),6*sin(f)
            face(1,(u-8,0),(u-4,v),(u,v*.7),(u+3,0))
            line(5,(u+2,0),(u+1,v*.84))
        line(6,(-31,-2),(-21,-10),(-11,-7),(-3,0),(-13,8),(-18,10))
        line(4,(-9,0),(-31,1),(-57,-2))
        line(6,(-4,0),(-15,1),(-17,0))
    else:
        big=index in (1,2,4,5)
        height=7.6 if big else 5.2
        height*=.86+.14*cos(2.*phase)
        shoulder=-.64*length
        # The fins pass behind and in front of the spine as the head
        # turns. Their near faces reflect a warm underlight.
        def fin(i,front):
            q=phase+tau*i/3.
            if front!=(sin(q)>.0):return
            h=cos(q)*(14.5 if big else 11.)
            if abs(h)<2:return
            f=(shoulder*.54,0)
            g=(shoulder*1.14,h*.61)
            tail=(-length-7,h)
            n=(-length*.86,h*.31)
            face(0,f,g,tail,n,(-length,.0))
            face(2,f,g,(tail[0]+2,h*.85),n)
            line(5 if front else 7,f,g,(tail[0]+2,h*.90))
            line(4,(shoulder,.14*h),n,(tail[0]+4,.76*h))
            line(6,g,(g[0]-3,g[1]))
        for i in range(3):fin(i,False)
        tip=(0,0)
        base=(-length,0)
        top=(shoulder,-height)
        low=(shoulder,height)
        prism=(shoulder+3*cos(phase),.62*height*sin(phase))
        face(0,tip,top,base,low)
        face(2,tip,top,base,prism)
        face(7,base,prism,low)
        face(3,tip,prism,low)
        line(4 if sin(phase)>-.23 else 5,base,top,tip,low,base)
        line(6,(-length+6,0),prism,tip,w=2 if main else 1)
        line(6,(-length+2,-1),top,(-7,-1))
        line(1,(-length,.0),(shoulder-1,.87*height),(-6,1))
        if big:
            x,y=prism
            face(0,(x-7,y),(x-2,y-4),(x+5,y),(x-2,y+4))
            face(5,(x-6,y),(x-2,y-3),(x+4,y),(x-2,y+3))
            line(6,(x-4,y),(x+2,y))
        for i in range(3):fin(i,True)
        line(6,(-9,0),tip)
    return image


def build():
    atlas=Image.new('RGBA',(W*len(INKS),H*STEPS))
    for i in range(len(INKS)):
        for k in range(STEPS):
            sample=dart(i,k)
            l,t,r,b=sample.getbbox()
            assert min(l,t,W-r,H-b)>1
            atlas.paste(sample,(i*W,k*H))
    pigment.publish(atlas,'fletching')


if __name__=='__main__':build()
