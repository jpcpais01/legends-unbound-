"""Those who kept the lights on when the last bridge went dark.

An anchored stance in each workshop, with seven sight lines. The shoulders
follow the eyes a fraction of a turn and the boots stay where they were.
The glove and lamp positions are saved alongside the drawing, so the folded
paper lands on the hand even while the keeper is breathing.
"""
from math import sin, cos, pi, tau
from penumbra import Shade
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
STANCE = [2.91, 3.13, 5.08]
WAIT, OPEN, READ = 20, 32, 18
LOOK = 7


def ease(x, y, t):
    u = min(1., max(.0, (t-x)/(y-x)))
    return u*u*(3.-2.*u)


def trim(pal, a, b, wide=3):
    line(INK, a, b, w=wide+2)
    line(pal[3], a, b, w=wide)
    line(pal[5], off(a, 0, -1), off(b, 0, -1))
    dot(pal[7], mid(a, b, .34))


def boot(stance, j, person, hip, shade):
    leg = FUR if person == 1 else STEEL
    foot = LEATHER if person != 2 else APRON
    side = [8, 6, 10.5][person]
    stiff = person == 2
    toe = 1. if j>0 else -2.
    def p(i, y, z):
        return stance(toe+i, j*(side+y), z)
    a, b, c = p(1, .0, 7), p(5., 1, 23), off(hip, -j*5., 2)
    trunk(leg, (*c, 5.8), (*mid(c, b), 7.6 if stiff else 6), (*b, 5.), (*a, 3.5))
    line(leg[1], off(b, 2, -3), off(b, -4, 2))
    line(leg[5], off(b, 1, -5), off(b, -3, -4))
    # A two-piece heel under a turned brass toe.
    shoe = p(7., 2.5, 3.)
    for h, paint in [(2, INK), (1, foot[2]), (0, foot[3])]:
        line(paint, off(a, 0, 3+h), off(shoe, 0, h), w=9)
        dot(paint, off(shoe, 0, h), 4, 3)
    line(foot[5], a, off(shoe, -1, -3), off(shoe, 2, -2))
    dot(BRASS[6], off(shoe, -2, -3))
    # Broken edge light across the toe cap. The welt continues under
    # the heel so the shoe sits against the flagstone at any heading.
    line(foot[2],off(a,-4,4),off(shoe,-4,1),off(shoe,-2,3),off(shoe,3,2))
    line(foot[4],off(a,-2,2),off(shoe,-1,-1),off(shoe,3,0),w=3)
    line(foot[6],off(shoe,-3,-1),off(shoe,-1,-2),off(shoe,2,-1))
    line(INK,off(shoe,-4,2),off(shoe,-2,4),off(shoe,3,4),off(shoe,4,2))
    dot(foot[5],off(shoe,-3,2))
    trunk(foot, (*b, 5.1), (*p(2, 0, 13), 4.1), (*a, 4), grain=True)
    trim(foot,off(a,-4,-1),off(a,4,1),2)
    heel=p(0,0,0.)
    end=p(7,2.5,0.)
    sole=shade.xy((*heel,0.))
    shade.soles.extend((*map(round,heel),0))
    shade.taper(sole,shade.xy((*end,0.)),4.5,4.)
    shade.circle(sole,5.)
    shade.taper(sole,shade.xy((b[0],b[1]+23,23)),5.,6.)
    shade.taper(shade.xy((b[0],b[1]+23,23)),shade.xy((hip[0],hip[1]+46,46)),6.,7.)
    for k in range(2 if stiff else 1):
        turn = p(4.-k*2, 1, 20.-k*7)
        trim(foot, off(turn, -5, -1), off(turn, 5, 1))
        dot(BRASS[4], off(turn, j*3, 0), 1.35)
        dot(BRASS[6], off(turn, j*3-1, -1))


def skirt(f, person, phase, rise):
    coat = COAT[person] if person < 2 else APRON
    length = [24., 41., 20.][person]
    width = [16., 21., 19.][person]
    def p(t, h):
        wave = sin(phase-1.6*h+1.5*t)
        r = 9+width*.57*h + 1.81*sin(7.*t+.37) + 1.9*h*wave
        x = cos(t)*(r*.78+2)-5.*h*h
        y = sin(t)*r
        z = 48.-length*h + .5*rise*(1-h) + h*(2.5*cos(3*t)+wave)
        return f(x, y, z)
    flap = range(16) if person == 1 else range(2, 14) if not person else [-2, -1, 0, 1]
    for k in sorted(flap, key=lambda x:f.facing((x+.5)*tau/16.)):
        def q(i,v):return p((k+i)*tau/16.,v)
        light = min(4,max(2,round(3.+sin(k*4.)*.83-cos(f.angle+(k+.5)*tau/16.)*.68)))
        c = TRIM[person] if person == 1 and k in [0,1,7,8,14,15] else coat
        poly(c[light],q(0,0),q(1,0),q(1,.68),q(1,1.),q(0,1.),q(0,.68))
        line(c[max(1,light-2)],q(0,.19),q(0,.58),q(0,1.))
        line(c[light+1],q(.76,.44),q(.79,.75),q(.85,.91))
        line(INK,q(0,1.),q(1,1.))
        if person != 2:
            line(BRASS[5 if light>2 else 3],q(0,.918),q(1.,.918))
            if person==1:
                if k%2==0:
                    t=q(.68,.77)
                    for n in range(5):
                        dot(MALLOW[5], off(t,1.6*cos(n*tau/5.),2.3*sin(n*tau/5.)),.66)
                    dot(BRASS[6],t,.85)
                else:
                    line(PLUME[4],q(.0,.68),q(.5,.71),q(1.,.67))
                    dot(PLUME[6],q(.47,.67))
            if k%2 == 0:
                line(c[light+2],q(.52,.61),q(.49,.81),q(1.,.86))
                dot(BRASS[6], q(.5,.71))
        else:
            line(APRON[5],q(.1,.04),q(.3,.56),q(.1,.9))


def torso(r, f, person, phase, rise, bow):
    coat = COAT[person]
    trim = TRIM[person]
    bulk = [10., 9., 14.][person]
    waist = r(0,0,45)
    shoulder = f(0,0,71)
    neck = f(1.,0,80)
    trunk(coat,(*waist,bulk-1.),(*f(0,0,55),bulk-.5),(*f(0,0,66),bulk+2.),(*shoulder,bulk))
    organic(coat,shoulder,bulk+2.,6.,rough=0)
    trunk(SKIN[person],(*shoulder,6.),(*neck,5.))
    # Crossed lapels sit under the shoulder cape, obi or forge apron.
    for j in r.order:
        rib = [f(6,j*(bulk-2),74),f(9,j*(bulk*.48),65),f(9,-j*1.5,60),f(7,-j*5.,49)]
        cp = LEATHER if person==2 else trim
        line(INK, *rib, w=6)
        line(cp[3], *rib, w=5)
        line(cp[5], *rib, w=2)
        line(BRASS[5], *[off(x,-1,0) for x in rib])
    if not person:
        # A cropped tarpaulin and tied scarf.
        high = f(6.,0,69)
        for j in r.order:
            corner = f(0,j*15,67)
            poly(SURF[1], f(-4,j*9,75), corner, f(5,j*9,62), f(11,j,61), high)
            poly(SURF[4], f(-4,j*9,75), corner, f(7,j*10,66), f(10,j,61), high)
            line(SURF[5],f(-4,j*9,75), f(0,j*13,74), corner)
            line(BRASS[4],corner,f(5,j*9,62),f(11,j,61))
        for dy,c in [(4,INK),(2,VELVET[3]),(0,VELVET[4]),(-2,VELVET[5])]:
            arc(c,off(shoulder,0,dy-5),10,5,.0,pi,3)
        roundel(BRASS,EMBER,f(10.,1.,69.),3.42,3.8)
    elif person == 1:
        ribbon = f(7,0,57)
        for j in (1, -1):
            fold = f(4,j*12.,55.)
            trunk(PLUME,(*ribbon,3.), (*fold,5.), (*f(5,j*15,51+sin(phase)),.1))
            dot(BRASS[6],fold,1)
        roundel(BRASS,PLUM,ribbon,4.,4.)
    else:
        raw = f(11,0,68)
        panel = [f(10,-8,69), f(10,8,69), r(10.,11.,45), r(10.,-11.,45)]
        poly(APRON[3], *panel, edge=INK)
        line(APRON[5], panel[0], panel[1], panel[2])
        for j in (-1,1):
            dot(BRASS[6],f(11,j*6,67),1)
            line(APRON[4],f(10,j*7,66),r(8,j*9,46))
        arc(BRASS[5],off(raw,0,8),5,4,.02,3.12)
        diamond(BRASS,off(raw,0,7),2,3)
    if person==0:
        for i in [51,54,57]:
            dot(BRASS[2],f(9,1,i),1.6)
            dot(BRASS[6],f(9,1,i))
        line(BRASS[3],f(6,-6,60),f(8,-5,54),f(8,0,52))
        dot(BRASS[7],f(8,-5,54))
    at = r(1,0,47)
    for k,c in [(-4,INK),(-3,trim[3]),(-1,trim[5]),(1,trim[2]),(2,INK)]:
        arc(c, off(at,0,k),bulk+1.,3.,-.24,pi+.24,w=2,tilt=-1.)
    clasp = r(10.,0,47.)
    roundel(BRASS, [GLACIER, RUBY, INDIGO][person],clasp,4.,3.)
    # Small copper objects on the hip, kept on the same anatomical side.
    hip = r(7,9.,41.)
    if person==1:
        for i in range(3):
            lower = off(hip,4.+i*2.+3.*sin(phase),8.+4.*i)
            line(PLUME[5],off(hip,0,-6),hip,lower)
            dot(BRASS[6],lower,1.)
    elif person==2:
        for i in range(3):
            tool = off(hip,i*3.-6.,-2.)
            trim_color = SILVER if i==1 else BRASS
            line(INK, off(tool,0,-5), off(tool,i-1.,9.), w=4)
            line(trim_color[5], off(tool,0,-5), off(tool,i-1.,9.), w=2)
            line(trim_color[3], off(tool,-1.,-5), off(tool,1.,-5))
        line(LEATHER[2],off(hip,-9,0),off(hip,2,2),w=4)
        line(LEATHER[5],off(hip,-9,-1),off(hip,2,1))
    else:
        organic(LEATHER,hip,6.,5.,rough=0)
        line(BRASS[5],off(hip,-5,-2),off(hip,0,1),off(hip,5,-2))
        dot(BRASS[6],off(hip,0,1),1)


def lantern(q, swing):
    middle = off(q, swing*2.,20.)
    top = off(middle, 0,-11)
    arc(BRASS[4],mid(q,top),4.,5.,0,tau,2)
    for j in [-1,1]:
        low = off(middle,j*3.,9.)
        line(INK,off(top,j*3.,0),off(middle,j*7.,-4.),low,w=3)
        line(BRASS[5],off(top,j*3.,0),off(middle,j*7.,-4.),low)
    poly(AUREATE[3],off(middle,-6.,-4.),off(middle,6.,-4.),off(middle,4.,7.),off(middle,0,10.),off(middle,-4.,7.))
    dot(AUREATE[5],middle,4.,6.)
    dot(AUREATE[6],middle,3.,5.)
    dot(AUREATE[7],middle,2.,4.)
    for j in [-1,1]:
        line(BRASS[3],off(middle,4*j,-6),off(middle,3*j,6),off(middle,0,9))
    line(BRASS[2],off(middle,0,-3),off(middle,0,7))
    dot(AUREATE[7],middle,1.3,1.9)
    diamond(BRASS,top,5.,4.)
    trim(BRASS,off(top,-7,4),off(top,7,4),2)
    trim(BRASS,off(middle,-5,7),off(middle,5,7),2)
    diamond(EMBER,off(middle,0,11),2.,4.)
    return middle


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


def hands(r, f, person, j, phase, lift, read, shade, shift):
    coat = COAT[person]
    skin = SKIN[person]
    right = j==1
    arm = 1. if person==2 else 0
    reach = lift if right else 0.
    close = read if right else 0.
    swing = sin(phase+.3)
    # The elbow catches up with the leading wrist as the paper opens.
    side = [11.8,11.,15.][person]
    shoulder = f(-.2,j*side,71.)
    elbow = f(1.+reach*7.,j*(side+5.1+1.6*swing+reach*2.7),55.+reach*4.+arm)
    wrist = f(10.3+reach*14.-close*6.,j*(side+3.+1.2*swing-reach*4.-close*7.),
              47.+reach*17.+close*1.5+(0 if right else 6.+person*2.)+sin(phase-.61)*1.8)
    palm = f(13.9+reach*16.-close*6.,j*(side+3.1+swing-reach*5.7-close*9.),
             44.+reach*21.+close*2.5+(0 if right else 8.+person*3.)+sin(phase-.77)*2.)
    if not right:
        # Keep the working arm outside the silhouette of the coat.
        elbow=off(elbow, 3.2, 0)
        palm=off(palm, 5.+(17. if person==2 else 5. if person==1 else 0.), 0)
        if person==2:
            palm=(min(34.,palm[0]),palm[1]+4.)
            elbow=off(elbow,-2.,-3.)
        wrist=mid(elbow,palm,.7)
    lamp = None
    if not right:
        if person==0:
            lamp = lantern(palm,swing)
        elif person==1:
            st = off(palm,6.,-17)
            line(SURF[4],off(palm,0,10.),palm,st,w=2)
            for k in [-1,1]:
                poly(SURF[5],mid(palm,st,.22),off(palm,3.+6*k,-11),off(palm,3.+3*k,-5))
            flower(st,swing*.28)
        else:
            # Tuning hammer, with its felt stop on the back of the head.
            st = off(palm,7.3+1.*swing,-15)
            trim(LEATHER,off(palm,-3,7), st)
            trim(BRASS, off(st,-6,-3),off(st,6,3),5)
            dot(SILVER[4],off(st,6,3),3.,4.,edge=INK)
            line(SILVER[6],off(st,5,4),off(st,7,1))
            dot(BRASS[7],off(st,-4,-3))
    cloth = CANVAS if person==2 else coat
    width = [5.9,6.6,7.1][person]
    trunk(cloth, (*shoulder,width),(*mid(shoulder,elbow,.7),width-.15),(*elbow,4.4))
    organic(cloth,shoulder,width+1.3,6.5,rough=0)
    # Embroidered cape, slashed silk and the tuner's rolled sleeves.
    if person==0:
        arc(SURF[1],shoulder,width+.9,6.3,.1,3.04,2)
        arc(BRASS[5],shoulder,width+.9,5.3,.16,2.98)
        line(SURF[6],off(shoulder,-4,-3),off(shoulder,0,-5),off(shoulder,4,-4))
        diamond(BRASS,off(shoulder,0,1),2,3)
        dot(GLACIER[7],off(shoulder,0,1))
        dot(BRASS[7],off(shoulder,0,5))
    elif person==1:
        for i in [-1,0,1]:
            line(MALLOW[2],*curve(off(shoulder,i*3,-4),off(shoulder,i*8,0),off(shoulder,i*4,5)))
            line(MALLOW[5],*curve(off(shoulder,i*3-1,-3),off(shoulder,i*8-1,-1),off(shoulder,i*4-1,4)))
        arc(PLUME[2],shoulder,width+.9,5.6,.01,3.15,2)
        flower(off(shoulder,4.,4.),.5,.57)
    else:
        for k in range(3):
            strip=mid(shoulder,elbow,.53-.12*k)
            arc(CANVAS[2],strip,width+.1,3,-.03,pi+.02,3,-j*1.1)
            arc(CANVAS[4],off(strip,0,-1),width+.1,3,-.1,pi+.1,2,-j*1.)
            arc(CANVAS[6],off(strip,0,-2),width-.3,3,.43,1.3,1,-j)
        line(BONE[6],off(shoulder,-5,-3),off(shoulder,0,-5),off(shoulder,4,-4))
        line(BONE[3],off(shoulder,-3,2),off(shoulder,4,0))
    if person==1:
        drape = off(elbow,j*3.+swing,17.+2.*swing)
        trunk(PLUME,(*elbow,6.3),(*drape,3.),(*mid(drape,wrist,.32),2.))
        line(BRASS[6],off(drape,-3,0),off(drape,0,2),off(drape,3,0))
    bracer = [APRON, SURF, LINEN][person]
    trunk(bracer, (*elbow,4.6+arm),(*mid(elbow,wrist),4.8+arm),(*wrist,3.4))
    for k in (.21,.81):
        pt = mid(elbow,wrist,k)
        arc(BRASS[4] if person!=2 else LEATHER[3],pt,4.+arm,2.4,.1,3.,w=2, tilt=-j*1.7)
        dot(BRASS[6],off(pt,-2,2))
    line(skin[2],wrist,palm,w=6)
    dot(skin[2],palm,4,3.5)
    line(skin[5],wrist,palm,w=4)
    for h in range(3):
        at = off(palm,1.6*(h-1),.6+abs(h-1))
        line(skin[3],off(at,.7,-2),off(at,.7,1))
        dot(skin[6],off(at,0,-1))
    if person!=1:
        line(LEATHER[2],wrist,palm,w=6)
        line(LEATHER[4],off(wrist,-1,-1),off(palm,-1,-1),w=4)
        line(BRASS[5],off(wrist,-3,-.5),off(wrist,2,1.))
        dot(LEATHER[6],palm)
    if not right or lift<.1:
        line(LEATHER[2] if person!=1 else COPPER[4],off(palm,-2,0),off(palm,-2,3),w=3)
        dot(LEATHER[6] if person!=1 else COPPER[6],off(palm,-2,1.))
        if person==2 and not right:
            dot(APRON[1],palm,4.,4.,edge=INK)
            for k in range(3):
                line(APRON[3],off(palm,-2.,k*2.-2.),off(palm,2.,k*2.-1.),w=2)
                line(APRON[5],off(palm,1.,k*2.-2.),off(palm,3.,k*2.-1.))
            line(BRASS[6],off(palm,-3.,-2.),off(palm,1.,-3.),off(palm,2.,-2.))
    if read>.12 and right:
        # Break the seal, then open the two leaves in the receiving hand.
        paper = off(palm, -r.c*4., -3)
        extent = 5.+4.*read
        top = off(paper,-.4,-10.*read)
        a,b = off(top,-extent,2.),off(top,extent,1.)
        c,d = off(paper,extent-2.,3.),off(paper,2.-extent,4.)
        poly(BONE[4],a,b,c,d,edge=BONE[1])
        poly(BONE[6],a,top,paper,d)
        poly(BONE[7],top,b,c,paper)
        line(BONE[4],top,paper)
        for j2 in [-1,1]:
            for y in range(2,7,2):
                start = off(top,j2*2.,y+.5)
                line(BONE[3],start,off(start,j2*(2.+3.*read),.2))
        dot(RUBY[3],off(paper,-4,2),2.,2.)
        dot(RUBY[6],off(paper,-5,1))
        line(skin[5],palm,off(palm,2,-3),w=2)
    def ground(q,height):
        return q[0],q[1]+height+shift,height+shift
    tip=44.+reach*21.+close*2.5+(0 if right else 8.+person*3.)+sin(phase-.77)*2.
    shade.arm(ground(shoulder,71.),ground(elbow,55.+reach*4.+arm),ground(palm,tip))
    if lamp:
        at=shade.xy(ground(lamp,tip-20))
        shade.taper(shade.xy(ground(palm,tip)),at,2.5,5.)
        shade.circle(at,8.)
    if read>.12 and right:shade.circle(shade.xy(ground(palm,tip+6.)),6.+4.*read)
    return palm, lamp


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


def locks(f, phase, person):
    if person==2:return
    count = 9 if person==0 else 6
    for i in reversed(range(count)):
        plait = f(-7.-i*.63, (6 if person==0 else -6)+sin(phase-.24*i)*i*.67,79.-3.3*i)
        organic(HAIR[person],off(plait,(-1.)**i,0),5.-.28*i,4.,rough=0)
        if i==count-2:
            diamond(BRASS if not person else PLUME,plait,4.,4.)


def portrait(person, look, key, shade=None):
    if shade is None:shade=Shade()
    shade.begin(1.,.0,1.)
    # The first and last frame of the gesture borrow the same phase
    # as the two idle cycles. No discontinuity in a loop.
    u = min(1.,max(.0,(key-WAIT)/(OPEN-1)))
    reading = key >= WAIT+OPEN
    phase=tau*((key-WAIT-OPEN)/READ if reading else u if key>=WAIT else key/WAIT)
    lift=ease(.03,.54,u)
    read=ease(.61,.96,u)
    blink=key in [14, WAIT+5, WAIT+28, WAIT+OPEN+13]
    bow=read*.8+sin(phase)*.18-.34*sin(u*pi)
    rise=sin(phase)*1.53+lift*1.14-read*2.35
    h=Frame(look)
    stance=Frame(STANCE[person])
    r=Frame(STANCE[person]*.83+look*.17)
    shoulders=Frame(STANCE[person]*.68+look*.32)
    body=-1. if person==0 else .7 if person==1 else -3.4
    def f(i,j,k):
        q = (k-45.)/30.
        return shoulders(i+q*(2.*bow+1.25*lift), j+q*.5*sin(phase), k+rise+body)
    hip=r(0.,0.,46.)
    for j in stance.order:boot(stance,j,person,hip,shade)
    coat=46. if person==1 else 28.
    shade.taper(shade.xy((0.,2.,45.)),shade.xy((-3.,0.,48.-coat)),9.,19. if person==1 else 11.)
    skirt(stance,person,phase,rise)
    locks(f,phase,person)
    def draw_arm(j):
        return hands(r,f,person,j,phase,lift,read,shade,rise+body)
    far=shoulders.order[0]
    arms={}
    if far==-1 and shoulders.depth(8,-12)<1.:
        arms[far]=draw_arm(far)
    torso(r,f,person,phase,rise,bow)
    face=f(1.7+bow*1.4,0.,87.-bow*1.1)
    if -1 not in arms:arms[-1]=draw_arm(-1)
    arms[1]=draw_arm(1)
    head(h,face,person,phase,bow,blink)
    top=87.-bow*1.1+rise+body
    clavicle=shade.xy((0.,1.,71.+rise+body))
    shade.taper(shade.xy((0.,.0,45.)),clavicle,9.,15.)
    shade.taper(clavicle,shade.xy((face[0],face[1]+top,top)),13.,12.)
    shade.circle(shade.xy((face[0],face[1]+top,top)),14.)
    shade.crop()
    return [round(x) for x in (*arms[1][0],*(arms[-1][1] or face),*face)]


def publish(lib, keys, shade):
    # A blink costs one small strip. Reuse an identical fold of fabric,
    # even if it belongs to a different gesture or line of sight.
    from PIL import Image
    from zstandard import ZstdCompressor
    from pigment import publish as page
    from struct import pack
    sheets=Cabinet()
    parts={}
    table=[]
    for im,bb in lib.cels:
        top=bb[5]
        bits=[]
        for yy in range(top//14*14,top+im.height,14):
            band=im.crop((0,yy-top,im.width,yy-top+14))
            x,y,r,b=band.getbbox()
            cut=band.crop((x,y,r,b))
            token=(cut.size,cut.tobytes())
            if token not in parts:
                parts[token]=len(sheets.cels)
                sheets.cels.append((cut,[0,0,r-x,b-y]))
            bits.append((parts[token],x+bb[4],y+yy))
        table.append(bits)
    x=y=2
    high=0
    width=2592
    for part,at in sorted(sheets.cels,key=lambda p:-p[0].height):
        if x+part.width+1>width:
            y+=high+2
            x=2
            high=0
        at[0],at[1]=x,y
        x+=part.width+2
        high=max(high,part.height)
    assert y+high+2<=4096
    film=Image.new("RGBA",(width,y+high+2))
    for part,at in sheets.cels:film.paste(part,(at[0],at[1]))
    shadows=shade.store(ART/'penfriends.png')
    data=[len(table)]
    for key,bits,cast,(expected,off) in zip(keys,table,shadows,lib.cels,strict=True):
        data.extend([*key,*cast,len(bits)])
        proof=Image.new("RGBA",expected.size)
        for ref,dx,dy in bits:
            x,y,w,h=sheets.cels[ref][1]
            data.extend([x,y,w,h,dx,dy])
            proof.paste(film.crop((x,y,x+w,y+h)),(dx-off[4],dy-off[5]))
        assert proof.tobytes()==expected.tobytes()
    page(film,'visitors')
    raw=pack('<%di'%len(data),*data)
    coded=ZstdCompressor(level=20,write_checksum=True).compress(raw)
    (ART/'visitors.folio').write_bytes(pack('<I',len(raw))+coded)
    print(f'{len(table)} verified poses. {len(parts)} fabric strips. {len(coded)} bytes.')



def generate():
    shade=Shade()
    lib=Cabinet()
    keys=[]
    for person in range(3):
        for j in range(WAIT+OPEN+READ):
            def cel(f):
                keys.append(portrait(person,f.slot+1,j,shade))
            lib.slot(f'{person}_{j}',cel,count=LOOK)
    publish(lib, keys, shade)


if __name__=='__main__':
    generate()
