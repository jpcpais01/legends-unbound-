"""Colours of the Night Post and painted faces for the balcony cels.
See nightpost.py for the keepers in the round.
"""
from math import sin, cos, pi, tau
from atelier import (ART, INK, CHALK, STEEL, LEATHER, SEA, RUBY, INDIGO,
                     BRASS, EMBER, BONE, VELVET, PLUM, SILVER, ROYAL, FUR,
                     GLACIER, Frame, Cabinet, palette, off, mid, arc, curve,
                     dot, poly, line, trunk, diamond, roundel, organic)

FRECKLES = palette('371d33 70383e aa5b4b d37a55 f5a567 ffc38b ffd99a')
COPPER = palette('301329 492033 74323c 964437 bd6352 df905f fabe80')
LINEN = palette('3e2435 683740 a15346 c37855 f9a96f ffd699 ffe6b8')
GINGER = palette('331528 671f2a 982c25 b94c26 e67837 fda651 ffdf76')
CURL = palette('190f22 24142c 362140 523256 73466d a46c8a e99083')
FROST = palette('242038 403754 695a76 927f90 c0acaa e7d1b3 fff4ca')
SURF = palette('161a30 193349 1f5b69 218580 40af96 8dd6a7 ddf6c1')
PLUME = palette('271131 4b204a 842953 bf4566 e36979 ff9a94 ffe39f')
CANVAS = palette('291e30 543649 916061 c08b77 e5ba88 f7d99a fff3d3')
MALLOW = palette('21162d 50315f 714d80 ab71a5 d492b5 edb4b6 ffe5bc')
APRON = palette('22132a 442338 743c40 9f5442 c9774d ed9e64 ffd079')
AUREATE = palette('32102b 6e2830 a54c2f d7792e ffb53e fcdc7b fff8d8')

SKIN = [FRECKLES, COPPER, LINEN]
HAIR = [GINGER, CURL, FROST]
COAT = [SURF, MALLOW, INDIGO]
TRIM = [VELVET, PLUME, APRON]


def flower(q, swing, scale=1.):
    for k in (3,1,2,0,4):
        t = -pi*.5+tau*k/5.+swing
        m = off(q, cos(t)*4.5*scale,sin(t)*3.9*scale)
        dot(PLUME[2],m,3.5*scale,3.*scale)
        dot(PLUME[4],off(m,0,-.7),2.7*scale,2.1*scale)
        dot(PLUME[6],off(m,-1,-1.7),1.*scale,.7*scale)
        line(PLUME[5],mid(m,q,.55), m)
    dot(AUREATE[3],q,2.4*scale)
    dot(AUREATE[6],off(q,0,-.8),1.6*scale)
    dot(CHALK,off(q,-1,-1))


def head(h, pivot, person, phase, nod, blink):
    hair, skin = HAIR[person], SKIN[person]
    wide = 10.+int(person==2)*2.
    # Uneven planes from the visible ear to the far cheek.
    def p(i,y,z):
        x,b=h(i,y,z)
        return off(pivot,x,b*.963+i*nod*.21)
    def g(y,z):
        return p(9.4-.045*y*y,y,z)
    organic(hair, pivot,wide+2.,12.,lean=h.c*1.6,rough=0)
    crown = p(.2,0,9)
    if person==1:
        bun = p(-4,-2,13)
        organic(CURL,bun,10.,8.,rough=0)
        for k in range(7):
            t=tau*k/7.
            organic(CURL,off(bun,8.*cos(t),5.5*sin(t)),4.,3.,rough=0)
        arc(BRASS[5],bun,9.,5.,-.2,pi+.2)
        stick=off(crown,17,-8)
        line(BRASS[5],off(bun,-8,2),stick,w=2)
        diamond(PLUM,stick,2.4,4.)
        for k in range(2):
            end=off(stick,2*k+sin(phase),10.+k*4)
            line(BRASS[5],stick,end)
            dot(BONE[7],end,1.3)
    # Profiles share the bridge of the nose, not both sides of the
    # headdress. Keep the brow and iris snapped to the same pixel as
    # the head inclines. Otherwise a subpixel breath becomes a wink.
    pivot = tuple(map(round, pivot))
    yaw = h.c
    far = 1 if yaw>0 else -1
    sides = [-1,1]
    center = round(6.7*yaw)
    eye = 2+round(.71*nod)
    def pt(x,y):return off(pivot,x,y)
    def cheek(x,y):return pt(x*far,y)
    def g(y,z):
        extent=1.-.44*abs(yaw) if y*far<0 else 1.+.14*abs(yaw)
        return pt(center-y*extent,3.-z)
    chin = pt(center,12)
    edge=[cheek(-11,1),cheek(-9,8),pt(center-4*far,11),chin,pt(center+3*far,11),
          cheek(10,6),cheek(11,-1),cheek(9,-7),cheek(0,-11),cheek(-9,-7)]
    poly(skin[2],*edge,edge=INK)
    poly(skin[4],cheek(-10,-5),cheek(-7,6),chin,*edge[4:9])
    poly(skin[5],pt(center-6*far,-2),pt(center-5*far,6),pt(center-1*far,10),
         pt(center+3*far,10),cheek(10,4),cheek(9,-3))
    poly(skin[3],cheek(-9,-3),cheek(-5,1),cheek(2,-2),cheek(10,1),cheek(9,-8),cheek(-7,-8))
    ear=cheek(-10,3)
    dot(skin[2],ear,2.1,3.)
    dot(skin[5],off(ear,.1,-1),1.85,1.9)
    line(skin[2],off(ear,.1,-1),off(ear,-.9,1))
    for j in sides:
        away=j==far
        if away and abs(yaw)>.87:continue
        eyex=center+j*(4.4-abs(yaw)*1.3 if away else 4.65)
        eyey=eye-int(away and abs(yaw)>.6)
        inner=1 if away and abs(yaw)>.68 else 2
        outer=1 if away and abs(yaw)>.46 else 2
        def e(x,y):return pt(round(eyex)+j*x,eyey+y)
        line(skin[3],e(-inner,-2),e(.0,-3),e(outer+1,-2),w=2)
        line(hair[2],e(-inner,-2),e(0,-3),e(outer+1,-3))
        if person==2:line(FROST[6],e(-inner,-3),e(0,-4),e(outer+2,-4),w=2)
        if blink:line(skin[1],e(-inner,1),e(.0,2),e(outer,1))
        else:
            line(skin[1],e(-inner,.0),e(0,-1),e(outer,-1),e(outer+1,-2))
            line(INK,e(-inner,0),e(outer,0))
            line(BONE[7],e(-inner,1),e(outer-1,1))
            dot(INK,e(0,1),.7,1.2)
            dot([SURF,PLUME,GLACIER][person][5],e(0,2))
            dot(CHALK,e(0,0))
        if person!=2:
            line(skin[3],e(0,3),e(outer+1,2))
            line(skin[6],e(-1,3),e(0,3))
            if person==0:dot(skin[3],e(-1,4))
    nose=pt(center+round(2*yaw),eye+3)
    dot(skin[3],nose,1)
    line(skin[7],off(nose,0,-1),off(nose,-1,0))
    line(skin[2],pt(center-2,eye+5),pt(center,eye+6),pt(center+2,eye+5))
    dot(skin[7],pt(center,eye+7))

    if person==0:
        ring=off(ear,0,5)
        arc(BRASS[5],ring,2,3.8,-1.,tau-1)
        dot(BRASS[7],off(ring,-1,3))
        # A russet fringe, a lamp pin and a grey-green felt tam.
        for j in sides:
            if j==far and abs(yaw)>.4:continue
            base = pt(10*j,-5)
            trunk(GINGER, (*base,3.8),(*pt(9*j,-1),2.1),(*pt(10*j,5),.1))
        for j in [0,1,2]:
            a=pt(center-6*far+j*4*far,-6.)
            trunk(GINGER,(*a,3.),(*off(a,1*far,2.8),2.5),(*off(a,3*far,5.-j*.6),.2))
        brim=off(pivot,0,-9.+round(nod*.74))
        crown=off(brim, -4.,-4.)
        dot(INK,brim,16.,6.)
        dot(SURF[1],brim,15.,5.)
        organic(SURF,crown,14.,8.,lean=-2.5,rough=0)
        arc(SURF[6],off(crown,0,-1.65),13.,6.8,pi*1.06,pi*1.58)
        arc(VELVET[4],off(brim,0,-3),13.,5.,.04,pi-.15,3)
        arc(BRASS[5],off(brim,0,-1.3),14.,4.7,.0,pi)
        origin=off(brim,-8.,1.)
        tip=off(origin,-9.+sin(phase),-20.-sin(phase-.83))
        trunk(EMBER,(*origin,1.),(*off(origin,-7.,-8.),3.6),(*tip,.0))
        line(BONE[6],origin,off(origin,-6.,-9.),tip)
        roundel(BRASS,GLACIER,origin,3.6,4.)
    elif person==1:
        for j in sides:
            if j==far and abs(yaw)>.61:continue
            for n in range(4):
                curl=pt((7+n*1.3)*j,-7+n*2.7)
                organic(hair,curl,4.2,3.6,rough=0)
            arc(BRASS[5],pt(10*j,5),2.6,4.2,.0,tau)
            diamond(PLUME,pt(11*j,11),2,3)
        arc(BRASS[5],off(pivot,0,-10),11.,5.,0,pi)
        flower(off(crown,-9.,-2),-.22,1.01)
        flower(off(crown,-14.,4),.2,.68)
        diamond(BRASS,pt(center,-4),1.74,2.65)
    else:
        # Pale forks on the beard, warm waxed moustache and smoked
        # glasses pushed back from the eyes to read.
        for j in [-1,1]:
            start=pt(-11*j,.5)
            jaw=g(j*7.,-6.)
            tip=g(j*2.7,-19.)
            trunk(FROST,(*start,4.),(*jaw,5.),(*g(j*4.,-11.),6.),(*tip,.4),grain=True)
            trunk(FROST,(*g(j*.1,-3.),2.2),(*g(j*5.,-4.),3.2),(*g(j*9.,-7.),.1))
            line(FROST[6],g(j*.1,-3.),g(j*5.,-3.),g(j*8.,-6.))
            line(FROST[5],off(start,0,3),jaw,g(j*6.,-11.),off(tip,-j*1.3,-4))
            arc(FROST[6],pt(center+j*8,3),2.,6.,-.51,.26)
            line(FROST[4],off(start,0,2.),jaw,g(j*6.,-10))
            dot(FROST[7],off(jaw,.0,-3.))
        dot(LINEN[4],pt(center,5),2,2.)
        dot(LINEN[7],pt(center-1,4),1.)
        cap=off(pivot,0,-11.7)
        organic(VELVET,cap,13.,8.,lean=-2.6,rough=0)
        arc(VELVET[6],cap,12.,7.,pi*1.12,pi*1.67)
        band=off(pivot,0,-9.6)
        arc(LEATHER[2],band,12.,3.,.0,pi,5)
        arc(APRON[4],band,12.,3.,.0,pi,2)
        for j in [far,-far]:
            pos=pt(round(3.*yaw)+j*5,-10.)
            dot(INK,pos,5.7,5.8)
            dot(BRASS[5],pos,4.7,4.8)
            dot(INDIGO[1],pos,3.7,3.8)
            arc(INDIGO[4],pos,3.,3.,.0,pi)
            line(INDIGO[6],off(pos,-2,0),off(pos,1,-2))
            dot(CHALK,off(pos,-2,-2))
