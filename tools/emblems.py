"""Tiny paintings for the hero's five actions and the three blessings.
The square versions fit the desk controls, the round versions live in the
brass setting. The light is painted into the glass, never the outer border.
"""
from random import Random
from math import sin, cos, pi, tau, hypot
import numpy as np
from PIL import Image, ImageDraw, ImageFilter

SIZE=120
INK='#100a17'
JET='#07081a'
GOLD='#eea847'
SUN='#ffe9a1'
WHITE='#ffffdc'
OLD='#82412c'
RUBY='#be2630'
STEEL='#6865a2'
CYAN='#73eafa'
VIOLET='#bf79ff'

# Ink, body, reflected edge, dazzling point.
COLOURS=[
    ('200e20','ce3337','ffc15f','fff6e2'),
    ('151027','9f5a1d','ffc84f','fff9dc'),
    ('080934','7330bc','d380ff','edffff'),
    ('25091a','aa1f18','ff7936','ffef85'),
    ('240921','7b1342','fc6a69','fff3cb'),
    ('160a1d','ac2818','ff963d','ffe788'),
    ('0c1641','196ab6','41ffef','ccffff'),
    ('1e0e43','7544c9','d56aff','ffea82'),
    ('041c30','09736b','72f7ed','fffee9'),
    ('170f30','4440a5','849bfd','e7fcff')
]


class Illuminator:
    def __init__(self,index,scale=2):
        self.idx=index
        self.s=scale
        self.art=Image.new('RGBA',(SIZE*scale,)*2)
        self.d=ImageDraw.Draw(self.art)
        self.r=Random(72+31*index)
        a,b,c,d=self.cols=['#'+i for i in COLOURS[index]]
        self.fill([a,b])
        self.glow((57,65),45,b,.73)
        for i in range(75):
            x=self.r.randrange(0,120)
            y=self.r.randrange(0,120)
            t=self.r.random()
            if t>.7:
                self.disk((x,y),.51 if t>.86 else .25,d if i%2 else c)
            else:
                u,v=x-60,y-59
                p=self.r.uniform(1.05,1.22)
                self.line([(x,y),(60+u*p,59+v*p)],self.r.choice((a,b)),self.r.uniform(.35,.8))

    def vec(self,p):return tuple(round(self.s*z) for z in p)
    def line(self,v,c,w=1):
        self.d.line(list(map(self.vec,v)),c,max(1,round(w*self.s)),joint='curve')
    def shape(self,v,c,edge='',w=1):
        self.d.polygon(list(map(self.vec,v)),c)
        if edge:self.line([*v,v[0]],edge,w)
    def disk(self,p,r,c,ry=None,edge='',width=1):
        x,y=p
        ry=ry if ry is not None else r
        self.d.ellipse(self.vec((x-r,y-ry,x+r,y+ry)),fill=c,outline=edge or None,width=max(1,round(width*self.s)))
    def loop(self,p,r,c,width=1,ry=None):
        self.disk(p,r,None,ry,c,width)
    def ray(self,p,r,c,aspect=.67,t=.17,ang=0):
        x,y=p
        vertices=[(x+r*cos(a*pi/4+ang)*(t if a%2 else 1.)*aspect,y+r*sin(a*pi/4+ang)*(t if a%2 else 1.)) for a in range(8)]
        self.shape(vertices,c)
    def glow(self,p,r,c,alpha):
        x,y=self.vec(p)
        w=round(r*self.s*2.35)
        q=np.arange(-w,w+1)/(r*self.s)
        g=np.exp(-(q[:,None]**2+q[None,:]**2))*alpha
        self.art.paste(c,(x-w,y-w,x+w+1,y+w+1),Image.fromarray(np.uint8(255*g.clip(0,1.))))
    def fill(self,cols):
        for j in range(60,0,-1):
            t=(60-j)/60*.53
            a,b=[np.array(tuple(bytes.fromhex(c[1:]))) for c in cols]
            self.disk((60,60),j,tuple(np.uint8(a*(1.-t)+b*t)))
        if self.idx<5:
            img=Image.new('RGBA',self.art.size,cols[0])
            self.art=Image.alpha_composite(img,self.art)
            self.d=ImageDraw.Draw(self.art)

    def jewel(self,p,r,c,pale,tone):
        x,y=p
        f=[(x,y-1.6*r),(x+r,y),(x,y+1.6*r),(x-r,y)]
        self.shape(f,c,INK,2)
        self.shape([f[0],f[1],p,f[3]],pale)
        self.shape([f[3],p,f[2]],tone)
        self.line([f[3],f[0],f[1]],WHITE,.96)
        self.line([p,f[2]],pale,.8)
    def sword(self,o,t,length=72,brilliant=False):
        ux,uy=t
        x,y=o
        def v(dx,h):return x+ux*h-uy*dx,y+uy*h+ux*dx
        def path(arr):return [v(*a) for a in arr]
        h=length
        # The same asymmetric fuller, quillons and blue pommel as the sprite.
        for r,c in [(4,INK),(2.5,OLD),(1.2,GOLD)]:
            self.line([v(0,-29),o],c,r*2)
        for i in range(5):self.line([v(-2,-9-i*3),v(2,-11-i*3)],INK,1.2)
        self.jewel(v(0,-27),4,STEEL,CYAN,VIOLET)
        metal='#fa6927' if brilliant else '#5659ae'
        bright=SUN if brilliant else CYAN
        p=path([(-7,1),(-7,9),(-9,12),(-7,h-14),(0,h),(7,h-14),(9,12),(7,9),(7,1)])
        self.shape(p,metal,INK,3.)
        self.shape([*p[0:5],v(-1,15),o],bright)
        self.shape([p[2],p[3],p[4],v(-4,h-16),v(-4,14)],WHITE)
        self.line(p[3:7],SUN if brilliant else '#f7d8ff',1.8)
        self.line(path([(0,3),(0,h-2)]),WHITE,2.)
        self.shape(path([(1,11),(3,21),(1,h-25)]),'#c6381b' if brilliant else VIOLET)
        self.shape(path([(0,3),(-3,13),(0,25),(3,13)]),OLD if brilliant else '#38265c')
        self.shape(path([(0,5),(-1.3,12),(0,20),(1.3,12)]),WHITE)
        for s in (-1,1):
            guard=path([(0,-5),(17*s,0),(24*s,9),(17*s,7),(10*s,8),(5*s,4),(0,4)])
            self.shape(guard,OLD,INK,2.)
            self.shape([guard[0],guard[1],guard[2],v(14*s,4),v(0,1)],GOLD)
            self.line(path([(0,-5),(17*s,0),(23*s,8)]),WHITE,1.)
            self.line(path([(0,4),(10*s,8),(17*s,7)]),SUN,1.5)
            self.line(path([(3*s,-1),(10*s,1),(14*s,4)]),INK,1.)
        self.disk(o,7,OLD,edge=INK,width=2)
        self.loop(o,5,GOLD,2)
        self.jewel(o,4,RUBY if brilliant else '#2966be',WHITE,VIOLET if not brilliant else GOLD)

    def starcut(self):
        for j in range(19):
            u=self.r.uniform(70,167)
            x=self.r.uniform(61,124)
            y=u-x
            l=self.r.uniform(19,80)
            w=self.r.uniform(.2,3.)
            self.shape([(x-l,y+l),(x,y),(x-l*.31,y+l*.31+w)],self.r.choice((RUBY,GOLD,'#f3521a',SUN)))
        for j in range(3):
            p=[]
            for i in range(45):
                a=-1.24+.043*i
                p.append((37+cos(a)*(57+j*3),80+sin(a)*(45+j*4)))
            self.line(p,[RUBY,SUN,'#fb643a'][j],[8,2,1.8][j])
        self.glow((79,70),23,GOLD,.39)
        self.sword((39,81),(.70711,-.70711),79)
        for p,r in [((82,31),11),((86,63),5),((18,72),8),((61,41),4)]:
            self.glow(p,r*.72,WHITE,.6)
            self.ray(p,r,WHITE)
        self.ray((80,45),4,WHITE)

    def step(self):
        # A veiled golden swift leaving three ghost feathers.
        for i in range(23):
            y=self.r.randrange(32,95)
            x=self.r.randrange(33,99)
            self.line([(x-65,y+21),(x,y)],self.r.choice((GOLD,SUN,OLD,'#d76828')),self.r.uniform(.5,1.6))
        for j in range(7):
            x=9+j*5.2
            y=59-j*6.5
            z=27+j*2
            self.shape([(68,54),(x,y),(x+18,y+13),(48,y+21)],OLD,INK,1.)
            self.shape([(68,54),(x,y),(55,y+12)],'#e57f20')
            self.line([(x,y),(51,y+7)],SUN,1.7)
        for j in range(5):
            y=94-j*8
            x=20-j*4
            self.shape([(71,55),(x,y),(x+18,y-12),(50,y-17)],GOLD,OLD,1)
            self.line([(x+3,y-1),(66,53)],SUN,1)
        p=[(30,18),(67,32),(80,44),(87,42),(105,44),(94,50),(88,58),
           (75,63),(68,72),(47,94),(50,76),(56,65),(28,72),(47,56),(59,52),(36,35),(51,39)]
        self.shape(p,GOLD,INK,4)
        self.shape([*p[:8],(60,65),(69,51)],SUN)
        self.shape([p[0],p[1],p[2],(58,46)],WHITE)
        self.line(p[:6],WHITE,2)
        self.line([(83,48),(89,46)],INK,2.2)
        self.line([(50,76),(67,58),(90,54)],OLD,2.)
        self.line([(27,72),(65,56),(79,51)],WHITE,3.)
        self.line([(52,85),(71,61),(77,62)],WHITE,2.)
        self.glow((78,52),12,SUN,.55)
        self.ray((77,52),7,WHITE)
        self.ray((32,40),4,WHITE)
        self.ray((63,85),8,GOLD)
        self.ray((31,84),5,WHITE)

    def shards(self):
        o=(29,91)
        for angle in range(16):
            a=angle*.126-1.69
            u=self.r.randrange(48,129)
            self.line([o,(o[0]+u*cos(a),o[1]+u*sin(a))],self.r.choice((STEEL,VIOLET,'#7f4bf0')),self.r.uniform(.5,1.5))
        for j,(u,v) in enumerate([(34,16),(101,75),(88,27)]):
            dx=u-o[0]
            dy=v-o[1]
            n=hypot(dx,dy)
            w=12 if j==2 else 9
            def p(t,d):return o[0]+dx*t-d*dy/n,o[1]+dy*t+d*dx/n
            a=p(.61,-w)
            b=p(1.,0.)
            c=p(.71,w)
            h=p(.62,.27*w)
            self.glow(b,14,'#de9dff',.7)
            self.shape([o,a,b,c],'#7335db',INK,2)
            self.shape([o,a,h],'#ce85ff')
            self.shape([a,b,h],WHITE)
            self.shape([b,c,h],'#68dbff')
            self.line([b,h,o],WHITE,2)
            self.line([a,o,c],VIOLET,1.)
            self.line([p(-.34,0),o,p(.6,-w*.49)],'#b195ff',1.7)
            self.line([o,c],CYAN,1.)
            self.ray((u,v),9,WHITE)
        self.glow(o,19,VIOLET,.62)
        self.ray(o,18,WHITE)
        self.ray(o,11,WHITE,.83,.3,.76)
        for j,(x,y) in enumerate([(60,24),(49,47),(68,70),(75,92),(96,52),(18,58)]):
            self.jewel((x,y),2.2,STEEL,WHITE,VIOLET)

    def sunburst(self):
        for i in range(16):
            a=i*tau/16
            n=self.r.uniform(44,59)
            def p(q,k=0):return 60+q*cos(a+k),60+q*sin(a+k)
            self.shape([p(21),p(39,-.068),p(n,.06),p(31,.14)],'#db4818',INK,1)
            self.line([p(11),p(n,.06)],GOLD,2.)
        for r,c,w in [(39,OLD,5),(37,GOLD,1.6),(32,SUN,1.1),(26,INK,2),(22,GOLD,2)]:
            self.loop((60,60),r,c,w)
        for j in range(8):
            a=(j+.5)*tau/8
            p=60+35*cos(a),60+35*sin(a)
            self.disk(p,3,INK)
            self.disk(p,2,WHITE)
        self.ray((60,60),40,SUN,1.,.26,pi/4)
        self.ray((60,60),53,INK,.89,.23)
        self.ray((60,60),51,'#ffb81b',.89,.2)
        self.ray((60,60),46,WHITE,.9,.13)
        self.disk((60,60),16,'#f85016')
        self.disk((60,60),14,'#862937')
        self.glow((60,60),24,'#ffd956',.46)
        self.loop((60,60),15,WHITE,1.5)
        self.ray((60,60),30,WHITE,.9,.15)
        self.ray((60,60),12,WHITE,1.,.22,pi/4)

    def bottle(self):
        self.glow((60,70),35,RUBY,.78)
        p=[(50,35),(50,43),(30,55),(25,74),(37,94),(52,102),(70,102),(83,96),(96,75),(91,55),(70,43),(70,35)]
        self.shape(p,'#331a3a',JET,7)
        self.line(p,'#4195ac',3)
        self.line(p[1:6],'#91f7ef',1.8)
        self.line(p[7:11],'#c1b6ec',2)
        q=[(32,58),(44,61),(73,54),(89,57),(91,74),(81,92),(68,98),(50,98),(37,89),(29,74)]
        self.shape(q,'#b90936')
        self.shape(q[2:6]+[(74,83),(78,69)],'#6a1133')
        self.shape([(35,63),(45,64),(67,58),(77,59),(58,81),(43,81)],'#f32452')
        self.shape([(31,76),(41,86),(69,96),(49,96),(38,90)],'#ff744a')
        self.line(q[:4],'#ff9896',2)
        self.line([(33,71),(36,60),(50,51)],WHITE,3)
        self.line([(77,91),(85,81)],'#ffbbba',2.4)
        self.line([(55,26),(55,39),(66,39),(66,25)],OLD,4)
        for x in range(48,73,3):
            self.line([(x,16),(x,30)],[GOLD,OLD,'#a24d32'][x%5%3],3.)
        self.disk((60,16),13,GOLD,4,INK,1.8)
        for y in [29,37]:
            self.line([(44,y),(76,y)],INK,9)
            self.line([(44,y),(76,y)],OLD,6)
            self.line([(44,y-1),(76,y-1)],GOLD,4)
            self.line([(48,y-2),(63,y-2)],WHITE,1)
        self.jewel((60,37),6,RUBY,SUN,OLD)
        self.disk((60,74),17,'#650f36',edge=GOLD,width=2)
        self.disk((60,74),14,RUBY)
        for w,c in [(8,OLD),(6,WHITE)]:
            self.line([(49,74),(71,74)],c,w)
            self.line([(60,63),(60,85)],c,w)
        self.ray((34,62),10,WHITE)
        self.ray((79,31),6,WHITE)

    def sunsteel(self):
        self.disk((58,54),32,'#81102a')
        for i in range(28):
            a=i*tau/28
            def p(r,k=0):return (58+r*cos(a+k),54+r*sin(a+k))
            self.shape([p(26,-.1),p(self.r.randrange(38,53)),p(26,.07)],GOLD if i%2 else OLD)
        self.loop((58,54),32,SUN,1.7)
        self.loop((58,54),26,GOLD,1)
        for s in [-1,1]:
            for j in range(4):
                t=43+j*10
                x=62+s*(10+3*j)
                self.shape([(62,83),(x,t-22),(x+7*s,t-9),(x+6*s,t),(x+19*s,t-4),(x+12*s,t+10)],'#f43511',OLD)
                self.line([(x,t-22),(x+5*s,t-9),(x-2*s,t+7)],GOLD,2)
            self.glow((49+s*12,56),17,'#ff9426',.4)
        self.sword((62,81),(-.08,-.997),75,True)
        self.ray((55,22),13,WHITE)
        self.ray((31,76),7,WHITE)

    def moonwell(self):
        self.glow((60,39),26,'#61ffe6',.64)
        self.disk((56,37),25,'#4bd5f7',edge=JET,width=3)
        self.disk((61,30),22,'#1f236d')
        self.disk((64,27),20,'#13173b')
        for a,b,w in [(.33*pi,1.31*pi,3),(1.08,4.81,1)]:
            self.line([(56+24*cos(x),37+24*sin(x)) for x in np.linspace(a,b,45)],WHITE,w)
        self.ray((70,28),16,WHITE)
        self.ray((87,50),6,CYAN)
        self.ray((35,22),8,CYAN)
        for s in (-1,1):
            for i in range(3):
                x=60+s*(30+i*5)
                y=68+9*i
                self.shape([(60+s*9,85),(x,y-27),(x-s*2,y+7),(x-12*s,y+11)],'#085f82',JET,1.5)
                self.line([(x,y-27),(x-4*s,y-9),(x-18*s,y+5)],CYAN)
        self.disk((60,92),37,'#055058',13,GOLD,1.4)
        self.disk((60,86),42,'#1173a6',13,JET,2)
        self.loop((60,86),39,WHITE,1,11)
        for r in (16,26,32):
            self.loop((60,86),r,CYAN,1,r*.26)
        for j in range(5):
            x=48+5*j
            self.line([(x,51),(x+1,60),(x-3,73),(x+7,85)],'#4ce7ff' if j%2 else WHITE,1.8 if j in [0,4] else 4)
        for p in [(47,78),(68,66),(67,90),(89,79),(32,83)]:self.ray(p,5,WHITE)
        self.jewel((60,99),6,STEEL,WHITE,CYAN)

    def meteor(self):
        for i in range(16):
            x,y=self.r.uniform(14,75),self.r.uniform(48,95)
            self.line([(x,y),(x+43,y-61)],self.r.choice((STEEL,VIOLET,CYAN)),self.r.uniform(1.1,2.7))
        self.shape([(16,81),(20,58),(43,33),(40,49),(67,17),(58,37),(102,7),(82,40),(98,34),(68,80),(61,95),(41,107)],'#6723bc')
        self.shape([(19,73),(56,41),(46,61),(92,19),(73,54),(88,49),(50,97),(28,90)],'#de51e8')
        self.shape([(29,56),(73,38),(53,67),(75,57),(45,93),(23,85)],'#ffb6e0')
        self.glow((44,77),27,'#fe65f0',.91)
        self.disk((43,76),23,'#d576fd',edge=WHITE,width=2)
        self.loop((43,76),18,GOLD,3)
        self.ray((43,76),46,'#fff789',1.,.19,-.7)
        self.ray((43,76),33,WHITE,.85,.23,.09)
        self.ray((43,76),26,WHITE,1.,.28,-.7)
        self.jewel((44,76),7,RUBY,WHITE,'#ffae46')
        for p in [(23,46),(53,25),(82,70),(96,40)]:
            self.ray(p,10,WHITE)
            self.ray(p,5,GOLD,1.,.24,.61)

    def blade(self):
        reed=self.idx==8
        ang=-.807 if reed else -.923
        x,y=(44,78) if reed else (45,79)
        def p(t,u=0.):return x+cos(ang)*t-sin(ang)*u,y+sin(ang)*t+cos(ang)*u
        def v(*points):return [p(*pt) for pt in points]
        frost='#65fff1' if reed else '#77bcff'
        deep='#103856' if reed else '#21134a'
        glow='#2cf4ff' if reed else '#af7dff'
        self.glow(p(24),45.,glow,.59)
        if reed:
            for i in [0,1,2]:
                path=[p(j,(-1)**i*(16+5*i+5*sin(j*.069+i))) for j in range(-9,55)]
                self.line(path,deep,3.8)
                self.line(path,frost,1.4)
                self.line(path[6:23],WHITE,1.)
            for i in range(13):
                q=p(self.r.uniform(-11.,58.),self.r.choice((-1,1))*self.r.uniform(19.,33.))
                self.disk(q,self.r.uniform(1.,3.),None,edge=frost,width=1.)
        else:
            for i in range(5):
                s=1 if i%2 else -1
                path=[p(j,s*(12+4*i+self.r.uniform(-6.,6.))) for j in range(-5,47,5)]
                self.line(path,deep,5.)
                self.line(path,glow,2.)
                self.line(path[1:-1],WHITE,1.)
        for k,r in [(INK,10),(OLD,7),(GOLD,3)]:self.line([p(-28),p(3)],k,r)
        for t in range(-23,2,4):self.line([p(t,-3),p(t+2,3)],INK,2.)
        self.jewel(p(-24),4.3,deep,frost,glow)
        if reed:
            arr=v((1,-6),(23,-5),(69,0),(23,4),(1,5))
            self.shape(arr,deep,INK,2.4)
            self.shape([arr[0],arr[1],arr[2],p(30),p(10)],'#b6fffa')
            self.shape(v((10,-4),(22,-2),(69,.0),(22,2)),'#409cc1')
            self.line(v((7,-4),(23,-4),(69,.0)),WHITE,2.)
            self.line(v((12,.0),(23,-1),(67,0)),frost,1.4)
            self.line(v((25,3),(66,0)),WHITE,1.6)
            curl=v((-19,2),(-17,11),(-11,15),(0,15),(3,11),(0,5))
            self.line(curl,INK,7)
            self.line(curl,GOLD,4.)
            self.line(curl[1:4],SUN,1.7)
            for s in (-1,1):
                horn=v((-5,0),(-2,s*9),(12,s*17),(23,s*17),(14,s*13),(8,s*4),(8,0))
                self.shape(horn,OLD,INK,2.2)
                self.line(horn[:4],GOLD,3.)
                self.line(horn[1:4],WHITE,1.)
                self.shape(v((1,s*5),(9,s*9),(12,s*14),(6,s*10)),frost)
                self.line(v((11,s*7),(25,s*7),(33,s*2)),SUN,1.5)
            self.ray(p(61,-.3),12,WHITE,.6,.18,.22)
        else:
            form=v((0,-9),(21,-12),(33,-12),(42,-18),(50,-12),(64,-10),
                   (67,-2),(55,12),(44,17),(31,17),(8,11),(0,9))
            self.shape(form,deep,INK,3.)
            self.shape(form[1:6]+[p(40,-5),p(24,-6),p(7,-2)],STEEL)
            self.line(form[1:6],WHITE,2.)
            self.shape(form[6:11]+[p(32,10),p(46,8)],'#445ccf')
            self.line(form[6:11],frost,4.7)
            self.line(form[6:11],WHITE,1.9)
            self.line(v((9,0),(27,-3),(22,3),(39,-4),(35,1),(57,-6)),glow,4.)
            self.line(v((13,-1),(26,-3),(22,3),(39,-4),(35,1),(57,-6)),WHITE,1.6)
            for s in (-1,1):
                horn=v((-5,0),(-3,s*12),(-8,s*18),(-12,s*14),(-8,s*23),(-3,s*21),
                       (6,s*14),(14,s*5),(14,.0))
                self.shape(horn,OLD,INK,2.)
                self.line(horn[4:8],GOLD,4.)
                self.line(horn[4:8],SUN,1.7)
            self.ray(p(50,13),11,WHITE,.65,.16,.41)
        self.disk(p(3),9,OLD,edge=INK,width=2.)
        self.loop(p(3),7,GOLD,2.5)
        self.jewel(p(3),4.5,deep,frost,glow)
        self.ray(p(1,-2),5.5,WHITE,.85,.21,.23)


    def make(self):
        [self.starcut,self.step,self.shards,self.sunburst,self.bottle,
         self.sunsteel,self.moonwell,self.meteor,self.blade,self.blade][self.idx]()
        # Set the enamel beneath a single smooth convex surface. The
        # brightest flecks sit just under the rim, with dark lead between.
        result=self.art.resize((SIZE,)*2,Image.Resampling.LANCZOS)
        comp=np.array(result.convert('RGB'),dtype=np.float32)
        y,x=np.mgrid[-59.5:60.5,-59.5:60.5]/60.
        d=np.hypot(x,y)
        val=np.maximum(.0,comp.max(axis=2)-134.)/121
        bloom=np.array(Image.fromarray(np.uint8(255*val)).filter(ImageFilter.GaussianBlur(4.5)))/255.
        comp+=bloom[...,None]*np.array(list(bytes.fromhex(COLOURS[self.idx][2])))*.36*(1-val[...,None])
        diffuse=np.maximum(.0,np.cos(6*x+y*4))*.06+np.clip(.19-y*.2-x*.26,0,.4)
        oxide=1.09-.13*d**2-.38*np.maximum(0,(d-.8)*4.)
        comp*=np.maximum(.53,oxide)[...,None]
        comp+=(np.exp(-((d-.93)*31.)**2)*diffuse+np.exp(-((x+.4)**2+(y+.62)**2)*13.)*.25)[...,None]*[158,143,194]
        darkgrain=np.random.default_rng(39+self.idx).uniform(-4,4,d.shape)
        comp+=darkgrain[...,None]
        lit=Image.fromarray(np.uint8(comp.clip(0,255))).filter(ImageFilter.UnsharpMask(.72,89,3))
        lit.putalpha(result.getchannel("A"))
        return lit


def painted(i):
    return Illuminator(i).make()


if __name__=='__main__':
    import os
    image=Image.new('RGBA',(SIZE*4,SIZE*2))
    for j in range(8):
        image.alpha_composite(painted(j),(SIZE*(j%4),SIZE*(j//4)))
    image.save(os.environ.get('TMPDIR','/tmp')+'/emblems.png')
