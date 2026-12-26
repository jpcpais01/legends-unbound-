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

AMBER=['201426','351d24','592729','913c19','bf641a','e5952d','ffbe44','ffe378','fff9d6']
AMETHYST=['120f23','1d1037','2c174a','482466','6b2b98','9537bf','d765ec','ffabff','ffebff']
def crystal(x,y,tx,ty,w,colors=AMBER,bias=0):
    from lapidary import SOURCES, cut
    if F in SOURCES and w>=7:
        return cut(im,x,y,tx,ty,w,colors==AMBER,bias)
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
    # Twin growth lines, refracted highlights and a plane of smoky
    # inclusions climbing up through the core. Keep alternate sides dark.
    if w>=9:
        poly([morph(a,e,.33),e,morph(k,e,.48),morph(a,e,.13)],c(5),None)
        poly([morph(k,top,.61),morph(l,top,.76),morph(k,l,.24),k],c(5),None)
        poly([m,morph(l,m,.69),morph(m,g,.74)],c(2),None)
        poly([morph(a,e,.57),morph(b,k,.59),morph(a,e,.51)],c(3),None)
        for t in range(int(.7*w)):
            u=.09+R.random()*.46
            v=R.uniform(-.47,.76)
            end=R.uniform(.012,.065)
            line([p(u,v),p(u+end*.265,v+.127)],c(R.choice([2,4,5])))
            if t%2==0:dot(*p(u+end,v+.07),c(5))
        line([morph(b,k,.41),morph(b,k,.55)],c(7))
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
    glow(45,28,30,'bf35ff',.123)
    finish()

def fungus(x,y,r,h,lean=0,blue=False,top=.75,tilt=None):
    """A drooping bell with a pleated inner veil and a scatter of luminous pores."""
    cx=x+lean
    cy=y-h
    p=['101323','192138','203b49','246166','439488','85cfc2','a4eee4'] if blue else [
        '120f1c','271827','402434','613347','984753','c07559','f5ae69']
    shade=['0a1626','0d2837','114151','116360','0e8270','26b89d','68f9d1','bdfff5','f5fffd'] if blue else [
        '1b1022','30142e','55203b','7b2848','9f3253','be514a','ee8352','ffcc68','fffad1']
    angle=(R.uniform(-.135,.035) if lean<0 else R.uniform(-.03,.185)) if tilt is None else tilt
    def move(u,v):
        return cx+r*u,cy+r*(v+angle*u)
    def ripple(u):
        return cos(6.51*u)*.022+sin(11.*u+.9)*.017+.018*sin(u*15)
    stipe=[(x,y),(x+lean*.73+5,y-h*.28),(cx-lean*.93,cy+h*.21),(cx,cy)]
    tube(stipe,(max(1.7,r*.196),max(1.,r*.107)),p)
    if r>=18:
        # Peeling skin near the crown and two loose threads that catch light.
        collar=[curve(stipe,.53+i*.06) for i in range(5)]
        for side in (-1,1):
            line([(u+side*r*.105,v) for u,v in collar],p[3 if side==1 else 4])
            ax,ay=collar[1]
            poly([(ax,ay-8),(ax+r*.19*side,ay-2),(ax+r*.17*side,ay+3),
                  (ax+r*.071*side,ay+7)],p[3 if side==1 else 5],p[1])
            line([(ax+r*.14*side,ay+2),(ax+r*.095*side,ay+4)],p[5])
        for i in range(5):
            ax,ay=curve(stipe,R.uniform(.12,.48))
            dot(ax+R.randint(-3,2),ay,R.choice(p[2:5]))
        for side in (-1,1):
            tube([(x,y-9),(x+side*r*.11,y-1),(x+side*r*.41,y+1),(x+side*r*.43,y+4)],
                 (r*.071,.49),p)
    # The visible underside is wider on one side, receding towards the stalk.
    def belly(a,b=1.):
        return move(.975*b*cos(a),.105+.32*b*sin(a)+ripple(cos(a))*.74)
    pts=[belly(i*tau/44) for i in range(44)]
    poly(pts,p[1],ink,2 if r>15 else 1)
    n=max(8,int(r*.68))
    for j in range(n):
        a,b=j*pi/n,(j+.51)*pi/n
        q=.12+R.uniform(-.06,.08)
        poly([belly(a,q),belly(a,.95),belly(b,.93),belly(b,q)],R.choice(p[2:5]),None)
    if r>=16:
        line([belly(j*pi/37,.91) for j in range(38)],shade[2],2)
        line([belly(j*pi/37,.99) for j in range(38)],ink,2)
    def hem(u):
        return .101+.151*sqrt(max(0,1.-u*u))+ripple(u)
    def dome(u):
        return .107-(.106+top)*max(0.,1.-u*u)**.627 + .017*sin(7.*u+1.15)
    # Irregular colour planes formed by successive inward sweeps. Preserve
    # a mulberry rim around the lightest surfaces, including in bloom.
    def coat(k, bias, left, right, upper, lower):
        pts=[]
        for i in range(47):
            a=left+(right-left)*i/46
            delta=ripple(a+k)*.68
            yy=dome(a)*(1.-upper)+hem(a)*upper
            pts.append(move(a,yy+delta+bias))
        for i in range(46,-1,-1):
            a=left+(right-left)*i/46
            yy=dome(a)*lower+hem(a)*(1.-lower)
            pts.append(move(a,yy+.67*ripple(a+k)+bias))
        poly(pts,shade[k],ink if k==1 else None,2 if r>16 else 1)
    coat(1,0.,-1.,1.,0.,0.)
    coat(2,0.,-.977,.965,.024,.044)
    coat(3,0.,-.969,.833,.047,.138)
    coat(4,0.,-.927,.596,.07,.309)
    coat(5,0.,-.812,.286,.083,.599)
    if r>=13:
        for i in range(int(r*1.72)):
            a=R.uniform(-.92,.94)
            q=R.uniform(.02,.94)
            b=dome(a)*q+hem(a)*(1.-q)
            gain=2+int(2.42*q+.45-.89*a)
            dot(*move(a,b),shade[max(1,min(5,gain+R.randint(-1,1)))])
        # A thin cool skylight, broken before the deep side.
        line([move(a,dome(a)+.021) for a in np.linspace(-.90,-.196,22)],'81d7cb' if blue else 'eb9267')
        line([move(a,dome(a)+.043) for a in np.linspace(-.79,-.56,13)],shade[7])
        line([move(a,hem(a)-.041) for a in np.linspace(-.92,.94,34)],shade[4],2)
        for side in (-1,1):
            line([move(a,hem(a)-.047) for a in np.linspace(side*.22,side*.77,13)],shade[5])
    # Each row follows the curvature of the cap. A few dark pore rings keep
    # a broad, luminous top from reading as a featureless flat yellow patch.
    rows=[(3,.72,.54),(5,.464,.83),(7,.214,.945)] if r>21 else [(3,.63,.77),(5,.26,.88)]
    for j,(count,level,spread) in enumerate(rows):
        for k in range(count):
            u=((k+.5+R.uniform(-.17,.17))*2/count-1.)*spread
            v=level+R.uniform(-.048,.053)
            px,py=move(u,hem(u)*(1.-v)+dome(u)*v)
            size=max(1.,r*R.uniform(.043,.079)*(1.-abs(u)*.37))
            w=max(.95,size*(1.-.54*abs(u)))
            height=max(.98,size*(.81+.42*(1.-v)))
            if r>18:
                oval(px,py,w*1.82,shade[3],height*1.79)
                oval(px,py-.2,w*1.45,shade[5],height*1.43)
            oval(px,py,w*1.16,shade[6],height*1.22)
            oval(px,py,w,shade[7],height)
            oval(px,py-height*.14,w*.57,shade[8],height*.63)
    if r>=24:
        for j in range(18):
            u=R.uniform(-.89,.9)
            shift=R.uniform(.061,.19)
            dot(*move(u,hem(u)-shift),R.choice(shade[4:7]))
    glow(cx-r*.13,cy-r*.15,r*.63,'00ba91' if blue else 'ff8031',.114,r*.34)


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
    glow(66,72,48,'f59053',.082)
    finish()
    start(65,55,'mint')
    for i in range(9):oval(R.uniform(9,53),R.uniform(42,49),R.randint(5,9),'153634',3,ink)
    for x,y,r,h,l in [(35,47,14,34,-8),(49,47,9,23,4),(12,47,9,17,0),(27,50,5,10,1),(40,49,6,13,-2)]:
        fungus(x,y,r,h,l,True)
    glow(28,25,31,'2cdccc',.24)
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
    # Broken end of a blue-stone arcade. One arch rib and a narrow
    # gilt inlay survive on the sunward face, the other is almost lost
    # under the roots. Put the dark bedding into the exposed cap first.
    for i in [-1,1]:
        def face(u,v):return 54+i*u,47-abs(u)*.404+v
        for pad,color in [(0,'161629'),(1.7,'887555'),(3.2,'202633')]:
            poly([face(4+pad,89),face(4+pad,24),face(14,9+pad),
                  face(25-pad,24),face(25-pad,89)],color,ink if not pad else None)
        line([face(9,53),face(14,62),face(21,53)],'786445')
        for n in range(5):
            dot(*face(7+3*n,30+2*(n%2)),'625741')
        for n in (71,79):
            line([face(0,n),face(26,n)],'0b1021')
            line([face(1,n-1),face(26,n-1)],'7d7a6a')
        line([face(3,95),face(17,92),face(26,96)],'636676')
        gem(*face(14,35),4,8,'a68654','17121f')
        gem(*face(14,35),2,5,'31514a',None)
        for t in (3,10,20,27):
            dot(*face(t,6),'d5b67c')
        for j in (0,-3):
            line([face(0,j),face(31,j)],'826649' if j else 'b5925e')
    line([(52,19),(45,23),(42,20),(35,20),(32,13)],'1c2026',2)
    line([(50,18),(45,22),(42,19)],'929089')
    for n in range(13):
        px=R.randrange(39,77)
        py=R.randrange(7,20)
        oval(px,py,R.randrange(2,5),R.choice(('3c4842','415550','1b2620')),R.randrange(1,3))
        dot(px-1,py-1,'688063')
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
def wheel(x,y,r,slant=-.17,ratio=.84,warm=True):
    """Gem-lined bearing and the deep seat for the moving ratchet."""
    def p(i,v):
        c=cos(i)
        return x+r*ratio*v*c,y+r*v*(sin(i)+slant*c)
    def hoop(size,color,stroke=1):
        line([p(i*pi/40,size) for i in range(81)],color,stroke)
    poly([p(i*pi/38,1.) for i in range(76)],'14131c',ink,2)
    for k,c in [(1.,'211620'),(.97,'785039'),(.932,'d4aa63'),(.904,'49342e'),
                (.733,'6e4436'),(.69,'8c6b46'),(.66,'221722')]:
        hoop(k,c)
    for i in range(20):
        a=tau*i/20
        line([p(a,.81),p(a,.923)],'341b20',2)
        line([p(a+.05,.824),p(a+.05,.88)],'db9650' if warm else '4d806a')
        if i%5==0:
            poly([p(a,.67),p(a+.118,.814),p(a,1.),p(a-.12,.814)],'ddb664',ink)
            dot(*p(a,.851),'fff1ac')
    for k,c in [(.53,'1c171f'),(.474,'52352d'),(.391,'a2754b'),(.29,'382629'),
                (.23,'e07824' if warm else '197059'),(.15,'ffc05a' if warm else '4de7b4')]:
        poly([p(i*pi/25,k) for i in range(50)],c,None)
    dot(x-1,y-2,'fffde1')
    glow(x,y,r*.54,'e88321' if warm else '1ceec0',.26)


def links(a,b,sag,n):
    def p(u):
        x,y=morph(a,b,u)
        return x,y+sin(pi*u)*sag
    line([p(i/n) for i in range(n+1)],'0b0c16',4)
    for i in range(n+1):
        x,y=p(i/n)
        oval(x,y,2.4 if i%2 else 1.75,'9a6f41',1.8 if i%2 else 2.7,'211921')
        oval(x,y,.75,ink)
        dot(x-1,y-1,'f2d189' if i%3==0 else 'be975c')


def runner(x,y,r,scale=1.):
    """Lattice over the intake and three vanes over a central glass eye."""
    disc(x,y,r,-.16,.83)
    for i in range(-2,3):
        at=y+i*r*.133
        length=r*.36*cos(.37*i)
        line([(x-length,at+length*.16),(x+length,at-length*.16)],'1b1522',3)
        line([(x-length,at+length*.16-1),(x+length,at-length*.16-1)],'bd6430')
    oval(x,y,2.7,'e5ab4d',3.3,ink)
    dot(x-1,y-2,'ffee9f')



def bezel(x,y,tx,ty,w):
    # A patinated cup drawn along the individual bore. The back edge
    # falls behind the quartz, while a pair of articulated bronze claws
    # reaches across its front to two different heights.
    dx,dy=tx-x,ty-y
    h=hypot(dx,dy)
    def p(t,v):
        return x+t*dx-v*w*dy/h,y+t*dy+v*w*dx/h
    arc=[(-.86,.043),(-.49,.018),(.25,.0),(.87,.014)]
    def band(t):
        return [p(t+d,v) for v,d in arc]
    poly(band(.083)+band(.216)[::-1],"202429",ink,3)
    poly(band(.134)+band(.19)[::-1],"34544d",None)
    for t,colr in [(.09,"554238"),(.115,"b3844c"),(.194,"211725"),(.211,"865332"),(.223,"cd8e4d")]:
        line(band(t),colr,2 if t==.194 else 1)
    line(band(.222)[:2],"ffe39a")
    if w<18:return
    for v,z in [(-.59,.396),(.539,.323)]:
        rad=4.4/w
        left,right=p(.18,v-rad),p(.18,v+rad)
        knee=p(.278,v+rad*.33)
        end=p(z,v-.017)
        poly([p(.099,v),left,p(.297,v-rad*.79),end,p(.278,v+rad*1.1),right],"513635",ink,2)
        poly([left,p(.278,v-rad*.8),end,knee,p(.133,v)],"ad7141",None)
        line([p(.135,v),knee,end],"dcad62")
        line([p(.272,v-rad*.66),end],"f3db8d")
        oval(*p(.18,v),3.7,"281621",3.9,ink)
        oval(*p(.18,v),2.6,"4a6b55",3.)
        dot(*p(.19,v-.01),"ffd980")
    if w>=29:
        poly([p(.20,-.17),p(.295,-.347),p(.381,-.14),p(.287,.033)],'84583a',ink,2)
        gem(*p(.293,-.16),4.3,6.3,'00aeb0')
        line([p(.30,-.19),p(.304,-.17)],'9cf9d2',2)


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
        bezel(x,y,tx,ty,w)
    pipe([(59,305),(55,247),(147,301),(180,282),(214,214),(276,202)],12)
    pipe([(87,317),(60,252),(219,319),(205,263),(274,218)],7,METAL)
    pipe([(196,302),(158,263),(207,230),(200,171),(181,168)],13)
    # Return runs follow the outside of the crystal sockets and tuck
    # behind the metal drum. The turquoise edge catches the lamp below.
    jacket=['0f111c','211922','352930','304641','46615a','80ad85']
    tube([(214,182),(227,120),(191,165),(159,119),(139,147)],(5.4,3.8),jacket)
    tube([(194,142),(199,183),(245,138),(270,214)],(3.3,1.9))
    tube([(63,196),(56,163),(79,142),(112,153),(123,134)],(4.5,2.4),jacket)
    for x,y in [(98,146),(184,140),(239,165)]:ivy(x,y,12)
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
    # Bronze louvres on the flanks, cool verdigris spalling away to
    # reveal small, irregular traces of the metal below.
    runner(250,223,37)
    runner(69,216,32)
    for j in range(120):
        a=R.random()*tau
        x,y=band(a,R.uniform(45.,63.))
        c=R.choice(['26463b','426453','76553a','986441','39382d','6b5630'])
        line([(x,y),(x+R.uniform(-2,3),y+R.uniform(-2,2))],c)
    for i in range(9):
        x,y=band(i*tau/9,56)
        oval(x,y,3,'321e23',3,ink)
        dot(x,y,'906843')
        line([(x-2,y-2),(x,y-2)],'eecc8f')
    wheel(118,222,39)
    links((32,244),(55,211),8,9)
    links((215,232),(250,252),10,10)
    for x,y in [(38,310),(141,343),(229,309)]:
        for i in range(3):
            u=x-6-6*i
            v=y-4-i*2.39
            line([(u,v-24),(u,v)],'10181e',4)
            line([(u-2,v-24),(u-2,v)],'49473f')
            line([(u,v-20),(u,v-4)],'263b37')
        # A bolted tier of brass surrounds the feed shafts.
        for j in range(2):
            h=y-4-j*6
            line([(x-21,h-9),(x,h),(x+23,h-9)],'1a1420',4)
            line([(x-21,h-10),(x,h-1),(x+23,h-10)],'756349',2)
            line([(x-15,h-8),(x-4,h-4)],'b2935a',1)
        stone([(x-10,y-58),(x,y-62),(x+11,y-58),(x,y-53)],'635239',w=1)
        gem(x,y-58,4,3,'245d4d',ink)
        dot(x,y-59,'b3e8b6')
    # The body has been here long enough for the roots to pull at the
    # torsion bands. One taproot runs through the broken lower casing.
    for path,width in [
        ([(34,239),(54,255),(3,258),(24,291),(6,306)],5.4),
        ([(214,197),(241,196),(195,268),(238,249),(198,309),(225,315)],5.6),
        ([(243,240),(231,287),(285,259),(268,320),(303,332)],6.7),
        ([(98,266),(70,255),(139,330),(77,317),(72,349)],5.1),
        ([(257,253),(263,266),(240,263),(277,313),(244,310)],3.8)]:
        tube(path,(width,.74))
        for t in (.2,.43,.57,.72):
            x,y=curve(path,t)
            ivy(x,y,R.randint(9,18))
            if R.random()>.61:sprout(x,y,R.uniform(.57,.74))

    glow(152,92,96,'ff9233',.054)
    glow(119,205,64,'ffd047',.063)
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
    glow(46,45,38,'ff9644',.08)
    finish()
    start(87,110,'cap')
    fungus(38,99,19,48,-17)
    fungus(44,100,30,75,10,top=.64,tilt=.136)
    fungus(20,103,10,18,-1)
    for x,y in [(9,97),(23,93),(55,91),(37,95)]:
        ivy(x,y,11)
    glow(50,34,32,'ff7e33',.08)
    finish()
    from metalwork import lamp
    lamp()

if __name__=='__main__':
    moon()
    roots()
    purple()
    mushrooms()
    pillar()
    from metalwork import columns
    columns()
    gate()
    reactor()
    accents()
