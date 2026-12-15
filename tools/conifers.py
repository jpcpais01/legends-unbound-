"""Whorled meadow firs and upright fans of coastal cypress."""
from math import asin, cos, sin, tau
from random import Random

from PIL import Image, ImageDraw


def ramp(colors):
    return ['#'+c for c in colors.split()]


FIR = [ramp(c) for c in (
    '0b1825 102631 11363c 174847 235e54 377667 55946f 80b379 b6d586 e7ed9b',
    '0c1922 10282d 163933 224c39 32613a 4f7b41 769843 a7bb51 d3d76a fff1a6')]
COAST = ramp('0f1d30 112b37 133941 184a48 255e54 417854 68964f a0b855 d8db75 ffee9a')
WOOD = ramp('171623 321f29 563029 7e4c34 af6939 dc9951 f2c777')


def card(r, key, im, origin):
    """Trim the painted edges before mapping the corners into tree space."""
    l,t,right,b = im.getbbox()
    tex = r.material(key,im.crop((l,t,right,b)))
    return tex, [(x-origin[0],y-origin[1]) for x,y in [(l,t),(right,t),(right,b),(l,b)]]


def plant(r, tile, project, light, kind):
    tex, corners = tile
    r.quad(tex,[project(u,v) for u,v in corners],light,kind,flex=.94)


def wood(r):
    im = Image.new('RGBA',(18,96))
    d = ImageDraw.Draw(im)
    rng = Random(231)
    for x,k in enumerate([0,2,4,5,4,2,3,4,3,2,2,3,2,1,1,2,1,0]):
        d.line((x,0,x,96),WOOD[k])
        for _ in range(12):
            y=rng.randrange(96)
            d.line((x,y,x,y+rng.randint(1,9)),WOOD[max(0,k+rng.choice([-2,-1,1]))])
    return r.material('resin',im)


def bole(r,tex,rng,x,y,z,height,lean,width):
    # A flared base with roots curling out of the lit ridges.
    for i in range(9):
        a=i*tau/9
        dx=width*cos(a)
        end=dx*rng.uniform(1.7,2.7)
        depth=width*sin(a)
        def root(t,v):
            return (x+dx*.53*(1-t)+end*t+v*width*(.36-.24*t),
                    y+depth*.43*t-width*(1-t)*1.6,z+depth*(.64+t))
        r.quad(tex,[root(0,-1),root(0,1),root(1,1),root(1,-1)],
               .75-.24*cos(a),r.BARK,flex=.94)
    for a,b in [(0,.06),(.06,.32),(.32,.68),(.68,1)]:
        def edge(t,v):
            radius=width*(1-.88*t+(.27 if t==0 else 0))
            return x+lean*t+radius*v,y-height*t,z+radius*(1-abs(v))
        for u,v in [(-1,0),(0,1)]:
            p=[(u,b),(v,b),(v,a),(u,a)]
            r.quad(tex,[edge(t,s) for s,t in p],1-.55*a,r.BARK,
                   [((s+1)*9,0 if t==b else 96) for s,t in p],.94)


def bough(r,palette,index,variation):
    # Paint the needles in fans around a dipping spine. Their new growth
    # turns up into the sun while the older sprays hang below in shadow.
    rng=Random(892+variation+index*17)
    c=FIR[palette]
    im=Image.new('RGBA',(116,90))
    d=ImageDraw.Draw(im)
    angle=index*tau/12
    dx=55*cos(angle)
    dz=sin(angle)
    dy=23+14*dz+rng.uniform(-4,4)
    def spine(t):
        return 29+dx*t,16+dy*t+36*t*(1-t)
    d.line([spine(i/12) for i in range(13)],WOOD[0],4)
    d.line([spine(i/12) for i in range(13)],WOOD[2],2)
    for side in (1,-1):
        for i in range(16):
            t=i/17+rng.uniform(0,.05)
            x,y=spine(t)
            spread=rng.uniform(6,15)*(1-.68*t**4)
            u=x+side*dz*spread+dx*rng.uniform(.09,.24)
            v=y+side*spread*.46+10-14*t*t+rng.uniform(-3,4)
            k=round(1.2+4.4*t-1.1*side+rng.uniform(-.7,.7))
            for j in range(6):
                f=j/5
                a,b=x+f*(u-x),y+f*(v-y)
                w=(1-.64*f)*rng.uniform(.7,1.2)
                for s in (-1,1):
                    h=a+(5*cos(angle)+s*6*dz)*w
                    l=b+(s*6-4*t)*w
                    level=min(8,max(0,k+int(f>.65)-int(s>0)))
                    d.line((a,b,h,l),c[max(0,level-2)],4)
                    d.line((a,b-1,h,l-1),c[level],2)
                    d.line((h-1,l-1,h+rng.randint(0,2),l-rng.randint(1,4)),c[level+1])
    tile=card(r,f'spruce{palette}_{index}_{variation}',im,(29,16))
    return tile,dx,dy


def fir(r,tex,bank,i):
    rng=Random(8184+i)
    lean=[-5,4,2,-3][i]
    r.model('fir'+str(i))
    bole(r,tex,rng,0,0,0,249,lean,8)
    for tier in range(11):
        f=1-tier/10
        x=lean*(1-f)
        y=-75-tier*17
        phase=rng.random()*tau
        angles=[phase+j*tau/7+rng.uniform(-.19,.19) for j in range(7)]
        for angle in sorted(angles,key=sin):
            across,front=cos(angle),sin(angle)
            side=-1 if across<0 else 1
            index=round(asin(front)*12/tau)
            tile,dx,dy=bank[i%2,index,rng.randrange(3)]
            length=(.23+.88*f)*rng.uniform(.81,1.14)
            drop=rng.uniform(.83,1.17)*(.48+.62*f)
            # Project along the branch axis so tips move farther than joints.
            def branch(u,v):
                t=(u*dx+v*dy)/(dx*dx+dy*dy)
                z=front*length*37*max(0,min(t,1.07))
                return (x+side*u*length+t*length*(55*across-side*dx),
                        y+v*drop,z)
            plant(r,tile,branch,1.11-.30*across-.19*f+.09*front,r.LEAVES)
    plant(r,spray(r,20+i,FIR[i%2]),lambda u,v:(lean+u*.44,v*.45-241,2),1.12,r.LEAVES)


def spray(r,i,c=COAST):
    rng=Random(7954+i)
    im=Image.new('RGBA',(38,60))
    d=ImageDraw.Draw(im)
    for j in range(56):
        t=rng.random()
        radius=10*(sin(t*tau/2)**.64)
        u=rng.uniform(-1,1)
        x=19+u*radius
        y=51-35*t
        k=round(2.4+3*t+2*u+rng.uniform(-1,1))
        d.line((19,y+5,x,y),c[max(0,k-2)],6)
        for side in [-1,0,1]:
            a=x+side*rng.uniform(1,3)
            b=y-rng.uniform(4,9)+(2 if side else 0)
            level=max(0,min(8,k+side))
            d.line((x,y+2,a,b),c[max(0,level-2)],4)
            d.line((x,y,a,b),c[level],2)
            d.line((a,b+1,a+1,b-2),c[level+1])
    return card(r,f'fan{i}',im,(19,52))


def cypress(r,tex,bank,x,y,z,h,lean):
    rng=Random(351+h)
    bole(r,tex,rng,x,y,z,h*.91,lean,h*.031)
    for tier in range(10):
        t=.095+tier*.087
        width=h*.095*(1-t**1.67)*min(1,7*t)
        phase=rng.random()*tau
        angles=[phase+j*tau/7 for j in range(7)]
        for a in sorted(angles,key=sin):
            u,v=cos(a),sin(a)
            radius=width*rng.uniform(.75,1.1)
            w=(.22+width*.046)*rng.uniform(.83,1.12)
            length=(h/212)*rng.uniform(.77,1.11)*(1-.32*t)
            offset=rng.uniform(-.024,.024)*h
            def fan(s,b):
                return (x+lean*t*t+u*radius+s*w-b*length*(.19*u+lean/h),
                        y-t*h+offset+b*length+.31*v*radius,
                        z+v*radius*(1-b*.006)-s*w*u*.51)
            light=.85+.22*u+.19*t+.08*v+rng.uniform(-.09,.09)
            plant(r,rng.choice(bank),fan,light,r.LEAVES)

    # Coastal poppies grow between the roots, in front of the trunk.
    im=Image.new('RGBA',(48,22))
    d=ImageDraw.Draw(im)
    for i in range(32):
        a,b=rng.randint(8,40),rng.randint(15,20)
        u,v=a+rng.randint(-5,5),b-rng.randint(5,11)
        d.line((a,b,u,v),COAST[1],4)
        d.line((a,b-2,u,v),COAST[rng.randint(4,7)],2)
        if i%7==0:
            d.ellipse((u-2,v-3,u+2,v+1),'#8e2436')
            d.line((u-2,v-3,u+2,v-3),'#ff7848',2)
            d.point((u,v-1),'#ffcb59')
    tile=card(r,'poppy'+str(h),im,(24,18))
    plant(r,tile,lambda a,b:(x+a,y+b,z+8),1,r.LEAVES)


def build(r):
    tex=wood(r)
    bank={(p,a,i):bough(r,p,a,i) for p in (0,1) for a in range(-3,4) for i in range(3)}
    for i in range(4):
        fir(r,tex,bank,i)
    fans=[spray(r,i) for i in range(12)]
    r.model('cypress')
    cypress(r,tex,fans,0,0,0,212,-7)
    r.model('cypress2')
    cypress(r,tex,fans,9,-7,-6,169,9)
    cypress(r,tex,fans,-12,4,7,123,-6)
