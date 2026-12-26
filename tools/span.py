"""Hand-set ornament for all thirteen crossings of the Spire.

Everything is constructed on the actual abutments of a span. Only a
short silhouette rises above a foreground kerb, keeping feet visible.
"""
from random import Random
from math import cos,sin,pi
from PIL import Image,ImageDraw
from plan import BRIDGES, ANCHOR, ROOT
import json

ART=ROOT/'art'
# Brass, glass, reflected light. Cold lamps towards the lunar gate and
# the fountain, warm lamps towards the choir, scarlet at the throne.
HUES=[
    ('795574','a96fd6','e8b3fc'),('87603e','eda647','fff2a1'),
    ('535073','798be4','b0f2ff'),('5b685c','5ed6cf','b3fdef'),
    ('876341','cc4759','ffc087'),('516f61','42d7bb','b0f7d1'),
    ('63436a','9a57dc','ecbbfc'),('805437','e38a2d','ffefa4'),
    ('4c6963','4eb6b7','b6f9fd'),('63475c','e77d9e','ffe2b7'),
    ('47716d','32c7bd','c3ffd8'),('364766','5563d2','c2eefa'),
    ('476785','989cdb','ffdbf4')]
DARK=(9,11,25)
COLD=(19,26,38)


def col(c,v=0):
    return tuple(min(252,max(4,round(q+v))) for q in c)


def palette(i):
    return [tuple(bytes.fromhex(c)) for c in HUES[i]]


def pin(x,y):
    return round(x),round(y)


def lozenge(d,x,y,w,h,dye,border=None):
    d.polygon([(x,y-h),(x+w,y),(x,y+h),(x-w,y)],dye,border)


def corbel(d,e,s,index,direction):
    # The projecting pier tapers to a floating, fluted pendant. Smaller
    # fins bracket the pier on both faces and frame the open intrados.
    r=Random(2359+index*11+direction)
    stone=(42,48,61) if e.axis else (51,61,73)
    copper,glass,rim=palette(index)
    def p(i,z,layer=0):
        x,y=e.point(s+i,z)
        return pin(x+direction*layer,y+layer*.5)
    def stroke(points,c,w=1):
        d.line(points,c,w,joint='curve')
    def edge(y,w,c,width=1,depth=0.):
        stroke([p(-w,y,depth),p(w,y,depth)],c,width)
    def band(y,z,w,w1,c):
        far=8
        k=1 if e.axis else -1
        face=[p(w*k,y),p(w*k,y,far),p(w1*k,z,far),p(w1*k,z)]
        d.polygon(face,col(c,-8),DARK)
        d.polygon([p(-w,y),p(w,y),p(w1,z),p(-w1,z)],c,DARK)
        stroke([p(-w+1,y+1),p(-w1+1,z-1)],col(c,7))
        stroke([p(w-1,y+2),p(w1-1,z-1)],col(c,-5))

    # Thin cantilever first, then a shoulder with a fitted collar.
    y0=161+r.randint(-8,7)
    tip=y0+[59,48,50,45,68,34,40,44,43,45,58,66,54][index]+r.randint(-6,6)
    band(y0-23,tip-12,11,4,(18,24,44))
    d.polygon([p(-14,y0-7),p(14,y0-7),p(2,tip),p(-3,tip+7)],(22,28,48),DARK)
    d.polygon([p(-11,y0),p(0,y0),p(-3,tip+5)],(33,41,57))
    for k in (-8,-4,4,8):
        stroke([p(k,y0),p(k*.33-3,tip-14)],(13,16,30))
    for y,h,rad,c in [(y0-26,15,16,col(stone,-15)),(y0-11,4,19,(49,49,60)),(y0-7,7,17,(28,33,45)),(y0,5,16,(33,37,48)),(y0+5,4,14,col(copper,-26))]:
        band(y,y+h,rad,rad-2,c)
        edge(y+1,rad,col(c,14))
    for dx in [-10,10]:
        stroke([p(dx,55),p(dx,y0-24)],DARK,5)
        stroke([p(dx,55),p(dx,y0-24)],col(stone,-8),3)
        stroke([p(dx-1,59),p(dx-1,y0-29)],stone,1)
    stroke([p(-6,66),p(0,51),p(6,66),p(6,y0-31),p(-6,y0-31),p(-6,66)],DARK,2)
    for dx in [-4,0,4]:
        stroke([p(dx,68-abs(dx)),p(dx,y0-36)],col(copper,-43 if dx else -15))
    for z in [82,105]:
        x,y=p(0,z)
        lozenge(d,x,y,6,14,DARK,copper)
        lozenge(d,x,y,3,7,col(glass,-78))
        stroke([(x,y-3),(x-1,y+3)],col(glass,-43))
    x,y=p(0,y0-21)
    for w,h,c in [(10,14,DARK),(8,12,col(copper,-8)),(6,9,COLD),(3,6,col(glass,-57))]:
        lozenge(d,x,y,w,h,c)
    for k in range(19):
        h=r.randint(33,y0-18)
        at=r.randint(-11,11)
        stroke([p(at,h),p(at-1,h+r.randint(0,6))],r.choice([DARK,COLD,col(stone,-17)]))
    x,y=p(-2,tip+12)
    lozenge(d,x,y,3,6,col(glass,-105))
    d.point((x,y),col(rim,-91))


def crown(e,d,pendants):
    if e.n<145:return
    i=BRIDGES.index(e.room)
    rnd=Random(56817+i)
    copper,glass,rim=palette(i)
    for n,sign in [(16,-1),(e.n-16,1)]:
        corbel(d,e,n,i,sign)
    count=max(1,round(e.n/252))
    for j in range(count):
        radius=(e.n/count-64)*.5
        h=min(107,radius*.89)
        center=(j+.5)*e.n/count
        def arc(u,w=0):
            return e.point(center+(radius+w)*cos(pi*u),42+h-(h+w)*sin(pi*u))
        def curve(start,end,w=0):
            return [arc(start+(end-start)*k/94,w) for k in range(95)]
        def pl(a,b,w,c,n=1):
            d.line(curve(a,b,w),c,n)
        # Recessed bronze collar and shadow line, patinated to the area.
        for r,v,width in [(4,-70,3),(3,-48,1),(13,-76,4),(12,-37,1),(17,-47,2)]:
            pl(.11,.89,r,col(copper,v),width)
        n=max(9,round(radius/9))|1
        for k in range(n):
            angle=(k+.5)/n
            if angle<.13 or angle>.87:continue
            u,v=(k+.13)/n,(k+.87)/n
            pts=[arc(u,6),arc(v,6),arc(v,11),arc(u,11)]
            shine=sin(.4*pi+angle*pi/2)*18
            d.polygon(pts,col(copper,-58+shine),DARK)
            d.line(pts[2:],col(copper,-22+shine))
            x,y=arc(angle,8)
            if k%2==0:
                lozenge(d,x,y,3,4,col(copper,-21),DARK)
                d.point((x,y),col(rim,-49))
        # Layered wings under the keystone. The attachment point is
        # exported for the little hanging lamps that sway in the draft.
        x,y=e.point(center,27)
        for side in (-1,1):
            for k in range(3):
                sx=16+9*k
                z=3*k
                points=[e.point(center+side*q,t) for q,t in [(3+9*k,22+z),(sx+8,19+z),(sx+1,26+z),(sx-4,38+z)]]
                d.polygon(points,col(copper,-36),DARK)
                d.line(points[:3],col(copper,-1))
                d.line(points[2:],col(copper,-57))
        for w,h,c in [(15,22,DARK),(14,20,copper),(11,18,col(copper,-48)),(8,15,DARK),(6,11,col(glass,-52)),(3,8,glass)]:
            lozenge(d,x,y,w,h,c)
        d.line((x,y-4,x,y+2),rim)
        pendants.append([i,x-ANCHOR[0],y-ANCHOR[1]+18,rnd.randint(35,81)])
        for k in range(3):
            off=rnd.choice([-1,1])
            r0=rnd.randrange(40,59)/100.
            r1=r0+off*.14
            pl(r0,r1,12,col(glass,-99))
            if i in (0,5,6,8):
                for _ in range(6):
                    a,b=arc(rnd.uniform(r0,r1),rnd.uniform(6,17))
                    d.line((a,b,a+off*2,b-2),(48,57,38),2)
                    d.point((a+1,b-1),(74,77,52))


def rail(e,d):
    if e.n<150:return
    i=BRIDGES.index(e.room)
    bronze,glint,tip=palette(i)
    rng=Random(401+i*41+bool(e.front))
    post=21 if e.front else (44 if i==4 else 36)
    gap=(61 if i in (0,5,8) else 47)
    count=max(3,round((e.n-24)/gap))
    span=(e.n-24)/count
    def p(s,z=0):return e.deck(12+s*span,4,z+10)
    # The rail is socketed into individual curb stones. A dark worn
    # channel runs along the capstone, then a line catches the sky.
    for k in range(count):
        d.line([p(k),p(k+1)],DARK,5)
        d.line([p(k,1),p(k+1,1)],col(bronze,-37),2)
        d.line([p(k,2),p(k+1,2)],col(bronze,1))
    def rod(pts,c,w=1):
        d.line(pts,c,w,joint='curve')
    def edge(a,b,z,c,w=1):
        rod([p(a,z),p(b,z)],c,w)
    def folded(s,t):
        x,y=p(s,post)
        r=4 if e.front else 6
        for sign in (-1,1):
            v=2*r
            a=sign*r
            rod([(x,y),(x+a,y+4),(x+a,y+2*r)],col(bronze,-29),2)
            rod([(x,y-2),(x+a,y+2),(x+a,y+v)],col(bronze,12))
        lozenge(d,x,y,r,t,DARK,bronze)
        lozenge(d,x,y,r-2,t-3,col(glint,-65))
        rod([(x,y-2),(x,y+2)],glint)
        rod([(x,y-4),(x-1,y-2)],tip)
    # Garden rail is a vine on the rusted chain. The choir has waist-high
    # fluted slats. A scroll of pearl runs all the way up the last stair.
    ivy=i in (0,5,8)
    steel=i in (1,3,7)
    for k in range(count):
        broken=(i in (0,3,5) and (k==count//2 or (k==0 and e.front)))
        if ivy:
            h=post+1
            r=(9 if e.front else 15)
            def point(s):
                x,y=p(s+k,h-sin(pi*s)*r)
                return x,y
            for z,c,w in [(0,DARK,5),(0,col(bronze,-19),3),(-1,col(bronze,27),1)]:
                t=[point(q/30.) for q in range(31)]
                if broken:t=t[:11] if k%2 else t[21:]
                rod([(x,y+z) for x,y in t],c,w)
                if z:continue
                for off in range(0,len(t),4):
                    x,y=t[off]
                    rod([(x-1,y-2),(x+1,y+2)],col(bronze,-31),2)
            for x,y in t:
                tip_y=y+rng.choice([-1,1])*rng.randrange(1,6)
                l=(x+rng.randrange(-2,5),tip_y)
                c=rng.choice([(37,70,59),(56,77,55),(36,57,38),(46,62,54)])
                d.polygon([(x,y),(x-2,y+2),l,(x+2,y+1)],c)
                d.point(l,col(c,24))
                if rng.randrange(19)==3:
                    d.ellipse((x-2,y-2,x+1,y+2),col(glint,-60))
                    d.point((x,y),tip)
        elif steel:
            for j in range(1,6):
                s=k+j/6
                x,y=p(s,post)
                b=p(s,11)
                glass=col(glint,-54) if j==3 else col(bronze,-36)
                for off,c,w in [(0,DARK,6),(-1,glass,2),(1,bronze,1)]:
                    rod([(x+off,y+1),(b[0]+off,b[1])],c,w)
                if not e.front:
                    lozenge(d,x,y+12,4,8,col(bronze,-7),DARK)
                    lozenge(d,x,y+12,1,3,col(glint,4))
                if j==3 and not e.front:folded(s,8)
            for z,c,w in [(post,DARK,6),(post,col(bronze,20),2),(post-2,col(bronze,-34),2),(12,COLD,3),(13,bronze,1)]:
                if broken and k==0:edge(k,k+.44,z,c,w)
                else:edge(k,k+1,z,c,w)
        else:
            for n in range(3):
                u=k+n/3.
                high=post-6
                curve=[p(u+q/42.,11+(high-10)*sin(q*pi/14.)) for q in range(15)]
                rod(curve,DARK,5)
                rod(curve,col(bronze,9),2)
                if not e.front:
                    v=u+1/6
                    rod([p(v,13),p(v,high)],col(bronze,-24),2)
                    x,y=p(v,21)
                    lozenge(d,x,y,4,6,col(glint,-32),DARK)
                    lozenge(d,x,y-1,2,4,glint)
                    d.point((x-1,y-2),tip)
            for z,c,w in [(post-1,DARK,8),(post-1,col(bronze,-6),5),(post,col(bronze,54),1),(post-2,col(bronze,-47),1)]:
                edge(k,k+1,z,c,w)
    for k in range(count+1):
        x,y=p(k,post)
        a,b=p(k,0)
        # A flared footplate in the same isometric plane as the curb.
        d.polygon([(a-11,b),(a,b-5),(a+11,b),(a+1,b+6)],DARK)
        d.polygon([(a-9,b-1),(a,b-5),(a+9,b-1),(a,b+4)],col(bronze,-35),COLD)
        rod([(a-8,b-1),(a,b+3),(a+9,b-1)],col(bronze,6))
        rod([(a,b+3),(a+7,b)],col(bronze,-24))
        w=4 if e.front else 6
        rim=col(bronze,22)
        d.polygon([(x-w,y),(x+w,y),(a+w,b),(a-w,b)],COLD,DARK)
        for u,c in [(-w+1,rim),(-w+2,col(bronze,-27)),(1,bronze),(w-2,bronze)]:
            rod([(x+u,y),(a+u,b-3)],c)
        for z in [y+2,b-8]:
            rod([(x-w-2,z),(x+w+2,z)],DARK,5)
            rod([(x-w-2,z),(x+w+2,z)],bronze,2)
            rod([(x-w-2,z-1),(x+w+2,z-1)],rim)
        if not e.front and ((k+i)%2==0 or i in [3,4]):
            folded(k,20 if i==4 and k==count//2 else 13)
        else:
            lozenge(d,x,y-1,w+2,4,bronze,DARK)
            rod([(x-w,y-1),(x,y-3),(x+w,y-1)],rim)
            d.point((x,y-2),tip)


class Parapets:
    """Reserve the upright pixels along the bridges, including the returns.

    Keep the painted copy for distant lights and the chart. The game draws
    the strips at the depth of the rail, where they can hide a boot
    without also hiding the face or blocking movement on a narrow deck.
    """
    def __init__(self):
        self.parts=[]
        self.blank=None

    def strike(self,edge,painting,post):
        # Round even the halfway coordinates in world space so that the
        # returned post and the printed post have identical edges.
        e=edge
        if self.blank is None:self.blank=Image.new("RGBA",painting.size)
        x0=2*(int(e.x)//2-15)
        y0=2*(int(min(e.y,e.y+e.slope*e.n))//2-43)
        width,height=e.n+64,e.n//2+120
        d=ImageDraw.Draw(self.blank)
        post(e,d,7)
        post(e,d,e.n-7)
        rail(e,d)
        box=(x0,y0,x0+width,y0+height)
        ink=self.blank.crop(box)
        self.blank.paste((0,0,0,0),box)
        painting.paste(ink,(x0,y0),ink)
        left,top,right,bottom=ink.getbbox()
        assert min(left,top,width-right,height-bottom)>1
        for u in range(left,right,36):
            # Only the two returns of the back rail project in front of
            # a walker on the adjacent terrace. Allow space for a blade.
            if not edge.front and min(u-left,right-(u+36))>148:continue
            bit=ink.crop((u,top,min(u+36,right),bottom)).getchannel("A")
            cut=bit.getbbox()
            if cut is None:continue
            l,t,r,b=cut
            x,y=u+l+x0,top+t+y0
            depth=edge.y+edge.slope*(x+(r-l)*.5-edge.x)
            # Use the projected crown of the stone coping as the foot line.
            self.parts.append((bit.crop(cut),x,y,depth-ANCHOR[1],BRIDGES.index(e.room)))

    def save(self,painting):
        atlas=Image.new("RGBA",(733,2048))
        regions=[]
        x=y=2
        high=0
        for bit,sx,sy,z,road in sorted(self.parts,key=lambda a:-a[0].height):
            w,h=bit.size
            if x+w+2>atlas.width:
                x,y,high=2,y+high+3,0
            assert y+h+2<atlas.height
            atlas.paste(painting.crop((sx,sy,sx+w,sy+h)),(x,y),bit)
            regions.append([x,y,w,h,sx-ANCHOR[0],sy-ANCHOR[1],z,road])
            x+=w+3
            high=max(high,h)
        atlas.crop((0,0,atlas.width,y+high+2)).save(ART/"parapets.png",optimize=True)
        (ART/"parapets.json").write_text(json.dumps(regions,separators=(',',':')))


def lanterns(pendants):
    # A distinct little housing for each district, compact enough to
    # sway from a chain with a single texture and no extra render target.
    out=Image.new("RGBA",(420,4+92*((len(BRIDGES)+2)//3)))
    d=ImageDraw.Draw(out)
    for i in range(len(BRIDGES)):
        bronze,fire,hot=palette(i)
        x=70+(i%3)*140
        y=40+(i//3)*92
        r=[10,11,8,11,12,9,7,10,7,9,10,9,8][i]
        hi=[20,16,19,21,24,16,18,19,17,18,16,21,17][i]
        def p(dx,dy):return pin(x+dx,y+dy)
        def line(pts,c,width=1):d.line([p(*j) for j in pts],c,width,joint='curve')
        def oval(dx,dy,w,h,c,border=None):d.ellipse((p(dx-w,dy-h),p(dx+w,dy+h)),c,border)
        oval(0,-hi-3,3,4,COLD,bronze)
        for side in (-1,1):
            line([(side*3,-hi),(side*(r+3),-10),(side*(r+2),8),(side*3,hi)],DARK,4)
            line([(side*3,-hi),(side*(r+3),-10),(side*(r+1),8),(side*3,hi)],col(bronze,-24),2)
            line([(side*3,-hi),(side*(r+3),-10)],col(bronze,51))
            if i in (0,2,4,6):
                lozenge(d,x+(r+3)*side,y,4,11,COLD,bronze)
                lozenge(d,x+(r+3)*side,y,2,6,col(fire,-61))
        if i%3==1:
            for j in [0,5,9]:
                lozenge(d,x,y,r+2-j,hi-j,col(fire,-84+9*j),DARK if j==0 else None)
        else:
            oval(0,0,r,hi-1,col(fire,-88),DARK)
            oval(0,1,r-2,hi-6,col(fire,-44),bronze)
        for j in [0,1,2]:
            lozenge(d,x,y+2,r-2-2*j,hi-4-3*j,[fire,hot,(244,244,206)][j])
        rod=col(bronze,-29)
        for sign in (-1,1):
            for dy in [9,12]:
                z=dy*sign
                width=r-abs(z)*.23
                line([(-width,z),(width,z)],DARK,3)
                line([(-width,z-1),(width,z-1)],bronze)
                line([(-width,z-2),(0,z-2)],col(bronze,43))
            line([(0,sign*hi),(-r,sign*10),(-r*.57,sign*5)],rod,2)
            line([(0,sign*hi),(r,sign*10),(r*.57,sign*5)],rod,2)
        for dx in [-1,0,1]:
            z=hi+5-(5 if dx else 0)
            line([(dx*4,hi-6),(dx*4,z)],DARK,2)
            lozenge(d,x+dx*4,y+z+1,2,4,bronze)
            d.point(p(dx*4,z+1),fire)
    out.save(ART/'lanterns.png')
    (ART/'pendants.json').write_text(json.dumps(pendants,separators=(',',':'))+'\n')
