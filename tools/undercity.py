"""What still hangs beneath the islands.

Outer faces of the terraces share the same local datum as the walkable
deck. Inverted belfries, cellar windows and roots are laid down in the
order of the masonry, then only the small lights are animated at runtime.
"""
from random import Random
from math import sin, cos, pi, tau
import json

from plan import ANCHOR, ROOT, COURTS, NESTS, H, W
from span import DARK, pin, lozenge, col

ART=ROOT/'art'
NIGHT=(7,10,23)
METAL=(101,82,62)
BRASS=(161,119,72)
RUBY=(146,57,79)
COLORS=[(166,112,255),(210,118,255),(255,161,53),(69,206,222),(245,95,118),(51,237,204),
        (255,154,172),(131,149,251),(219,152,255),(255,187,78),(105,242,222)]
GROVES=[0,1,5,6,8,10]


def mix(a, b, q):
    return tuple(round(u+(v-u)*q) for u,v in zip(a,b))


def local(e):
    mid=e.point(e.n*.5)
    point=(mid[0]-ANCHOR[0],mid[1]-ANCHOR[1])
    index=min(range(len(COURTS)+len(NESTS)),key=lambda j:distance(point,(COURTS+NESTS)[j]))
    return index, Random(113+e.x*418+e.y*949+e.n*7)


def distance(point,room):
    dx=(room[0]-room[1])-point[0]
    dy=room[0]+room[1]-point[1]*2
    return dx**2+dy**2


def flame(spots,x,y,light,size=1):
    if y+20<H:
        spots.append((x-ANCHOR[0],y-ANCHOR[1],light,size))


class Ledge:
    """Place an open stone bracket between the actual banks of windows.

    A vertical rib through a lantern tower hides its glass and cuts a
    rectangular bite out of the hanging spire. The bracket head is wide
    but only the tapered shank reaches the windows.
    """
    def __init__(self,e):
        self.face=e
        self.bays=[]
        self.tower=None

    def lancet(self,e,middle,at,r,h,dye,lit):
        self.bays.append((middle-r-2,middle+r+2))

    def alcove(self,e,loc,pane,hi,low,lit):
        lo=pane(.0,hi)[0]-e.x-9
        high=pane(1.,hi)[0]-e.x+9
        if self.tower is None:
            self.tower=(lo,high)
        else:
            a,b=self.tower
            self.tower=(min(a,lo),max(b,high))

    def support(self,d,site):
        e=self.face
        spans=self.bays+([self.tower] if self.tower else [])
        def space(x):
            return min([max(lo-x,x-high) for lo,high in spans]+[x-8,e.n-8-x])
        options=list(range(max(site-72,27),min(e.n-26,site+73)))
        if not options:return
        s=max(options,key=lambda x:min(19,space(x))-.055*abs(site-x))
        gap=space(s)
        if gap<8:return
        scale=min(1.,gap/17.)
        facing=1 if e.axis else -1
        loc,_=local(e)
        blue=loc in (0,1,3,5,6,8,10)
        salt=Random(int(e.x*313+e.y*611+site))
        stone=(43,48,62) if e.axis else (54,64,76)
        brass=(84,87,83) if blue else (102,76,51)
        bevel=col(brass,23)
        iron=(13,16,30)
        t=142+salt.randrange(-9,18)
        def p(u,v,h):
            # Inset the stem under a broader stone. Both faces start at
            # the same sill and retain opposite slopes all the way down.
            return e.deck(s+(u+5*facing)*scale,-v*scale,-h)
        def band(z,h,w,g,d0,d1,c):
            side=[p(w*facing,0,z),p(w*facing,d0,z),p(g*facing,d1,h),p(g*facing,0,h)]
            front=[p(-w,d0,z),p(w,d0,z),p(g,d1,h),p(-g,d1,h)]
            d.polygon(side,col(c,9 if e.axis else -15),NIGHT)
            d.polygon(front,c,NIGHT)
            d.line([p(-w+1,d0,z+1),p(w-1,d0,z+1)],col(c,13))
            if h-z>=5:
                d.line([p(-w+1,d0,z+2),p(-g+1,d1,h-1)],col(c,8))
                d.line([p(w-1,d0,z+3),p(g-1,d1,h-1)],col(c,-9))
        # Cut below the rock in diminishing facets. It is the same
        # material in shadow, with a single bead of the district glass.
        foot=mix(stone,NIGHT,.55)
        band(t-22,t,9,7,10,9,foot)
        apex=p(0,7,t+32)
        d.polygon([p(-12,10,t),p(12,10,t),apex],mix(foot,NIGHT,.25),NIGHT)
        d.polygon([p(-10,10,t),p(-1,11,t),apex],col(foot,4),iron)
        d.line([p(9,10,t),apex,p(-4,10,t)],col(brass,-39))
        d.line([p(0,11,t),apex],col(brass,-28))
        x,y=apex
        lozenge(d,x,y,3,7,iron,col(brass,-28))
        lozenge(d,x,y,1,3,mix(NIGHT,COLORS[loc],.42))
        for z,h,w,g,c in [(t-20,t-14,10,11,foot),(t-14,t-9,11,14,col(foot,10)),
                          (t-9,t-5,15,14,col(brass,-29)),(t-5,t,14,12,foot),(t,t+3,12,9,col(brass,-31))]:
            band(z,h,w,g,12,12,c)
        # Recessed paired lancets. Keep the final high edge on the face
        # that looks toward the middle of the screen.
        band(31,t-20,10,9,10,10,mix(stone,foot,.48))
        d.line([p(8*facing,3,44),p(8*facing,3,t-24)],iron,2)
        for u in (-8,-1,7):
            d.line([p(u,10,42),p(u*.9,10,t-22)],iron,3)
            d.line([p(u,10,42),p(u*.9,10,t-22)],col(foot,18))
        for u in (-4.5,3):
            path=[p(u-2,10,t-25),p(u-2,10,50),p(u,10,44),p(u+2,10,50),p(u+2,10,t-25)]
            d.polygon(path,iron)
            d.line([p(u,10,54),p(u,10,t-32)],col(brass,-23))
        x,y=p(-1,10,66)
        lozenge(d,x,y,7,13,NIGHT,brass)
        lozenge(d,x,y,5,10,col(brass,-18),NIGHT)
        lozenge(d,x,y,3,6,mix(NIGHT,COLORS[loc],.43),iron)
        d.line([(x-1,y),(x,y-4)],mix(brass,COLORS[loc],.45))
        for z,h,w,g,d0,d1,c in [(36,44,12,9,13,9,stone),(31,36,13,14,13,13,brass),
                                (20,31,17,13,17,12,stone),(16,20,19,17,19,16,bevel),
                                (11,16,19,19,19,19,stone),(8,11,20,19,20,19,col(stone,12))]:
            band(z,h,w,g,d0,d1,c)
        for u in (-10,-4,2,8):
            d.line([p(u,16,22),p(u*.81,13,29)],col(stone,-16),2)
        self.bays.append((s-23,s+23))
        return s



def crown(e,d,spots,glass=None):
    # Looking down, see the outside of a lantern tower. Its back half
    # is in perspective behind a stratum of fractured basalt.
    if e.bridge or e.n<160:return
    loc,R=local(e)
    tone=COLORS[loc]
    dim=mix(NIGHT,tone,.37)
    if loc in GROVES and (loc!=8 and R.random()>.39):return
    if loc not in GROVES and e.n<200 and R.random()<.54:return
    x,y=e.point(round(e.n*R.uniform(.36,.65)),0)
    width=min(R.randint(38,51),e.n*.24)
    if loc==4:width*=1.24
    taper=R.uniform(.77,1.08)
    length=min(H-y-30.,R.randint(222,275)*taper)
    if length<195:return
    core=R.choice([(27,34,51),(25,31,44),(33,33,55)])
    warm=METAL if loc!=3 else (47,85,91)
    def p(i,w,y1):
        a=(i/8-.5)*pi
        return pin(x+sin(a)*w*width,y+y1+.5*cos(a)*w*width)
    def ring(at,z,lo,hi,color,outline=False,highlight=True):
        for j in range(8):
            l,k=p(j,lo,at),p(j+1,lo,at)
            a,b=p(j,hi,z),p(j+1,hi,z)
            color1=col(color,-.34*max(color)*(.5+.5*cos((j+2)*.82)))
            d.polygon([l,k,b,a],color1,NIGHT if outline else None)
            if highlight:d.line([l,k],col(color1,10))
            if outline:d.line([l,a],col(color1,6))
    def band(y,z,c,r=1.):
        ring(y,z,r,r,c)
    if loc in [2,9]:length=min(length, R.randint(193,232))
    trans=length-(48. if loc in (2,9) else 81.)
    ring(trans+15,length,.89,.02,core,True,False)
    for i in [1,3,5,7]:
        d.line([p(i,.96,trans+13),p(4,0,length)],NIGHT,5)
        d.line([p(i,.96,trans+13),p(4,0,length)],col(core,10),2)
    if loc in (2,9):
        # The weight of a pendulum clock, suspended below a brass cage.
        for k,r in enumerate([1.,.96,.79,.53,.42]):
            band(trans+17+4*k,trans+23+4*k,col(METAL,-23-8*k),r)
        for k in (3,5):
            d.line([p(k,.84,trans+21),p(4,0,length+11)],NIGHT,5)
            d.line([p(k,.84,trans+21),p(4,0,length+11)],col(BRASS,-82),2)
    else:
        for k in range(4):
            s=k/4.
            ring(trans+21+49*s,trans+24+49*s,.91-s*.75,.87-s*.75,col(warm,-38-k*6))
    for off,r in [(-6,1.04),(3,1.12),(11,.99),(15,.91)]:
        band(trans+off,trans+off+6,col(core,7),r)
        band(trans+off+6,trans+off+8,col(warm,-26),r)
        band(trans+off+8,trans+off+10,NIGHT,r)
    ring(34,trans,1.,1.,core,True,False)
    for j in range(8):
        def pane(du,k):
            return p(j+du*.82+.10,1.01,k)
        if trans<120:continue
        hi=82 if trans>136 else 68
        low=trans-5
        lit=R.random()<.52 or (loc==9 and j%2==1)
        shape=[pane(q,hi+z) for q,z in [(.5,0),(.05,8),(.0,13),(.0,low-hi),(1.,low-hi),(1,13),(.95,8)]]
        d.polygon(shape,NIGHT)
        if glass is not None:
            glass.alcove(e,loc,pane,hi,low,lit)
        if lit:
            for k in range(4):
                z=hi+11+(low-hi-14)*k/4.
                l=z+(low-hi-14)*.23
                glow=mix(dim,tone,.12*sin(k*pi*.39))
                d.polygon([pane(.17,z),pane(.83,z),pane(.83,l),pane(.17,l)],glow)
                d.line([pane(.35,z),pane(.35,l)],col(glow,22))
            a,b=pane(.49,hi+15)
            if j in (2,4):flame(spots,a,b,loc,.59)
        d.line(shape+[shape[0]],col(core,16))
        d.line([pane(.5,hi),pane(.5,low)],col(core,-10),2)
        d.line([pane(.0,hi+14),pane(1.,hi+14)],col(core,-2),2)
        d.line([p(j,1.02,hi-12),p(j,1.02,trans)],NIGHT,4)
        d.line([p(j,1.02,hi-12),p(j,1.02,trans)],col(core,8),2)
        d.line([p(j,1.02,trans-12),p(j,1.02,trans-3)],col(warm,-33),2)
    for k in range(3):
        at=61+k*6
        band(at,at+5,col(core,9),1.10-.03*k)
        band(at+5,at+6,col(warm,-42),1.10-.03*k)
    if loc in [3,4]:
        # Flying buttresses, chipped ivory on the crown wall, deep
        # blue on the Crossing. Two pendants frame the royal aperture.
        rim=(67,60,55) if loc==4 else (45,69,82)
        flanks=[-1,1] if loc!=4 else [-1,0,1]
        for k in flanks:
            keep = k!=0
            a,b=p(4+k*3,1.02,73)
            h=length-(66 if loc==4 else 87) if keep else length-32
            low=y+h
            reach=k*11
            chain=[(a,b),(a+reach,low-32),(a+reach*.7,low-16),(a+reach*.7,low)]
            for dx,w,c in [(0,13,NIGHT),(-1,8,core),(-2,3,rim),(3,2,col(core,3))]:
                d.line([(u+dx,v) for u,v in chain],c,w,joint='curve')
            for z in [low-30,low-14]:
                u=a+reach*(1. if z==low-30 else .7)
                for off,rad,c in [(0,9,NIGHT),(1,8,col(rim,-16)),(3,8,rim)]:
                    d.line([(u-rad,z+off),(u+rad,z+off)],c,2)
            aa=a+reach*.7
            lozenge(d,aa,low,6,13,DARK,rim)
            lozenge(d,aa,low,3,7,dim)
            d.line([(aa,low-3),(aa,low+3)],mix(dim,tone,.36))
    if loc==4:
        # A long folded fall of cloth, broken by two regimental stripes.
        for k in [3,5]:
            a,b=p(k,1.04,65)
            span=int(width*.28)
            end=y+length-38
            cr=(64,18,40)
            d.polygon([(a-span,b),(a+span,b+14),(a+span,end-28),(a,end),(a-span,end-20)],cr,NIGHT)
            d.polygon([(a-span+2,b),(a-2,b),(a+3,end-11),(a-5,end-12)],(42,17,34))
            for side in (-1,1):
                u=a+side*(span-3)
                d.line([(u,b+15),(u,end-25),(a,end-8)],col(METAL,-16),2)
            lozenge(d,a,end-39,6,17,NIGHT,METAL)
            lozenge(d,a,end-39,2,8,RUBY)
    # A quiet bead rather than another landmark on the playable layer.
    d.line([(x,y+length-11),(x,y+length+14)],NIGHT,4)
    for r,h,c in [(6,11,NIGHT),(5,8,col(warm,-27)),(3,6,dim),(1,4,mix(dim,tone,.54))]:
        lozenge(d,x,y+length+11,r,h,c)
    flame(spots,int(x),int(y+length+11),loc,.75)


def lancet(e,d,middle,at,r,hi,dye,light,trim,glass=None):
    # Cut stone reveals are lit on the bottom and on the wall
    # opposite the strongest light. Vertical mullions stay vertical.
    def p(k,z):return e.point(middle+k,at+z)
    def shape(w,h):
        return [p(x*w,y) for x,y in [(-1,hi),(-1,r+5),(-.8,r),(-.45,r*.5),(0,h),(.45,r*.5),(.8,r),(1,r+5),(1,hi)]]
    if glass is not None:
        glass.lancet(e,middle,at,r,hi,dye,light)
    q=shape(r+1,-2)
    d.polygon(q,NIGHT)
    for i,c,w in [(3,DARK,4),(2,trim,2),(1,NIGHT,2),(-2,(47,49,60),1)]:
        d.line(shape(r+i,-i-1),c,w)
    if light:
        core=mix(NIGHT,dye,.46)
        for k in range(4):
            t=(hi-r-10)/4
            z=r+5+t*k
            a=mix(core,NIGHT,k*.174)
            both=[p(-r+3,z),p(r-3,z),p(r-3,z+t),p(-r+3,z+t)]
            d.polygon(both,a)
            if k in [0,2]:
                d.line([p(-r+4,z+1),p(r-3,z+1)],col(a,12))
            d.line([p(-r+3,z),p(.15*r,z+t),p(r-3,z)],NIGHT,1)
        a,b=p(0,r-1)
        lozenge(d,a,b,3,5,mix(dye,core,.44))
        d.line([p(-r+1,r+7),p(r-1,r+7)],NIGHT,2)
        d.line([p(0,r+4),p(0,hi-1)],NIGHT,2)
    else:
        d.line([p(0,r+4),p(0,hi-1)],(18,21,31))
        d.line([p(-r+1,r+7),p(r-1,r+7)],(18,24,32))
    for k,c,w in [(1,NIGHT,5),(0,col(trim,-19),3),(-1,trim,1)]:
        d.line([p(-r-3,hi+k),p(r+3,hi+k)],c,w)


def gallery(e,d,spots,glass=None):
    if e.bridge or e.n<103:return
    loc,rng=local(e)
    dye=COLORS[loc]
    count=max(1,int((e.n-24)/(108 if loc in GROVES else 77)))
    span=(e.n-24.)/count
    trim=(61,61,73) if loc in [0,1,5,6,8] else (67,62,54)
    for j in range(count):
        q=round((.5+j)*span+12.)
        kind=loc
        r=rng.randint(9,11)
        h=rng.randint(47,64)
        lit=rng.randint(0,5)>2 or (loc in (0,9) and j==0)
        if kind in [2,3,4,7,9] and span>65:
            # Trefoil arcade and clerestory set under a carved corbel.
            for k in (-1,1):
                lancet(e,d,q+k*19,42,6,h-9,dye,not lit and k<0,trim,glass)
            lancet(e,d,q,28,r,h+5,dye,lit,trim,glass)
            for k in (-1,1):
                x,y=e.point(q+k*19,32)
                lozenge(d,x,y,4,8,DARK,trim)
                lozenge(d,x,y,1,3,mix(dye,NIGHT,.72))
        elif kind in [1,5,6,8]:
            lancet(e,d,q,29,r+2,h,dye,lit,trim,glass)
            for k in (-1,1):
                for i in range(3):
                    a,b=e.point(q+k*(r+7+i*2),38+i*6)
                    d.line([(a,b),(a+k*6,b-4)],trim,2)
            a,b=e.point(q,25)
            lozenge(d,a,b,4,7,METAL,NIGHT)
        else:
            lancet(e,d,q,27,r,h,dye,lit,trim,glass)
        if lit:
            # The diamond at the head of the lit lancet is the actual
            # light source. Match the three tracery heights above.
            tall=kind in [2,3,4,7,9] and span>65
            apex=(28 if tall else 31 if kind in [1,5,6,8] else 27)+r-1
            a,b=e.point(q,apex)
            flame(spots,a,b,loc,.49)
        if span>94:
            for k in (-1,1):
                x,y=e.point(q+k*33,30)
                lozenge(d,x,y,3,6,(24,27,42),trim)
    for z,colr,w in [(16,(10,18,30),3),(18,(59,61,61),1),(20,(13,21,32),1)]:
        d.line([e.point(0,z),e.point(e.n,z)],colr,w)


def spline(paths,steps=9):
    points=[paths[0],*paths,paths[-1]]
    out=[]
    for i in range(len(points)-3):
        for j in range(steps):
            z=j/steps
            value=[]
            for a,b,c,d in zip(*points[i:i+4]):
                value.append(b+.5*z*((c-a)+z*((2*a-5*b+4*c-d)+z*(3*b-3*c+d-a))))
            out.append(tuple(value))
    return out+[tuple(paths[-1])]


def vein(d,path,shade):
    # A hand-cut taper with fluting just on the outside of each bend.
    samples=spline(path)
    edges=[]
    for i,(x,y,r) in enumerate(samples):
        j=min(i+1,len(samples)-1)
        k=max(0,i-1)
        dx=samples[j][0]-samples[k][0]
        dy=samples[j][1]-samples[k][1]
        l=max(.01,(dx*dx+dy*dy)**.5)
        nx,ny=-dy/l,dx/l
        v=r*.5
        edges.append((x,y,nx*v,ny*v))
    def ribbon(lo,hi,c):
        for j,a in enumerate(edges[:-1]):
            b=edges[j+1]
            def pin_at(i,k):return pin(i[0]+k*i[2],i[1]+k*i[3])
            hue=mix(c,NIGHT,.86*j/(len(samples)-1))
            d.polygon([pin_at(a,lo),pin_at(a,hi),pin_at(b,hi),pin_at(b,lo)],hue)
    for lo,hi,c in [(-1,1,NIGHT),(-.86,.79,col(shade,-22)),(-.64,.77,shade),
                    (.35,.73,col(shade,26)),(.29,.43,col(shade,13)),(-.13,.14,col(shade,-13))]:
        ribbon(lo,hi,c)
    return edges


def roots(e,d,spots):
    if e.bridge or e.n<110:return
    loc,rng=local(e)
    warm=loc in [0,5]
    if loc not in GROVES or (e.n<194 and rng.random()<.54):return
    if loc==0 and e.n>380:delta=83
    else:delta=rng.randint(53,e.n-52)
    x,y=e.deck(delta,5,8)
    base=(68,46,43) if warm else (49,35,55)
    hue=COLORS[loc]
    length=min(rng.randint(192,271),H-y-19.)
    if length<102:return
    def p(i,z,w):
        return x+i,y+length*z,w
    # Two main sinews scour the underside of the stones. Most of the
    # weight stays in a broad top fork, with a handful of fine streamers.
    winds=rng.choice([-1,1])*rng.randint(2,31)
    for sign in [-1,1]:
        turn=sign*rng.randint(37,76)
        dx=rng.randint(8,19)*sign
        vine=[p(turn*1.45,.16,2),p(turn*1.04,.22,6),p(turn*.58,.18,12),
              p(turn*.3,.03,14),p(-dx,.13,21),p(-turn*.4,.26,17),
              p(turn*.54,.47,13),p(turn*.67,.61,9),p(turn*.44,.78,5),
              p(turn*.17,.84,3),p(turn*.22,rng.uniform(.91,1.),.3)]
        if sign>0:
            vine[4]=p(14,.14,19)
            vine[5]=p(9,.32,16)
            vine[8]=p(turn*1.03,.73,3)
            vine=vine[:-2]+[p(turn*1.18,.81,1)]
        # No two forks meet at the same angle or terminate together.
        phase=rng.random()*tau
        length_scale=rng.uniform(.61,1.)
        skew=rng.uniform(-.17,.23)
        vine=[(a+winds*(b-y)/length + sin(i*1.35+phase)*12 + (a-x)*skew,
               y+(b-y)*length_scale+rng.uniform(-6.,6.), w*rng.uniform(.89,1.16))
              for i,(a,b,w) in enumerate(vine)]
        for idx in [1,5,7,8]:
            if rng.randrange(5)==0:continue
            u,v,r=vine[idx]
            curl=rng.randint(19,38)*(-1 if idx==5 else 1)*sign
            height=rng.randint(30,75)
            twigs=[(u,v,r*.76),(u+curl*.52,v+8,r*.52),(u+curl,v+height*.48,r*.46),
                   (u+curl*.84,v+height*.66,2.4),(u+curl*1.2,v+height,.58)]
            vein(d,twigs,col(base,-6))
        path=vein(d,vine,base)
        for k in range(10,58):
            u,v,i,j=path[k]
            if rng.random()>.33:continue
            aa=u+i*.47
            bb=v+j*.47
            w=rng.randint(3,8)
            h=rng.randint(6,14)
            color=rng.choice([(37,63,54),(37,47,37),(51,66,33)])
            d.polygon([(aa-w,bb+1),(aa-1,bb-2),(aa+w*.71,bb+2),(aa+3,bb+h)],
                      mix(color,NIGHT,.72*k/65),NIGHT)
            d.line([(aa,bb),(aa+2,bb+h*.67)],color)
            if rng.randrange(7)==1:d.point((aa-1,bb+1),col(color,23))
        u,v,_=vine[5]
        for j in range(3):
            off=9*j-9
            a=u+off
            b=v+3*j
            if rng.random()>.72:continue
            h=rng.randint(31,78)
            curve=[(a,b),(a-5,b+h*.3),(a-1,b+h*.67),(a,b+h)]
            d.line(curve,NIGHT,3)
            d.line(curve,(38,49,43))
            if rng.random()<.34:continue
            b+=h
            tone=mix(hue,NIGHT,.34)
            for w,t,colr in [(5,10,NIGHT),(4,7,col(tone,-41)),(2,5,tone)]:
                lozenge(d,a,b,w,t,colr)
            d.point((a,b),mix(hue,(247,247,182),.51))
            flame(spots,round(a),round(b),loc,.65)
    # Roots spill from beneath a dense mat. The direction of each
    # tress follows the joints in the stone, then turns down the wall.
    for j in range(5):
        d0=(j-2)*rng.randint(13,22)+rng.randint(-5,5)
        spot=rng.randint(-15,15)
        foot=rng.uniform(.05,.13)
        vein(d,[p(d0*1.23,-foot*.61,1.2),p(d0*.74,-.052,5),
                p(d0*.55+spot*.61,-.03,8),
                p(d0*.77+spot,.024,12),p(d0+spot,.096,9),p(d0*.45,.174,4),
                p(d0*.17+spot,rng.uniform(.22,.38),.39)],base)
    plant(d,rng,x,y,e.slope,loc,spots)


def plant(d,rng,x,y,m,loc,spots):
    # A low cushion of old growth and two bands of bluish new leaves.
    grape=loc in [1,6]
    night=(12,21,34) if not grape else (22,20,36)
    tint=(54,87,59) if not grape else (59,66,79)
    for j in range(rng.randint(5,9)):
        xx=rng.randint(-34,33)
        length=rng.randint(27,78)
        pts=[(x+xx+5*sin(q*.42+j),y+xx*m*.64+q*3-6) for q in range(length//3)]
        d.line(pts,night,2)
        for k,(u,v) in enumerate(pts):
            if k%4==0:continue
            w=(1 if k%2 else -1)*rng.randrange(4,9)*(1-.57*k/len(pts))
            c=mix(tint,night,k/len(pts))
            d.polygon([(u,v-1),(u+w,v-4),(u+w*.8,v+4),(u+1,v+2)],c)
            d.point((u+w,v-2),col(c,18))
    r=rng.randint(32,51)
    for j in range(99):
        h=rng.uniform(-1.,1.)
        xx=x+h*r
        yy=y+(xx-x)*m*.58+rng.uniform(-6,13.)*(1.-abs(h)*.51)-7
        a=rng.uniform(-2.6,.65)+h
        w=rng.randint(7,18)*(1.-abs(h)*.53)
        dx=w*sin(a)
        dy=-w*cos(a)
        k=rng.randrange(2,6)
        c=mix(night,tint,rng.uniform(.25,.97))
        top=col(c,rng.randrange(9,24))
        points=[(xx,yy),(xx+dx*.33+k,yy+dy*.57),(xx+dx,yy+dy),(xx+dx*.46-k,yy+dy*.56)]
        d.polygon(points,c,night)
        d.line(points[2:],top)
        if j%3==0:d.line(points[::2],col(c,14))
    for j in range(rng.randint(3,8)):
        u=x+rng.randint(-r+10,r-10)
        v=y+(u-x)*m*.58-10
        h=rng.randint(7,22)
        column=rng.randint(-6,5)
        d.line([(u,v),(u+column,v-h)],night,3)
        d.line([(u,v),(u+column,v-h)],tint,1)
        v-=h
        u+=column
        rad=rng.randint(2,5)
        shade=COLORS[loc] if loc!=0 else (255,125,94)
        d.ellipse((u-rad-1,v-rad-1,u+rad+1,v+1),col(mix(night,shade,.61),-19),night)
        d.line([(u-rad+1,v-rad+1),(u+rad-1,v-rad+1)],shade)
        d.point((u-1,v-rad+1),mix(shade,(255,254,217),.73))
        if j==1:flame(spots,u,round(v-rad+1),loc,.52)


def save_lights(spots,sides,surface):
    # Retain visible gems only. Foreground masonry or paving is never
    # made to glow by a window further down the chasm.
    points=[]
    for x,y,loc,size in spots:
        i,j=round(x+ANCHOR[0]),round(y+ANCHOR[1])
        if i<2 or i>=W-3 or j<2 or j>=H-3:continue
        if surface.getpixel((i,j))[3]>0:continue
        color=COLORS[loc]
        v=max(range(9),key=lambda q:max(sides.getpixel((i-1+q%3,j-1+q//3))[:3]))
        pixel=sides.getpixel((i-1+v%3,j-1+v//3))
        if not pixel[3] or max(pixel[:3])<61:continue
        if sum((a/max(color)-b/max(pixel[:3]))**2 for a,b in zip(color,pixel))>.24:continue
        points.append((x,y,loc,size))
    (ART/'candles.json').write_text(json.dumps(points,separators=(',',':'))+'\n')
