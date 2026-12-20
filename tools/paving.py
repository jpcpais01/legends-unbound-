"""Stonework of Starfall. Regenerate with python tools/paving.py.
The same isometric rectangles describe walkable space and its masonry.
The map is drawn entirely in integer pixels; no source textures needed.
"""
from pathlib import Path
from random import Random
from math import sin, cos, pi, sqrt, ceil, floor
import numpy as np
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

W,H=3840,3072
ANCHOR=(1664,2048)
COURTS=[(0,0,320),(-950,0,307),(0,-950,320),(-950,-950,350),
        (-950,-2110,440),(0,920,260)]
ROOMS=[(u-s,v-s,u+s,v+s) for u,v,s in COURTS]
BRIDGES=[(-700,-102,-255,102),(-101,-710,101,-259),
         (-1052,-680,-848,-240),(-670,-1050,-253,-850),
         (-1065,-1760,-835,-1220),(-88,250,88,735)]
AREAS=ROOMS+BRIDGES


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
    poly(d,face,rgb(c,-37))
    poly(d,[(x,y-1) for x,y in face],c)
    pts=[(x,y-1) for x,y in face]
    line(d,[pts[7],pts[0],pts[1]],rgb(c,18 if not turn else 6))
    line(d,[pts[5],pts[6],pts[7]],rgb(c,6 if not turn else 18))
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
    return marks


def deck():
    surface=Image.new("RGB",(W,H),(42,39,47))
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
        for y,z in cells(b,s,15,25):
            for x,q in cells(a,r,17,36):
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
        joints=np.clip((67-data[:,:,0])/16,0,1)
        edge=np.clip((255-distance[a].astype('f'))/107.,0,1)
        # Cool stone, aged ochre, pockets of darker forest moss.
        shade=((broad[a]-.5)*28+(mid[a]-.5)*17+(small[a]-.5)*7+(fine[a]-.5)*4)
        veins=((cover[a]-.5)*.49+(mid[a]-.5)*.28+(small[a]-.5)*.25+(fine[a]-.5)*.145)
        density=veins+edge*.25+joints*.089
        moss=np.clip((density-.093)*10,0,1)
        luma=(shade+veins*19+fine[a]*5)-edge*6
        under=data+(shade-edge*18)[:,:,None]
        under[:,:,0]+=(cover[a]-.5)*11
        under[:,:,1]+=(cover[a]-.5)*8
        under[:,:,2]+=(.5-cover[a])*15
        alpha=moss[:,:,None]
        mossy=np.array([47,60,33],np.float32)+luma[:,:,None]-joints[:,:,None]*13
        design=np.asarray(marks.crop(region))
        wear=np.clip(mid[a]*.48+small[a]*.44+.4*fine[a]-.23,0,.7)
        wear*=np.minimum(1,np.maximum(.1,(data[:,:,0]-48)/22))
        wear*=design[:,:,0]>0
        under=under*(1-wear[:,:,None])+(design+shade[:,:,None])*wear[:,:,None]
        result=(1-alpha)*under+alpha*mossy
        # A gentle center-to-edge rolloff and reflected color separate
        # the lamplit courtyards even where the environment is in shadow.
        X=np.arange(W,dtype='f')[None,:]-ANCHOR[0]
        Y=np.arange(y,y+128,dtype='f')[:,None]-ANCHOR[1]
        colors=[(4,3,1),(3,-2,7),(8,3,-4),(-4,-1,3),(1,-4,4),(-4,4,0)]
        result+=np.array([-19,-18,-16],dtype='f')
        for (c1,c2,r),col in zip(COURTS,colors):
            dd=((X-c1+c2)/(r*1.41))**2+((2*Y-c1-c2)/(r*1.39))**2
            q=np.maximum(0,(1.75-dd)*.63)
            result+=q[:,:,None]*(np.array(col,dtype='f')+12.)
        band=np.clip(np.sin(X*.008+Y*.018+broad[a]*.72)*1.6+.1,-.95,.76)
        result+=band[:,:,None]*np.array([4.5,4.,1.],dtype='f')
        surface.paste(Image.fromarray(np.uint8(result.clip(0,255))),region)
    surface.putalpha(mask)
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
    heights=[R(83,161) for j in range(e.n//step+2)]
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
    rng.seed(seed)
    pieces=[Edge(room,e,room in BRIDGES) for room in AREAS for e in edges(room,AREAS)]
    pieces.sort(key=lambda e:e.point(e.n/2)[1])
    sides=Image.new("RGBA",(W,H))
    d=ImageDraw.Draw(sides)
    for e in pieces:
        if e.front:
            brickwork(e,d)
            if e.bridge:
                growth(e,d)
                for s in (16,e.n-16):support(e,d,s)
            else:
                for s in range(R(66,160),e.n-34,186):
                    if R(0,2): support(e,d,s)
    surface=deck()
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
        if e.bridge:
            post(e,d,7)
            post(e,d,e.n-7)
            if e.front:
                for s in range(R(38,63),e.n-19,97):foliage(d,e.point(s,1),R(7,16))
    return sides


if __name__=="__main__":
    result=render()
    result.save(ART/'paving.png',compress_level=4)
