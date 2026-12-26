"""Iona, last singer of the drowned cloister.

Sixteen projected profiles. Her shell hairpins, fishing silks, embroidered
hem and hands move around the spine. The tip of the conductor's finger is
kept with each picture for the travelling note.
"""
from math import sin,cos,pi,tau,sqrt
import json
from atelier import (ART,INK,CHALK,BRASS,GLACIER,SILVER,VELVET,PLUM,
                      SEA,FEATHER,BONE,Frame,Cabinet,palette,off,unit,mid,
                      line,dot,poly,curve,arc,organic,trunk,diamond,roundel)
from PIL import Image

SILK=palette('102538 173751 21536e 177788 3cb4b1 79e9ce d5fff1')
TWILL=palette('23193c 292155 324385 326aa4 4c9fc3 99dbe3 effdec')
SKIN=palette('351d2c 4d2731 753b38 985144 c57959 efa574 ffdba4')
HAIR=palette('262544 474976 7484a9 91bbcb b7ddde e5f4e3 fffae2')
PINK=palette('33122a 542043 804261 b65273 ed7f82 ffa589 fff5bd')
ROPE=palette('181636 3c2954 574579 785599 b379b9 f7c6de fff2dc')
COUNT=16
MEASURE=14


def drape(f,phase,raise_hand):
    bob=2.3*sin(phase)+1.4*raise_hand
    # The long outside layers dip against the waves, the underdress and
    # spine rise more. Each little panel has a foot hem and a gold edge.
    def step(u,v):
        q=cos(phase+.54-1.6*v+u*1.8)
        wave=3.8*q+.7*sin(u*7-1.84*v)
        x=9.+v*v*(14.+4.*q)-v*2.
        y=9.6+v*v*(20.+6.*q)
        z=57.-51.*v+v*v*(4.+wave+2.7*cos(u*5.)+1.3*sin(phase+u))
        return f(cos(u)*x-v*v*(10.-5.*q),sin(u)*y+v*v*4.5*sin(phase-.61*v),z+bob*(1.-v*.44))
    segments=18
    order=sorted(range(segments),key=lambda j:f.facing((j+.5)*tau/segments))
    for j in order:
        u0=tau*j/segments
        u1=tau*(j+1)/segments
        def p(l,h):return step(u0+(u1-u0)*l,h)
        light=max(2,min(5,round(3.+sin(2.7*j)*.72-.86*cos(2*pi*(j+.5)/segments+f.angle))))
        c=SILK if j not in [0,5,8,9,12,17] else TWILL
        for g in range(5):
            v=g*.2
            hue=max(1,light-int(g==2)-int(g==3))
            poly(c[hue],p(.0,v),p(1.,v),p(1.,v+.2),p(.0,v+.2))
            line(c[max(1,hue-2)],p(0.,v),p(0.,v+.2))
            line(c[hue+1],p(.82,v),p(.84,v+.2))
        poly(c[2],p(0,.84),p(.5,.71),p(1,.84),p(1,1.),p(0,1.))
        line(BRASS[3],p(0,.79),p(.5,.71),p(1.,.79))
        line(BRASS[5],p(.0,.93),p(1.,.93))
        dot(BRASS[6],p(.59,.82))
        line(INK,p(.0,1.),p(1.,1.))
        if j in (0,5,12,17):
            line(BRASS[4],p(.43,.11),p(.6,.5),p(.5,.67))
            dot(BRASS[6],p(.46,.51))
    return bob


def veil(f,t,bob,j,offset):
    def p(i,v):
        sway=sin(t-v*4.7+offset*.53)
        return f(-3.-(10+2*sway+3.*offset)*v-7.*v**2, j*(9+14.*v**2+4.*sway*v+i*(5.-2.*v)+offset*3),
                 94.-v*(72.-10*offset)+bob+v**3*(6.*sin(t-1.3*v)+8.*i))
    pal=PINK if offset else HAIR
    for i in range(14):
        v=i/14.
        k=(i+1)/14.
        illum=3 if i<8 else 4
        poly(pal[illum],p(-1,v),p(1,v),p(1,k),p(-1,k))
        line(pal[1],p(-1,v),p(-1,k))
        line(pal[2],p(.4,v),p(.4,k))
        line(pal[6],p(.61,v),p(.61,k))
        line(pal[0],p(1,v),p(1,k))
    line(BRASS[5],p(-1.,1),p(1.,1))
    if offset:diamond(BRASS,p(.23,1.),2,3)


def body(f,t,bob):
    def p(u,v,h):return f(u+sin(t-.3)*.51,v,h+bob)
    root=p(0,0,50)
    chest=p(.61,0,73)
    n=p(1,0,80)
    trunk(SILK,(*root,9),(*p(0,0,56),8),(*p(0,0,69),12),(*p(1,0,74),9))
    organic(SILK,chest,12.,7.,rough=0)
    trunk(SKIN,(*chest,6),(*n,4))
    # Coral vest edged with rich tarnished brass, tied at the far hip.
    for j in f.order:
        q=[p(-1,11*j,75),p(6,7*j,74),p(10,1*j,66),p(7,-3*j,56)]
        if f.s<-.21:q=[p(-1,11*j,74),p(-7,7*j,73),p(-9,2*j,66),p(-7,-3*j,56)]
        line(INK,*q,w=7)
        line(PINK[2],*q,w=5)
        line(PINK[4],*q,w=3)
        line(BRASS[6],*q)
    for k,i in [(0,0),(2,3),(3,4),(5,5),(7,1),(8,4)]:
        arc(BRASS[i],root,11,3,pi*.96,pi*2.04,w=2,tilt=f.c*1.9)
        root=off(root,0,-1.)
    jewel=p(9 if f.s>.0 else -9,2,56)
    roundel(BRASS,GLACIER,jewel,4,5)
    line(BRASS[4],off(jewel,0,6),off(jewel,1,16))
    dot(HAIR[6],off(jewel,1,15),1)
    if f.s>-.2:roundel(BRASS,PINK,p(8,0,70),4,4)


def hand(f,t,bob,j,play):
    # A slow suspension in the elbow lets the wrist lead on the cue.
    far=j<0
    lift=play*(.12 if far else 1.)
    reach=play*(.51 if far else 1.)
    # An open elbow and higher wrist keep the cue clear of her hair
    # when she reaches for the high bell and turns into the far view.
    foreshortening=max(0.,2.*f.c*f.s)**8
    side_arc=play*(3. if far else 9.-19.*foreshortening)
    up=lift*(5.+11.*max(0.,-f.s)**2)
    side=sin(t-.3)*1.5
    def p(a,b,h):
        return f(a,b*j,h+bob)
    root=p(.0,10,71)
    elbow=p(4.+reach*10,17.+side+reach+side_arc*.8,54.+lift*17+up*.46)
    wrist=p(14.+reach*10.,10.+8.*reach+side_arc,57+sin(t+.6)*2+lift*22.+up*.75)
    tip=p(20.+reach*10.,9.+9.*reach+side_arc,58.+sin(t+.7)*2.+lift*27.+up)
    middle=p(18.+reach*10.,10.+9.*reach+side_arc,57.+sin(t+.7)*2.+lift*23.+up*.88)
    # Long split sleeve. The weighted pearls follow the lower edge.
    k=p(6+7*reach,21+6*sin(t-1.)+side_arc,30+lift*14)
    l=p(8+9*reach,18,40+lift*16)
    end=p(-7+3*sin(t-2.),24+6*sin(t-.71),24+lift*17)
    outer=mid(elbow,wrist,.48)
    poly(TWILL[3],root,elbow,outer,l,k,end,edge=INK)
    poly(SILK[3],root,elbow,mid(k,l),end)
    half=mid(end,k,.46)
    edge=mid(outer,root,.67)
    pleat=mid(half,edge,.24)
    poly(TWILL[2],edge,mid(k,end,.73),end)
    poly(SILK[4],elbow,k,mid(k,end,.25))
    line(TWILL[5],edge,pleat,half)
    line(SILK[5],elbow,k,end)
    line(SILK[2],mid(elbow,root,.46),mid(k,end,.65))
    line(BRASS[4],mid(k,outer,.21),mid(mid(k,end,.48),edge,.21),mid(end,root,.21))
    diamond(BRASS,mid(half,elbow,.37),1.9,3.8)
    line(BRASS[4],l,k,end,w=2)
    dot(BRASS[6],k,1)
    dot(HAIR[6],end,1)
    trunk(TWILL,(*root,5.3),(*elbow,4.1),(*outer,4.3),(*wrist,3.8))
    organic(SILK,root,5.6,5.8,rough=0)
    arc(BRASS[5],root,6.,5.,-.2,pi+.18)
    diamond(BRASS,off(root,0,-1),3.,4.)
    dot(PINK[6],off(root,0,-1))
    dot(BRASS[4],wrist,4,3,INK)
    trunk(SKIN,(*wrist,2.4),(*middle,2.4),(*tip,1.))
    line(SKIN[6],wrist,middle,tip)
    dot(BRASS[6],mid(wrist,middle,.27),1)
    return tip


def portrait(f,t,bob,play,closed):
    up=86.+bob+play*1.2
    def p(a,v,h):return f(a+.58*sin(t-.3),v,h+up)
    center=p(.0,.0,1)
    organic(HAIR,off(center,-1,-2),12.,13.,rough=0)
    # A long knot and sea-glass ribbon above the silver parting.
    bun=p(-5,-1,13)
    organic(HAIR,bun,9,8,rough=0)
    arc(BRASS[4],bun,9,7,-.2,pi+.2,w=3)
    arc(BRASS[6],bun,9,7,-.2,pi+.2)
    for j in f.order:
        mount=p(-1,j*7,8)
        tip=p(-3,j*16,22)
        line(INK,mount,tip,w=4)
        line(BRASS[5],mount,tip,w=2)
        dot(PINK[6],tip,1.)
        diamond(GLACIER,mid(mount,tip,.77),2,3)
    diamond(BRASS,off(bun,0,-6),3,6)
    dot(PINK[6],off(bun,0,-7),1)
    if f.s>-.54:
        width=9.3
        base=off(center,f.c*4.4,1.7)
        def fix(i,j):return off(base,i*width,j)
        contour=[fix(i,j) for i,j in [(-1,-5),(-1,1),(-.74,5),(-.28,8),(.06,9),
                 (.42,8),(.87,4),(1,-3),(.57,-9),(-.5,-9)]]
        poly(SKIN[3],*contour,edge=INK)
        poly(SKIN[4],contour[0],contour[1],contour[3],contour[4],fix(.8,2),fix(.7,-7),fix(-.66,-7))
        chin=fix(f.c*.58,6.)
        dot(SKIN[6],chin)
        line(SKIN[2],off(chin,-1,0),off(chin,1,-1))
        dot(SKIN[6],fix(f.c*.75,3.))
        for j in f.sides(-.27):
            x=4.2*j*max(.38,f.s)
            if f.s<.5:x*=1.43
            g=off(base,f.c*4.6-x,.11)
            c=-j
            if (j==1 and f.c<-.68) or (j==-1 and f.c>.68):continue
            local=lambda i,z:off(g,i*c,z)
            line(SKIN[2],local(-1,-2),local(1,-3),local(3,-3))
            if closed:
                line(INK,local(-1,.0),local(0,.86),local(3,-.56))
            else:
                dot(CHALK,g,1.8,1.45)
                dot(SILK[3],local(0,.1),1.,1.32)
                line(INK,local(-1,-.8),local(2,-1.2),local(3,-2.))
                dot(HAIR[6],local(-1,.0))
        side=1 if f.c>0 else -1
        for j in f.order:
            root=fix(.7*j,-8.)
            inner=fix(-.4*j,-6.)
            point=fix(j*(.93-.29*f.c*j),-2+2*j*side)
            if j*f.c<0 or f.s>.21:
                poly(HAIR[3],root,inner,point,off(root,-1,3))
                line(HAIR[6],root,point)
        front=fix(f.c*.6,-6.2)
        line(BRASS[4],fix(-.97,-4),front,fix(.97,-4),w=2)
        diamond(GLACIER,front,2.,4.)
    for j in f.order:
        if j*f.c<-.44:continue
        side=p(-2,j*10,3)
        trail=p(1,j*13+2*cos(t),-15)
        trunk(HAIR,(*p(-1,j*6,10),4),(*side,3.62),(*trail,1.1))
        line(BRASS[6],off(side,1,0),trail)
        diamond(PINK,off(side,0,-5),3,5)
        dot(HAIR[7],off(trail,1,1),1,2)
    hair=p(-8.,0,5)
    if f.s<-.22:
        trunk(HAIR,(*hair,7),(*p(-10,1,-4),8),(*p(-9,-1,-13),5))
        arc(BRASS[5],hair,7.,4.,.24,pi-.11)
        diamond(PINK,off(hair,0,5),4,5)
        dot(HAIR[7],off(hair,1,12),1)


def pose(f,t,g,closed):
    # Order the hanging veils, singing hand and hem around the torso.
    depth=lambda j:f.depth(11.,j*11.,0.)
    offset=2.3*sin(t)+1.4*g
    for j in f.order:
        if f.s>-.16:
            veil(f,t,offset,j,0)
            veil(f,t,offset,j,1)
    bob=drape(f,t,g)
    tips={}
    for j in f.order:
        if depth(j)<-.65:tips[j]=hand(f,t,bob,j,g)
    body(f,t,bob)
    for j in f.order:
        if f.s<=-.16:
            veil(f,t,offset,j,1)
            veil(f,t,offset,j,0)
    portrait(f,t,bob,g,closed)
    for j in f.order:
        if depth(j)>=-.65:tips[j]=hand(f,t,bob,j,g)
    return [round(x) for x in tips[1]]


def generate():
    lib=Cabinet()
    keys=[]
    for j in range(COUNT+MEASURE):
        playing=j>=COUNT
        u=(j-COUNT)/(MEASURE-1.) if playing else j/COUNT
        g=(.5-.5*cos(u*pi)) if playing else .0
        def cel(f):
            keys.append(pose(f,.0 if playing else u*tau,g,j==COUNT-1))
        lib.slot(str(j),cel)
    lib.publish('iona',2778)
    (ART/'fingers.json').write_text(json.dumps(keys,separators=(',',':')))


if __name__=="__main__":
    generate()
