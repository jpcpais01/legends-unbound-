"""Stonework of Starfall. Regenerate with python tools/paving.py.
The same isometric rectangles describe walkable space and its masonry.
The map is drawn entirely in integer pixels; no source textures needed.
"""
from pathlib import Path
from random import Random
from math import sin, cos, pi, sqrt, ceil, floor
import numpy as np
from plan import W, H, ANCHOR, COURTS, ROOMS, BRIDGES, AREAS, NESTS, TERRACES
from PIL import Image, ImageDraw, ImageFilter

ART = Path(__file__).resolve().parents[1]/'art'
seed = 83891
rng = Random(seed)
R = rng.randint
U = rng.uniform


def rgb(c, bias=0):
    return tuple(max(0,min(255,round(n+bias))) for n in c)


def mix(a, b, q):
    return tuple(round(x+(y-x)*q) for x,y in zip(a,b))


def noise(w,h,scale,index):
    # Connected paint marks at a range of frequencies keep plane changes
    # readable. Sample on a small grid then give a few edges a sharp step.
    a = np.random.default_rng(seed+index).random((ceil(h/scale),ceil(w/scale)),dtype=np.float32)
    return np.asarray(Image.fromarray(a).resize((w,h),Image.Resampling.BICUBIC))


def pt(x,y):
    return (round(x),round(y))


def add(p,x,y):
    return pt(p[0]+x,p[1]+y)


def poly(d, points, c):
    d.polygon([pt(x,y) for x,y in points], c)


def line(d, points, c, width=1):
    d.line([pt(x,y) for x,y in points], c,width)


def ellipse(d,x,y,w,h,c):
    d.ellipse((round(x-w),round(y-h),round(x+w),round(y+h)),c)


def cells(a,b,lo,hi):
    while a<b:
        z = a+R(lo,hi)
        if b-z<lo*.72: z=b
        yield a,z
        a=z


def edges(room,rooms):
    # Remove any subspan already abutting or overlapped by another room.
    for sign,axis in [(-1,0),(-1,1),(1,0),(1,1)]:
        k = room[axis+2*(sign==1)]
        m = 1-axis
        intervals=[(room[m],room[m+2])]
        for other in rooms:
            if other is room: continue
            if other[axis] < k+sign*.25 < other[axis+2]:
                a2,b2 = other[m],other[m+2]
                spans=[]
                for a,b in intervals:
                    if b2<=a or b<=a2: spans.append((a,b))
                    else:
                        if a<a2: spans.append((a,a2))
                        if b>b2: spans.append((b2,b))
                intervals=spans
        for a,b in intervals:
            if b-a>0:
                yield k,a,b,sign,axis


class Edge:
    def __init__(self, room, spec, bridge):
        self.room=room
        self.k, self.a, self.b, self.sign, self.axis=spec
        self.n=self.b-self.a
        self.front=self.sign>0
        self.bridge=bridge
        self.slope=.5 if self.axis else -.5
        self.x,self.y=(iso(self.a,self.k) if self.axis else iso(self.k,self.b))

    def point(self,s,y=0):
        return pt(self.x+s,self.y+self.slope*s+y)

    def deck(self,s,depth=0,z=0):
        direction=self.sign*(1 if self.axis else -1)
        return add(self.point(s),depth*direction,-depth*.5*self.sign-z)

    def quad(self,d,l,r,u,v,c):
        poly(d,[self.point(l,u),self.point(r,u),self.point(r,v),self.point(l,v)],c)



def iso(u,v):
    return pt(ANCHOR[0]+u-v,ANCHOR[1]+(u+v)*.5)


def shape(room):
    u,v,r,b=room
    return [iso(u,v),iso(r,v),iso(r,b),iso(u,b)]


def chip(d,x,y,c,size=1):
    p=[(x-size*2,y),(x,y-size),(x+size*2,y),(x,y+size)]
    poly(d,[(xx,yy+1) for xx,yy in p],rgb(c,-37))
    poly(d,p,c)
    line(d,p[:2],rgb(c,15))


def slab(d,u,v,r,b,turn):
    # A chamfered, partly chipped flag. Mortared sides have independent
    # heights, then a short rim light breaks across an occasional bevel.
    if r-u<4 or b-v<4: return
    r -= 2
    b -= 2
    a = rng.choices([0,1,2,4,7],[.06,.51,.26,.12,.05],k=4)
    fac=[(u+a[0],v),(r-a[1],v),(r,v+a[1]),(r,b-a[2]),(r-a[2],b),
         (u+a[3],b),(u,b-a[3]),(u,v+a[0])]
    def at(x,y,h=0):
        x,y=iso(y,x) if turn else iso(x,y)
        return x,y-h
    face=[at(*p) for p in fac]
    tint=rng.choice([(94,90,98),(93,91,92),(86,86,94),(90,89,95),(99,95,93),(94,90,87)])
    c=rgb(tint,R(-7,6))
    # Broken natural planes under the pale top face. The exposed lip is
    # a shade colder than the surface, even on a torchlit court.
    poly(d,face,rgb(c,-38))
    poly(d,[(x,y-1) for x,y in face],c)
    center=at((u+r)*.5,(v+b)*.5,1)
    salt=(int(u)*5033+int(v)*2377+int(b)*313)&0xffff
    def facet(side,offset,a,b,t):
        k=face[side]
        ll=face[(side+1)%8]
        point=mix(k,ll,t)
        ps=[add(k,0,-1),add(ll,0,-1),add(mix(ll,center,b),0,-1),
            add(mix(point,center,.35*(a+b)),0,-1),add(mix(k,center,a),0,-1)]
        poly(d,ps,rgb(c,offset))
    facet(0,5 if not turn else 3,.27,.39,.52)
    facet(2,-4 if turn else -3,.18,.27,.3)
    facet(4,-8,.29,.21,.63)
    if salt%5<=2:facet(6,5,.28,.3,.43)
    # A missing flake along the outer joint, with a much smaller inner
    # hairline. Keep a rest between groups of strongly marked stones.
    if salt%5==1 or (salt&7)==7:
        side=4 if salt&16 else 2
        k,t=face[side],face[(side+1)%8]
        mid=mix(k,t,.31+((salt>>4)&63)*.006)
        a0=mix(mid,k,.31)
        b0=mix(mid,t,.13)
        m1=mix(mid,center,.29)
        m2=mix(mix(mid,t,.14),center,.13)
        poly(d,[a0,m1,m2,b0],rgb(c,-27))
        line(d,[a0,m1,m2],rgb(c,-41))
        line(d,[add(m1,1,-1),add(m2,1,-1)],rgb(c,12))
        chip(d,*mix(mid,center,.14),rgb(c,-17))
    if (salt>>3)%4==2:
        mid=mix(face[6],center,.26)
        line(d,[add(mid,-1,0),add(mid,3,-2)],rgb(c,-15))
        line(d,[add(mid,-2,1),add(mid,1,1)],rgb(c,11))
        for j in range(3):
            a0=mix(center,face[(salt+j)%8],.85-j*.21)
            line(d,[a0,add(a0,3,-1)],rgb(c,-9+j*9))
    pts=[(x,y-1) for x,y in face]
    line(d,[pts[7],pts[0],pts[1]],rgb(c,22 if not turn else 5))
    line(d,[pts[5],pts[6],pts[7]],rgb(c,8 if not turn else 21))
    if R(0,3):
        q=R(2,max(2,int(r-u)-6))
        line(d,[at(u+q,v,1),at(min(r-1,u+q+R(2,7)),v,1)],rgb(c,R(10,24)))
    if R(0,2)==0:
        q=U(.12,.77)
        corner=at(u+(r-u)*q,b,1)
        crack=[corner]
        for j in range(R(1,4)):
            crack.append(add(crack[-1],R(-4,3),-R(1,3)))
        line(d,[add(k,1,0) for k in crack],rgb(c,9))
        line(d,crack,rgb(c,-R(20,36)))
    for i in range(R(0,3)):
        p=at(U(u+4,r-4),U(v+4,b-4),1)
        line(d,[p,add(p,R(1,4),R(-1,1))],rgb(c,R(-13,10)))
    if R(0,9)==0:
        q=U(.3,.72)
        a0=at(u+(r-u)*q,v)
        crack=[a0]
        for j in range(R(3,6)):
            crack.append(add(crack[-1], R(-5,5),R(1,4)))
        line(d,[add(k,1,1) for k in crack],rgb(c,12))
        line(d,crack,rgb(c,-34))
    if R(0,20)==0:
        p=at(U(u+6,r-6),U(v+6,b-6),1)
        chip(d,*p,rgb(c,3),R(1,2))


def details():
    # A stone sun compass survives in fragments. Inlays share the floor's
    # joints, so split stones carry the worn pattern rather than obscuring it.
    marks=Image.new("RGB",(W,H))
    d=ImageDraw.Draw(marks)
    dark=(36,37,43)
    gilt=(144,113,68)
    bright=(157,145,111)
    for i,area in enumerate(BRIDGES):
        a,b,r,s=area
        turn=s-b>r-a
        if turn:a,b,r,s=b,a,s,r
        for room in ROOMS:
            l,k,j,h=room
            if turn:l,k,j,h=k,l,h,j
            if k<b and s<h:
                if l<a<j: a=j+1
                if l<r<j: r=l-1
        def at(u,v):
            x=u+u0
            return iso(v,x) if turn else iso(x,v)
        for u0 in [a+8,r-8]:
            for delta,col,width in [(-7,dark,2),(7,dark,2),(-5,bright,1),(5,bright,1),(0,dark,7)]:
                line(d,[at(delta,b+11),at(delta,s-11)],col,width)
            for m in range(13):
                k=b+17+(s-b-34)*m/12
                z=8 if m==6 else 3
                poly(d,[at(-z,k),at(0,k+z),at(z,k),at(0,k-z)],gilt if m%3 else bright)
                if z==8:
                    poly(d,[at(-5,k),at(0,k+5),at(5,k),at(0,k-5)],dark)
                    poly(d,[at(-3,k),at(0,k+3),at(3,k),at(0,k-3)],(69,142,146))
    # In the Orchid Vault use seven overlapping leaves. The Ember
    # Choir uses a sun with two rings of offset brass flame tips.
    for i in [1,2]:
        x,y=iso(*COURTS[i][:2])
        def rim(angle,r):
            return pt(x+r*cos(angle),y+r*.5*sin(angle))
        petal=(147,117,166) if i==1 else (182,128,73)
        for r,c,w in [(184,dark,3),(182,gilt,1),(177,bright,1),(166,dark,3),
                      (163,petal,1),(140,dark,1),(54,dark,3),(53,gilt,1),(39,bright,1)]:
            line(d,[rim(j*pi/180,r) for j in range(361)],c,w)
        n=7 if i==1 else 12
        for j in range(n):
            t=j*2*pi/n-pi*.5
            for sign in (-1,1):
                u=t+sign*1.1/n
                line(d,[rim(u,175),rim(t,164),rim(t-sign*1.1/n,175)],petal,2)
                if i==1:
                    pts=[rim(t+sign*(.39*sin(pi*k/21)),53+k*4.85) for k in range(22)]
                else:
                    pts=[rim(t,52),rim(t+.165*sign,89),rim(t+.122*sign,118),rim(t+.11,154)]
                line(d,pts,dark,4)
                line(d,pts,petal if sign==1 else bright,2)
            line(d,[rim(t,64),rim(t+.02,93),rim(t-.04,117)],gilt,1)
    for i in [3]:
        x,y=iso(*COURTS[i][:2])
        scale=.93
        def rim(angle,r):
            return pt(x+r*scale*cos(angle),y+r*scale*.5*sin(angle))
        for r,c,w in [(206,dark,3),(203,gilt,1),(198,bright,1),(187,dark,4),
                     (183,gilt,2),(174,dark,1),(151,dark,2),(148,bright,1),
                     (78,dark,3),(76,gilt,2),(71,dark,1),(44,dark,3),(40,bright,1)]:
            line(d,[rim(j*pi/180,r) for j in range(361)],c,w)
        for j in range(64):
            t=j*pi/32
            if j%8==0:
                pts=[rim(t,216),rim(t+.062,194),rim(t,169),rim(t-.062,194)]
                poly(d,pts,dark)
                line(d,pts+[pts[0]],bright,2)
                poly(d,[rim(t,206),rim(t+.03,194),rim(t,181),rim(t-.03,194)],gilt)
            elif j%2==0:
                line(d,[rim(t,191),rim(t,197)],bright,3)
            if j%4==0:
                r=168 if j%8==0 else 133
                tr=[rim(t-.125,76),rim(t,r),rim(t+.124,76),rim(t,54)]
                poly(d,tr,dark)
                line(d,tr+[tr[0]],gilt,1)
                poly(d,[tr[0],tr[1],rim(t,82)],bright)
    ornaments(d)
    return marks


def ornaments(d):
    """The observatory's four metals track the player to the throne."""
    oak=(59,45,58)
    dark=(24,26,43)
    bronze=(130,93,61)
    brass=(183,147,84)
    pale=(200,184,147)
    jade=(53,104,102)
    quartz=(114,176,171)
    enamel=(33,50,66)

    def crest(center, scale, points, base_angle=-pi/2):
        x,y=center
        def rim(angle,r):
            return pt(x+scale*r*cos(angle),y+scale*.5*r*sin(angle))
        def loop(r,c,w=1):
            line(d,[rim(i*pi/220,r) for i in range(441)],c,w)
        for size,c in [(107,dark),(104,bronze),(101,enamel),(92,brass),(89,dark),(85,oak),(60,enamel)]:
            ellipse(d,x,y,scale*size,scale*.5*size,c)
        for radius,c in [(106,pale),(100,brass),(95,quartz),(86,bronze),(65,bronze),(58,brass),(24,pale)]:
            loop(radius,c)
        for i in range(points*4):
            t=base_angle+pi*2*i/(points*4)
            if i%4==0:
                pts=[rim(t+.39,35),rim(t,95),rim(t-.39,35),rim(t,14)]
                poly(d,pts,brass)
                poly(d,[pts[-1],pts[0],pts[1],rim(t,64)],pale)
                poly(d,[pts[-1],pts[1],pts[2]],bronze)
                poly(d,[rim(t+.16,42),rim(t,73),rim(t-.16,42),rim(t,18)],enamel)
                line(d,[rim(t,28),rim(t,53)],quartz,2)
                chip(d,*rim(t,101),pale,2)
            else:
                line(d,[rim(t,95),rim(t,99)],bronze,2)
        for radius,c in [(19,dark),(16,pale),(13,jade),(9,quartz)]:
            ellipse(d,x,y,scale*radius,scale*.5*radius,c)
    # Survey lines and damaged meridian on the original entrance terrace.
    x,y=iso(53,-12)
    def curve(t,r):
        return pt(x+r*cos(t),y+.5*r*sin(t))
    for a,b in [(-1.28,-.35),(-.21,1.67),(2.14,2.77),(3.36,4.41)]:
        for radius,c,w in [(211,dark,2),(208,bronze,2),(193,dark,6),(196,brass,2),
                           (190,brass,1),(182,bronze,2),(161,dark,2),(158,bronze,1)]:
            line(d,[curve(a+(b-a)*t/132,radius) for t in range(133)],c,w)
        i=a+.024
        while i<b:
            line(d,[curve(i,183),curve(i,189)],brass,2)
            i+=.064
    for j in [1,3,7]:
        a=pi*j/4.
        poly(d,[curve(a-.14,196),curve(a,157),curve(a+.14,196),curve(a,220)],brass)
        poly(d,[curve(a-.085,196),curve(a,169),curve(a+.085,196),curve(a,212)],enamel)
        chip(d,*curve(a,194),jade,5)
    # The broken inlay of the west approach. In the fragment that has
    # survived the roots, the same flying star found on the brass seal.
    def compass(cx,cy,r):
        def at(u,v):return pt(cx+u*r,cy+v*.5*r)
        def path(rows,c,w=1):
            line(d,[at(*p) for p in rows],c,w)
        def tile(rows,c):
            poly(d,[at(*p) for p in rows],c)
        night=(39,42,59)
        coals=(64,61,64)
        pearl=(154,145,116)
        for q,u,v in [(1.26,.3,1.9),(1.26,2.4,5.9),(1.18,.0,1.85),(1.18,2.14,6.17),
                      (.88,3.8,7.23),(.88,1.32,3.51)]:
            for n,c,w in [(0,night,5),(.02,brass,1),(-.02,bronze,1)]:
                path([((q+n)*cos(u+(v-u)*t/93),(q+n)*sin(u+(v-u)*t/93)) for t in range(94)],c,w)
        for j in range(36):
            if j in [5,11,12,22,32,34]:continue
            u=j*pi/18
            path([(cos(u)*a,sin(u)*a) for a in [.94 if j%3 else .89,1.063 if j%3 else 1.15]],bronze,2)
        for side in (-1,1):
            a=[(0,1.21),(.13*side,.5),(.65*side,.145),(1.09*side,-.51),(.46*side,-.21),(.0,.18)]
            tile(a,night)
            path(a,brass,2)
            tile([(0,.41),(.49*side,.04),(.89*side,-.325),(.43*side,-.117)],bronze)
            path([(.064*side,.305),(.52*side,-.015),(.906*side,-.31)],pearl,2)
        tile([(-.205,-.465),(0,-1.34),(.21,-.47),(0,.22)],night)
        path([(-.205,-.465),(0,-1.34),(.21,-.47),(0,.22),(-.205,-.465)],brass,2)
        tile([(-.126,-.47),(0,-1.11),(.112,-.47),(0,-.091)],jade)
        path([(0,-1.13),(-.104,-.46),(0,-.1)],quartz,2)
        tile([(0,.64),(-.21,.136),(0,-.247),(.21,.127)],brass)
        tile([(0,.485),(-.127,.116),(0,-.153),(.14,.126)],coals)
    compass(*iso(-107,134),74)
    # Jewel mounts at the two broken ends lead into the clockworks.
    for sign in (-1,1):
        def pos(q,w):
            return iso(q+w*sign,-q+w*sign+26)
        for v1,tint,w in [(64,dark,5),(65,bronze,1),(70,brass,1)]:
            line(d,[pos(u,v1) for u in (-69,-36)],tint,w)
            line(d,[pos(u,v1) for u in (115,193)],tint,w)
        for n in [-69,115,148,183]:
            for scale,c in [(10,dark),(8,brass),(6,enamel),(3,quartz)]:
                poly(d,[pos(n+t*scale,67+v*scale) for t,v in [(-1,0),(0,1.3),(1,0),(0,-1.3)]],c)
    # Distinct signs point across the longer periods of empty stone between arenas.
    for i,area in enumerate(BRIDGES):
        a,b,r,s=area
        turn=s-b>r-a
        if turn: a,b,r,s=b,a,s,r
        for room in ROOMS:
            l,k,j,h=room
            if turn:l,k,j,h=k,l,h,j
            if k<b and s<h:
                if l<a<j: a=j+1
                if l<r<j: r=l-1
        def project(u,v):
            return iso(v,u) if turn else iso(u,v)
        for v0,sign in [(b,1),(s,-1)]:
            for dist,c,w in [(17,dark,4),(20,bronze,1),(23,brass,1)]:
                v=v0+dist*sign
                line(d,[project(a,v),project(r,v)],c,w)
            for u in range(a+25,r-25,46):
                tile=[project(u+t,v0+sign*(18+q)) for t,q in [(-9,0),(0,6),(9,0),(0,-5)]]
                poly(d,tile,bronze)
                line(d,tile[:3],pale)
        if i<5:
            center=project((a+r)*.5,(b+s)*.5)
            crest(center,.38 if i!=4 else .61,4)
        if i==4:
            for u in range(a+19,r-25,27):
                if abs(u-(a+r)/2)<50: continue
                line(d,[project(u,b+32),project(u,s-32)],dark,2)
                line(d,[project(u+2,b+32),project(u+2,s-32)],brass,1)
    # Thin lines of malachite and bronze follow the choir and the orchard.
    for i in (1,2,3,4):
        u,v,side=COURTS[i]
        for j in range(4):
            def local(s,t):
                if j%2: s,t=-t,s
                return iso(u+(-s if j>=2 else s),v+(-t if j>=2 else t))
            for inset,c,w in [(32,dark,3),(34,brass,1),(40,enamel,6),(43,pale,2),
                              (49,dark,2),(61,bronze,1)]:
                L=side-inset
                line(d,[local(-L,L),local(L,L)],c,w)
            for t in range(0,side-80,38):
                for sign in (-1,1):
                    p=local(t*sign,side-39)
                    chip(d,*p,quartz if i in (1,3) else brass,2 if t else 4)
            for dis,c in [(0,dark),(4,bronze),(6,pale),(9,enamel),(16,jade)]:
                t=side-39
                x=t-28+dis
                y=t+28-dis
                poly(d,[local(x,x),local(x,y),local(y,y),local(y,x)],c)
            # A row of alternating long and short lancets on the sun chapel floor.
            if i==2:
                for n in range(17):
                    q=(n-8)*27
                    h=42 if n%2==0 else 21
                    pts=[local(q+t,side-z-63) for t,z in [(-12,0),(0,h),(12,0)]]
                    poly(d,pts,bronze)
                    poly(d,[pts[1],local(q,side-63),pts[2]],brass)
                    line(d,pts,oak,2)
    # Retainers and the Crown of the Sundered Star, midnight enamel with
    # a stepped crimson field leading to the aperture behind the throne.
    x,y=iso(-950,-2110)
    for sign in (-1,1):
        for off,c,w in [(133,dark,6),(130,brass,2),(126,oak,3),(121,pale,1),(117,dark,2)]:
            line(d,[(x+off*sign,y-341),(x+off*sign,y+275)],c,w)
        for j in range(-331,252,31):
            pts=[(x+sign*xx,y+j+t) for xx,t in [(114,0),(126,9),(139,0),(126,-9)]]
            poly(d,pts,dark)
            line(d,pts+[pts[0]],brass,2)
            chip(d,x+sign*126,y+j,brass,2)
    for radius,c,width in [(307,oak,7),(303,brass,3),(297,dark,2),(292,bronze,1),
                            (273,brass,3),(264,enamel,6),(251,dark,8),(247,pale,2)]:
        line(d,[curve(i*pi/300,radius) for i in range(601)],c,width)
    for j in range(64):
        t=pi*j/32
        a1,a2=curve(t,274),curve(t,292)
        line(d,[a1,a2],bronze,3)
        if j%4==0:
            pts=[curve(t-.093,238),curve(t,285),curve(t+.093,238),curve(t,189)]
            poly(d,pts,dark)
            line(d,pts+[pts[0]],pale,2)
            poly(d,[curve(t-.044,238),curve(t,266),curve(t+.044,238),curve(t,199)],(142,71,78))
    crest((x,y),1.85,8)
    for i,(u,v,r) in enumerate(NESTS):
        crest(iso(u,v),.97,5+i)
    crest(iso(0,920),1.04,5)
    # The king's broken steps have a raised riser to catch the light.
    for j in range(6):
        w=244-13*j
        p=y-198-15*j
        for off,c,width in [(2,dark,4),(0,bronze,2),(-2,pale,1),(-5,oak,1)]:
            line(d,[(x-w,p+off),(x+w,p+off)],c,width)
        for side in (-1,1):
            line(d,[(x+w*side,p),(x+(w-13)*side,p-15)],bronze,2)



def deck():
    surface=Image.new("RGB",(W,H),(51,49,59))
    d=ImageDraw.Draw(surface)
    mask=Image.new("L",(W,H))
    m=ImageDraw.Draw(mask)
    for room in AREAS: poly(m,shape(room),255)
    for i,area in enumerate(AREAS):
        # Bridges only pave the clear strip between their two abutments.
        a,b,r,s=area
        turn=(s-b>r-a if area in BRIDGES else bool(i%2))
        if turn: a,b,r,s=b,a,s,r
        if area in BRIDGES:
            for room in ROOMS:
                l,k,j,h=room
                if turn: l,k,j,h=k,l,h,j
                if k<b and s<h:
                    if l<a<j: a=j+1
                    if l<r<j: r=l-1
        # Roman bond on the sun terrace, long slate in the vault, larger
        # hand-set slabs in the choir and the coronation hall.
        courses=[(20,31,28,47),(21,31,41,57),(24,30,30,45),
                 (25,34,32,55),(26,35,38,57),(19,29,25,42)]
        low,high,short,long=courses[i] if i<6 else ((21,27,36,49) if area in BRIDGES else (19,29,25,44))
        for y,z in cells(b,s,low,high):
            for x,q in cells(a,r,short,long):
                slab(d,x,y,q,z,turn)
    # Shade in horizontal bands to bound memory while retaining continuous
    # noise over the whole scene. The seam mask lets moss collect in joints.
    marks=details()
    broad=noise(W,H,172,1)
    cover=noise(W,H,87,2)
    mid=noise(W,H,22,3)
    small=noise(W,H,6,4)
    fine=noise(W,H,2,5)
    distance=np.asarray(mask.resize((W//8,H//8)).filter(ImageFilter.GaussianBlur(6)).resize((W,H)))
    for y in range(0,H,128):
        region=(0,y,W,y+128)
        a=np.s_[y:y+128,:]
        data=np.asarray(surface.crop(region)).astype(np.float32)
        # A separate palette, light direction and vegetation for each court.
        # Large shapes first. Fine weathering is clustered on the high values
        # of those shapes to leave a clean quiet backdrop under the actors.
        X=np.arange(W,dtype='f')[None,:]-ANCHOR[0]
        Y=np.arange(y,y+128,dtype='f')[:,None]-ANCHOR[1]
        joints=np.clip((70-data[:,:,0])/17,0,1)
        edge=np.clip((255-distance[a].astype('f'))/106.,0,1)
        grain=small[a]*.64+fine[a]*.36
        veins=(cover[a]-.5)*.49+(mid[a]-.5)*.25+(grain-.5)*.4
        shade=(broad[a]-.5)*25+(mid[a]-.5)*11+(np.floor(grain*5)-2)*3.1
        shade+=np.maximum(0,(mid[a]-.72))*14
        density=veins+edge*.31+joints*.105
        luma=(shade+veins*19+fine[a]*5)-edge*6
        under=data+(shade-edge*14)[:,:,None]
        # Midnight blue to one side of the stones, rose and honey in the light.
        under+=np.array([-18,-19,-10],dtype='f')
        under+=(cover[a]-.5)[:,:,None]*np.array([17,11,-9],dtype='f')
        mossy=np.zeros_like(under)+np.array([39,56,35],np.float32)
        floor_palettes=[(5,4,-1), (2,-6,16),(19,5,-4),(-8,6,9),(-19,-21,-8),(-7,12,-4)]
        plants=[(7,5,-4),(2,-14,20),(26,-5,-9),(-9,2,9),(20,-24,8),(-7,7,-4)]
        for i,(u,v,r) in enumerate(COURTS):
            dx=X-u+v
            dy=Y*2.-u-v
            dd=np.abs(dx)+np.abs(dy)
            q=np.minimum(1,np.maximum(0,(3.27-dd/r)*.88))
            under+=q[:,:,None]*np.array(floor_palettes[i],dtype='f')
            mossy+=q[:,:,None]*np.array(plants[i],'f')
            density+=q*[.005,-.017,-.052,-.026,-.099,.171][i]
            if i in (0,1,2,3):
                # Feet polish the midline, plants intrude from the corners.
                traffic=np.clip((1.-(.78*dx*dx+dy*dy)/(r*r))*.94,0,1)
                density-=traffic*(.138 if i==0 else .092)
                verge=(np.abs(dx)+np.abs(dy))/r
                density+=np.maximum(.0,1.-np.abs(verge-1.68)*2.1)*(.057 if i!=2 else .035)
            # Shafts of light catch individual facets in the floor.
            if i==4:
                carpet=np.clip((127.-np.abs(dx))*.19+veins,0,1)*np.clip((625.-np.abs(dy))*.05,0,1)
                under+=carpet[:,:,None]*np.array([32,-9,-5],dtype='f')
            if i==5:
                # The garden has worn stepping stones across the fern meadow.
                trail=np.minimum(np.abs(dx+.84*dy+42*np.cos(dy*.012)),np.abs(dx-.96*dy))
                density-=q*.29*np.clip(1.-trail/111,0,1)
                density-=q*.45*np.clip(1.-(dx*dx+dy*dy)/18600,0,1)
            spot=np.maximum(0,1.08-(dx*dx+dy*dy)/(r**2*2.7))
            under+=spot[:,:,None]*np.array([14,12,9],dtype='f')
            mossy+=spot[:,:,None]*np.array([6,8,1],dtype='f')
        # Shadows of the old clerestory. A torn blue veil moves out of the
        # sapphire end of the church, amber at the opposite end of the glass.
        light=np.sin(X*.008+Y*.018+broad[a]*.62+small[a]*.05)*1.62
        light=np.clip(light,-.97,.78)
        under+=light[:,:,None]*np.array([7.,5.2,2.1],dtype='f')
        moss=np.clip((density-.116)*12,0,1)
        # Shadow under the leading edge, then tiny raised islands pick up
        # light. The seam direction is tied to the same field on each slab.
        lip=np.clip((density-.086)*34,0,1)*(1.-moss)
        top=np.clip((density-.16)*32,0,1)*np.clip((.258-density)*17,0,1)
        under-=lip[:,:,None]*[13,14,9]
        mossy+=top[:,:,None]*[6,8,2]
        alpha=moss[:,:,None]
        mossy+=luma[:,:,None]-joints[:,:,None]*9.
        mossy+=np.floor((grain-.41)*7)[:,:,None]*[2,3,1]
        mossy+=np.clip((grain-.69)*7,0,1)[:,:,None]*np.array([11,9,0],dtype='f')
        design=np.asarray(marks.crop(region))
        wear=np.clip(mid[a]*.25+small[a]*.32+.34*fine[a]+.265,0,.91)
        wear*=np.minimum(1,np.maximum(.24,(data[:,:,0]-42)/28))
        wear*=design[:,:,0]>0
        under=under*(1-wear[:,:,None])+(design+shade[:,:,None]+light[:,:,None]*7)*wear[:,:,None]
        result=(1-alpha)*under+alpha*mossy
        result-=edge[:,:,None]*np.array([8.,7.,6.],np.float32)
        surface.paste(Image.fromarray(np.uint8(result.clip(0,255))),region)
    surface.putalpha(mask)
    from wear import paint
    paint(surface)
    d=ImageDraw.Draw(surface)
    saved=rng.getstate()
    for edge in (Edge(area,spec,area in BRIDGES) for area in AREAS for spec in edges(area,AREAS)):
        for j in range(floor(edge.n/35)):
            c=R(18,65)
            a=U(1,edge.n)
            for n in range(R(2,7)):
                x,y=edge.deck(a+R(-14,14),c+R(-8,8))
                if not surface.getpixel((x,y))[3]:continue
                under=surface.getpixel((x,y))[:3]
                if n%4==2:
                    chip(d,x,y,rgb(under,R(0,12)),R(1,2))
                else:
                    line(d,[(x,y),(x+R(1,3),y-1)],rgb(under,R(-17,20)))
    rng.setstate(saved)
    return surface


def brick(d,e,a,b,z,h,c):
    # Vertically laid masonry. Front faces fall into a blue reflected
    # light, with rough mortar, stepped chips and occasional split blocks.
    n=R(0,3)
    t=R(0,2)
    u=R(0,3)
    v=R(0,2)
    coords=[(a+n,z),(b-t,z),(b,z+t),(b,z+h-u),(b-u,z+h),
            (a+v,z+h),(a,z+h-v),(a,z+n)]
    p=[e.point(*ab) for ab in coords]
    poly(d,p,c)
    line(d,p[:3],rgb(c,R(3,10)))
    line(d,p[3:7],rgb(c,-R(2,7)))
    if R(0,2)==0:
        x=R(a,b)
        line(d,[e.point(x,z),e.point(x-2,z+3),e.point(x+1,z+h//2)],rgb(c,-10))
    if R(0,1):
        p=e.point(R(a,b),R(z,z+h))
        line(d,[p,add(p,2,1)],rgb(c,4))


def arch(e,d,lo,hi):
    # Intrados and laid voussoirs follow the span, including the offset
    # edge of the inner vault as the footbridge recedes from the eye.
    def arc(x,y,half,height):
        return [e.point(x+half*cos(i*pi/40),y-height*sin(i*pi/40)) for i in range(41)]
    x=(lo+hi)/2
    r=(hi-lo)/2
    h=min(107,r*.89)
    s=42+h
    # The deep reveal of the tunnel runs under the road.
    for j in range(26,0,-1):
        t=arc(x+e.slope*1.9*j,s+j*.53,r,h)
        line(d,t,rgb((9,13,22),-j*.22),4)
    line(d,arc(x,s,r,h),(10,13,19),6)
    count=int((2*r+h)/18)|1
    for i in range(count):
        a,b=pi*i/count,pi*(i+1)/count
        w=24 if i==count//2 else R(14,18)
        def p(t,W):
            return e.point(x+(r+W)*cos(t),s-(h+W)*sin(t))
        pts=[p(a,0),p(a,w),p(b,w),p(b,0)]
        c=rgb((55,64,69),R(-6,6)-25*abs(cos(a)))
        poly(d,pts,c)
        line(d,pts[:2],rgb(c,-13))
        line(d,pts[1:3],rgb(c,7))
        line(d,[pts[0],pts[3]],rgb(c,-8))


def undercroft(e,d):
    """Eroded basalt tapers into the sky below the remaining brick courses."""
    if e.bridge or e.n<7: return
    base=(18,23,39) if e.axis else (23,30,42)
    # A scalloped lower contour, including a few more distant splinters.
    size=U(30,65)
    swell=U(11,24)
    curve=U(0,6)
    def height(s):
        return 121+sin(s/size+curve)*swell+sin(s/22.45-curve)*16
    for layer in (1,0):
        for a,b in cells(0,e.n,9+layer*7,41+layer*9):
            c=mix(base,(33,28,69),.76*layer)
            r=b-a
            l=R(65,90)
            z=height(a)+R(-13,15)+layer*15
            if R(0,7)==0: z+=R(20,46)
            def p(t,y): return e.point(a+r*t,y)
            pts=[p(0,l),p(1,l),p(1,z-19),p(.83,z-14),p(.61,z),p(.3,z-3),p(.25,z-13),p(0,z-21)]
            poly(d,pts,rgb(c,-10))
            poly(d,[p(0,l+13),p(.57,l),p(.44,z-15),p(.28,z-5),p(.21,z-16),p(0,z-22)],c)
            poly(d,[p(.60,l+3),p(.88,l+6),p(.85,z-18),p(.56,z-3)],rgb(c,-4))
            line(d,[p(.83,z-14),p(.61,z),p(.32,z-5)],rgb(c,5))
            if R(0,2): line(d,[p(.14,z-29),p(.26,z-22),p(.36,z-10)],rgb(c,5),2)
            for i in range(R(0,4)):
                off=R(4,26)
                s=U(.12,.89)
                t=U(.03,.16)
                poly(d,[p(s-t,z+off),p(s,z+off-3),p(s+t,z+off),p(s,z+off+R(3,10))],c)
    # Small glyph lights on the colder, deeper stone.
    if e.n>63 and R(0,2):
        c=R(33,e.n-21)
        for i in range(R(1,3)):
            c+=R(-14,14)
            z=height(c)+R(7,28)
            a=e.point(c,70)
            b=e.point(c-1,z)
            line(d,[a,e.point(c+1,96),b],(11,16,30),2)
            x,y=b
            poly(d,[(x,y-6),(x+3,y),(x,y+8),(x-3,y)],(43,54,76))
            line(d,[(x,y-5),(x-1,y),(x,y+3)],(72,113,141))


def recesses(e,d):
    if e.bridge or e.n<115: return
    # Deep lancets beneath the sanctuary. Some have a single lit pane.
    fade=(9,14,25)
    for x in range(R(28,78),e.n-24,R(66,78)):
        r=R(7,11)
        def lancet(dx,dy):
            return [e.point(x+(r+dx)*s,y+dy) for s,y in
                    [(-1,84),(-1,42),(-.83,37),(0,28),(.83,37),(1,42),(1,84)]]
        for c0,w in [((8,13,22),6),((37,45,54),4),((66,68,67),1)]:
            line(d,lancet(2,0),c0,w)
        poly(d,lancet(-1,3),fade)
        line(d,lancet(0,0),(12,17,25),2)
        line(d,lancet(-2,3)[:4],(46,45,54))
        e.quad(d,x-r-3,x+r+3,84,86,(46,50,53))
        if not R(0,4):
            flame=R(66,111)
            for i in range(0,25):
                a=mix((flame,round(flame*.67),36),fade,i/24)
                line(d,[e.point(x-2,45+i),e.point(x+3,45+i)],a)
            line(d,[e.point(x,38),e.point(x,77)],fade,2)
            line(d,[e.point(x-r+2,52),e.point(x+r-2,52)],fade,2)
    for z,col,w in [(16,(10,18,30),3),(18,(59,61,61),1),(20,(13,21,32),1)]:
        line(d,[e.point(0,z),e.point(e.n,z)],col,w)


def garland(e,d):
    # Swags of tiny dark glossy leaves clinging below the coping. Intermittent
    # long strings are reserved for piers so the open arch silhouette survives.
    if e.n<28: return
    for i in range(max(1,e.n//80)):
        s=R(10,e.n-9)
        length=R(27,91) if not e.bridge else R(15,35)
        n=R(6,14)
        for j in range(n):
            pos=min(max(s+round(rng.gauss(0,11)),2),e.n-2)
            h=int(length*U(.22,1.15))
            points=[e.point(pos+sin(q*.13+i+j)*3+sin(q*.08)*3,q-6) for q in range(0,h+1,3)]
            if len(points)<2:continue
            line(d,points,(13,21,24),2)
            for k,(x,y) in enumerate(points):
                if not R(0,2): continue
                sign=(-1)**k
                r=R(2,5) if k<len(points)*.55 else 2
                t=k/len(points)
                c=mix(rng.choice([(55,65,41),(46,65,49),(67,75,43)]),(10,22,32),t)
                poly(d,[(x,y+1),(x+sign*r,y),(x+sign*(r+1),y+r),(x+sign,y+r-1)],c)
                line(d,[(x,y+1),(x+sign*r,y)],rgb(c,11))
                if h>40 and R(0,24)==0: chip(d,x,y,(121,129,86),1)


def brickwork(e,d):
    if e.n<=2:return
    # Pier depth varies in broad ledges. Short missing courses break the
    # lower silhouette against the sky rather than drawing a straight skirt.
    left=bool(e.axis)
    base=(39,44,55) if left else (48,56,62)
    step=R(20,41)
    if e.bridge:
        count=max(1,round(e.n/252))
        every=e.n/count
        radius=(every-64)*.5
        arches=[((j+.5)*every,radius) for j in range(count) if radius>36]
    else: arches=[]
    heights=[R(71,122) for j in range(e.n//step+2)]
    def floor_y(x):
        if not e.bridge: return heights[int(x//step)]
        for center,r in arches:
            if abs(center-x)<=r:
                h=min(107,r*.89)
                return 42+h-h*sqrt(1-((center-x)/r)**2)
        return 175
    for k in range(e.n):
        line(d,[e.point(k),e.point(k,floor_y(k))],(11,14,23))
    y=4
    while y<170:
        h=R(9,14)
        for a,b in cells(0,e.n,13,31):
            x=(a+b)*.5
            if y+h>floor_y(x)+3: continue
            c=mix(base,(8,13,24),min(1,y/124)**.8)
            brick(d,e,a,b-2,y,h-2,rgb(c,R(-7,7)))
        y+=h
    for center,r in arches:
        arch(e,d,center-r,center+r)
    for y,h,shade in [(0,13,(18,24,32)),(2,9,base)]:
        e.quad(d,0,e.n,y,y+h,shade)
    for a,b in cells(0,e.n,18,40):
        brick(d,e,a,b-1,2,9,rgb(base,R(0,9)))


def coping(e,d):
    # The low stone curb gives the road a clean walkable silhouette.
    # A few broken courses and missing blocks let the soil spill over it.
    if e.n<=2:return
    q=R(25,65)
    rhythm=[R(0,8) for i in range(e.n//q+1)]
    for a,b in cells(0,e.n,17,29):
        b-=1
        rubble=not e.bridge and rhythm[a//q]<=3
        height=R(9,12) if e.bridge else R(4,8)
        width=9 if e.bridge else 7
        if rubble: height,width=R(0,3),R(3,6)
        c=rgb((81,84,86) if e.bridge else (77,78,79),R(-9,6))
        if not e.front: c=rgb(c,4)
        l=width if not e.front else -2
        k=-2 if not e.front else width
        j=e.deck(a,k,height)
        h=e.deck(b,k,height)
        p=e.deck(b,l,height)
        r=e.deck(a,l,height)
        poly(d,[r,p,add(p,0,height+2),add(r,0,height+2)],rgb(c,-39))
        poly(d,[r,j,add(j,0,height+2),add(r,0,height+2)],rgb(c,-28))
        line(d,[r,add(r,0,height+2)],rgb(c,-50))
        poly(d,[j,h,p,r],c)
        line(d,[j,h],rgb(c,R(10,22)))
        line(d,[r,p],rgb(c,-16))
        line(d,[j,r],rgb(c,-21))
        if R(0,2)==0:
            s=R(a,b)
            line(d,[e.deck(s,k,height),e.deck(s+2,(l+k)/2,height),e.deck(s,l,height)],rgb(c,-24))
        if rubble:
            for i in range(R(1,4)):
                p=e.deck(U(a,b),R(1,18))
                chip(d,*p,rgb(c,-3),R(1,3))
        if R(0,2)==0:
            s=R(a,b)
            length=R(4,18)
            for i in range(R(4,10)):
                x,y=e.deck(s+R(-6,6),U(-1,width+5),height)
                color=rgb((51,64,43),R(-12,10))
                ellipse(d,x,y, R(1,4),R(1,2),color)
                if i%4==0:
                    line(d,[(x,y+1),(x-1,y+length*.4),(x+1,y+length)],rgb(color,-11),2)


def support(e,d,s):
    # Projecting stone string courses, yellow lichen in the recesses.
    for y,h,w in [(48,110,13),(36,15,16),(31,6,19),(23,11,16),(16,7,18),(14,3,20),(4,11,15)]:
        near=(57,65,68) if not e.axis else (34,38,47)
        c=mix(near,(7,9,16),min(y/134,1))
        lft=e.point(s-w,y+7)
        rgt=e.point(s+w,y+7)
        outer=add(lft,-10,-5) if not e.axis else add(rgt,10,-5)
        adj=lft if not e.axis else rgt
        poly(d,[outer,adj,add(adj,0,h),add(outer,0,h)],rgb(c,-11 if not e.axis else 8))
        poly(d,[lft,rgt,add(rgt,0,h),add(lft,0,h)],c)
        line(d,[lft,rgt],rgb(c,-16))
        line(d,[add(lft,0,1),add(rgt,0,1)],rgb(c,9))
        if h>60:
            for j in range(0,102,12):
                k=mix(c,(6,11,22),j/95)
                a=add(lft,0,j)
                b=add(rgt,0,j)
                poly(d,[a,b,add(b,0,12),add(a,0,12)],k)
                line(d,[a,b],rgb(k,-7))
                line(d,[add(a,1,0),add(a,1,12)],rgb(k,4))
    x,y=e.point(s,32)
    for w,col in [(6,(13,21,30)),(4,(120,101,64)),(3,(36,42,38)),(1,(87,125,110))]:
        poly(d,[(x,y-w*2),(x+w,y),(x,y+w*2),(x-w,y)],col)


def post(e,d,s):
    # A squat broken end cap at the entrances rather than a full rail.
    x,y=e.deck(s,5,0)
    for i,(z,w,h) in enumerate([(0,14,4),(4,12,4),(8,10,14),(22,12,3),(25,10,4)]):
        c=rgb((68,77,82),R(-8,7))
        def q(i,j):return (x+i,y-z+j)
        a,b,j=q(-w,0),q(0,w//2),q(w,0)
        l,r,t=q(-w,-h),q(0,w//2-h),q(w,-h)
        poly(d,[a,b,j,t,r,l],rgb(c,-37))
        poly(d,[r,b,j,t],rgb(c,-12))
        poly(d,[l,r,t,q(0,-h-w//2)],rgb(c,11))
        line(d,[l,r,t],rgb(c,17))
        line(d,[a,b,j],rgb(c,-39))
        if i==2:
            line(d,[q(-w+3,-2),q(-w+3,-12)],rgb(c,-41),2)
            line(d,[q(w-3,-2),q(w-3,-12)],rgb(c,-32),2)


def branch(d,points,width,light,base=(64,52,47)):
    ends=[]
    for i in range(len(points)-1):
        a,b=points[i],points[i+1]
        w=max(1,int(width*(1-i/(len(points)-1))))
        ends.append((a,b,w))
    for k in (0,1,2,3):
        for i,(a,b,w) in enumerate(ends):
            if k and w<3:continue
            if k==0: c=(10,13,20) if light>=1. else (32,30,31)
            elif k==1: c=rgb(base, -27-light*i)
            elif k==2: c=rgb(base, -8-light*i)
            else: c=rgb(base, 17-light*i)
            width0=[w+(2 if light>=1. else 1),w,max(1,w*2//3),max(1,w//4)][k]
            x=[0,0,-w*.12,-w*.19][k]
            y=[0,0,-w*.12,-w*.27][k]
            line(d,[add(a,x,y),add(b,x,y)],c,width0)
            if w>5:ellipse(d,a[0]+x,a[1]+y,width0*.5,width0*.5,c)


def growth(e,d):
    if e.n<60:return
    if e.bridge:
        # Wind-broken creepers hang in loose curves beneath the arch.
        for j in range(R(1,2)):
            start=U(1,e.n*.38)
            span=U(.32,.61)*e.n
            depth=R(52,97)
            points=[]
            for k in range(19):
                a=k/18
                p=e.point(start+a*span,sin(a*pi)*depth+9)
                points.append(p)
                if k%4==1:
                    n=R(12,48)
                    line(d,[p,add(p,0,9),add(p,-3,n*.5),add(p,1,n)],(12,19,23),2)
                    for i in range(4):
                        x,y=add(p,R(-3,4),U(0,n))
                        poly(d,[(x-3,y-3),(x+2,y),(x,y+6)],(16,26,26))
            branch(d,points,4,1.3,(36,43,33))
    else:
        for i in range(max(1,e.n//173)):
            x=R(15,e.n-15)
            base=e.deck(x,0,4)
            # A broad knot branches both along the paving and down the wall.
            for j in range(R(2,4)):
                turn=rng.choice([-1,1])
                pts=[base]
                mod=U(0,6)
                for k in range(R(4,8)):
                    s=x+turn*(sin(k*.88+mod)*9+k*2)
                    pts.append(e.deck(s,7+7*k,5))
                branch(d,pts,R(5,9),.43,(77,67,48))
            for j in range(R(2,4)):
                pts=[base]
                turn=rng.choice([-1,1])
                amount=R(9,18)
                mod=U(0,6)
                for k in range(amount):
                    pts.append(add(base,turn*(sin(k*.58+mod)*13+k*2)+R(-2,2),8+9*k))
                branch(d,pts, R(7,15),2.6,(75,61,46))
                for k in range(3,len(pts)-4,4):
                    p=pts[k]
                    twig=[p]
                    for xx in range(6):
                        twig.append(add(twig[-1],R(-5,3),R(4,8)))
                    branch(d,twig,3,3.,(57,46,37))
            foliage(d,base,R(21,41))


def foliage(d,base,size):
    for j in range(R(26,41)):
        start=add(base,R(-size,size),R(-size//3,size//3))
        color=rgb((42,55,33),R(-11,9))
        ellipse(d,*start,R(2,5),R(1,4),color)
        line(d,[start,add(start,3,-2)],rgb(color,17))
    length=R(7,23)
    for j in range(R(8,15)):
        p=add(base,R(-size,size),1)
        dy=R(0,length)*2
        line(d,[p,add(p,-2,dy//2),add(p,1,dy)],(29,40,30),2)
        for k in range(6):
            x,y=add(p,R(-2,2),R(0,dy))
            c=rgb((42,59,39),R(-19,12))
            poly(d,[(x-3,y-2),(x+3,y),(x,y+5)],c)
            line(d,[(x-2,y-2),(x,y)],rgb(c,12))


def render():
    from span import crown,rail,lanterns
    pendants=[]
    rng.seed(seed)
    pieces=[Edge(room,e,room in BRIDGES) for room in AREAS for e in edges(room,AREAS)]
    pieces.sort(key=lambda e:e.point(e.n/2)[1])
    sides=Image.new("RGBA",(W,H))
    d=ImageDraw.Draw(sides)
    for e in pieces:
        if e.front:
            undercroft(e,d)
            brickwork(e,d)
            recesses(e,d)
            if e.bridge:
                growth(e,d)
                for s in (16,e.n-16):support(e,d,s)
                crown(e,d,pendants)
            else:
                for s in range(R(66,160),e.n-34,186):
                    if R(0,2): support(e,d,s)
    surface=deck()
    from dressing import emit, gild
    emit()
    gild(surface)
    from polish import bind
    glaze=bind(surface,noise)
    # Ground lights follow deck edges. A second channel carries crevices
    # and worn stone into the moving sigils without a screen copy.
    small=surface.resize((W//4,H//4), Image.Resampling.BOX)
    field=Image.merge("RGB",(small.getchannel("A"),small.convert("L"),glaze))
    field.save(ART/'surface.png',compress_level=7)
    sides.paste(surface,mask=surface)
    for e in pieces:
        coping(e,d)
        if e.front and not e.bridge:
            roots=Image.new("RGBA",(W,H))
            growth(e,ImageDraw.Draw(roots))
            # The next platform may cross beneath a root. Only keep pixels
            # over walkable ground where the knot meets its own ledge.
            guard=surface.getchannel("A")
            e.quad(ImageDraw.Draw(guard),-16,e.n+16,-110,26,0)
            alpha=np.minimum(np.asarray(roots.getchannel("A")),255-np.asarray(guard))
            sides.paste(roots,mask=Image.fromarray(alpha))
        if e.front:garland(e,d)
        if e.bridge:
            post(e,d,7)
            post(e,d,e.n-7)
            rail(e,d)
            if e.front:
                for s in range(R(38,63),e.n-19,97):foliage(d,e.point(s,1),R(7,16))
    lanterns(pendants)
    return sides


if __name__=="__main__":
    result=render()
    result.save(ART/'paving.png',compress_level=4)
