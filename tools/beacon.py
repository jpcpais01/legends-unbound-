"""Pearl stone, blue enamel, and the sun of the mariners on Starfall Strand."""
from math import sin, cos, pi, tau
from random import Random

from basilica import Painter, INK, SUN, GILT, BRONZE, rgb, aisle

PRIORY_DEPTH = 408
PEARL = "241f35 453345 72515a 956e67 b3947c d8b993 ebd4ac ffebbe fffad9".split()
DUSK = "17182f 282442 3b3456 514767 6a5d78 827990 a49bab c3b7b2 e3d6c1".split()
BLUE = "0e1631 142046 1a3261 274c82 3164a1 468bc0 6bafcb b0d5d4".split()
GOLD = "29182b 593035 884431 af6026 e99d34 ffc455 ffe287 fffbc9".split()
LEAF = "102032 122b36 133942 1a4a49 245952 406d51 658652 94a254 cbd278".split()
ROSE = "601a35 922537 d83437 ff5341 ff9763".split()


class Coast(Painter):
    def __init__(self,seed):
        super().__init__()
        self.rng=Random(seed)

    def bloom(self,f,u,v,length,span):
        # Salt-tolerant bindweed and scarlet flowers on the sunny cornices.
        rng=self.rng
        for i in range(-span,span+1,3):
            n=int(length*(1-.63*abs(i)/span)*rng.uniform(.4,1.08))
            t=u+i
            stem=[]
            for j in range(0,n,3):
                t+=rng.randrange(-1,2)
                x,y=f(t,v-j)
                k=rng.choice((-1,1))
                stem.append((x,y,k))
                self.line([(x-2,y),(x+k*4-2,y+5)],"2b2538",5)
            for x,y,k in stem:
                shade=rng.randint(2,6)
                self.poly([(x-2*k,y),(x+k*4,y-2),(x+k*3,y+4),(x,y+5)],LEAF[1])
                self.poly([(x-k,y),(x+k*4,y-2),(x+k*2,y+3)],LEAF[shade])
                self.line([(x,y),(x+k*3,y-1)],LEAF[shade+2])
                if rng.randrange(9)==0: self.poppy(x,y)

    def poppy(self,x,y):
        self.line([(x-2,y+1),(x+2,y+1)],ROSE[0],5)
        for i in (-1,1):
            self.line([(x+i*2,y-2),(x+i,y+1)],ROSE[2],3)
            self.line([(x+i*2,y-2),(x+i*3,y-1)],ROSE[4])
        self.pen.point((x,y),rgb(INK))
        self.pen.point((x,y+1),rgb(GOLD[6]))

    def rod(self,pts):
        for w,c in [(4,GOLD[0]),(2,GOLD[3]),(1,GOLD[6])]:
            self.line(pts,c,w)

    def disc(self,x,y,r,c):
        self.pen.ellipse((x-r,y-r,x+r,y+r),rgb(c))

    def sun(self,x,y,r):
        for n,c in [(r,GOLD[1]),(r-2,GOLD[4])]:
            self.poly([(round(x+d*cos(i*pi/12)),round(y+d*sin(i*pi/12)))
                       for i in range(24) for d in [n if i%2==0 else .44*n]],c)
        for d,c in [(.5,BRONZE),(.43,SUN),(.34,GILT),(.26,GOLD[3])]:
            self.disc(x,y,round(r*d),c)
        self.gem((x,y),round(.23*r),round(.41*r),"68eaf7",BLUE[1])


class Pharos(Coast):
    """The flutes, bays and cornices all follow the same tapered shell."""
    start=-2.25

    def polar(self,t,r,h):
        return self.xy(r*sin(t),-100+r*cos(t),h)

    def arc(self,r,z,start=None,span=pi):
        if start is None: start=self.start
        return [self.polar(start+span*i/110,r,z) for i in range(111)]

    def course(self,r,z,d,brass=False,deck=False):
        if deck:
            self.poly(self.arc(r,z,0,tau),PEARL[5])
            for i in range(24):
                t=i*tau/24
                self.poly([self.polar(t,r-3,z),self.polar(t+tau/24,r-3,z),
                           self.polar(t+tau/24,r*.46,z),self.polar(t,r*.46,z)],
                          [PEARL[6],PEARL[5]][i%2])
        for j in range(d):
            for i,(c,a) in enumerate([(DUSK,.43),(PEARL,.57)]):
                colors=[c[8],c[7],c[6],c[5],c[4]]+[c[3]]*d
                if brass: colors=[SUN,GOLD[5],GOLD[3],GOLD[2]]+[GOLD[1]]*d
                self.line(self.arc(r,z-j,self.start+pi*.43*i,pi*a),colors[j] if j<d-1 else INK)

    def drum(self,z,h,r,s):
        def radius(k):
            return r+(s-r)*(k-z)/(h-z)
        def surface(angle,depth=0):
            return lambda u,j:self.polar(angle+u/radius(j),radius(j)+depth,j)
        self.poly(self.arc(r,z)+self.arc(s,h)[::-1],DUSK[2])
        for j in range(z,h,10):
            b=min(h,j+10)
            t=self.start
            while t<self.start+pi:
                v=min(t+self.rng.randint(15,26)/radius(j),self.start+pi)
                pal=DUSK if t<-.92 else PEARL
                level=4 if t<-1.65 or -.92<=t<-.65 else 5
                if t>-.32: level=6
                if b>h-18: level-=1
                if b>h-9: level-=1
                p,q=surface(t),surface(v)
                self.poly([p(0,j),q(0,j),q(0,b),p(0,b)],pal[level],self.rng.randint(-9,9))
                self.line([p(0,j),p(0,b),q(0,b)],pal[level-1])
                self.line([p(0,b-1),q(0,b-1)],pal[level+1])
                for _ in range(5):
                    a=surface(self.rng.uniform(t,v))
                    k=self.rng.randint(j,b)
                    self.line([a(0,k),a(2,k)],pal[level+self.rng.choice((-1,1))])
                t=v
        for k in range(-3,2):
            t=k*tau/10
            f=surface(t)
            c=DUSK if t<-.92 else PEARL
            if z==0 and k==0:
                self.lancet(f,0,4,50,16,c,True)
            elif z==0:
                self.lancet(f,0,26,39,10,c)
                self.rose(f,0,106,11,6)
            elif z<220:
                self.lancet(f,0,z+25,52,10,c)
            else:
                self.lancet(f,0,z+16,27,6,c)
            g=surface(t-.314,3)
            for u,level in enumerate([1,3,5,4,2,4,6,7,8,6,4,2]):
                self.line([g(u-6,z+3),g(u-6,h-4)],c[level],2)
            for a in [z+10,h-6,h-14]:
                self.band(g,-7,7,a,[c[8],c[6],c[4],c[2]])
            self.gem(g(0,h-19),4,8,GOLD[4],BRONZE)
        if z==0:
            self.bloom(surface(-.95,6),0,h-7,61,23)
            self.bloom(surface(-1.83,6),0,26,24,32)
            self.bloom(surface(-.45,6),0,24,18,16)
        elif z<220:
            self.bloom(surface(-.24,6),0,h-5,46,16)

    def rail(self,r,z,back=False):
        start=self.start+pi*int(back)
        for i in range(25):
            t=start+pi*i/24
            p=self.polar(t,r,z)
            q=self.polar(t,r,z+19)
            self.line([p,q],INK,3)
            self.line([p,q],GOLD[4])
            if i%4==0:
                self.line([p,q],DUSK[2],6)
                self.line([p,q],PEARL[6] if i>9 else DUSK[6],4)
                self.gem(self.polar(t,r,z+11),4,7,BLUE[6],GOLD[1])
                self.gem(self.polar(t,r,z+24),4,8,GILT)
        for j,c in enumerate([SUN,GOLD[4],GOLD[3],INK]):
            self.line(self.arc(r,z+20-j,start),c)

    def crown(self):
        # A great gilt armillary ring and stars frame the beacon fire.
        x,y=self.xy(0,-100,422)
        for r,c in [(56,INK),(55,GOLD[4]),(54,SUN),(53,BRONZE),(51,BLUE[2]),
                    (49,BLUE[4]),(48,GOLD[5]),(47,INK)]:
            self.pen.ellipse((x-r,y-r,x+r,y+r),outline=rgb(c))
        for i in range(24):
            t=tau*i/24
            u,v=round(x+51*cos(t)),round(y+51*sin(t))
            if i%3==0: self.gem((u,v),6,11,"78ecf6",BRONZE)
            else:
                self.disc(u,v,2,BRONZE)
                self.pen.point((u,v),rgb(SUN))
        self.sun(x,y-57,21)
        for sign in (-1,1):
            a=x+sign*64
            b=y+38
            self.poly([(a-8,b+25),(a-5,b-19),(a,b-52),(a+5,b-19),(a+8,b+25)],INK)
            for i,c in enumerate([DUSK[5],BLUE[3],GOLD[3],GOLD[6],GOLD[4]]):
                self.line([(a-5+i*2,b+21),(a,b-48)],c,2)
            self.gem((a,b-48),5,12,GOLD[6])
            self.rod([(a,b+5),(a-sign*15,b-23),(x+sign*26,b+9)])
        for i in range(20):
            r=18+i*.9
            self.line(self.arc(r,380+i),GOLD[2+i//6],3)
        for i in range(13):
            t=self.start+i*pi/12
            self.rod([self.polar(t,18,380),self.polar(t,36,399)])
        self.course(38,399,7,True,True)
        # A cold bronze bowl until the second shrine ignites the live flame.
        self.poly(self.arc(35,400,0,tau),BRONZE)
        self.poly(self.arc(29,402,0,tau),DUSK[0])
        for a in range(14):
            self.line([self.polar(tau*a/14,28,402),self.polar(tau*a/14,19,403)],DUSK[3],2)
        for i in range(9):
            t=self.start+i*pi/8
            self.gem(self.polar(t,36,404),6,15,BLUE[4] if i%2 else GILT,BRONZE)
        self.course(35,398,5,True)
        self.sun(x,y+47,15)

    def paint(self):
        self.drum(0,128,100,85)
        for r,h,d in [(103,8,8),(102,14,5),(100,19,4),(89,121,6),(91,130,9)]:
            self.course(r,h,d,h==121,h==130)
        self.drum(130,256,80,65)
        self.course(71,249,7)
        self.course(75,255,6,True)
        self.course(78,263,9,False,True)
        self.rail(74,263,True)
        self.drum(263,342,59,55)
        self.rail(74,263)
        for i in range(13):
            t=self.start+i*pi/12
            for j in range(20):
                p=self.polar(t,56+15*(j/20)**2,318+j)
                self.line([p,self.polar(t,53,318+j)],DUSK[4] if i<6 else PEARL[5],4)
                self.pen.point(p,rgb(GOLD[5]))
        self.course(65,339,8)
        self.course(72,346,8,True)
        self.course(79,356,11,False,True)
        self.rail(75,356,True)
        for r,h,d in [(38,364,8),(31,373,10),(24,381,9)]:
            self.course(r,h,d,True,True)
        self.crown()
        self.rail(75,356)
        return self.finish()


class Priory(Coast):
    """Sun monastery with a pair of pierced belfries and scalloped slate."""

    def arcade(self,x,y):
        f=self.face(x,y)
        for t in [-36,36]:
            for dx,c in enumerate([1,4,7,5,4,3,7,8,7,4,3,1]):
                self.line([f(t+dx-6,217),f(t+dx-6,286)],PEARL[c],2)
            for z in [224,233,281,286]:
                self.band(f,t-8,t+8,z,[SUN,GOLD[4],BRONZE,INK])
        for r in range(45,28,-1):
            arc=[f(r*cos(i*pi/40),285+r*sin(i*pi/40)+10*(1-abs(cos(i*pi/40)))) for i in range(41)]
            self.line(arc,[PEARL[1],GOLD[3],PEARL[8],PEARL[6],PEARL[4],PEARL[3],PEARL[1],GOLD[6]][r%8],3)
        for k in range(1,10):
            t=pi*k/10
            self.gem(f(37*cos(t),285+37*sin(t)+10*(1-abs(cos(t)))),4,7,"41c6df")

    def bell(self,x):
        p,q=self.xy(x,0,266)
        self.rod([(p,q-56),(p,q-20)])
        self.gem((p,q-26),6,9,BRONZE)
        self.rod([(p-16,q-22),(p+16,q-22)])
        for j in range(-20,21):
            t=(j+20)/40
            r=round(8+6*t+8*t**6)
            for i in range(-r,r+1):
                u=i/r
                level=2 if u<-.84 else 3 if u<-.45 else 4 if u<-.08 else 5 if u<.25 else 6 if u<.52 else 4 if u<.84 else 2
                if abs(i)==r: level=0
                elif j in (-18,-12,9,13,17): level=max(1,level-2)
                elif j in (-17,-11,10,14,18): level=min(7,level+2)
                self.pen.point((p+i,q+j),rgb(GOLD[level]))
        self.pen.ellipse((p-22,q+16,p+22,q+24),fill=rgb(INK),outline=rgb(GOLD[5]))
        self.disc(p,q+22,5,GOLD[1])
        self.disc(p+1,q+22,3,GOLD[5])
        self.gem((p,q-1),6,9,BLUE[6],GOLD[1])

    def sail(self,f):
        for r,j,c in [(17,0,INK),(16,2,GOLD[5]),(14,6,ROSE[0]),(11,10,ROSE[1])]:
            self.poly([f(-r,133),f(r,133),f(r,32+j),f(0,20+j),f(-r,32+j)],c)
        for t in (-1,1):
            self.line([f(t*9,128),f(t*8,43)],ROSE[2],2)
            self.line([f(t*12,114),f(t*12,34)],ROSE[3])
        self.band(f,-21,21,135,[GOLD[6],GOLD[4],INK,BRONZE])
        self.line([f(0,112),f(0,45)],SUN)
        self.sun(*f(0,91),16)
        self.gem(f(0,49),4,8,GILT)

    def campanile(self,x):
        f=self.face(x,0)
        side=self.face(x-42,-39,True)
        self.masonry(f,84,0,216,PEARL)
        self.masonry(side,78,0,216,DUSK)
        for a,palette in [(f,PEARL),(side,DUSK)]:
            for i in (-14,14):
                self.lancet(a,i,32,70,7,palette)
            self.rose(a,0,170,22,10)
        self.sail(f)
        for j in [10,16,203,210,217]:
            self.ledge(x,2,88,82,j,7,j==210,j==217)
        for u,y in [(-37,-67),(-37,5),(37,5)]:
            self.pilaster(x+u,y,13,13,221,31)
        self.arcade(x,-36)
        for sign in (-1,1):
            self.rod([self.xy(x+sign*36,-36,286),self.xy(x+sign*36,0,286)])
        self.rod([self.xy(x,-36,332),self.xy(x,0,332)])
        self.bell(x)
        self.arcade(x,0)
        for j in [-1,1]:
            self.rod([f(j*38,287),f(j*42,313),f(0,343)])
            self.gem(f(j*42,314),4,11,GILT)
        self.sun(*f(0,343),16)
        self.bloom(f,-28,216,48,13)
        self.bloom(f,23,21,17,17)
        self.bloom(side,-15,208,55,18)

    def roof(self):
        def tile(u,t):
            return self.xy(-73*(1-t),u,239+t*77)
        self.poly([tile(-PRIORY_DEPTH,0),tile(-PRIORY_DEPTH,1),tile(0,1),tile(0,0)],BLUE[1])
        for j in range(14):
            t=j/14
            for k in range(-PRIORY_DEPTH,0,12):
                u=k+6
                def p(i,v):
                    return tile(u+i,t+v/14)
                pts=[p(-6,1),p(-6,.27),p(-3,.03),p(0,-.08),p(3,.03),p(6,.27),p(6,1)]
                self.poly(pts,BLUE[3 if j<9 else 4],self.rng.randint(-12,10))
                self.line(pts,BLUE[1])
                self.line([p(-5,.41),p(-2,.17),p(2,.17),p(5,.41)],BLUE[5])
                self.line([p(4,.48),p(4,.80)],BLUE[6])
        for k in range(-PRIORY_DEPTH,1,34):
            self.rod([tile(k,0),tile(k,1)])
            self.gem(tile(k,.92),4,7,BLUE[6],BRONZE)
            self.gem(self.xy(0,k,323),4,11,GILT)
        self.rod([tile(-PRIORY_DEPTH,1),tile(0,1)])
        f=self.face(0,0)
        self.poly([f(-73,239),f(0,316),f(73,239)],PEARL[5])
        for j in range(7):
            r=69-9*j
            self.band(f,-r,r,241+10*j,[PEARL[7],PEARL[4]])
        for i in (-1,1):
            for z,c in [(5,INK),(3,GOLD[5]),(1,PEARL[8]),(-1,PEARL[4]),(-4,PEARL[6]),(-6,PEARL[2])]:
                self.line([f(i*74,239+z),f(0,316+z)],c,3)
        self.weathercock(0,0,330)
        self.rose(f,0,266,16,8)
        for j in [-23,23]:
            self.gem(f(j,266),6,12,GILT)
        self.ledge(0,3,144,PRIORY_DEPTH+3,242,9)
        self.ledge(0,3,145,PRIORY_DEPTH+3,233,6,True)

    def paint(self):
        self.campanile(108)
        f=self.face(0,0)
        side=self.face(-69,0,True)
        self.masonry(self.face(-69,-PRIORY_DEPTH//2,True),PRIORY_DEPTH,0,239,DUSK)
        self.masonry(f,138,0,239,PEARL)
        self.roof()
        bays=range(-378,-80,60)
        for u in bays:
            for v in [-12,12]:
                self.lancet(side,u+v,160,40,6,DUSK)
        aisle(self,144,69,PRIORY_DEPTH,106,153,bays,DUSK,BLUE)
        for i,u in enumerate(bays):
            self.pilaster(-147,u-20,14,16,117,43)
            if i%2==0:
                self.bloom(self.face(-144,u,True),-19,97,46,16)
        self.lancet(f,0,3,60,24,PEARL,True)
        self.rose(f,0,178,45,12)
        for u in [-50,50]:
            self.reliquary(f,u,85)
            self.bloom(f,u,134,30,9)
            self.bloom(f,u,20,19,12)
        self.campanile(-108)
        self.bloom(self.face(-150,-45,True),0,17,14,23)
        return self.finish()


class Cutter(Coast):
    """High gilded prow, lateen sail and two loose sculls."""

    def hull(self):
        def p(j,side=1,h=0):
            t=j/50
            return self.xy(t*(109+h*.4),side*(23+h*.16)*(1-t*t)**.77,
                           h+(7+6*t)*t**4)
        for side in (-1,1):
            for h in range(20):
                pts=[p(j,side,h) for j in range(-50,51)]
                self.line(pts,BLUE[1+h//6],3)
                for i in range(-49,48,6):
                    k=3 if h%5==1 else 1 if h%5==0 else 2
                    self.line([p(i,side,h),p(min(50,i+5),side,h)],BLUE[k])
            self.rod([p(j,side,19) for j in range(-50,51)])
            self.line([p(j,side,6) for j in range(-50,51)],GOLD[4])
            if side<0:
                self.poly([p(j,side,18) for j in range(-50,51)]+
                          [p(j,1,18) for j in range(50,-51,-1)],GOLD[1])
                for i in range(-49,50,3):
                    self.line([p(i,-.94,18),p(i,.94,18)],GOLD[2])
                    self.line([p(i,-.72,18),p(i,.52,18)],PEARL[3])
                for i in [-35,-24,-13,15,28]:
                    pts=[p(i,-.92,20),p(i,.92,20)]
                    for w,c in [(8,INK),(6,GOLD[2]),(3,PEARL[5]),(1,SUN)]:
                        self.line(pts,c,w)
        for j in range(-39,46,7):
            self.gem(p(j,1,12),3,5,BLUE[5],GOLD[2])
        for sign in (-1,1):
            u,v=p(sign*50,0,20)
            self.rod([(u,v),(u+sign*7,v-14),(u+sign*3,v-22)])
            self.gem((u+sign*3,v-22),5,10,BLUE[6],BRONZE)
        # Weathered ivory sculls cross the nearer gunwale.
        for u in (-28,-7):
            path=[self.xy(u+19,3,28),self.xy(u-34,57,1)]
            self.line(path,INK,4)
            self.line(path,PEARL[6],2)
            v=self.xy(u-21,44,5)
            self.line([v,path[-1]],BLUE[1],8)
            self.line([v,path[-1]],BLUE[4],5)
            self.line([v,path[-1]],GOLD[4],1)

    def paint(self,furled):
        self.hull()
        f=self.face(0,0)
        for u in [-101,100]:
            self.line([f(u,30),f(0,132)],INK,2)
            self.line([f(u,30),f(0,132)],PEARL[5])
        self.rod([f(0,18),f(0,137)])
        self.gem(f(0,137),5,11,"58cdd6",GOLD[2])
        for i in range(4):
            self.band(f,-4,4,36+24*i,[BRONZE,SUN,GILT,INK])
        for u in range(38):
            t=u/38
            z=134+4*sin(6*t)
            self.line([f(u,z),f(u,z-13+12*t)],ROSE[1+(u//10)%2])
            self.pen.point(f(u,z),rgb(GOLD[6]))
        # The boom runs diagonally upward from the stern. Sail gores
        # bow out in the breeze without distorting the sewn border.
        def cloth(i,j):
            t=i/72
            height=9 if furled else 83
            return f(-76+84*t-6*sin(j*pi)*t,42+73*t-j*(3+height*t)-8*sin(pi*t)*j)
        for i in range(72):
            for j in range(20):
                v=j/20
                w=(j+1)/20
                color=PEARL[[6,7,8,7,7,6,6,5][i//3%8]]
                if i%12==0: color=PEARL[4]
                if j in (0,19) or i>69: color=GOLD[3]
                elif j in (1,2,17,18) or i>65: color=BLUE[4]
                self.poly([cloth(i,v),cloth(i+1,v),cloth(i+1,w),cloth(i,w)],color)
        self.rod([cloth(0,0),cloth(72,0)])
        if furled:
            for i in range(12,72,13):
                self.rod([cloth(i,0),cloth(i,1)])
        else:
            self.sun(*cloth(51,.55),17)
        return self.finish()


class Cypress(Coast):
    def tree(self,x,y,h,sway):
        rng=self.rng
        def p(t):
            return round(x+sway*t*t+2*sin(9*t)),round(y-h*t)
        for i in range(-6,7):
            self.line([(x+i*2,y+abs(i%3)),(x+i,y-13),p(.58)],
                      [DUSK[1],GOLD[1],PEARL[3],PEARL[4]][(i+6)//4],3)
        # Columnar silhouette with a pale seaward edge. Masses are laid
        # in first and the sprays overlap in layers toward the crown.
        clusters=[]
        for i in range(3,28):
            t=i/28
            u,v=p(t)
            width=h*.116*(1-t**1.8)**.85*min(1,6*t)
            for k in range(-2,3):
                cx=round(u+k*width*.408+rng.randrange(-3,4))
                cy=round(v+rng.randrange(-5,5))
                r=round(4+width*.29)
                b=round(r*rng.uniform(1.35,2.1))
                self.pen.ellipse((cx-r,cy-b,cx+r,cy+b),fill=rgb(LEAF[1]))
                clusters.append((cx,cy,r,b,k))
        for cx,cy,r,b,k in clusters:
            level=max(1,2+k+rng.randint(-1,1))
            self.pen.ellipse((cx-r,cy-b,cx+r,cy+b),fill=rgb(LEAF[level]))
            for _ in range(3*r):
                u=rng.randrange(-r,r)
                v=rng.randint(-b,b)
                if (u/r)**2+(v/b)**2>1: continue
                x1,y1=cx+u,cy+v
                x2=x1+rng.randint(-2,2)
                y2=y1-rng.randint(3,9)
                shade=min(7,max(1,level+int(u>0)+int(v<0)+rng.randint(-1,1)))
                self.line([(x1,y1),(x2,y2)],LEAF[shade],2)
                self.line([(x2,y2),(x2+1,y2-2)],LEAF[shade+1])
                if rng.randrange(3)==0:
                    self.line([(x1,y1),(x1-2,y1-4)],LEAF[shade-1])
        for i in range(33):
            u=x+rng.randint(-16,16)
            v=y+rng.randint(-3,2)
            w=u+rng.randint(-5,5)
            z=v-rng.randint(4,11)
            self.line([(u,v),(w,z)],LEAF[1],4)
            self.line([(u,v),(w,z)],LEAF[rng.randint(4,7)],2)
            if i%6==0: self.poppy(w,z)

    def paint(self,pair):
        x,y=self.origin
        if pair:
            self.tree(x+9,y-7,169,9)
            self.tree(x-12,y+4,123,-6)
        else:
            self.tree(x,y,212,-7)
        return self.finish()


def buildings():
    return dict(beacon=Pharos(541).paint(),priory=Priory(781).paint(),
                cypress=Cypress(721).paint(False),cypress2=Cypress(329).paint(True),
                skiff=Cutter(91).paint(False),skiff2=Cutter(92).paint(True))
