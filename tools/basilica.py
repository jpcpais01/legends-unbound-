"""Aurelis. Raised masonry, painted glass and roofs in the map's fixed projection.

The ground anchor is the threshold. Width follows east, depth runs back
along negative south. Heights stay vertical even at the edges of a facade.
"""
from functools import lru_cache
from math import cos, sin, tau, pi
from random import Random

from PIL import Image, ImageDraw

MINSTER_DEPTH = 590
CHAPEL_DEPTH = 340
INK = "131623"
SUN = "fff4b7"
GILT = "dda447"
BRONZE = "87502d"
# Cool, reflected blue in the returns. Honey and parchment in sunlight.
SHADE = "171729 272438 393748 504b59 696372 7d7982 989290 b8aba0 d6c69f".split()
LIGHT = "241e2a 40313a 614748 8c6653 a88469 c7a47a e0bf8c f0d79f fff0bd".split()
TEAL = "122236 1b3042 244354 2b565e 396d71 4b8881 77aca1 a2ccac".split()


@lru_cache(maxsize=None)
def rgb(c, bias=0):
    return tuple(min(255, max(0, v+bias)) for v in bytes.fromhex(c))


class Painter:
    def __init__(self, origin=(550,1000)):
        self.art = Image.new("RGBA", (origin[0]+474, origin[1]+250))
        self.pen = ImageDraw.Draw(self.art)
        self.rng = Random(48553)
        self.origin = origin

    def xy(self, x, y, h):
        return (self.origin[0]+round(x+.8125*y),
                self.origin[1]+round(.75*y-.625*x-h))

    def face(self, x, y, side=False):
        if side:
            return lambda u, h: self.xy(x, y+u, h)
        return lambda u, h: self.xy(x+u, y, h)

    def poly(self, pts, c, bias=0):
        self.pen.polygon(pts, rgb(c, bias))

    def line(self, pts, c, w=1):
        self.pen.line(pts, rgb(c), w)

    def gem(self, p, w, h, c, edge=INK):
        x, y = p
        self.poly([(x-w,y),(x,y-h),(x+w,y),(x,y+h)], edge)
        self.poly([(x-w+2,y),(x,y-h+2),(x+w-1,y),(x,y+h-2)], c)
        self.line([(x-w+2,y),(x,y-h+2),(x+1,y-h+3)], SUN)
        self.line([(x,y-h+3),(x,y+1)], "ffdb6b")

    def band(self, f, u, v, h, colors):
        for j,c in enumerate(colors):
            self.line([f(u,h-j),f(v,h-j)], c)

    def shadow(self,pts,strength):
        # Cast a cool shadow only on existing masonry. No half-alpha
        # fringe may spill across the hard-edged silhouette.
        xs,ys=zip(*pts)
        box=min(xs),min(ys),max(xs)+1,max(ys)+1
        patch=self.art.crop(box)
        stencil=Image.new("L",patch.size)
        ImageDraw.Draw(stencil).polygon([(x-box[0],y-box[1]) for x,y in pts],strength)
        tint=Image.new("RGBA",patch.size,rgb("191832"))
        tint.putalpha(patch.getchannel("A"))
        stencil.paste(0,mask=patch.getchannel("A").point(lambda x:255-x))
        self.art.paste(tint,box,stencil)

    def foliage(self,f,u,v,length,span):
        # Draped ivy. Each stem has a dark contact shadow on the wall
        # and a broken sunlit edge, with little lilac bells at the tips.
        rng=self.rng
        leaves="152331 213332 334b3d 506636 748339 a9aa55 dfd077".split()
        for i in range(-span,span+1,3):
            n=int(length*(1-.63*abs(i)/span)*rng.uniform(.4,1.12))
            x=u+i
            stem=[]
            for j in range(0,n,3):
                x+=rng.choice([-1,0,1])
                p,q=f(x,v-j)
                k=rng.choice((-1,1))
                stem.append((p,q,k))
                self.line([(p-2,q),(p-2,q+6)],LIGHT[1],3)
                self.line([(p,q),(p+k*4-1,q+3)],"392737",5)
            for p,q,k in stem:
                shade=rng.randint(1,4)
                self.poly([(p-2*k,q),(p+k*4,q-2),(p+k*3,q+4),(p,q+5)],leaves[0])
                self.poly([(p-k,q),(p+k*4,q-2),(p+k*2,q+3)],leaves[shade])
                self.line([(p,q),(p+k*3,q-1)],leaves[shade+2])
                if rng.randrange(10)==0:
                    for m in range(4):
                        x1=p+rng.randint(-2,2)
                        y1=q+2*m
                        self.line([(x1-1,y1),(x1,y1+4)],"48375e",3)
                        self.line([(x1-1,y1),(x1+1,y1+1)],"af76b3",2)
                        self.line([(x1,y1),(x1+1,y1)],"f8c5ce")

    def reliquary(self,f,u,z):
        # Small bronze lamps placed either side of the great doors.
        x,y=f(u,z)
        self.shadow([(x-11,y-15),(x-2,y-17),(x+3,y+8),(x-8,y+26)],125)
        self.gem((x,y+11),6,17,BRONZE)
        self.line([(x,y-24),(x,y+21)],INK,5)
        self.line([(x,y-24),(x,y+21)],GILT)
        self.gem((x,y-11),10,14,GILT)
        for w,c in [(8,INK),(6,"c36e2e"),(4,"fbaf43"),(3,SUN)]:
            self.poly([(x-w,y-8),(x+w,y-8),(x+w-2,y+7),(x-w+2,y+7)],c)
        for h in [-9,7]:
            for j,c in enumerate([SUN,GILT,INK]):
                self.line([(x-8,y+h+j),(x+8,y+h+j)],c)
        self.line([(x,y-6),(x,y+2)],"ffffff",2)
        self.gem((x,y-24),3,6,SUN)

    def weathercock(self,x,y,z):
        # Gilded solar crest above the ridge.
        p,q=self.xy(x,y,z)
        for j,c in [(5,INK),(3,BRONZE),(1,SUN)]:
            self.line([(p,q-24),(p,q+6)],c,j)
            self.line([(p-12,q-9),(p+12,q-9)],c,j)
        crest=[(round(p+cos(k*pi/8)*r),round(q-9+sin(k*pi/8)*r))
               for k in range(16) for r in [14 if k%2==0 else 6]]
        self.poly(crest,GILT)
        self.line(crest+[crest[0]],BRONZE)
        self.gem((p,q-9),6,9,"ffce56",BRONZE)
        self.gem((p,q-9),4,6,"fbffff",GILT)

    def masonry(self, f, width, lo, hi, c):
        # Stagger the joints, then scumble a few chips into the upper lip.
        rng = self.rng
        L, R = -width//2, width//2
        self.poly([f(L,lo),f(R,lo),f(R,hi),f(L,hi)], c[3])
        for h in range(lo,hi,12):
            b = min(hi,h+12)
            u = L
            while u<R:
                v = min(R,u+rng.randrange(16,35))
                base = 5 if b<hi-17 else (4 if b<hi-7 else 3)
                if u==L or h<lo+24: base-=1
                if width>40 and base==5 and rng.randrange(7)==0: base+=1
                self.poly([f(u,h+1),f(v-1,h+1),f(v-1,b),f(u,b)], c[base],rng.randint(-10,10))
                self.line([f(u,b),f(v-2,b)], c[base+1])
                for _ in range((v-u)//6):
                    x = rng.randint(u,v)
                    a = rng.randint(h,b)
                    self.line([f(x,a),f(min(v,x+rng.randrange(1,5)),a)],rng.choice([c[base-1],c[base+1]]))
                u = v
        self.line([f(R,lo),f(R,hi)],c[7])

    def walls(self,x,y,w,d,lo,hi):
        self.masonry(self.face(x-w/2,y-d/2,True),d,lo,hi,SHADE)
        self.masonry(self.face(x,y),w,lo,hi,LIGHT)

    def ledge(self,x,y,w,d,h,b,metal=False,lid=False):
        # The ledge projects beyond the wall. Only freestanding caps have
        # a complete top surface, to leave the wall above them unobscured.
        if lid:
            self.poly([self.xy(x+u,v,h) for u,v in
                       [(-w/2,y-d),(w/2,y-d),(w/2,y),(-w/2,y)]],LIGHT[6])
        for f,r,c in [(self.face(x-w/2,y-d/2,True),d/2,SHADE),
                      (self.face(x,y),w/2,LIGHT)]:
            colors = [c[8],c[6],c[5],c[4]]+[c[3]]*b
            if metal: colors = [SUN,GILT,BRONZE,c[1]]+[c[4]]*b
            colors[b-1] = c[1]
            self.band(f,-r,r,h,colors[:b])
            self.line([f(-r,h),f(-r,h-b+1)],c[1])

    def pilaster(self,x,y,w,d,h,spire=0):
        self.walls(x,y,w,d,0,h)
        f = self.face(x,y)
        side = self.face(x-w/2,y,True)
        for z in range(60,h-23,67):
            for face,u,v in [(side,-d,0),(f,-w/2,w/2)]:
                self.shadow([face(u,z),face(v,z),face(v,z-10),face(u,z-15)],96)
        for k in (-1,1):
            u=k*(w*.5-3)
            for i,c in [(-2,LIGHT[3]),(-1,LIGHT[7]),(0,LIGHT[5]),(1,LIGHT[2])]:
                self.line([f(u+i,7),f(u+i,h-2)],c)
        for z in range(60,h-23,67):
            self.ledge(x,y+2,w+4,d+4,z,6)
        for z,a in [(9,8),(20,4),(h-10,3),(h,7)]:
            self.ledge(x,y+2,w+a,d+4,z,8,z==h-10,z==h)
        if spire:
            self.spire(x,y-d/2,w/2+1,h,spire)

    def spire(self,x,y,r,h,height):
        p = self.xy
        # The lower flare catches the light on the weatherward side.
        top = p(x,y,h+height)
        # Square base meets all four corners of the capital. The raised
        # centre ribs flatten towards the eaves as the roof flares out.
        def point(i,t):
            k = 1+.17*sin(pi*t)
            u,v = [(-1,-1),(-k,0),(-1,1),(0,k),(1,1)][i]
            width = r*(1-t)*(.68+.36*(1-t)**4)
            return p(x+width*u,y+width*v,h+t*height)
        rows = max(3,int(height/9))
        if r>15:
            # The far eaves can peek over the concave silhouette of a
            # shorter roof. Keep them separate from the tall spire.
            corner=p(x+r,y-r,h)
            self.poly([point(0,0),corner,point(4,0)],TEAL[2])
            for i in [0,4]:
                self.line([corner,point(i,0)],TEAL[6])
        for k in range(4):
            for j in range(rows):
                t,v = j/rows,(j+1)/rows
                pts = [point(k,t),point(k+1,t),point(k+1,v),point(k,v)]
                self.poly(pts,TEAL[[1,2,4,5][k]],self.rng.randint(-6,6))
                self.line(pts[:2],TEAL[1])
                if r>15:
                    self.line([point(k,t+.13/rows),point(k+1,t+.13/rows)],TEAL[[2,3,5,6][k]])
                    a,b=pts[:2]
                    for i in range(7,abs(a[0]-b[0]),9):
                        ratio=(i+3*(j%2))/abs(a[0]-b[0])
                        if ratio>=1: continue
                        x1,y1=[round(n+(m-n)*ratio) for n,m in zip(a,b)]
                        self.line([(x1,y1-1),(x1,y1-3)],TEAL[1])
                        self.line([(x1+1,y1-2),(x1+1,y1-3)],TEAL[[2,3,5,6][k]])
        for i in range(5):
            pts = [point(i,j/16) for j in range(17)]
            self.line(pts,INK,3)
            self.line(pts,GILT if i%2==0 else TEAL[6])
        a,b = top
        self.line([(a,b+4),(a,b-15)],INK,3)
        self.line([(a,b+4),(a,b-15)],GILT)
        self.gem((a,b-8),4 if r>14 else 3,8,GILT)

    def lancet(self,f,x,b,rise,r,c,door=False):
        # Paired circular segments of a two-centred arch. The voussoirs
        # narrow towards the opening rather than stepping along the screen.
        def arc(w):
            left = [f(x+w*(1-2*cos(t*pi/48)),b+rise+2*w*sin(t*pi/48)) for t in range(17)]
            right = [f(x-w*(1-2*cos(t*pi/48)),b+rise+2*w*sin(t*pi/48)) for t in range(15,-1,-1)]
            return [f(x-w,b)]+left+right+[f(x+w,b)]
        trim = 21 if door and r>35 else (12 if door else 7)
        for j in reversed(range(trim+1)):
            if j==trim: col=c[1]
            elif j==trim-1: col=c[8]
            elif j<3: col=c[j]
            else: col=[c[2],c[3],c[6],c[7],c[3],c[2],c[5]][j%7]
            self.poly(arc(r+j),col)
        outer,inner=arc(r+trim),arc(r+trim-4)
        for i in range(1,34,2 if door else 4):
            self.line([outer[i],inner[i]],c[2])
        self.line(arc(r+trim-3),GILT if door else c[5])
        self.line(arc(r+2),BRONZE if door else c[3])
        if door:
            self.oak(f,x,b,rise,r)
        else:
            self.glass(f,x,b,rise,r)
        self.band(f,x-r-trim-1,x+r+trim+1,b+1,[c[8],c[5],c[3],c[1]])
        self.gem(f(x,b+rise+1.732*(r+trim)),4,7,GILT)

    def glass(self,f,x,b,h,r):
        # Tall panes of cobalt with a warmer gold light in the lower third.
        n = 3 if r>=12 else 2
        for i in range(n):
            u=x-r+2*r*i/n+1
            v=x-r+2*r*(i+1)/n-1
            z=b+h+1.25*r-.96*abs((u+v)*.5-x)
            a=(u+v)*.5
            for j in range(b+3,round(z)-2,8):
                t=min(z-2,j+7)
                colors = (["ffba4c","fa8737","fadc77","ad5340"] if j<b+h*.28
                          else ["265996","287c90","3169a4","2f417f","4ba4b5"])
                self.poly([f(u,j),f(v,j),f(v,t),f(u,t)],self.rng.choice(colors))
                self.line([f(u,j),f(v,t)],"163458")
                self.line([f(a,t-2),f(a,t)],"80e9ee" if j>b+h*.3 else SUN)
            self.line([f(u,b+2),f(u,z-5),f(a,z+1),f(v,z-5)],"dda45d")
        for j in range(b+19,b+h,31):
            self.line([f(x-r,j),f(x+r,j)],INK,2)
            self.gem(f(x,j),3,5,BRONZE)

    def oak(self,f,x,b,h,r):
        for j in range(-r+1,r):
            z = b+h+1.6*r-abs(j)*1.6
            col = ["261929","683036","5a2a2a","491e29","371e2b","331b28","2a1a28"][j%7]
            self.line([f(x+j,b),f(x+j,z)],col)
        for i in (-1,1):
            u=x+i*r*.5
            k=r*.38
            for y in [b+10,b+h*.5]:
                z=y+h*.33
                pts=[f(u-k,y),f(u-k,z),f(u,z+k),f(u+k,z),f(u+k,y),f(u-k,y)]
                self.line(pts,INK,5)
                self.line(pts,BRONZE,3)
                self.line(pts,GILT)
                self.gem(f(u,(y+z)*.5),max(3,int(k*.4)),int(h*.12),"934f29")
            for z in (b+h*.3,b+h*.81):
                outer=x+i*r
                self.line([f(outer,z),f(u,z)],INK,5)
                self.line([f(outer,z+1),f(u,z+1)],GILT)
                for j in range(3):
                    self.line([f(outer-i*(4+6*j),z),f(outer-i*(4+6*j),z-1)],GILT)
            self.gem(f(x+i*5,b+h*.47),4,7,BRONZE)
        self.line([f(x,b),f(x,b+h+r*1.6)],INK,3)
        self.line([f(x+1,b),f(x+1,b+h+r*1.6)],GILT)
        self.rose(f,x,b+h+r*.55,r*.49,6)
        for i in (-1,1):
            for j in range(4):
                z=b+h+r*.23-j*.044*h
                self.line([f(x+i*r*.62,z),f(x+i*r*.81,z)],BRONZE)
                self.line([f(x+i*r*.63,z+1),f(x+i*r*.71,z+1)],GILT)

    def rose(self,f,x,z,r,n):
        def p(a,t):
            return f(x+r*t*cos(a),z+r*t*sin(a))
        def ring(t):
            return [p(i*tau/(8*n),t) for i in range(8*n+1)]
        step=tau/n
        if r>=27:
            for t,c in [(1.18,INK),(1.15,LIGHT[8]),(1.11,LIGHT[4]),(1.06,INK),(1.03,GILT)]:
                self.poly(ring(t),c)
            for i in range(2*n):
                a=step*i*.5
                self.line([p(a,1.05),p(a,1.16)],LIGHT[1])
        self.poly(ring(1.),INK)
        # Each ray has an enamel border, a luminous tapered interior and
        # an outer jewel. The dark leads survive the oblique projection.
        for i in range(n):
            a=i*step
            def petal(start,finish,w):
                return [p(a+step*w*sin(q*tau/20),start+(finish-start)*(.5-.5*cos(q*tau/20))) for q in range(21)]
            self.poly(petal(.17,.95,.48),GILT)
            self.poly(petal(.18,.94,.41),"163456")
            self.poly(petal(.2,.87,.34),["157dae","1974ae","3c4d99"][i%3])
            self.poly(petal(.23,.77,.24),"44d1cb" if i%2==0 else "488fdb")
            self.line([p(a,.29),p(a,.57)],"fff4b7" if i%2==0 else "acf1f0")
            for t in [.55,.74]:
                self.line([p(a-step*.32,t),p(a+step*.32,t)],INK)
            if r>=27:
                self.poly([p(a,.93),p(a-step*.23,.81),p(a,.72),p(a+step*.23,.81)],"ef7935")
                self.line([p(a,.81),p(a,.88)],SUN,2)
                b=a+step*.5
                self.poly([p(b,.62),p(b-step*.17,.87),p(b,.97),p(b+step*.17,.87)],"295592")
                self.line([p(b,.79),p(b,.94)],"69dfda",2)
                self.line([p(b,.22),p(b,.73)],LIGHT[7])
        for t,c in [(1.,GILT),(.976,LIGHT[7]),(.57,BRONZE),(.27,INK),(.24,GILT)]:
            self.line(ring(t),c)
        self.poly(ring(.22),"ca602a")
        self.poly([p(i*pi/8,.23 if i%2==0 else .13) for i in range(16)],SUN)
        self.poly(ring(.065),"ffffff")
        if r>50:
            for i in range(n):
                b=step*(i+.5)
                for t in [.49,.93,1.10]:
                    self.gem(p(b,t),4,6,"71e5fc" if t<1 else "ffa759",BRONZE)

    def finish(self):
        b=self.art.getbbox()
        assert 0<min(b[:2]) and b[2]<self.art.width and b[3]<self.art.height
        return self.art.crop(b),b[0]-self.origin[0],b[1]-self.origin[1]


def nave(a,r,d,h,rise):
    a.walls(0,0,r*2,d,0,h)
    f=a.face(0,0)
    for z,b in [(11,11),(18,6),(26,4)]:
        a.ledge(0,3,2*r+5,d+6,z,b)
    # Back the stepped joints so even the narrowest roof sliver is opaque.
    # Project each shingle course independently on the visible roof plane.
    # The far roof plane is shallow in this projection but visible
    # behind the ridge tower. Its eaves rest on the east wall.
    def back(u,t):
        return a.xy((r+6)*(1-t),u,h+t*rise)
    a.poly([back(-d-5,0),back(-d-5,1),back(0,1),back(0,0)],TEAL[4])
    for j in range(12):
        t=j/12
        a.line([back(-d-5,t),back(0,t)],TEAL[2],2)
        a.line([back(-d-5,t+.023),back(0,t+.023)],TEAL[6])
    for u in range(-d,2,41):
        a.line([back(u,0),back(u,1)],TEAL[2],4)
        a.line([back(u,0),back(u,1)],TEAL[6])
    def tile(u,t):
        return a.xy((-r-6)*(1-t),u,h+t*rise)
    a.poly([tile(-d-5,0),tile(-d-5,1),tile(2,1),tile(2,0)],TEAL[2])
    rows=round(rise/8)
    for i in range(rows):
        t=i/rows
        v=(i+1)/rows
        u=-d-5
        while u<2:
            end=min(2,u+(7 if u==-d-5 and i%2 else 15))
            pts=[tile(u,t),tile(end,t),tile(end,v),tile(u,v)]
            a.poly(pts,TEAL[2 if i<2 else 4 if t>.79 else 3],a.rng.randint(-9,12))
            a.line(pts[:3],TEAL[1])
            a.line([tile(u,t+.16/rows),tile(end,t+.16/rows)],TEAL[5])
            u=end
    for u in range(-d,2,41):
        a.line([tile(u,0),tile(u,1)],TEAL[1],5)
        a.line([tile(u,0),tile(u,1)],TEAL[6])
    a.line([tile(-d,1),tile(0,1)],BRONZE,6)
    a.line([tile(-d,1),tile(0,1)],SUN,2)
    for v in range(-d+5,-20,31):
        a.gem(a.xy(0,v,h+rise+7),4,10,GILT)
    # Rows of gilded snow guards and a pierced ridge comb.
    for u in range(-d+6,-7,14):
        crest=a.xy(0,u+6,h+rise+7)
        pts=[tile(u,1),crest,tile(u+13,1)]
        a.line(pts,BRONZE,4)
        a.line(pts,GILT,2)
    for u in range(-d+6,-7,14):
        a.line([tile(u,.025),tile(u+8,.025)],TEAL[6])
        a.line([tile(u+1,.04),tile(u+8,.04)],INK)
    for hpos in [.08,.12,.87]:
        a.line([tile(-d,hpos),tile(0,hpos)],TEAL[1],5)
        a.line([tile(-d,hpos),tile(0,hpos)],GILT)
    for u in range(-d+6,-24,41):
        a.gem(tile(u+12,.1),5,8,GILT)
    for u in range(-d+33,-24,65):
        # Gabled dormers cast short triangular shadows across the shingles.
        x=round(-r*.76)
        z=round(h+rise*.29)
        a.shadow([a.xy(x-14,u-18,z),a.xy(x-14,u-50,z-16),
                  a.xy(x-14,u-47,z+15),a.xy(x-14,u,z+50)],122)
        f1=a.face(x,u,True)
        a.masonry(f1,30,z-8,z+40,SHADE)
        a.poly([f1(-16,z+39),f1(0,z+68),f1(16,z+39)],SHADE[4])
        a.poly([f1(0,z+68),f1(16,z+39),a.xy(x+34,u+16,z+39),a.xy(x+13,u,z+68)],TEAL[4])
        a.poly([f1(16,z+39),f1(16,z-8),a.xy(x+34,u+16,z+39)],LIGHT[4])
        for j in range(1,6):
            t=j/6
            a.line([a.xy(x,u+16*(1-t),z+39+29*t),
                    a.xy(x+34-21*t,u+16*(1-t),z+39+29*t)],TEAL[2])
            a.line([a.xy(x,u+16*(1-t),z+40+29*t),
                    a.xy(x+34-21*t,u+16*(1-t),z+40+29*t)],TEAL[5])
            m=min(j*9,47)
            a.band(a.face(x,u+16),0,round(m*.66),z-8+m,[LIGHT[7],LIGHT[3]])
        a.lancet(f1,0,z,23,5,SHADE)
        for b,c in [(5,INK),(3,LIGHT[5]),(1,SUN)]:
            a.line([f1(-17,z+39),f1(0,z+68),f1(17,z+39),a.xy(x+32,u+16,z+39)],c,b)
        a.gem(f1(0,z+69),4,8,GILT)
    # The gable caps the exposed ends of the copper ribs.
    a.poly([f(-r,h-1),f(0,h+rise),f(r,h-1)],LIGHT[5])
    for j in range(0,rise-6,9):
        w=r*(1-j/rise)
        a.band(f,-w,w,h+j,[LIGHT[6],LIGHT[4]])
    for i in (-1,1):
        for offset,c in [(4,INK),(2,LIGHT[8]),(0,BRONZE),(-3,LIGHT[7]),(-8,LIGHT[3]),(-10,INK)]:
            a.line([f(i*(r+5),h-4+offset),f(0,h+rise+offset)],c,3)
        for u in range(16,r,21):
            z=h+rise*(1-u/r)
            a.gem(f(i*u,z+9),4,9,GILT)
    for j in range(0,r-20,21):
        for i in ((-1,1) if j else (1,)):
            top=int(rise*(1-j/r))-44
            if top>3:
                a.lancet(f,i*j,h+6,top,5,LIGHT)
    a.spire(0,0,9,h+rise-8,34)
    a.weathercock(0,0,h+rise+34)
    for offset,w,b in [(0,6,9),(-10,3,6),(-16,1,6)]:
        a.ledge(0,3,2*r+w,d+3,h+offset,b,offset==-10)


def crimson_standard(a,f,x,y,w,height):
    # Gold piping follows the split swallowtail, with a white sunburst.
    def cloth(r,k):
        return [f(x-r,y),f(x-r,y-height+k),f(x,y-height+22+k),f(x+r,y-height+k),f(x+r,y)]
    for r,k,c in [(w,0,INK),(w-2,3,GILT),(w-3,6,"601c36"),(w-6,10,"98233b")]:
        a.poly(cloth(r,k),c)
    a.band(f,x-w-4,x+w+4,y,[SUN,GILT,INK,BRONZE,INK])
    a.line([f(x-w+5,y-7),f(x-w+5,y-height+18)],"f56a52")
    for j in [5,10]:
        a.line([f(x+j,y-6),f(x+j-1,y-height+32)],"6f1834",3)
        a.line([f(x-j,y-6),f(x-j+1,y-height+32)],"c93540",2)
    for i in [-1,1]:
        a.gem(f(x+i*7,y-14),3,6,GILT)
    z=y-height*.36
    a.line([f(x,z+30),f(x,z-height*.41)],BRONZE,3)
    a.line([f(x,z+28),f(x,z-height*.41)],GILT)
    a.poly([f(x+w*t*cos(i*pi/8),z+w*1.6*t*sin(i*pi/8)) for i in range(16)
            for t in [1. if i%2==0 else .44]],SUN)
    a.gem(f(x,z),5,12,"31bad7")


def flying(a,y):
    # Two open arches carry thrust across to the outlying pier.
    # The stepped side and cap share the same curved profiles.
    for h in (178,254):
        def p(j,back,lower=False):
            t=j/18
            u=-220+112*t
            z=h+87*t
            if lower:
                z-=14+62*(1-sin(pi*(t**.5)*.51))
            return a.xy(u,y+back,z)
        for j in range(18):
            a.poly([p(j,-6),p(j+1,-6),p(j+1,-6,True),p(j,-6,True)],SHADE[1])
        for j in range(18):
            a.poly([p(j,-6),p(j+1,-6),p(j+1,6),p(j,6)],LIGHT[6])
            a.line([p(j,-6),p(j,6)],LIGHT[4])
            a.line([p(j,-6),p(j+1,-6)],LIGHT[8])
        for j in range(18):
            a.poly([p(j,6),p(j+1,6),p(j+1,6,True),p(j,6,True)],LIGHT[4+j%2])
            a.line([p(j,6),p(j,6,True)],LIGHT[3])
            a.line([p(j,6,True),p(j+1,6,True)],INK,2)
            a.line([p(j,6),p(j+1,6)],LIGHT[8])
    a.pilaster(-217,y+15,28,30,270,61)
    a.pilaster(-231,y+7,12,17,207,31)
    a.foliage(a.face(-217,y+15),0,193,52,10)
    a.foliage(a.face(-231,y+7),0,25,22,10)


def headstock(a, f, height, span):
    # Iron-bound oak spans the two piers. The round brass bearing is
    # also the origin of the independently projected moving bronze.
    a.band(f,-span,span,height+5,[INK,BRONZE,GILT,"80432e","603032",
                                  "462536","60302b","361e29",INK])
    for sign in (-1,1):
        for d in (span-5,span-11,9):
            u=d*sign
            a.band(f,u-1,u+1,height+6,[INK,GILT]+["272037"]*8+[GILT,INK])
            a.line([f(u,height+2),f(u,height)],SUN)
        a.line([f(sign*span,height-21),f(sign*14,height-3)],INK,4)
        a.line([f(sign*span,height-21),f(sign*14,height-3)],BRONZE,2)
        a.line([f(sign*span,height-20),f(sign*14,height-2)],GILT)
    x,y=f(0,height)
    for r,c in [(8,INK),(7,BRONZE),(6,SUN),(5,"53303a"),(3,GILT),(1,SUN)]:
        a.pen.ellipse((x-r,y-r,x+r,y+r),rgb(c))


def sound_chamber(a,f):
    # The reveal has actual thickness. Ribs on the far wall emerge
    # from shadow around the axle; the lower sill catches reflected sky.
    def arch(r):
        return [f(r*cos(i*pi/48),244+r*sin(i*pi/48)+10*(1-abs(cos(i*pi/48)))) for i in range(49)]
    for r in range(38,26,-1):
        edge=[f(r,145)]+arch(r)+[f(-r,145)]
        a.poly(edge,["151324","282139","63566a","42384c",INK,BRONZE,SUN,
                     LIGHT[3],LIGHT[5],LIGHT[7],LIGHT[8],INK][r-27])
    # Stone jambs return into the opening. The diagonal grooves narrow
    # into the shadow beside the back set of timber braces.
    for i,c in enumerate(["181424","33293a","594253","6a5868","3d344e","302939","211d32"]):
        a.line([f(27-i,146+i*2),f(27-i,244+i)],c,2)
    for i in range(-24,21,6):
        a.line([f(i,147),f(i,246)],"27263c",2)
    for r,c in [(26,"272339"),(25,"343048"),(23,"35304b"),(22,"232235")]:
        a.line(arch(r),c,2)
    for k in (-1,1):
        a.line([f(-22*k,243),f(14*k,256)],"413146",3)
        a.line([f(-22*k,244),f(14*k,257)],"71545a")
    for h in range(152,165):
        a.line([f(-28,h),f(26,h)],SHADE[2+(h%3)] if h<156 else SHADE[1])
    a.band(f,-36,36,151,[INK,"485068","68637a","9d9292",INK])
    for u in (-35,35):
        for h in (156,237,245):
            a.band(f,u-4,u+4,h,[SUN,GILT,BRONZE,INK])
    a.gem(f(0,287),6,10,"67c6d6",GILT)
    headstock(a,f,229,30)


def tower(a,x,w,h,top,freestanding=False,bells=False):
    # Two elevations of a square belfry. The belfry rises from a deeper
    # lower stage, above a dark, pierced gallery.
    f=a.face(x,0)
    side=a.face(x-w/2,-w/2,True)
    level=136 if freestanding else 270
    a.walls(x,0,w,w,0,h)
    if freestanding:
        a.lancet(f,0,4,69,21,LIGHT,True)
        a.lancet(side,0,28,58,14,SHADE)
        for wall,c in [(f,LIGHT),(side,SHADE)]:
            if bells and wall==f:
                sound_chamber(a,wall)
                continue
            if bells:
                for t in [-17,17]:
                    a.lancet(wall,t,156,88,10,c)
                a.rose(wall,0,264,13,8)
                continue
            a.lancet(wall,0,149,43,16,c)
            a.rose(wall,0,185,20,8)
    else:
        for wall,c in [(f,LIGHT),(side,SHADE)]:
            for u in [-15,15]:
                a.lancet(wall,u,41,97,8,c)
                a.lancet(wall,u,level+30,h-level-80,8,c)
            a.rose(wall,0,215,23,8)
        crimson_standard(a,f,0,170,18,142)
    for z,b,t in [(12,12,False),(24,9,False),(level-10,7,False),(level,9,True),
                  (level+7,7,False),(h-10,9,True),(h,10,False)]:
        a.ledge(x,3,w+6,w+6,z,b,t,z==h)
    for wall in [side,f]:
        for z in (level,h):
            a.shadow([wall(-w/2,z-16),wall(w/2,z-16),wall(w/2,z-23),wall(-w/2,z-32)],94)
        a.shadow([wall(16,0),wall(w/2,0),wall(w/2,h-15),wall(30,h-15)],86)
    for y in [-w+8,5]:
        for u in [-1,1]:
            if y<0 and u==1: continue
            a.pilaster(x+u*(w/2-5),y,14,14,h+3,42 if y<0 else 0)
    a.spire(x,-w/2,w*.5+3,h,top)
    a.foliage(f,-32,level+8,47,13)
    a.foliage(side,-16,level+8,73,18)
    a.foliage(f,31,20,19,10)
    if freestanding:
        a.foliage(side,-23,18,16,19)
    a.gem(f(0,h-11),5,10,"3ec1ba",BRONZE)
    for u in (-1,1):
        a.spire(x+u*(w/2-5),-2,8,h+3,33 if freestanding else 64)


def aisle(a, outer, inner, depth, eaves, ridge, bays, palette, roof):
    # A lower roof meets the clerestory just below its line of glass.
    # Run the masonry behind the towers, so there is no seam at the join.
    wall = a.face(-outer, 0, True)
    a.masonry(a.face(-outer, -depth/2, True), depth, 0, eaves, palette)
    a.band(wall, -depth, 0, 15, [palette[7], palette[4], palette[5], palette[1]]*3)
    for y in bays:
        a.lancet(wall, y, 27, eaves-74, 14, palette)
    def tile(y, t):
        return a.xy(-outer-4+(outer-inner+4)*t, y, eaves+(ridge-eaves)*t)
    a.poly([tile(-depth,0),tile(-depth,1),tile(0,1),tile(0,0)],roof[2])
    for j in range(10):
        t = j/10
        for y in range(-depth-8*(j%2), 0, 16):
            u,v = max(y,-depth), min(y+16,0)
            a.poly([tile(u,t),tile(u,t+.1),tile(v,t+.1),tile(v,t)],roof[3],a.rng.randint(-12,10))
            a.line([tile(u,t+.1),tile(u,t),tile(v,t)],roof[1])
            a.line([tile(u,t+.023),tile(v,t+.023)],roof[5])
    for y in bays:
        a.line([tile(y,.02),tile(y,1)],INK,4)
        a.line([tile(y,.02),tile(y,1)],roof[6])
        a.gem(tile(y,.1),4,7,GILT)
    a.band(wall,-depth,0,eaves,[GILT,BRONZE,INK,palette[7],palette[6],palette[3],INK])


def ridge_tower(a,y,r,base,ridge,top):
    # Fit the stonework to both slopes. A line of stepped flashing
    # follows the tiles where the ridge meets the tower.
    side=a.face(-r,y,True)
    front=a.face(0,y+r)
    a.masonry(side,2*r,base,top,SHADE)
    a.masonry(front,2*r,ridge,top,LIGHT)
    for sign in (-1,1):
        a.poly([front(sign*r,base),front(sign*r,ridge),front(0,ridge)],LIGHT[5])
        for z in range(base+8,ridge,9):
            end=sign*r*(ridge-z)/(ridge-base)
            a.band(front,sign*r,end,z,[LIGHT[6],LIGHT[4]])
    for wall,palette in [(side,SHADE),(front,LIGHT)]:
        for i in [-r+2,r-2]:
            for dx,k in [(-2,2),(-1,5),(0,7),(1,4),(2,2)]:
                a.line([wall(i+dx,base),wall(i+dx,top)],palette[k])
    for width,c in [(7,INK),(5,BRONZE),(2,GILT)]:
        a.line([side(-r,base),front(-r,base),front(0,ridge),front(r,base)],c,width)


def crossing(a,y):
    # A lantern tower breaks the long copper ridge over the transept.
    # The roof flares out beneath four corner pinnacles.
    ridge_tower(a,y,53,451,502,575)
    for f,palette in [(a.face(0,y+53),LIGHT), (a.face(-53,y,True),SHADE)]:
        for u in (-27,0,27):
            a.lancet(f,u,507,34,7,palette)
    for z,b in [(506,8),(565,5),(576,10)]:
        a.ledge(0,y+57,114,114,z,b,z==565,z==576)
    a.spire(0,y,59,576,165)
    a.weathercock(0,y,756)
    for x,v in [(-49,-49),(-49,49),(49,49)]:
        a.spire(x,y+v,11,576,66)
    # West arm, with a second rose overlooking the water.
    f = a.face(-229,y,True)
    a.walls(-169,y+66,120,132,0,346)
    a.poly([f(-66,346),f(0,454),f(66,346)],SHADE[5])
    def roof(x,t):
        return a.xy(x, y+69*(1-t), 346+t*108)
    a.poly([roof(-232,0),roof(-232,1),roof(-52,1),roof(-52,0)],TEAL[4])
    for j in range(12):
        t = j/12
        for x in range(-232+(j%2)*8,-52,16):
            a.line([roof(x,t),roof(x,t+.083)],TEAL[2],2)
        a.line([roof(-232,t),roof(-52,t)],TEAL[1],3)
        a.line([roof(-232,t+.016),roof(-52,t+.016)],TEAL[6])
    for x in range(-232,-51,30):
        a.line([roof(x,0),roof(x,1)],INK,4)
        a.line([roof(x,0),roof(x,1)],GILT)
    for k,c in [(8,INK),(6,SHADE[7]),(3,SHADE[2]),(1,GILT)]:
        a.line([f(-69,346),f(0,454),f(69,346),roof(-52,0)],c,k)
    a.rose(f,0,265,48,12)
    for u in [-32,0,32]:
        a.lancet(f,u,36,105,9,SHADE)
    for z in [19,184,345]:
        a.ledge(-169,y+69,124,138,z,9,z==184)
    for v in [-60,60]:
        a.pilaster(-229,y+v+8,17,17,350,68)
    a.lancet(f,0,355,35,10,SHADE)
    a.weathercock(-229,y,459)
    a.foliage(f,-33,185,69,25)


def minster():
    a=Painter((786,1190))
    # Draw back to front so the nearest west tower occludes its aisle.
    tower(a,158,91,399,156)
    a.pilaster(218,0,25,48,253,66)
    nave(a,110,MINSTER_DEPTH,391,111)
    side=a.face(-110,0,True)
    bays=range(-548,-100,64)
    for v in bays:
        a.lancet(side,v,233,93,15,SHADE)
        a.pilaster(-112,v-25,14,13,390,36)
    aisle(a,196,110,MINSTER_DEPTH,153,214,bays,SHADE,TEAL)
    for v in bays:
        if v==-420:
            crossing(a,-388)
        elif v!=-356:
            flying(a,v-32)
    f=a.face(0,0)
    a.lancet(f,0,5,109,49,LIGHT,True)
    for u in [-94,94]:
        for i in [-1,1]:
            a.line([f(u+4*i,16),f(u+4*i,369)],LIGHT[3],5)
            a.line([f(u+4*i-1,19),f(u+4*i-1,369)],LIGHT[7],2)
        a.gem(f(u,191),6,17,GILT)
    for k in (-1,1):
        for i in range(4):
            a.lancet(f,k*(22+i*18),194,4,4,LIGHT)
    a.rose(f,0,294,74,12)
    a.shadow([f(-105,390),f(-105,363),f(105,377),f(105,390)],90)
    for u in [-82,82]:
        a.reliquary(f,u,103)
        a.foliage(f,u,194,41,12)
        a.foliage(f,u,17,15,12)
    for k in [1,-1]:
        a.pilaster(k*107,11,17,23,399,58)
    tower(a,-158,91,399,156)
    a.pilaster(-218,0,25,48,253,66)
    a.foliage(a.face(-218,0),0,252,82,13)
    a.foliage(a.face(-230,-20,True),0,253,76,15)
    a.foliage(a.face(-230,-20,True),0,59,46,16)
    a.foliage(f,-184,24,22,18)
    a.foliage(f,121,19,17,12)
    return a.finish()


def chapel():
    a=Painter()
    nave(a,94,CHAPEL_DEPTH,221,77)
    side=a.face(-94,-CHAPEL_DEPTH//2,True)
    for u in range(-140,141,56):
        a.lancet(side,u,42,100,12,SHADE)
        a.rose(side,u,181,13,8)
    # A raised bellcote marks the choir end of the chapel.
    y=-CHAPEL_DEPTH+68
    ridge_tower(a,y,28,276,298,352)
    for face,palette in [(a.face(0,y+28),LIGHT),(a.face(-28,y,True),SHADE)]:
        a.lancet(face,0,308,14,9,palette)
    a.ledge(0,y+31,62,62,354,8,True,True)
    a.spire(0,y,33,354,82)
    f=a.face(0,0)
    a.lancet(f,0,5,67,28,LIGHT,True)
    a.rose(f,0,170,30,8)
    for u in [-65,65]:
        a.lancet(f,u,33,119,10,LIGHT)
    a.shadow([f(-89,204),f(89,204),f(89,197),f(-89,188)],99)
    for u in [-47,47]:
        a.reliquary(f,u,79)
    for y in range(-CHAPEL_DEPTH+13,-26,56):
        a.pilaster(-100,y,19,17,216,39)
    for u in [92,-92]:
        a.pilaster(u,7,19,16,226,52)
        a.foliage(f,u*.89,204,53,19)
        a.foliage(f,u*.77,32,28,12)
    a.foliage(side,16,204,68,31)
    a.foliage(side,-39,126,60,14)
    a.foliage(side,-45,24,23,20)
    a.foliage(side,16,20,17,14)
    return a.finish()


def lantern(bells=False):
    a=Painter()
    tower(a,0,99,304 if bells else 235,84,True,bells)
    return a.finish()


def buildings():
    return dict(minster=minster(),chapel=chapel(),lantern=lantern(),lantern1=lantern(True))
