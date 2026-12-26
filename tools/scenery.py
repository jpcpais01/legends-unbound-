"""Small scenery paintings for Starfall. Run from the project directory.
All coordinates are pixels relative to the upper left of each transparent tile."""
from PIL import Image,ImageDraw
import numpy as np
import math, random
from math import sin,cos,pi,hypot,sqrt,tau
from functools import lru_cache

ink='0b0b16'
seed=143
@lru_cache(None)
def col(c):
    return tuple(bytes.fromhex(c)) if isinstance(c,str) else c
def shift(c,v):
    return tuple(int(np.clip(x+v,1,255)) for x in col(c))
def mix(a,b,t):
    return tuple(int(x*(1-t)+y*t) for x,y in zip(col(a),col(b)))
def pt(x,y):return round(x),round(y)
def start(w,h,k):
    global im,d,R,H,W,F
    W,H,F=w,h,k
    im=Image.new('RGBA',(w,h))
    d=ImageDraw.Draw(im)
    R=random.Random(k)
def line(p,c,w=1):
    d.line([pt(*v) for v in p],col(c),w,joint='curve')
def poly(p,c,edge=ink,w=1):
    d.polygon([pt(*v) for v in p],col(c))
    if edge:line(p+[p[0]],edge,w)
def dot(x,y,c):d.point(pt(x,y),col(c))
def oval(x,y,r,c,g=None,e=None,w=1):
    h=r if g is None else g
    d.ellipse((pt(x-r,y-h),pt(x+r,y+h)),col(c) if c else None,col(e) if e else None,w)
def gem(x,y,r,h,c,e=ink):
    poly([(x-r,y),(x,y-h),(x+r,y),(x,y+h)],c,e)
def morph(p,q,t):
    return (p[0]*(1-t)+q[0]*t,p[1]*(1-t)+q[1]*t)
def curve(p,u):
    while len(p)>1:p=[morph(x,y,u) for x,y in zip(p,p[1:])]
    return p[0]
def glow(x,y,r,c,power=1.,h=None):
    global im,d
    a=np.asarray(im).copy()
    y0,x0=np.indices((H,W))
    l=np.exp(-((x0-x)/r)**2-((y0-y)/(h or r))**2)*power
    a[:,:,:3]=np.clip(a[:,:,:3].astype(float)+l[:,:,None]*col(c),0,255).astype('uint8')
    im=Image.fromarray(a)
    d=ImageDraw.Draw(im)
def finish(grain=4):
    a=np.asarray(im).copy()
    rng=np.random.default_rng(seed)
    y,x=np.indices((H,W))
    # Form broad colour clusters, let light from emissive planes travel
    # onto adjacent metal and return cool skylight along exposed bevels.
    from scipy.ndimage import gaussian_filter
    src=a[:,:,:3].astype('f')
    mask=a[:,:,3].astype('f')/255
    v=src.max(axis=2)
    lamps=np.clip((v-143)/83,0,1)*mask
    bloom=src*lamps[:,:,None]
    falloff=.29*np.clip(y/H-.40,0,.60)
    occlusion=np.minimum(.33,gaussian_filter(mask,3)-.31)
    light=np.clip(gaussian_filter(mask,3)-gaussian_filter(mask,7),-.18,.16)
    n=rng.normal(0,grain*.47,(H,W))+rng.normal(0,grain*.69,(H//3+1,W//3+1))[y//3,x//3]
    n+=rng.normal(0,grain*.73,(H//9+1,W//9+1))[y//9,x//9]
    # Two directional occlusion gradients, quantised to retain sharp ink.
    z=gaussian_filter(v*mask,2.1)
    gy,gx=np.gradient(z)
    planes=np.clip(gx*.43+gy*.84,-15,14)
    n+=np.floor(planes*.42)*1.5+light*31
    dry=src*(1-falloff[:,:,None])+(n-occlusion*6)[:,:,None]
    dry+=np.array([-2,-1,6],dtype='f')
    for radius,weight in [(6.,.23),(27.,.49)]:
        dry+=gaussian_filter(bloom,(radius,radius,0))*weight
    rim=mask*(1-gaussian_filter(mask,1.3))
    dry+=rim[:,:,None]*[6,10,14]
    rgb=np.clip(dry,0,255).astype('uint8')
    a[:,:,:3]=rgb*(a[:,:,3:]>0)
    Image.fromarray(a).save('art/decor_'+F+'.png',optimize=True)

AMBER=['261522','5e2e22','8b3c18','c86421','e58b26','ffc145','ffda6d','fff197','fffbd4']
AMETHYST=['160e28','261746','422162','5c2a94','8132b2','b449dd','e26df6','ffabff','ffeafd']
def crystal(x,y,tx,ty,w,colors=AMBER,bias=0):
    # A hexagonal shaft with a chisel crown, four visible planes and a
    # handful of embedded inclusions. The axis follows the actual shaft.
    dx,dy=tx-x,ty-y
    h=hypot(dx,dy)
    nx,ny=-dy*w/h,dx*w/h
    def p(u,v):return x+dx*u+nx*v,y+dy*u+ny*v
    def c(i):return colors[max(0,min(i+bias,len(colors)-1))]
    a,b,f,g=p(-.03,-.57),p(.02,-.26),p(.08,.51),p(.07,.82)
    e,k,l,m=p(.68,-.93),p(.57,-.44),p(.69,.52),p(.76,.96)
    top=p(1.,0.)
    poly([a,e,top,m,g,f,b],c(1),ink,4 if w>11 else 2)
    for i,points in [(4,[a,e,k,b]),(3,[k,l,f,b]),(2,[l,m,g,f]),(7,[e,top,k]),(6,[top,k,l]),(4,[top,l,m])]:
        poly(points,c(i),None)
    poly([k,morph(k,l,.83),morph(b,k,.54)],c(4),None)
    poly([morph(k,b,.16),morph(k,b,.55),morph(l,f,.45)],c(5),None)
    poly([morph(l,f,.45),morph(k,b,.55),morph(b,k,.09)],c(2),None)
    poly([l,morph(l,m,.94),morph(l,f,.53)],c(3),None)
    for i in range(round(w*.69)):
        u,v=R.uniform(.15,.55),R.uniform(-.6,.6)
        line([p(u,v),p(u+R.uniform(.004,.06),v)],c(R.choice((3,4,5))))
    line([a,e,top,m,l,k,e],c(6))
    line([b,k,top],c(7))
    line([morph(f,l,.2),l,top,e],c(8))
    line([morph(l,m,.6),m],c(5))
    line([p(.89,-.29),top,p(.96,.11)],c(8),2 if w>=10 else 1)
    if w>=10:
        for i in range(3):
            u,v=R.uniform(.26,.65),R.uniform(-.35,.35)
            line([p(u,v),p(u+.02,v+.13)],c(6))
        gem(*k,1.7,3.8,c(8),None)

def stone(points,c,edge='11101e',lit=20,w=2):
    poly(points,c,edge,w)
    center=tuple(np.array(points).mean(axis=0))
    for j in range(len(points)):
        a,b=points[j],points[(j+1)%len(points)]
        inner=morph(a,center,.14)
        p=morph(b,center,.14)
        v=lit if (b[0]-a[0])>(b[1]-a[1])*.34 else -11
        line([morph(inner,p,.05),morph(p,inner,.05)],shift(c,v),1)
    for j in range(round(abs(center[0]-points[0][0])*.48)):
        a,b=R.sample(points,2)
        x,y=morph(morph(a,b,R.random()),center,.31)
        line([(x,y),(x+R.randint(0,2),y)],shift(c,R.randint(-13,10)))

def block(x,y,w,h,depth,c='404753',sign=1,stroke=2):
    # Bottom corner in front, with an isometric exposed cap.
    a=(x,y); b=(x+w*sign,y-w*.39); e=(x-depth*sign,y-depth*.41);f=(b[0]+e[0]-x,b[1]+e[1]-y)
    def up(p):return p[0],p[1]-h
    stone([up(a),up(b),b,a],shift(c,-10),w=stroke)
    stone([up(e),up(a),a,e],shift(c,3),w=stroke)
    stone([up(e),up(f),up(b),up(a)],shift(c,21),w=stroke)

bark=['120f19','241923','352729','493831','5b4730','796044','9d8253']
def tube(points,widths,palette=bark):
    n=len(points)
    steps=max(8,int(sum(math.dist(p,q) for p,q in zip(points,points[1:]))/2.5))
    pts=[curve(points,i/steps) for i in range(steps+1)]
    samples=[]
    for j,(x,y) in enumerate(pts):
        u=j/steps
        dx,dy=np.subtract(pts[min(j+1,steps)],pts[max(j-1,0)])
        h=hypot(dx,dy) or 1
        w=widths[0]*(1-u)+widths[1]*u
        nx,ny=-dy/h*w,dx/h*w
        if ny+.28*nx<0:nx,ny=-nx,-ny
        samples.append((x,y,nx,ny))
    for i in range(steps):
        x,y=pts[i];u=i/steps
        line([pts[i],pts[i+1]],palette[0],max(1,round(2*(widths[0]*(1-u)+widths[1]*u)+2)))
    def ribbon(ampl,k,size,skip=0):
        for j,(x,y,nx,ny) in enumerate(samples[:-1]):
            u=j/steps;radius=hypot(nx,ny)
            if radius<.85 or (skip and j%skip==0):continue
            t=ampl+.09*sin(u*12+k)
            X,Y,NX,NY=samples[j+1]
            line([(x+t*nx,y+t*ny),(X+t*NX,Y+t*NY)],palette[k],max(1,round(radius*size)))
    for params in [(.0,1,1.65),(-.21,2,1.19),(-.44,3,.78),(-.64,4,.27),(.17,3,.15,4),(-.45,5,.15,9)]:
        ribbon(*params)
def ivy(x,y,length=33):
    # Clusters hug the branches, with the brighter growth on the tips.
    u=x;v=y
    for i in range(0,length,4):
        t=i/length
        a=x+4*sin(t*4)
        b=y+i
        line([(u,v),(a,b)],"243623",2)
        u=a;v=b
        sign=R.choice([-1,1])
        r=(1-.7*t)*R.uniform(4.5,9)
        c=R.choice(['34604e','455836','6e793c','527941'])
        poly([(a,b),(a+2*sign,b+r*.86),(a+r*sign,b+r*.82),(a+.81*r*sign,b-2)],c,'192025')
        line([(a,b),(a+r*.66*sign,b+r*.23)],shift(c,27))
def sprout(x,y,scale=1,leaves=6):
    for i in range(leaves):
        dx,dy=R.uniform(-13,13)*scale,-R.uniform(4,17)*scale
        m=x+dx*.38;y0=y+dy*.39
        p=[(x,y),(m-2.2*scale,y0),(x+dx,y+dy),(m+2.2*scale,y0)]
        c=R.choice(['465634','365640','344c35','546732'])
        poly(p,c,'161e20')
        line([(m,y0),(x+dx,y+dy)],shift(c,29))
def roots():
    start(155,100,'roots')
    for j in range(16):
        oval(R.uniform(35,120),R.uniform(26,56),R.uniform(5,12),R.choice(['23242a','263329','2d3d29']),R.uniform(3,7),ink)
    for x,y in [(44,44),(33,71),(121,53),(79,83),(70,49),(97,58)]:sprout(x,y,.76)
    for points in [
        [(88,14),(65,47),(128,45),(117,88),(146,96)],
        [(75,22),(77,46),(151,34),(116,75),(156,66)],
        [(68,17),(72,69),(5,30),(38,90),(2,90)],
        [(103,23),(59,42),(89,86),(37,70),(48,99)],
        [(87,18),(92,57),(79,58),(112,66),(85,93)],
        [(69,21),(31,38),(77,77),(21,42),(12,91)]]:
        tube(points,(R.randint(7,12),.65))
    for x,y in [(65,25),(80,16),(101,31),(117,45),(57,37)]:
        ivy(x,y,R.randint(13,30))
    for x,y in [(46,40),(62,36),(96,40),(116,51),(72,24),(12,74),(93,88)]:
        sprout(x,y,.85)
    finish()
def purple():
    start(94,90,'purple')
    for i in range(20):
        x,y=R.randint(15,77),R.randint(64,83)
        oval(x,y,R.randint(3,10),R.choice(['302342','241b31','33203d']),R.randint(2,6),ink)
    for p in [(47,75,12,23,10,-1),(46,70,53,4,11,0),(59,75,87,27,8,-1),
              (39,74,7,49,7,-1),(52,72,37,29,9,0),(57,76,71,35,7,0),(49,77,53,44,7,1),
              (35,75,18,57,6,0),(69,77,85,58,5,0),(58,81,69,60,5,-1)]:
        crystal(*p[:-1],AMETHYST,p[-1])
    for i in range(10):
        x,y=R.randint(12,82),R.randint(75,84)
        gem(x,y,3,4,'5e337e')
        dot(x,y-2,'ec8eff')
    glow(45,28,30,'bf35ff',.24)
    finish()

def fungus(x,y,r,h,lean=0,blue=False):
    # A ribbed cap with a glowing inner membrane and raised flecks.
    cx=x+lean;cy=y-h
    p=['121722','233241','244449','35716e','4f9289','74bdac','91e3cc'] if blue else ['17121b','2b1d2b','442437','59354a','805050','b57158','edaf65']
    tube([(x,y),(x+lean*.55+5,y-h*.28),(cx-lean*.55,cy+h*.21),(cx,cy)],(max(1.9,r*.21),r*.106),p)
    oval(cx,cy+r*.35,r*.91,p[1],r*.30,ink,2)
    for k in range(18):
        t=k*pi/17
        line([(cx,cy+r*.21),(cx+r*.85*cos(t),cy+r*(.29+.26*sin(t)))],p[3],2)
    shade1=['171d32','155260','1a9e97','29c4b8','57eaca','8effde','bcfff9'] if blue else ['27162b','552444','793656','a14052','cd625b','ee985d','ffce79']
    def fill(scale,k,top):
        pts=[]
        for i in range(32):
            a=pi+pi*i/31
            pts.append((cx+cos(a)*r*scale,cy+r*(.22+.88*sin(a)+top)))
        for i in range(20):
            a=pi*i/19
            pts.append((cx+r*cos(a)*scale,cy+r*(.22+.2*sin(a)+.045*sin(a*5)+top)))
        poly(pts,shade1[k],ink if not k else None,2)
    fill(1,0,0.)
    for j in range(1,7):
        a=j/7
        pts=[]
        for i in range(32):
            t=pi+pi*i/31
            pts.append((cx+r*(cos(t)*(1-a*.57)-.18*a),cy+r*(.22-a*.44+(.88-a*.51)*sin(t))))
        for i in range(20):
            t=pi*i/19
            pts.append((cx+r*(cos(t)*(1-a*.57)-.18*a),cy+r*(.22-a*.44+(.2-a*.14)*sin(t)+.046*sin(t*5))))
        poly(pts,shade1[j],None)
    for j in range(3):
        m=[4,6,7][j] if blue else [5,6,8][j]
        for k in range(m):
            u=(k+.5+R.uniform(-.21,.21))/m*1.83-.915
            v=R.uniform(-.062,.062)+[-.46,-.20,.085][j]+.15*cos(1.8*u)*(j*.5)
            px,py=cx+r*u*[.62,.84,.93][j],cy+r*v
            sz=max(1,r*R.uniform(.046,.089)*(1.-abs(u)*.5))
            oval(px,py,sz*1.55,'30d7c6' if blue else 'ffa64d',sz*1.55)
            oval(px,py,sz,'b6fffa' if blue else 'fff396',sz*1.2)
            oval(px,py-1,sz*.65,'fffde9',sz*.69)
    for j in range(22):
        dx=R.uniform(-.73,.73)
        dot(cx+dx*r,cy+R.uniform(-.32,.2)*r,'87ffff' if blue else 'ffb757')
    glow(cx-r*.13,cy-r*.15,r*.83,'00a382' if blue else 'ff9d42',.35,r*.47)

def mushrooms():
    start(130,165,'shroom')
    for j in range(15):
        oval(R.uniform(28,92),R.uniform(130,149),R.uniform(4,12),'302437',R.uniform(3,8),ink)
    fungus(67,154,53,113,-9)
    fungus(92,151,23,60,11)
    fungus(25,150,15,37,-4)
    for x,y in [(15,158),(54,157),(81,149),(109,152),(102,162)]:sprout(x,y,.76)
    for x,y in [(18,145),(45,141),(108,142)]:
        ivy(x,y,13)
    for x,y,r in [(36,147,8),(80,151,7),(54,145,5)]:
        oval(x,y,r,'592744',r+2,ink)
        oval(x-2,y-2,r*.46,'ad3b64')
        oval(x-3,y-3,1,'fed784')
    glow(66,72,48,'f59053',.26)
    finish()
    start(65,55,'mint')
    for i in range(9):oval(R.uniform(9,53),R.uniform(42,49),R.randint(5,9),'153634',3,ink)
    for x,y,r,h,l in [(35,47,14,34,-8),(49,47,9,23,4),(12,47,9,17,0),(27,50,5,10,1),(40,49,6,13,-2)]:
        fungus(x,y,r,h,l,True)
    glow(28,25,31,'2cdccc',.32)
    finish(3)

def pillar():
    start(110,185,'pillar')
    for i,h in [(0,13),(11,6),(15,10)]:
        block(54,180-i,48-i*.59,h,44-i*.55,'38414a')
    for i in range(4):
        block(54,155-i*28,31,27,29,'3b424d')
    for j in [26,35,76]:
        x=j;y=48-abs(54-x)*.39
        line([(x,y),(x,y+106)],'212432',5)
        line([(x-2,y),(x-2,y+106)],'565c68')
    for i in range(2):
        block(54,47-i*8,38+i*5,9,36+i*5,'424650')
    block(56,31,21,10,21,'424850')
    block(78,26,10,14,14,'535358')
    for j in range(3):
        tube([(36+j*7,22),(49+j*18,53),(79-j*9,99),(36+j*18,147),(8+j*44,179)],(R.randint(3,6),1))
    tube([(80,44),(79,95),(20,79),(19,144),(95,151)],(6,1))
    for x,y in [(21,26),(30,24),(68,36),(83,27),(75,94),(23,136)]:
        ivy(x,y,R.randint(19,41))
    for x,y in [(67,22),(40,28),(22,18),(82,41),(63,105),(34,145),(21,161)]:
        sprout(x,y,.93)
    finish()

def gate():
    start(255,285,'gate')
    # Portal seen slightly from the side. The lintel steps backward into
    # a second arch, and the plane of the light recedes behind both piers.
    def point(r,t,back=0):
        side=cos(t)*r
        return 119+side+back,128-sin(t)*(r*1.37)+side*.23-back*.45
    def border(r,back=0):
        u,v=point(r,0,back)
        x,y=point(r,pi,back)
        return [(u,v+119)]+[point(r,i*pi/42,back) for i in range(43)]+[(x,y+119)]
    for i in range(18,0,-2):
        poly(border(86,i),"2b2c3b",ink if i==18 else None)
    for i in range(6):
        a,b=i*pi/14,(i+1)*pi/14
        stone([point(88,b,0),point(88,b,17),point(88,a,17),point(88,a,0)],shift("323249",i-3),w=1)
    poly(border(87),'323449')
    poly(border(71),'161321')
    for r in range(66,3,-3):
        poly(border(r),mix('774092','251b53',1-r/66),None)
    for i in range(80):
        x=R.uniform(64,174)
        y=R.uniform(108,235)+(x-120)*.23
        dot(x,y,'c581e4')
        if i%7==0:line([(x,y),(x,y-8)],'7d489d')
    for j in range(14):
        s,t=j*pi/14,(j+1)*pi/14
        for r,w,c in [(88,16,'474957'),(71,7,'63534a')]:
            stone([point(r,t),point(r,s),point(r-w,s),point(r-w,t)],shift(c,R.randint(-6,11)))
    line(border(65),'c699be',2)
    line(border(62),'f9b9ff')
    for side in (-1,1):
        x=119+side*80
        y=249+side*18
        for i in range(5):block(x,y-27*i,24,27,24,'434656')
        for i in (0,10,111,118):
            block(x,y+7-i,33,8,32,'4a4657')
        for j in range(2):
            tube([(x+side*19,y-127),(x-side*20,y-66),(x+side*21,y-20),(x+side*(42-14*j),y+6)],(4,1))
        gem(x,y-68,14,25,'1d2938','917951')
        gem(x,y-68,8,17,'328f91')
        gem(x,y-68,5,12,'abffdc',None)
        glow(x,y-68,25,'36ffff',.51)
        sprout(x+side*21,y-124,.75)
    for j in range(3):
        a=226+7*j
        p=[(45,a-17),(184,a+14),(196,a+24),(57,a-7)]
        stone([p[3],p[2],(196,a+30),(57,a-1)],'352e3c')
        stone(p,'474856')
    # Keystone with long lancet, chipped trims, curling vine drapery.
    for sign in (-1,1):
        a,b=119+sign*65,119+sign*26
        line([(119,4),(b,11),(a,49)],"171727",3)
        line([(119,4),(b,11),(a,49)],"b59667")
        t=119+sign*80
        y=249+sign*18
        for j in [1,2,4]:
            z=y-j*27-10
            line([(t-18,z-6),(t-13,z-4),(t-15,z),(t-8,z+5)],'231c29')
        ivy(t+sign*14,y-126,36)
        ivy(t-sign*17,y-125,20)
        ivy(t+sign*21,y-20,22)
    gem(119,26,17,26,'73553c','140f1b')
    gem(119,26,13,22,'1a1821','c39b60')
    gem(119,26,8,16,'387e73','72533f')
    gem(119,26,4,11,'60ffd0',None)
    glow(119,26,13,'20e9c2',.59)
    for j in range(3):
        q=50-j*6
        line(border(q)[6:38],('794298','6b3780','5e2e77')[j],2)
    for n in range(6):
        x,y=R.randint(67,164),R.randint(96,208)
        gem(x,y,1,3,'f3afff',None)
    glow(119,168,77,'d544ff',.31,136)
    glow(111,228,55,'ff7eee',.51,38)
    finish()

METAL=['13131c','27201f','382d27','584330','866744','b28852','e4c078','ffe338']
COPPER=['17161a','202221','202d2c','324540','4f5947','807252','bd9453','ffe29d']

def disc(x,y,r,tilt=.2,rx=.8,lit=False):
    # Sunken bearing with inlaid ring and slightly raised rim.
    def p(i,j):return (x+r*i*rx,y+r*(j+i*tilt))
    def ring(v,c,outline=None):
        poly([p(v*cos(a*tau/56),v*sin(a*tau/56)) for a in range(56)],c,outline)
    ring(1.02,ink)
    for k,c in [(.94,4),(.85,1),(.72,3),(.64,5),(.53,1),(.48,2)]:
        ring(k,METAL[c])
    for k,c in [(.92,6),(.72,2),(.63,6),(.46,3)]:
        line([p(k*cos(j*pi/30),k*sin(j*pi/30)) for j in range(28,57)],METAL[c],2 if r>30 else 1)
    if r>18:
        for i in range(9):
            x0,y0=p(.79*cos(i*tau/9),.79*sin(i*tau/9))
            oval(x0,y0,1.8,ink)
            dot(x0-1,y0-1,'cbb086')
    if lit:
        ring(.36,'e17627')
        ring(.21,'fff6a0')
        glow(x,y,r*.54,'ffa142',.87)
    else:
        ring(.29,'755136')
        ring(.21,'3f3429')
        line([p(-.22,-.13),p(-.16,-.25),p(-.08,-.28)],'bd8d4c')
def pipe(points,r,palette=COPPER):
    pts=[curve(points,i/100) for i in range(101)]
    for s,off,colr in [(r+2,0,ink),(r,0,palette[1]),(.84*r,-.14*r,palette[2]),(.67*r,-.32*r,palette[3]),(.24*r,-.56*r,palette[4]),(.1*r,-.71*r,palette[5])]:
        line([(x+.61*off,y+off*.75) for x,y in pts],colr,max(1,round(2*s)))
    for index in (18,82):
        x,y=pts[index]
        vx,vy=np.subtract(pts[index+1],pts[index-1])
        a=math.atan2(vy,vx)
        def p(u,v):return x+r*(u*cos(a)-v*sin(a)),y+r*(u*sin(a)+v*cos(a))
        stone([p(-.44,-1.23),p(.44,-1.23),p(.44,1.23),p(-.44,1.23)],palette[3],w=1)
        line([p(-.17,-1.),p(-.17,.82)],palette[5])
def reactor():
    start(315,355,'reactor')
    # Plinth, rear stone casing and patinated coolant pipes.
    for i,dx in enumerate([0,5,11,15]):
        block(148,353-i*12,140-dx,14,137-dx,'303938',-1)
    block(147,314,117,127,116,'353931',-1)
    for i in range(4):
        x=151+i*29
        y=301-i*11
        block(x,y,21,98,28,'37403e',-1)
    pipe([(42,301),(5,299),(7,206),(52,181),(195,165)],9)
    pipe([(194,117),(328,116),(300,240),(244,241)],14,METAL)
    pipe([(174,136),(303,123),(304,205),(237,226)],9)
    for x,y,h in [(32,286,126),(96,267,130),(141,289,183),(201,281,157),(241,283,144)]:
        block(x,y,32,h,38,'383c32',-1)
        for j in [0,h-6,h-19]:
            block(x,y-j,34,8,41,'605039',-1)
    # Construct crystals from rear to front. Each has a brass socket.
    for x,y,tx,ty,w,b in [
        (103,185,28,119,15,-1),(223,174,308,113,16,-1),
        (192,174,263,50,21,-1),(135,168,130,6,23,0),
        (95,183,43,44,26,0),(191,174,297,149,18,0),
        (151,169,221,10,37,0),(168,179,229,109,14,-1),
        (81,184,17,161,13,-1),(119,180,103,103,12,0)]:
        dx,dy=tx-x,ty-y;ln=hypot(dx,dy)
        # Exposed, ringed mounting tube.
        pipe([(x-dx*.09,y-dy*.09),(x+.18*dx,y+.18*dy)],w*.76,METAL)
        crystal(x+.1*dx,y+.1*dy,tx,ty,w,AMBER,b)
        mid=x+dx*.145,y+dy*.145
        p=lambda u,v:(mid[0]+u*dx/ln-v*dy/ln,mid[1]+u*dy/ln+v*dx/ln)
        stone([p(-4,-.79*w),p(4,-.79*w),p(4,.79*w),p(-4,.79*w)],'67452a',w=1)
        line([p(2,-.68*w),p(2,.68*w)],'b98a4f',2)
    pipe([(59,305),(55,247),(147,301),(180,282),(214,214),(276,202)],12)
    pipe([(87,317),(60,252),(219,319),(205,263),(274,218)],7,METAL)
    pipe([(196,302),(158,263),(207,230),(200,171),(181,168)],13)
    # Main escapement. Raised, staggered concentric rings on a bevelled
    # drum with separate radial housings and two hydraulic supports.
    pipe([(44,265),(11,262),(12,208),(42,198)],8,METAL)
    for x,y,r in [(250,223,42),(277,260,26),(178,282,24),(69,216,49)]:
        for j in range(12,-1,-3):
            oval(x+j,y-j*.38,r*.81,'2c322d',r,ink)
        disc(x,y,r,-.15,.8,x==178)
    for j in range(24,0,-1):
        oval(121+j,222-j*.33,57,"33362f" if j%7!=2 else "1b1b1f",65,ink if j%8==0 else None)
    for j in range(-4,6):
        x,y=121+56*cos(.26*j),222+64*sin(.26*j)
        line([(x,y),(x+22,y-7)],"1b1b20",2)
        line([(x,y-2),(x+22,y-9)],"535140")
    disc(118,222,67,-.17,.84)
    disc(118,222,43,-.17,.84)
    # Broken armor plates following the outer drum.
    for i in range(9):
        a=tau*i/9
        def p(u,v):
            t=a+v
            return 118+u*.835*cos(t),222+u*(sin(t)-.17*cos(t))
        stone([p(51,-.244),p(64,-.25),p(69,-.18),p(69,.19),p(64,.26),p(51,.246)],COPPER[4],w=2)
        line([p(61,-.19),p(61,.18)],'9a865e',2)
        x,y=p(56,0)
        oval(x,y,2,ink)
        dot(x,y,'c3a470')
    # Layered patina bands cast green shadows around the warm brass.
    def band(u,r):return (118+r*.835*cos(u),222+r*(sin(u)-.17*cos(u)))
    for r,w,c in [(47,6,ink),(47,4,"203736"),(45,2,"466055"),(42,1,"b19956")]:
        line([band(i*tau/120,r) for i in range(121)],c,w)
    disc(118,222,34,-.16,.84)
    for i in range(7):
        a=i*tau/7
        pts=[band(a+t,r) for t,r in [(0,33),(.16,30),(.2,38),(.03,41)]]
        poly(pts,"a67944",ink)
        line([pts[2],pts[3]],"ddba78")
    for x,y in [(38,310),(141,343),(229,309)]:
        block(x,y,22,47,24,'35403a',-1)
        for i in range(3):block(x,y-38-i*5,25-i,6,28-i,'504d36',-1)
        disc(x+10,y-34,12,.06,.82,True)
    pipe([(263,281),(299,256),(288,185),(253,185),(236,171)],9)
    pipe([(184,240),(222,227),(192,161),(244,171)],6,METAL)
    for x,y in [(44,320),(67,306),(111,327),(211,307),(257,289),(184,334)]:
        sprout(x,y,R.uniform(.56,1.17))
    for j in range(2):
        x=113-j*11
        tube([(x,258),(122,300),(52,291),(36,346),(8+14*j,333)],(4.5,1.))
    for x,y in [(61,291),(38,311),(58,311),(168,315),(198,303),(248,278),(208,209)]:
        ivy(x,y,15)
    glow(152,92,96,'ff9233',.11)
    glow(119,205,64,'ffd047',.1)
    glow(243,280,36,'00fff2',.11)
    finish()

def moon():
    # A bronze lunar instrument between the two shrines of the Orchid Vault.
    start(251,276,'moon')
    for j in range(4):
        block(124,239-j*11,87-9*j,12,87-9*j,'3e4253')
    for sign in (-1,1):
        cx=124+sign*64
        for j in range(3):
            block(cx,230+sign*14-j*30,29,30,27,'363649')
        for h in (0,10,81,91):
            block(cx,232+sign*14-h,41,9,38,'675245')
        crystal(cx,150+sign*14,cx+sign*14,81+sign*14,12,
                ['1a0e30','341643','572890','824ac6','d976ff','e4caff','fff9fe'])
        tube([(cx,123),(cx-sign*12,154),(cx+sign*47,192),(cx+sign*13,211),(cx+sign*42,246)],(5,.8))
        ivy(cx+sign*13,156)
        sprout(cx,231)
    for radius in (80,68):
        def p(a,r): return 124+cos(a)*r,111+sin(a)*r+cos(a)*r*.16
        points=[p(j*tau/120,radius) for j in range(121)]
        for colr,width in [(ink,10),('6d4a3e',7),('ddad6d',3),('644446',1)]:
            line(points,colr,width)
        for j in range(24):
            a=j*pi/12
            line([p(a,radius-3),p(a,radius+4)],'fbd192',2)
            if j%3==0:
                x,y=p(a,radius)
                gem(x,y,5,7,'301847')
                gem(x,y,2,4,'dca8ff',None)
    for j in range(12):
        a=j*tau/12
        poly([p(a,61),p(a+.06,57),p(a,41 if j%3 else 30),p(a-.06,57)],'d7a665')
    for j in (0,pi):
        x,y=p(j,75)
        disc(x,y,16,lit=True)
    gem(124,29,13,26,'86654b')
    gem(124,29,7,20,'cf81ef')
    gem(124,29,4,13,'ffeeff')
    for i in range(3):
        gem(124,111,23-6*i,39-9*i,('50246f','9a51da','ff9ffe')[i])
    gem(124,111,4,15,'fffedc',None)
    glow(124,111,68,'ca65fd',.93)
    for i in range(33):
        x=R.randint(31,219)
        sprout(x,231+.18*(x-124)+R.randint(-3,6),.61)
    finish()

def accents():
    start(96,105,'amber')
    for j in range(16):
        oval(R.uniform(15,77),R.uniform(77,96),R.randint(5,13),R.choice(['422a22','302423','464438']),R.randint(4,8),ink)
    for x,y,tx,ty,w in [(42,87,11,26,9),(43,81,48,4,15),(49,86,76,21,11),
                         (41,84,29,44,10),(64,89,90,58,8),(26,88,7,62,7),
                         (45,91,55,61,7)]:
        crystal(x,y,tx,ty,w,AMBER,0)
    for x,y in [(15,77),(64,81),(47,94)]:
        ivy(x,y,10)
    glow(46,45,38,'ff9644',.16)
    finish()
    start(87,110,'cap')
    fungus(38,99,19,48,-17)
    fungus(44,100,30,75,10)
    fungus(20,103,10,18,-1)
    for x,y in [(9,97),(23,93),(55,91),(37,95)]:
        ivy(x,y,11)
    glow(50,34,32,'ff7e33',.17)
    finish()
    start(72,134,'lamp')
    for i in range(3):
        block(35,132-i*6,33-i*4,7,32-i*4,'363a41')
    block(35,113,19,50,18,'424242')
    for i in range(3):
        block(35,72-i*5,28-i,5,26-i,'544e41')
    disc(25,84,11,.16,.75,True)
    gem(35,33,18,32,'296451','151d25')
    gem(35,33,13,28,'09ae94',None)
    gem(35,33,8,25,'78f6df',None)
    for j in (-1,1):
        line([(35,58),(35+j*13,57),(35+j*23,36),(35+j*15,14)],'181421',6)
        line([(35,58),(35+j*13,57),(35+j*23,36),(35+j*15,14)],'907349',3)
        gem(35+j*15,14,4,7,'e0b469')
    glow(35,34,26,'24ffbf',.62)
    ivy(49,58,38)
    ivy(18,109,14)
    finish()

if __name__=='__main__':
    moon()
    roots()
    purple()
    mushrooms()
    pillar()
    gate()
    reactor()
    accents()
