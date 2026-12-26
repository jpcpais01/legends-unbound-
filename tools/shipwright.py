"""The Dawn, wrecked on an observatory at the edge of the Spire.

The weather deck, two hull elevations and a broken spinnaker share the
brass banding of the ship's old winged sun. The anchor points are measured
from the cloth paintings in world pixels by storm.gd.
"""
from math import sin, cos, pi, tau, hypot
from random import Random
import scenery as s
import botany
from scenery import poly, line, dot, shift, pt, col, morph, curve, gem, glow, oval, tube, mix

rng=Random(1704)
U,R,C=rng.uniform,rng.randint,rng.choice
INK='0a0a17'
BRASS=['180d19','39212b','603638','92523b','bc793e','e6a650','ffda88','fff8c4']
WOOD=['0e0d19','251422','3c2030','5a2a31','804032','ab6044','d89263','ffc271']
TAR=['0b0c19','1e1222','2e1a2a','412633','5b3337','7e4843','a56847','c8835f']
JADE=['090d20','101730','182343','1d3b5a','225878','337c89','61b8bd','a6e6de']
BLUE=['0f0b22','191136','231953','293079','2f4d94','4277b4','65b5d5','a5fbff']
SAIL=['0d1226','131f39','1a3456','254e76','406b99','6191b2','9fc6d1','d9f6ec']
GLASS=['1f0e2d','54184c','922646','dd4b38','fe8a44','ffca67','ffed9a','fffed6']
FROST=['0a0a27','272060','30368f','2467c5','279cea','42e2ff','a5faff','f0ffff']
GLOW=['14152c','322642','4c3b4e','7b5f6a','ae8f85','d6b888','f3d09d','ffffd8']


def begin(w,h,name):
    s.start(w,h,name)
    rng.seed(name)
    botany.rng.seed(name)


def save():
    l,t,r,b=s.im.getbbox()
    assert min(l,t,s.W-r,s.H-b)>1,(l,t,r,b,s.W,s.H)
    s.finish(2)


def pc(point,x=0.,y=0.):return point[0]+x,point[1]+y


def points(p,n=52):
    return [curve(p,i/n) for i in range(n+1)]


def stroke(p,c,w=1):line(points(p),c,w)


def rail(p,r,pal=BRASS):
    p=points(p)
    for i,k in enumerate([0,2,4,6]):
        d=[pc(q,0,-r*.19*i) for q in p]
        line(d,pal[k],max(1,round(r*[1.22,.96,.53,.21][i])))
    line([pc(q,0,r*.31) for q in p],pal[1])
    if r>=6:
        for j in range(2,len(p)-1,4):
            q=p[j]
            oval(*q,1.8,pal[1])
            dot(q[0]-1,q[1]-1,pal[6])


def moor(a,b,sag=25,z=2,pal=TAR):
    middle=pc(morph(a,b,.5),0,sag*2)
    p=points([a,middle,b])
    line(p,pal[0],z+2)
    line(p,pal[3],z)
    if z>1:
        for j in range(1,len(p),2):
            line([pc(q,0,-z*.43) for q in p[j-1:j+1]],pal[5])
    return p


def plank(q,pal,shade,grain=12):
    a,b,c,d=q
    poly(q,pal[shade],pal[0],2)
    def p(i,j):
        return morph(morph(a,b,i),morph(d,c,i),j)
    for k in range(grain):
        i=U(.01,.9)
        j=U(.04,.91)
        line([p(i,j),p(min(.982,i+U(.03,.24)),j+.03)],shift(pal[shade],R(-19,18)))
    line([p(.03,.079),p(.55,.079),p(.964,.13)],pal[shade+1])
    line([p(.02,.84),p(.77,.85)],pal[shade-1])
    for i in [.05,.951]:
        x,y=p(i,.44)
        oval(x,y,1.43,pal[1])
        dot(x,y-1,pal[shade+1])


def stave(a,b,w,pal=WOOD,metal=True):
    dx,dy=b[0]-a[0],b[1]-a[1]
    n=hypot(dx,dy)
    u=dy/n,-dx/n
    def p(x,y):
        return a[0]+x*dx+y*u[0]*w,a[1]+x*dy+y*u[1]*w
    plank([p(0,-1),p(1,-.8),p(1,.8),p(0,1)],pal,3,20)
    for y,k in [(-.71,4),(-.49,5),(-.33,4),(.59,1),(.78,2)]:line([p(.0,y),p(.99,y*.81)],pal[k],2)
    if metal:
        for t in [.078,.19,.852,.91]:
            for i,k in enumerate([1,4,3,6]):
                x=t+(i-1)*3/n
                line([p(x,-1),p(x,1)],BRASS[k],3 if i<3 else 1)
            line([p(t,-.6),p(t+3/n,-.5)],BRASS[7],3)
    return p


def rib(a,b,c,r,pal=WOOD):
    q=points([a,b,c])
    d=[pc(p,-r,r*.09) for p in q]
    poly(q+d[::-1],pal[2],INK,3)
    for k,offset in [(5,-.88),(3,-.74),(4,-.54),(3,-.39),(1,-.23)]:
        line([pc(p,r*offset) for p in q],pal[k],max(1,int(r*.18)))
    for i in range(4,51,13):
        x,y=q[i]
        oval(x-r*.5,y,2,INK)
        dot(x-r*.5,y-1,BRASS[5])


def eye(x,y,r,tilt,glass=FROST,w=.95,star=True):
    def p(t,i=1.):return (x+r*cos(t)*w*i,y+r*(sin(t)+cos(t)*tilt)*i)
    for size,k in [(1.26,0),(1.2,2),(1.1,5),(1.04,3),(.89,2),(.84,6),(.78,1)]:
        ring=[p(j*tau/56,size) for j in range(56)]
        poly(ring,BRASS[k],None)
        if k in [3,5]:line(ring[30:44],BRASS[k+1],2)
    for j in range(12):
        t=tau*j/12.
        gem(*p(t,.98),1.71,2.1,BRASS[7 if j%3==0 else 5],BRASS[1])
    for size,k in [(.72,2),(.64,3),(.51,4),(.34,5),(.22,6)]:
        poly([p(j*tau/44,size) for j in range(44)],glass[k],None)
    if star:
        for j in range(8):
            t=tau*j/8
            i=.84 if j%2==0 else .6
            poly([p(t,.06),p(t+.42,.24),p(t,i),p(t-.42,.23)],glass[6],glass[2])
            line([p(t,.11),p(t,i)],glass[7])
        gem(x,y,.17*r,.29*r,glass[7],None)
    else:
        for j in (0,1):
            t=tau*j/4.
            line([p(t,.73),p(t+pi,.73)],INK,2)
            line([pc(p(t,.70),1),pc(p(t+pi,.70),1)],BRASS[4])


def under(x,y,d,sign=1,scale=1.):
    # Feathered sunrise on the bow. Each quill has a folded centreline.
    def p(u,v):return x+sign*u*scale,y+(v+u*d)*scale
    for j in range(8):
        a,b=6+3*j,-2+j*4
        reach=137-j*6
        lift=66-j*9
        q=p(a,b)
        target=p(reach,-lift)
        crest=p(74-j*3,-lift*.13+j)
        plum=p(reach*.74,9.-lift*.31+j*.25)
        low=p(72-j*3,19.+j*2)
        poly([q,crest,target,plum,low,p(15,j*4+8)],BRASS[2],INK,2)
        poly([q,crest,target,morph(plum,crest,.45),morph(low,crest,.56)],BRASS[4],None)
        line([q,crest,target],BRASS[6],2)
        line([morph(low,crest,.56),morph(target,crest,.5),target],BRASS[5])
        line([morph(plum,low,.5),plum],BRASS[3])
        dot(*target,BRASS[7])


def broken(x,y,w,h,sign,pal=WOOD):
    # Fracture with a few bright long fibres on the windward face.
    def p(i,j):return x+w*i*sign,y+h*j
    r=[p(.0,.0),p(.0,1.)]
    for k in range(7):
        a=1.-k/7.
        b=a-.066
        r+=[p(U(.47,.87),a),p(U(.73,1.15),b),p(U(.43,.64),a-.13)]
    poly(r,pal[3])
    for j in range(7):
        line(r[2+j*3:4+j*3],pal[C([4,5,6])])
        line([morph(r[2+j*3],r[3+j*3],.29),p(.21,1.-j/7.)],pal[1])


def splinters(x,y,r,n=13):
    for j in range(n):
        xx=x+U(-r,r)
        yy=y+R(-31,5)-3*j/n
        q=xx+R(13,54),yy+R(-12,10)
        plank([(xx,yy),q,pc(q,-1,6),(xx-1,yy+9)],C([WOOD,TAR]),R(1,3),5)
        if j%3==1:botany.fan(xx,yy,.44,botany.JADE)


def beak():
    begin(532,437,'foredeck')
    # A cantilevered bowsprit. Some of the stays fell with the mast.
    stave((314,294),(19,82),8,TAR)
    stave((275,244),(55,91),9)
    for j in (0,1,2):
        moor((33+j*37,93+j*26),(292,360),28.+14*j,2)
    for j in range(6):
        moor((257+j*12,221+j*7),(118+j*3,102+3*j),8.+j*3,1,TAR)
    post=stave((280,169),(268,31),6,TAR)
    spi=post(.79,.0)
    moor((166,86),spi,11)
    moor(spi,(388,195),9)
    moor(post(.73,.2),(339,165),8,1)
    for y in range(36,51,3):line([(262,y),(275,y-1)],BRASS[4],2)
    gem(268,30,7,17,BRASS[5],BRASS[1])
    gem(268,30,3,9,BRASS[7],None)
    # A strip of canvas parts in the wind.
    wave=[(270,43),(243,36),(224,42),(190,29),(160,35)]
    points0=points(wave)
    points1=points([pc(p,0,20-1.6*i*i) for i,p in enumerate(wave)])
    poly(points0+points1[::-1],SAIL[4],INK,3)
    line(points0,BRASS[6],2)
    line(points1,SAIL[2])
    for i in range(4,48):
        line([morph(points0[i],points1[i],.22),morph(points0[i],points1[i],.82)],SAIL[4+round(1.37*sin(i*.27))],3)
    gem(247,49,7,9,BRASS[6],BRASS[3])
    gem(247,50,3,6,BRASS[2])
    # Opposite bulwark and narrow portion of the deck still in place.
    rail([(123,145),(180,105),(211,124),(397,219)],11,TAR)
    for j in range(10):
        p=(175+19*j,124+8*j)
        stave(p,pc(p,0,-35),2.1,WOOD,False)
    rail([(166,85),(218,100),(340,161),(421,204)],7)
    for i in range(13):
        def p(j,k):
            return 132+9*j+14*k,142+10*j-3.8*k
        plank([p(i,0),p(i,8),p(i+1,8),p(i+1,0)],TAR,2+i%3)
    # Far planks splinter along the grain. Alternate black knots and
    # polished cuts on the newly exposed cross-section.
    for i in range(10):
        p=(294+i*7,165+i*7)
        end=pc(p,R(79,142),R(35,52))
        plank([p,end,pc(end,-2,7),pc(p,-6,9)],TAR,C([2,3,4]))
        broken(*end,R(18,34),7,1,TAR)
    for i in (.0,.19,.38,.72):
        stave((310+76*i,156+74*i),(400+32*i,204+68*i),5,JADE,False)
    rail([(196,101),(291,120),(326,185),(378,186)],5)
    moor((302,155),(389,206),12,2)
    for i in range(4):stave((302+i*14,183+i*9),(292+i*14,211+i*9),2.7,TAR,False)
    rib((408,164),(424,213),(359,251),18)
    rib((371,133),(370,173),(333,241),21)
    # The upper deck sheers away at the break.
    def plan(j,t):
        x=142+277*t+66*j+17*sin(pi*j*.5)
        y=147+123*t+161*j+19*sin(pi*t)-39*j*t
        return pt(x,y)
    for j in range(10):
        near,far=j*.10,(j+1)*.10
        end=U(.74,.96)
        n=4 if j%2 else 3
        for k in range(n):
            u,v=end*k/n,end*(k+1)/n
            plank([plan(near,u),plan(near,v),plan(far,v),plan(far,u)],TAR if j>3 else WOOD,
                  max(1,4-j//3-int(k==2)),24)
        if j<7:broken(*pc(plan(near,end),-4,0),U(24,56),R(8,12),1,TAR if j>3 else WOOD)
    for j in [.18,.28,.36,.63,.82,1.,1.05]:
        rail([plan(j,.0),pc(plan(j,.38),-11,5),plan(j,.76)],10 if j in [.18,.63,1.] else 4,
             BRASS if j<.99 else TAR)
    # Vertical knees and trunnions.
    for j in [.07,.23,.47,.69]:
        rib(plan(.07,j),plan(.56,j-.071),plan(1.,j-.063),13,TAR)
    for j in [.12,.31,.52,.71]:
        eye(*plan(.452,j),14,.41,GLASS,.76,False)
    rail([(139,146),(192,170),(231,221),(355,256),(436,290)],12)
    rail([(151,103),(175,126),(293,203),(346,209),(416,243)],6)
    for i in range(13):
        a=curve([(139,146),(192,170),(231,221),(355,256),(436,290)],(i+.5)/13)
        b=curve([(151,103),(175,126),(293,203),(346,209),(416,243)],(i+.5)/13)
        line([a,b],BRASS[0],6)
        line([pc(a,-1),pc(b,-1)],BRASS[5],2)
    # Gold leaf on the prow turns into the open beak of a sea eagle.
    under(144,149,.14,1,.96)
    tube([(265,335),(182,294),(154,212),(155,159),(107,136)],(23,19),BRASS)
    tube([(265,343),(172,264),(128,171),(131,156),(94,127)],(8,4),BRASS)
    poly([(169,148),(158,107),(116,84),(87,87),(76,111),(54,118),(51,157),
          (69,140),(114,143),(138,162),(149,233),(173,219)],BRASS[3],INK,3)
    for k in range(6):
        q=(100+8*k,105+6*k)
        poly([q,pc(q,74,-32+k*3),pc(q,40,-2),pc(q,64,5),pc(q,22,10)],BRASS[4],BRASS[1])
        line([q,pc(q,74,-32+k*3)],BRASS[6])
    poly([(61,117),(90,103),(105,123),(72,128),(53,149)],BRASS[6],BRASS[1])
    line([(52,153),(62,122),(85,117),(88,110)],BRASS[7],2)
    poly([(77,110),(110,95),(150,126),(128,132),(111,118),(84,121)],BRASS[2],BRASS[1])
    line([(76,107),(100,98),(122,103),(160,122)],BRASS[6],3)
    line([(75,128),(101,127),(140,156),(130,173)],BRASS[7],2)
    for i in range(5):
        a,b=(119+i*9,108+i*7),(162+i*8,79+i*11)
        poly([a,b,pc(a,22,-4),pc(a,32,1),pc(a,-5,2)],BRASS[4],BRASS[2])
        line([a,pc(a,22,-7),b],BRASS[6])
        line([pc(a,3,3),pc(a,8,2),pc(a,16,6)],BRASS[1])
    gem(106,110,9,7,FROST[3])
    gem(106,109,6,5,FROST[6],None)
    # The small guiding light hung from the beak still burns.
    moor((60,132),(66,185),0,1,BRASS)
    for k in range(4):gem(62+k,146+k*8,3,6,BRASS[5 if k%2 else 4])
    gem(66,199,15,23,BRASS[3])
    gem(66,198,12,19,GLASS[3])
    gem(66,196,8,14,GLASS[5],BRASS[1])
    gem(66,194,4,10,GLASS[7],None)
    for dy in (-6,6):
        line([(52,199+dy),(64,203+dy),(80,199+dy)],BRASS[1],3)
        dot(71,201+dy,BRASS[6])
    gem(66,222,4,8,BRASS[5])
    glow(66,196,29,'ff8341',.46)
    for i in range(6):
        rail([(141+14*i,169+28*i),(149+14*i,197+28*i),(173+20*i,188+27*i)],5)
    under(180,196,.36,1,.85)
    eye(174,209,29,.28,GLASS,.98)
    glow(107,111,19,'17aaff',.62)
    glow(173,209,40,'ff7b32',.52)
    # Old steel ends in a live blue mooring.
    rail([(232,328),(271,356),(312,367),(380,367)],10,TAR)
    splinters(311,396,113,26)
    # A bent lower strake holds the floating pieces of keel together.
    for k in range(6):
        x,y=211+k*39,403-k*4
        poly([(x-22,y),(x-4,y-15),(x+31,y-32),(x+46,y-17),(x+33,y+1),(x+6,y+5)],TAR[2],TAR[0])
        poly([(x-20,y-3),(x+25,y-33),(x+44,y-23),(x+27,y-6)],TAR[4],TAR[1])
        for i in range(4):
            q=x+R(-32,31),y+R(-12,10)
            plank([q,pc(q,38,-8),pc(q,41,-5),pc(q,-4,4)],TAR,2+i%3)
    rail([(263,358),(314,400),(368,400),(472,367)],10,TAR)
    for x,y in [(406,261),(424,277),(448,343)]:
        rib((x,y),(x+2,y+34),(x+30,y+39),8)
        line([(x-6,y+5),(x-1,y+17)],BRASS[5])
    eye(358,350,28,.32,FROST,.84)
    for k in range(12):
        x=201+k*15
        botany.fan(x,379+R(-18,10),U(.31,.67),botany.JADE)
    moor((256,282),(338,339),25,3)
    for k in range(10):
        x=262+R(-13,10)
        y=204+R(-8,23)
        botany.fan(x,y,U(.18,.76),botany.JADE)
    for x,y in [(192,105),(296,201),(367,230),(413,288)]:
        s.ivy(x,y,R(31,63))
    glow(358,350,54,'118eff',.59)
    save()


def cabin():
    begin(532,526,"stern")
    # Two axes on deck and a third axis for the inward rake of the
    # ship. The posts and railings use these same axes as the windows.
    def p(i,j,k):
        return pt(273.-i*.96+j*.88+k*.128,486.-.29*i-.54*j-k*.956)
    def face(side):
        return (lambda i,h,d=0.:p(-d,i,h)) if side else (lambda i,h,d=0.:p(i,-d,h))
    def skin(f,x,h,w,z,k,pal=WOOD,grain=12):
        plank([f(x+w,h+z),f(x,h+z),f(x,h),f(x+w,h)],pal,k,grain)
    def band(f,h,w,r,pal=BRASS):
        rail([f(-6,h),f(w*.57,h-4.),f(w+3.,h)],r,pal)
    def post(f,x,a,b,r,pal):
        stave(f(x,a),f(x,b),r,pal,False)
        for h in (a,b):
            line([f(x-r,h),f(x+r,h)],BRASS[2],6)
            line([f(x-r,h+2),f(x+r,h+2)],BRASS[6],2)
    def window(f,x,h,w,z,pal,tilt=False):
        def at(u,v):return f(x+w*.5*u,h+z*v)
        def arch(q):
            return [at(i*q,v*q+(1.-q)*.44) for i,v in [
                (-1,0),(-1,.7),(-.88,.8),(-.64,.88),(-.49,.94),(-.21,.96),
                (0,1.04),(.24,.96),(.51,.91),(.86,.76),(1,.7),(1,0)]]
        for q,k in [(1.19,0),(1.11,4),(1.02,6),(.98,2),(.85,1)]:
            poly(arch(q),BRASS[k],None)
        for q,k in [(.79,2),(.71,3),(.64,4),(.45,5)]:poly(arch(q),pal[k],None)
        for j in range(3):
            y=(j+1)*.178
            for sign in (-1,1):
                line([at(.74*sign,y),at(0,y+.34)],TAR[1])
                line([at(.75*sign,y+.36),at(0,y)],BRASS[2])
        for sign in (-1,1):
            line([at(.81*sign,.56),at(.37*sign,.69),at(0,.61)],BRASS[1],3)
            line([at(.71*sign,.18),at(.65*sign,.5)],pal[5])
        line([at(0,.08),at(0,.84)],TAR[1],3)
        line([at(-.13,.09),at(-.13,.87)],BRASS[4])
        gem(*at(0,.71),4,7,pal[6],TAR[1])
        gem(*at(0,.36),3.7,7,pal[6])
        line([at(-1.07,-.04),at(1.07,-.04)],BRASS[3],5)
        line([at(-1.07,-.01),at(1.07,-.01)],BRASS[6],2)
        gem(*at(0,1.09),3.7,8,BRASS[5])
    def balusters(f,y,w,interval):
        for j in range(interval+1):
            u=w*j/interval
            x,h=f(u,y+15)
            post(f,u,y,y+27,1.9,TAR)
            gem(x,h,3,6,BRASS[4])
            if j%3==0:
                gem(*f(u,y+31),4,8,BRASS[5])
                dot(*f(u,y+35),BRASS[7])
        band(f,y+29,w,4.)
        band(f,y,w,5)
    # Spar, twisted ribs and long stays visible behind the cabin.
    stave((384,316),(508,193),11,TAR)
    for i in [0,1]:
        p0=(460+18*i,140+13*i)
        rib(p0,(504,294),(432,392),12,WOOD)
        moor(p0,p(86,59,395),12+i*9,2)
    stave((128,380),(114,194),11,TAR)
    moor((115,194),p(86,59,395),18)
    moor((114,204),(338,109),35,1)
    for j in range(6):
        rib((87+9*j,242+24*j),(163+7*j,354+17*j),(207+31*j,444+4*j),11,TAR)
    bulk=face(False)
    wall=face(True)
    for i in range(10):
        broken(*bulk(183,22+i*12),R(27,65),12,-1,TAR)
    windows=[]
    for j,w in enumerate((193,151)):
        f=face(j)
        # Clinker planking steps inward near the keel.
        for r in range(10):
            h=r*12
            inset=round(49.*(1-r*.1)**2)
            a=f(inset,h)
            b=f(w,h)
            plank([f(w,h+13),f(inset-6,h+13),a,b],TAR,C([2,3]),32)
        for h in (61,79,115):band(f,h,w,8,JADE if h==79 else BRASS)
        for i in range(5):
            x=22+(w-41)*i/4.
            rib(f(x,116),f(x+2,57),f(x+8,18),13,TAR)
        for k in range(9):
            h=121+k*18
            for b in range(3):
                skin(f,b*w/3,h,w/3,18,C([2,3,4]) if not j else C([1,2]),JADE)
        for k in range(3):
            x=w*(k+.5)/3.
            eye(*f(x,87),15,-.49 if j else .29,FROST if j else GLASS,.74,False)
            window(f,x,149,39 if j else 43,92,GLASS)
            windows.append(f(x,186))
        for i in range(4):post(f,w*i/3,130,265,6,JADE)
        for h,r in [(121,8),(131,3),(249,5),(260,8)]:band(f,h,w,r)
        # The second gallery is open to the stars.
        for i in range(4):post(f,w*i/3.,264,322,5,WOOD)
        for i in range(3):
            x=w*(i+.5)/3.
            rail([f(x-w/6.,285),f(x,335),f(x+w/6.,285)],4)
            gem(*f(x,313),5,8,BRASS[4])
        balusters(f,263,w,15)
        balusters(f,127,w,13)
        band(f,324,w,9,TAR)
        for k in range(9):
            x=w*(k+.5)/9.
            gem(*f(x,321),5,9,BRASS[5],BRASS[1])
            dot(*f(x,323),BRASS[7])
    rib(p(3,0,320),p(0,0,155),p(26,3,9),13,BRASS)
    for i in [114,133,244,251,264,320]:
        x,y=p(3,0,i)
        line([(x-14,y-4),(x,y),(x+9,y-7)],BRASS[1],5)
        line([(x-14,y-7),(x,y-2),(x+10,y-9)],BRASS[6],2)
    # A pitch of individually cut blue copper shingles.
    tip=p(86,59,395)
    def roof(i,t):
        b=pc(i,3,14)
        return curve([b,pc(morph(b,tip,.41),0,17),tip],t)
    for side,w in enumerate((201,160)):
        f=face(side)
        for row in range(9,-1,-1):
            n=int(17-row*.8)
            for k in range(n):
                def piece(t,u):
                    return roof(f(-9+w*(k+t)/n,344),.086*(row+u))
                block=[piece(0,1.18),piece(.0,.08),piece(.46,-.22),piece(1,.0),piece(1,1.18)]
                tint=R(2,4) if not side else R(1,3)
                poly(block,JADE[tint],JADE[0])
                line(block[1:-1],JADE[tint+2])
        for x in [-9,w*.52,w-6]:
            b=f(x,344)
            rail([pc(b,3,14),pc(morph(pc(b,3,14),tip,.41),0,17),tip],5)
        band(f,336,w,8)
    eye(*pc(tip,0,-1),17,.18,GLASS)
    gem(*pc(tip,0,-27),6,17,BRASS[5])
    for h in [115,133,262]:
        x,y=bulk(72,h)
        moor(bulk(140,h),wall(76,h+22),R(27,48),2)
    for p0 in windows:
        glow(*p0,31,'ff7e2a',.24)

    # The navigator's wheel is jammed against the snapped rail.
    def helm(x,y,r):
        def spoke(a,d):return x+cos(a)*r*d,y+sin(a)*r*d*.89+.24*cos(a)*r*d
        for sign in (-1,1):
            stave((x+sign*17,y+40),(x+sign*3,y-9),6,WOOD,False)
        for i in range(10):
            t=tau*(i+.22)/10.
            length=1.28 if i not in (2,7) else .91
            line([spoke(t,.0),spoke(t,length)],INK,7)
            line([spoke(t,.0),spoke(t,length)],WOOD[4],5)
            line([pc(spoke(t,.12),0,-1),pc(spoke(t,length),0,-1)],BRASS[5],2)
            gem(*spoke(t,length),3,5,BRASS[4])
            dot(*pc(spoke(t,length),0,-2),BRASS[7])
        ring=[spoke(j*tau/56,1.) for j in range(57)]
        for dy,k,w in [(1,0,10),(0,3,7),(-1,4,4),(-2,6,2)]:
            line([pc(q,0,dy) for q in ring],BRASS[k],w)
        eye(x,y,10,.23,GLASS)
    # A strip of peeling cladding and an oar protrude from the breach.
    stave((275,461),(422,381),13,TAR)
    for i in range(6):
        x,y=249+i*23,434-i*14
        broken(x,y,R(22,44),R(9,17),1,TAR)
    rail([(242,467),(371,426),(441,354),(452,342)],8,WOOD)
    for x,y in [(86,354),(119,416),(221,466),(407,378)]:
        splinters(x,y+15,45,7)
    splinters(247,480,112,22)
    for j in range(6):
        x,y=123+j*36,470+R(-6,13)
        plank([(x-26,y+1),(x+17,y-18),(x+56,y-7),(x-2,y+12)],TAR,R(2,3))
    moor((106,289),(184,408),28,3)
    moor((182,409),(273,356),36,2)
    moor((271,348),(425,247),74,2)
    moor((421,251),(464,335),23,3)
    for i in range(4):s.ivy(340+24*i,318-12*i,R(45,90))
    for x,y in [(159,310),(245,343),(100,287),(124,324),(295,151),(196,142),(332,140)]:
        s.ivy(x,y,R(26,69))
    stave((295,435),(416,385),5,TAR)
    helm(367,380,40)
    for k in range(17):
        x=R(99,380)
        y=453-abs(x-230)*.31+R(-10,16)
        botany.fan(x,y,U(.3,.88),botany.JADE)
    moor((313,414),(461,316),42,3)
    for k in range(10):
        x=R(177,312)
        y=481-abs(x-250)*.36+R(-9,6)
        botany.fan(x,y,U(.27,.56),botany.JADE)
    post(bulk,36,23,136,9,WOOD)
    # The chain pulls the last mooring clear of its stanchion.
    for i in range(3):
        q=(174+i*8,397+i*3)
        rail([q,pc(q,32,28),pc(q,53,34)],6)
    eye(189,395,28,.26,FROST,.85)
    glow(189,395,51,'007bff',.66)
    glow(292,48,32,'ff963a',.51)
    save()


def mainsail():
    begin(496,509,'mainsail')
    # Three lengths of ratline still stand above the wreck.
    for sign in (-1,1):
        for j in range(4):
            q=236+sign*(149-j*16),420-R(0,23)
            p=moor((305+4*j,127+7*j),q,16,2)
            if j:
                for i in range(17,52,2):
                    moor(p[i],last[i],1,1,WOOD)
            last=p
        moor((336,50),(235+sign*207,427),55,2)
    stave((255,447),(332,55),14,WOOD)
    broken(321,52,27,17,1,WOOD)
    stave((241,457),(342,47),9,TAR)
    for i in [68,224,340,396]:
        x=344-i*.219
        for y in range(i,i+11,4):line([(x-26,y-3),(x+12,y+4)],BRASS[4 if y!=i else 6],3)
    for j in range(3):
        q=(100+j*8,387+16*j)
        stave(q,(306+j*34,405-21*j),7,TAR)
    rail([(91,414),(251,422),(377,393)],11)
    moor((206,411),(344,52),9)
    moor((443,201),(337,48),10)
    moor((64,87),(334,47),26)
    moor((94,97),(342,46),17)
    # A forked pennant at the masthead.
    flag=[(335,49),(295,21),(227,18),(198,41),(137,14)]
    a,b=points(flag),points([pc(v,0,33+7*sin(i*3.1)) for i,v in enumerate(flag)])
    poly(a+[(186,50)]+b[::-1],SAIL[1],INK,3)
    for i in range(52,-1,-1):
        q=morph(a[i],b[i],.94-abs(i-47)*.006)
        if i>42:
            line([a[i],morph(a[i],q,.46-(i-42)*.032)],SAIL[3],4)
            line([morph(a[i],q,.48+(i-42)*.032),q],SAIL[2],4)
            continue
        line([a[i],q],SAIL[round(3.21+1.6*sin(i*.27))],4)
    line(a,BRASS[5],2)
    line(b,BRASS[3],2)
    for x,y in [(290,42),(277,41),(264,41)]:gem(x,y,4,8,BRASS[5])
    gem(342,39,9,19,BRASS[4])
    gem(341,38,4,13,BRASS[7])
    # Projection of the filled sail. Horizontal bolt ropes bow outward,
    # the loose foot frays into long individual tails.
    def p(i,v):
        x=68+388*i-64*sin(pi*v*.83)+28*sin(pi*i*1.5)*v
        x+=v*9*sin(i*14+v*1.3)+v*16
        y=89+114*i+v*(247-58*i-48*abs(2*i-1))
        y+=v*(19*cos(i*24-1.6*v)+11*sin(i*18+v*4))+13*sin(pi*i)
        return x,y
    def seam(i,v):return [p(i,v*j/34) for j in range(35)]
    def edge(v,i=0.,j=1.):return [p(i+(j-i)*k/88,v) for k in range(89)]
    def tint(i,v):
        f=3.15+.94*sin(21*i+v*2)+.55*cos(38*i+v*1.2)+.4*sin(51*i-4*v)
        f+=.59*sin(i*4.3)-.77*v+.83*cos((i-.41)*5)
        return min(6,max(1,round(f)))
    for i in range(260):
        u=i/260.
        v=.95+.08*sin(i*.31)+.03*cos(i*.85)+R(-3,4)*.009
        for k,r,h in [(32,15,.54),(94,5,.24),(131,3,.12),(169,17,.47),(220,9,.38),(231,6,.45),(244,7,.14)]:
            if abs(i-k)<r:v-=h*(1-abs(i-k)/r)**.63
        if 110<i<146:v=max(v,.77)
        q=seam(u,v)
        for j in range(34):
            a,b=q[j:j+2]
            k=tint(u,v*j/34)
            line([a,b],SAIL[k],4)
        line([p(u,v*.92),q[-1]],SAIL[max(1,k-1)],2)
        dot(*q[-1],SAIL[1])
    for j in range(400):
        u,v=U(.01,.985),U(.17,.55)
        k=tint(u,v)
        line([p(u,v),p(u,v+U(.009,.051))],shift(SAIL[k],R(-9,9)))
    for j in range(1,16):
        i=j/16
        uv=U(.56,.82)
        line(seam(i,uv),SAIL[max(1,tint(i,.37)-1)])
        for k in range(20):
            dot(*p(i+.004,uv*k/20),SAIL[min(6,tint(i,uv*k/20)+1)])
    for i in [0.,.04,.982,1.]:
        line(seam(i,.91 if i<.5 else .84),BRASS[2],4)
        line(seam(i,.91 if i<.5 else .84),BRASS[5],2)
    for i in [.085,.119,.149]:
        line(edge(i),BRASS[6 if i==.119 else 4],2)
    for i in range(30):
        u=(i+.5)/30
        q=p(u,.118)
        gem(*q,4,6,BRASS[4],BRASS[2])
        dot(*q,BRASS[7])
    # A broad painted sun and seven flight feathers on each side.
    def icon(u,v):return p(.532+u*.932,.438+v*.913)
    def embroidery(poly0):
        q=[icon(u,v) for u,v in poly0]
        poly(q,BRASS[3],SAIL[1],2)
        line(q[:-1],BRASS[5],2)
        line([pc(x,0,-1) for x in q[:3]],BRASS[6])
    for sign in (-1,1):
        for j in range(6):
            w=.391-j*.036
            embroidery([(sign*.087,-.049+j*.032),(sign*.19,-.108+.028*j),
                        (sign*w,-.24+.055*j),(sign*(w-.036),-.173+.044*j),
                        (sign*.148,.02+.031*j),(sign*.071,j*.031)])
    for j in range(12):
        t=tau*j/12.
        d=1.46 if j%3==0 else 1.17
        embroidery([(.061*cos(t-.26),.113*sin(t-.26)),(.092*d*cos(t),.176*d*sin(t)),
                    (.061*cos(t+.26),.113*sin(t+.26)),(.046*cos(t),.087*sin(t))])
    for w,k in [(1.,1),(.94,6),(.87,4),(.77,2),(.68,4),(.56,5)]:
        poly([icon(w*.084*cos(t*tau/56),w*.148*sin(t*tau/56)) for t in range(56)],BRASS[k],None)
    for j in range(8):
        t=tau*j/8
        embroidery([(0.,0.),(.027*cos(t-.6),.037*sin(t-.6)),
                    (.076*cos(t),.14*sin(t)),(.027*cos(t+.55),.037*sin(t+.55))])
    gem(*icon(0.,0.),6,12,BRASS[7],None)
    # Spar with reef bands, seize the upper edge to the yard.
    stave((46,78),(478,207),9)
    for j in range(14):
        i=j/13.
        x=67+388*i
        moor((x,80+i*111),p(i,.052),2,3,TAR)
        line([(x-1,79+i*111),(x+3,92+i*111)],BRASS[4],2)
    for a,b in [((82,88),(52,395)),((66,83),(124,424)),((456,195),(376,420))]:
        moor(a,b,13,2)
    for x,y in [(122,429),(334,431),(211,442)]:splinters(x,y+21,59,12)
    for j in range(4):
        x,y=158+j*33,443-R(0,17)
        stave((x-19,y+18),(x+74,y-25),6,TAR)
        moor((x-27,y-6),(x+99,y-15),30)
    for j in range(15):
        botany.fan(R(104,380),R(417,467),U(.31,.77),botany.JADE)
    for x,y in [(125,419),(328,425),(289,446),(83,401)]:s.ivy(x,y,R(17,51))
    eye(248,421,31,.02,FROST)
    glow(247,421,66,'0e79ff',.61)
    save()



def supply():
    begin(187,151,'cargo')
    stave((26,111),(146,58),9,TAR)
    plank([(10,102),(115,77),(139,91),(37,114)],WOOD,3,14)
    def cask(x,y,r):
        for j in range(10):
            t=j*pi/10
            u=(j+1)*pi/10
            def side(a,z):
                return x+cos(a)*r*(.84+.19*sin(z*pi)),y+r*(.29*sin(a)-z*2.15)
            k=max(2,min(6,round(4+1.6*sin(t-1.)))+C([0,1]))
            q=[side(t,n/8.) for n in range(9)]
            v=[side(u,n/8.) for n in range(9)]
            poly(q+v[::-1],WOOD[k],INK,1)
            line([pc(p,-1) for p in q],WOOD[min(7,k+1)])
            line([morph(side(t,.33),side(u,.33),.52),morph(side(t,.72),side(u,.72),.51)],WOOD[k-1])
        for z in (.08,.36,.78,.91):
            q=[side(i*pi/42,z) for i in range(43)]
            line(q,TAR[0],6)
            line(q,BRASS[3],4)
            line([pc(p,0,-1) for p in q],BRASS[5])
            for i in range(4,42,6):dot(*q[i],BRASS[6])
        oval(x,y-2.15*r,.91*r,BRASS[5],r*.37,INK,2)
        oval(x,y-2.15*r,.8*r,TAR[4],r*.30,BRASS[2])
        for j in range(1,4):
            q=r*(j-2)*.116
            line([(x-r*.61,y-2.15*r+q),(x+r*.62,y-2.15*r+q)],TAR[2])
        oval(x-6,y-2.15*r,3,BRASS[4],2,INK)
    cask(101,86,33)
    cask(61,103,23)
    for k in range(8):
        y=114-k*3
        oval(84,y,30,TAR[4],8,INK)
        oval(84,y-1,18,TAR[1],5,BRASS[5])
        for j in range(34):
            t=j*tau/34
            line([(84+cos(t)*22,y+6*sin(t)),(84+cos(t+.07)*28,y+8*sin(t))],BRASS[3+int(j%3==1)])
    rope=moor((81,92),(152,72),41,4,WOOD)
    for i in range(11):
        x,y=R(30,147),R(109,131)
        botany.fan(x,y,U(.18,.51),botany.JADE)
    stave((145,118),(127,27),3.7)
    rail([(127,27),(139,17),(151,28)],4)
    line([(149,26),(154,48)],BRASS[2],3)
    for w,h,k in [(13,21,1),(11,19,3),(8,16,5),(5,13,7)]:
        gem(154,58,w,h,GLASS[k],None)
    for w in (-1,1):
        for y in (54,62):
            line([(153,y+1),(154+w*10,y+3)],BRASS[2],2)
    gem(154,77,5,6,BRASS[4])
    glow(154,58,25,'ff6c14',.52)
    save()


def salvage():
    begin(185,126,'grapnel')
    splinters(65,102,36,9)
    # A bronze grapnel, its chain tangled in the lichen.
    def p(i,j):return 47+.961*i+.38*j,78-.496*i+.58*j
    def bar(q,r,pal):
        for j,k in enumerate([0,2,4,5,6]):
            line([pc(x,0,-j*.84) for x in q],pal[k],max(1,int(r*(1.-j*.203))))
    for i in range(13,-1,-1):
        x,y=52+i*7,98-12*sin(i*.36)
        oval(x,y,7,TAR[1],5)
        oval(x,y-1,5,BRASS[3],3)
        oval(x,y-1,4,INK,2)
        line([(x-2,y-2),(x+3,y-3)],BRASS[5])
    bar([p(0,0),p(99,0)],18,JADE)
    bar([p(84,-38),p(84,39)],9,WOOD)
    for i in [-2,1,6]:
        line([p(78+i,-8),p(78+i,10)],INK,4)
        line([p(78+i,-7),p(78+i,8)],BRASS[5],2)
    for sign in (-1,1):
        q=points([p(9,0),p(-22,sign*26),p(11,sign*53),p(29,sign*61)])
        bar(q,16,JADE)
        tri=[p(14,sign*73),p(41,sign*62),p(27,sign*38)]
        poly(tri,JADE[4],INK,3)
        poly([tri[0],tri[1],p(22,sign*56)],JADE[3],None)
        line([tri[2],tri[1],p(15,sign*57)],JADE[6],2)
    for t in (23,65):bar([p(t,-9),p(t,8)],5,BRASS)
    x,y=p(109,0)
    oval(x,y,14,JADE[3],10,INK,2)
    oval(x,y,8,TAR[2],5,INK,2)
    stroke([(x-12,y),(x-3,y-14),(x+10,y-6)],JADE[6],2)
    eye(*p(8,0),10,-.33,GLASS)
    glow(*p(8,0),21,'fe833e',.28)
    for j in range(7):
        x,y=R(57,106),R(84,101)
        botany.fan(x,y,U(.15,.43),botany.JADE)
    save()

    begin(184,132,'compass')
    # A half-unrolled chart pinned down by the captain's telescope.
    splinters(76,112,43,9)
    def at(i,j,k=0.):return 92+66*i-71*j,57+22*i+35*j-k
    for i,j in [(0,0),(1,0),(0,1)]:
        stave(at(i,j),at(i,j,49),6,TAR,False)
    for j in range(8):
        a,b=j/8.,(j+1)/8.
        plank([at(a,0),at(a,1),at(b,1),at(b,0)],TAR,2+j%2,7)
        plank([at(1,a),at(1,b),at(1,b,47),at(1,a,47)],TAR,2+j%2,6)
        plank([at(a,1),at(b,1),at(b,1,47),at(a,1,47)],WOOD,2+j%2,6)
    for i,j in [(1,0),(0,1),(1,1)]:
        stave(at(i,j),at(i,j,47),4,TAR)
    for k in (3,41,46):
        rail([at(0,1,k),at(1,1,k)],4,WOOD)
        rail([at(1,1,k),at(1,0,k)],4,WOOD)
    for j in range(6):
        a,b=j/6.,(j+1)/6.
        plank([at(a,0,49),at(a,1,49),at(b,1,49),at(b,0,49)],WOOD,3+j%2,9)
    for i in (0,1):
        for j in [0,1]:
            x,y=at(i,j,50)
            oval(x,y,4,BRASS[5],2,INK)
            dot(x,y,BRASS[7])
    q=[(64,28),(125,37),(110,65),(88,72),(81,86),(64,78),(62,57),(43,49)]
    poly([pc(p,2,4) for p in q],TAR[1],INK)
    poly(q,GLOW[5],TAR[2])
    line([q[0],q[1],q[2],q[3]],GLOW[7],2)
    for j in range(12):
        line([(76+j,49),(67+j,52),(74+j,57),(71+j,71)],GLOW[R(3,5)])
    gem(94,57,9,5,JADE[3])
    line([(86,66),(99,64),(102,57)],TAR[4],2)
    stave((53,24),(118,46),5,BRASS)
    stave((89,36),(125,49),8,WOOD)
    eye(122,49,9,-.35,FROST,.74,False)
    for k in range(6):
        botany.fan(R(87,155),R(95,115),U(.25,.49),botany.JADE)
    gem(37,71,7,9,BRASS[5])
    gem(37,70,4,6,GLASS[7],GLASS[3])
    glow(38,70,21,'fa7525',.32)
    save()



def timber(surface,planks=None):
    """The deck is breaking away from both ends of a hole. Glimpses of
    the old observatory and its compass show through those missing planks."""
    from plan import COURTS,ANCHOR
    from PIL import ImageDraw
    u,v,r=COURTS[7]
    x,y=u-v+ANCHOR[0],(u+v)*.5+ANCHOR[1]
    d=ImageDraw.Draw(surface)
    fibres=ImageDraw.Draw(planks) if planks is not None else None
    local=Random(1393)
    roll=local.randint
    def board(a,b,m,n,side):
        def at(i,j):
            # Two sheared halves of the same vessel, pitched towards the breach.
            dx=side*(a+i*(b-a))
            dy=m+j*(n-m)
            return pt(x+dx+.36*dy,y+dy-(.148 if side==-1 else -.078)*abs(dx))
        color=shift((112,86,77),roll(-9,11))
        broken=roll(1,3)!=1
        start=[at(.0,.0)]
        if broken:
            for j in range(4):
                t=(-1)**j*local.uniform(.008,.099)
                start.append(at(t,.14+j*.23))
        pos=start+[at(.0,.98),at(1.,.98),at(1.,.0)]
        shadow=[pc(q,0,3) for q in pos]
        d.polygon(shadow,(44,30,39))
        d.polygon(pos,color)
        if fibres:fibres.polygon(pos,255)
        d.line(pos+[pos[0]],shift(color,-43),1)
        d.line([at(.07,.1),at(.68,.1),at(.97,.14)],shift(color,18))
        d.line([at(.0,.78),at(.33,.86),at(.81,.8)],shift(color,-14))
        for _ in range(17):
            t=local.uniform(.065,.87)
            q=local.uniform(.09,.9)
            d.line([at(t,q),at(t+.075,q-.05),at(min(t+local.uniform(.1,.45),.98),q)],shift(color,roll(-14,12)))
        for x0 in (.08,.945):
            xx,yy=at(x0,.5)
            d.ellipse((xx-2,yy-1,xx+2,yy+1),(51,45,43))
            d.point((xx-1,yy-1),(141,119,96))
            d.point((xx,yy),(94,77,66))
    for side in (-1,1):
        for j in range(20):
            if side==1 and j in [1,11,18]:continue
            if side==-1 and j in [4,18,19]:continue
            y0=-231+j*18
            gap=(j-8)/11
            start=round(34+max(0.,172.*(1-gap**2))+roll(-79,39))
            if j<6:start=max(0,roll(-31,57))
            if j<10:end=min(543,round(437+1.14*y0+roll(19,123)))
            else:end=min(538,round(612-1.83*y0+roll(-22,47)))
            while start+51<end:
                stop=start+roll(117,204)
                if stop+70>end:stop=end
                board(start,stop,y0,y0+18,side)
                start=stop


if __name__=="__main__":
    beak()
    cabin()
    mainsail()
    supply()
    salvage()
