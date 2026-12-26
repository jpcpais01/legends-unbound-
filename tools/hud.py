"""Paint the dial, spell miniatures, glass and key caps at the HUD's native scale.
Run from the project directory with Python, Pillow and numpy. DejaVu Sans
Condensed is used only by the baker. The game loads the baked atlas.
"""
from pathlib import Path
from math import sin, cos, pi, tau, hypot
from random import Random
import numpy as np
from PIL import Image, ImageDraw, ImageFont, ImageFilter, ImageChops

W,H,S=860,136,3
C=(430,70)
ORB=(113,747)
ACTIONS=[210,279,541,620,348]
BARS=[177,478]
B=205
R=47
DARK='070711'
GOLD='ddac62'
HI='ffe7ac'
GILT=['170e15','4b2d26','905839','c89753','ffe6a3']
STEEL=['070811','121820','354248','667674','cbd5ba']
PATINA=['080914','102129','23433f','4e8172','a6bba1']
WINE=['130c19','281226','55203b','9b435f','f5a492']
rng=Random(81)


def fresh(w=W,h=H):
    global can,pen
    can=Image.new("RGBA",(w*S,h*S))
    pen=ImageDraw.Draw(can)


def baked():
    return can.resize((can.width//S,can.height//S),Image.Resampling.LANCZOS)


def shade(color,n): return tuple(max(0,min(i+n,255)) for i in bytes.fromhex(color))
def col(c): return '#'+c if isinstance(c,str) else c
def scale(p): return tuple(round(z*S) for z in p)
def line(p,c,w=1):
    pen.line(list(map(scale,p)),col(c),max(1,round(w*S)),joint="curve")


def poly(p,c,edge=None,width=1):
    pen.polygon(list(map(scale,p)),col(c))
    if edge: line(p+[p[0]],edge,width)


def ellipse(x,y,rx,ry,c=None,edge=None,w=1):
    pen.ellipse(scale([x-rx,y-ry,x+rx,y+ry]),col(c),col(edge),max(1,round(S*w)))


def bevel(x,y,w,h,t=3,theme=STEEL):
    for j,c in enumerate([theme[0],theme[3],theme[2],theme[1],theme[0]]):
        d=max(t-j*.55,.6)
        l=x+j; r=x+w-j; u=y+j; b=y+h-j
        poly([(l+d,u),(r-d,u),(r,u+d),(r,b-d),(r-d,b),(l+d,b),(l,b-d),(l,u+d)],c)
        if j==1:
            line([(l,u+d),(l+d,u),(r-d,u)],theme[4],.65)
            line([(l+d,b),(r-d,b),(r,b-d)],theme[2],1.2)


def diamond(x,y,w,h,theme=GILT):
    for f,c in [(1.2,DARK),(1,theme[3]),(.77,theme[0]),(.56,theme[2])]:
        poly([(x-w*f,y),(x,y-h*f),(x+w*f,y),(x,y+h*f)],c)
    poly([(x-w*.6,y),(x,y-h*.6),(x,y)],theme[4])
    line([(x-w,y),(x,y-h)],theme[4],.85)


def bez(points):
    out=[]
    for i in range(0,len(points)-1,3):
        a,b,c,d=points[i:i+4]
        n=round(hypot(a[0]-b[0],a[1]-b[1])+hypot(c[0]-d[0],c[1]-d[1]))
        for t in np.linspace(0,1,min(max(n*2,35),220)):
            u=1-t
            out.append(tuple(a[j]*u**3+3*b[j]*t*u**2+3*c[j]*t*t*u+d[j]*t**3 for j in (0,1)))
    return out


def tendril(p,r,theme=PATINA,end=.11):
    path=bez(p)
    for width,xoff,yoff,c in [(1.28,0,.7,DARK),(1.,0,0,theme[1]),(.76,-.07,-.19,theme[2]),
                               (.42,-.19,-.4,theme[3]),(.16,-.29,-.53,theme[4])]:
        for j,(x,y) in enumerate(path):
            q=j/len(path)
            a=r*(1-(1-end)*q**1.55)
            b=max(.32,a*width)
            ellipse(x+xoff*a,y+yoff*a,b,b,c)
    return path


def ring(x,y,r):
    ellipse(x,y,r+8,r+8,DARK)
    for dr,c in [(7,'3f4540'),(6,'78867e'),(5,'14211f'),(3,'283131'),(2,'765346'),(1,'b49466'),(0,'170e19')]:
        ellipse(x,y,r+dr,r+dr,c)
    for i in range(48):
        a=tau*i/48
        if i%4==0:
            ellipse(x+cos(a)*(r+5),y+sin(a)*(r+5),1.25,1.25,GOLD,DARK,.62)
        else:
            line([(x+cos(a)*(r+k),y+sin(a)*(r+k)) for k in (4,6)],'93967c',.66)


def frame():
    fresh()
    poly([(118,35),(742,35),(742,118),(692,133),(168,133),(118,118)],'0b0c13',DARK,5)
    for s in (1,-1):
        def flip(path):return [(430+s*(x-430),y) for x,y in path]
        def branch(path,size,metal=PATINA,end=.1):
            tendril(flip(path),size,metal,end)
        branch([(342,42),(379,0),(393,48),(368,34),(358,29),(374,17),(373,30)],4.7)
        branch([(381,41),(322,29),(338,16),(301,30),(274,42),(267,36),(260,30)],3.7,STEEL)
        branch([(303,40),(290,33),(272,43),(240,29),(207,14),(225,42),(238,31)],4.3)
        branch([(225,40),(180,42),(185,6),(213,17),(232,24),(208,35),(210,23)],4)
        branch([(199,40),(161,34),(187,12),(151,16),(140,20),(164,23),(152,34)],5.4)
        branch([(420,35),(398,34),(399,17),(378,23),(371,26),(379,32),(387,27)],3.6,STEEL)
        branch([(421,114),(396,130),(370,98),(374,120)],4.,STEEL)
        branch([(120,107),(133,143),(194,106),(197,127)],6.5)
        for x,y in [(195,31),(359,32),(295,31)]:
            diamond(flip([(x,y)])[0][0],y,3,5)
    bevel(151,38,558,92,10)
    for x in BARS:
        bevel(x-5,39,B+10,23,5)
        for y in range(44,57):
            line([(x,y),(x+B,y)],['191521','211a21','19131b','140f19'][(y-44)//4])
    bevel(163,117,534,16,5,GILT)
    for x in ORB:
        ring(x,70,47)
    for i,x in enumerate(ACTIONS):
        bevel(x-29,60,58,58,5,GILT if i in (0,1) else STEEL)
        for sx in (-1,1):
            for sy in (-1,1):
                u=x+sx*25; v=89+sy*25
                line([(u-sx*6,v),(u,v),(u,v-sy*6)],GOLD if i<2 else 'b2bbb0',1.25)
    for x in (167,183,694,664,500):
        for y in (71,105):
            diamond(x,y,3,4,STEEL)
    # Keystone with a garnet sun and a blue moon chiseled into it.
    for s in (1,-1):
        def flip(path):return [(430+s*(x-430),y) for x,y in path]
        p=flip([(430,10),(419,10),(412,20),(396,26),(389,40),(397,56),(391,89),(386,104),(402,110),(425,119),(430,119)])
        poly(p,'191522',DARK,8)
        line(p,'7d8775',3)
        line(p,'d0c491',.9)
        jewel=['451223','821b25','cc391d','fa7a25','ffc567'] if s==1 else ['16133e','1e296f','1e54b2','2786ee','6cdaff']
        q=[(425,21),(416,26),(400,32),(396,42),(406,57),(404,93),(413,103),(425,110)]
        poly(flip(q),jewel[1],jewel[0],3)
        poly(flip(q[:4]+[(414,53),(409,86),(422,99)]),jewel[2])
        poly(flip(q[1:4]+[(404,46),(419,39)]),jewel[3])
        line(flip(q[:4]),jewel[4],2)
        line(flip(q[4:]),jewel[2],1.5)
        for i in range(10):
            # Cut facets on the two halves of the central jewel.
            x=414+i
            color=shade(jewel[3],-43+i*3)
            line(flip([(x,50-i),(x,75-i),(x+1,85-i//2)]),color,.92)
        poly(flip([(422,36),(418,58),(410,78),(421,57)]),jewel[4])
        poly(flip([(423,100),(417,88),(410,90),(421,80)]),jewel[1])
        line(flip([(422,91),(421,99),(412,94)]),jewel[3])
        line(flip([(402,40),(411,47),(415,42)]),jewel[4])
        for u,v,r in [(409,36,1.3),(411,56,.85),(417,63,.7),(418,86,.9)]:
            ellipse(flip([(u,v)])[0][0],v,r,r,jewel[4])
        tendril(flip([(406,104),(374,103),(394,39),(391,86),(392,102),(372,91),(388,78)]),4.,STEEL)
        tendril(flip([(415,22),(398,10),(380,36),(399,47),(411,56),(399,77),(398,58)]),3.7)
        tendril(flip([(413,112),(393,112),(398,121),(375,113)]),3.,PATINA)
        for u,v in [(401,34),(405,106)]: diamond(flip([(u,v)])[0][0],v,3.8,5.6)
    diamond(430,62,7.3,55,STEEL)
    diamond(430,22,7.3,14,PATINA)
    diamond(430,71,5,11,GILT)
    diamond(430,108,5,9,PATINA)
    for x in (507,654):
        diamond(x,89,6,16,STEEL)
        diamond(x,89,3.1,8,WINE)
    for x in (170,690):
        diamond(x,125,8,7)
    return baked()


def vines():
    fresh()
    for s in (1,-1):
        def flip(path):return [(430+s*(x-430),y) for x,y in path]
        def branch(path,size,metal=PATINA,end=.12):
            tendril(flip(path),size,metal,end)
        branch([(102,119),(31,128),(65,9),(120,17),(176,26),(174,42),(208,40)],4,STEEL)
        branch([(82,127),(45,140),(22,83),(16,118),(12,132),(31,132),(23,118)],5.2,STEEL)
        branch([(44,85),(25,66),(18,36),(40,13),(26,47),(47,51),(47,38)],4.9)
        branch([(64,93),(32,76),(31,26),(61,15),(94,2),(92,31),(65,22)],5.6,STEEL)
        branch([(49,78),(12,31),(84,-1),(76,24),(71,40),(52,36),(59,24)],4.9,WINE)
        branch([(91,120),(48,130),(15,89),(52,61),(77,45),(92,77),(73,84),(66,87),(62,74),(73,70)],6)
        branch([(43,115),(65,93),(41,86),(57,77),(68,70),(76,96),(55,103)],5.8,WINE)
        branch([(114,125),(80,133),(70,113),(63,100),(51,84),(29,85),(43,101)],4.2,STEEL)
        branch([(96,126),(76,98),(22,110),(42,71),(49,58),(72,63),(68,49)],5)
        branch([(134,121),(164,133),(196,124),(179,107),(166,92),(149,108),(165,111)],4.5)
        branch([(145,113),(176,104),(172,74),(169,81),(163,96),(183,106),(186,92)],3.6,STEEL)
        branch([(101,126),(142,141),(134,111),(160,119),(164,122),(156,129),(145,124)],3.6,STEEL)
        for x,y in [(49,70),(55,108),(87,125),(161,112)]:
            u=flip([(x,y)])[0][0]
            diamond(u,y,4.5,6.4)
        diamond(flip([(110,121)])[0][0],121,11,11,STEEL)
        diamond(flip([(110,121)])[0][0],121,6,7,WINE)
    for x in range(1,10):
        xx=170+x*52
        line([(xx,121),(xx,129)],DARK,2)
        line([(xx+1,122),(xx+1,128)],GOLD,.65)
    return baked()

def lamp(x,y,r,c):
    global can,pen
    im=Image.new("RGBA",can.size)
    ImageDraw.Draw(im).ellipse(scale([x-r,y-r,x+r,y+r]),col(c))
    can=ImageChops.add(can,im.filter(ImageFilter.GaussianBlur(radius=.76*r*S)))
    pen=ImageDraw.Draw(can)


def icon(index):
    fresh(50,50)
    warm=index<=1 or index==3
    c0,c1,c2,c3=[('35111e','b81e11','ff8413','fff5ad'),('1e1015','8a4218','ffaf37','fff6c1'),
        ('140c32','7027d0','dc84ff','ffffff'),('420d26','c91742','ff8137','fff5ac'),
        ('160e28','7a1535','f12b39','ffa97d')][index]
    poly([(0,0),(50,0),(50,50),(0,50)],DARK)
    ellipse(25,25,24,24,c0)
    lamp(25,25,17,c1)
    for i in range(72):
        x=rng.randint(0,49)
        y=rng.randint(0,49)
        if i%5:line([(x-6,y+6),(x,y)],(c0 if i%2 else '2b1322') if warm else '361859',.6)
        else:ellipse(x,y,.55,.55,c2)
    if index==0:
        for i in range(6):
            x=13+4*i
            line([(x-19,54),(x+18,2)],c1,2.1)
            line([(x-19,54),(x+18,2)],c2,.66)
        p=[(14,32),(36,6),(47,3),(44,13),(19,37)]
        poly(p,c2,DARK,3)
        poly([p[0],p[1],p[2],(17,35)],c3)
        line([p[2],(17,35)],'fff7ec',1.8)
        line([(3,47),(19,31)],DARK,5)
        line([(7,42),(16,33)],GOLD,3)
        line([(6,26),(17,34),(24,45)],DARK,6)
        line([(6,26),(17,34),(24,45)],GOLD,3.8)
        line([(6,25),(17,33),(24,44)],HI,1)
        diamond(16,34,4,5)
    elif index==1:
        for i in range(3):
            off=-7+i*10
            p=[(0,33+off),(24,18+off),(47,13+off),(11,27+off)]
            poly(p,c2)
            line([p[1],p[2]],c3,1.3)
        for dx,c in [(-8,'833a1a'),(-4,'e79036'),(0,c3)]:
            p=[(x+dx,y) for x,y in [(15,8),(42,19),(21,42),(27,27),(10,32),(26,20)]]
            poly(p,c,DARK if not dx else c1,1.5)
            if dx==0:line([p[0],p[1],p[2]],'fff6dd',2)
    elif index==2:
        for i in range(3):
            x,y=[(17,3),(44,5),(48,31)][i]
            u,v=(x-4,y-46)
            z=hypot(u,v)
            u/=z;v/=z
            p=[(x,y),(x-u*15+v*5,y-v*15-u*5),(5,45),(x-u*15-v*5,y-v*15+u*5)]
            poly(p,c2,c1,2)
            poly([p[0],p[1],p[2]],c3)
            line([p[0],p[2]],c3,1.5)
            lamp(x,y,5,c1)
    elif index==3:
        for i in range(8):
            t=tau*(i+.5)/8
            x,y=25+21*cos(t),25+21*sin(t)
            line([(25,25),(x,y)],c2,1.7)
            ellipse(x,y,1.8,1.8,c3)
        ellipse(25,25,16,16,c1,c2,2)
        ellipse(25,25,12,12,c0,c3,.9)
        def rays(n,c):
            poly([(25+cos(tau*i/16)*(n if i%2==0 else .19*n),25+sin(tau*i/16)*(n if i%2==0 else .19*n)) for i in range(16)],c)
        rays(24,c2);rays(19,c3)
        lamp(25,25,7,'ffc347')
    else:
        p=[(18,9),(31,9),(31,15),(39,22),(40,34),(33,43),(17,43),(10,34),(11,22),(18,15)]
        poly(p,'312047',DARK,5)
        poly(p,'442037','a9dad1',1.8)
        poly([(13,23),(26,25),(37,21),(37,33),(31,41),(17,40),(12,32)],'c00f29')
        ellipse(25,32,10,7,c2)
        line([(12,23),(24,25),(38,21)],c3,1.5)
        line([(16,32),(16,25),(20,21)],'ffebd4',2)
        line([(31,35),(35,30)],c3,1)
        line([(24,5),(24,9)],'b06537',12)
        line([(16,12),(33,12)],DARK,7)
        line([(16,12),(33,12)],GOLD,4)
        line([(17,11),(30,11)],HI)
        line([(25,27),(25,38)],'ffefd0',3)
        line([(20,32),(30,32)],'ffefd0',3)
    return baked()


def chamber(j,full):
    y,x=np.mgrid[-47:47,-47:47]/47
    d=np.hypot(x,y)
    base=np.array([(213,9,24),(69,21,128)][j]) if full else np.array([14,11,26])
    lit=np.array([(239,39,19),(161,41,235)][j]) if full else np.array([34,19,40])
    rng2=np.random.default_rng(70+j)
    vein=.05*np.sin(x*11+np.sin(7*y)*2+np.cos(x*3-y*5)*3)+.048*np.cos(y*13+3*np.cos(x*6))
    k=.88-.28*y-.52*d+vein+.01*rng2.normal(size=x.shape)
    edge=.22*np.exp(-((d-.93)*18)**2)+.32*np.exp(-((d-.8)*7)**2)*np.maximum(0,y)
    p=base*k[:,:,None]+lit*edge[:,:,None]
    p+=np.exp(-(((x+.3)**2+(y-.5)**2)*4))[:,:,None]*lit*.28
    p+=(np.exp(-(((x+.38)**2+(y+.47)**2)*20))*.27+np.exp(-((d-.83)*22)**2)*np.clip(-.7*y-.54*x,0,1)*.52)[:,:,None]*[174,128,165]
    p+=np.exp(-(((x-.42)**2+(y+.57)**2)*61))[:,:,None]*[179,164,168]
    p+=np.exp(-(((x-.42)**2+(y+.57)**2)*268))[:,:,None]*[198,175,175]
    array=np.dstack((p,255*(d<=1))).clip(0,255).astype('uint8')
    im=Image.fromarray(array)
    if j and full:
        dr=ImageDraw.Draw(im)
        for i in range(85):
            x,y=rng.randint(5,88),rng.randint(5,88)
            if hypot(x-47,y-47)<42: dr.point((x,y),rng.choice(['#ac8ff0','#ebdafa','#c294ff']))
    return im


font="/usr/share/fonts/truetype/dejavu/DejaVuSansCondensed-Bold.ttf"
def label(text,x,y,size,fill='ffe9c3'):
    f=ImageFont.truetype(font,size*S)
    pen.text(scale((x,y)),text,fill=col(fill),font=f,anchor="mm",stroke_width=S,stroke_fill=col(DARK))


def atlas():
    at=Image.new("RGBA",(W,430))
    bg=frame()
    for i,x in enumerate(ORB):
        bg.alpha_composite(chamber(i,False),(x-47,23))
        at.alpha_composite(chamber(i,True),(94*i,276))
    at.alpha_composite(bg)
    fg=vines()
    fresh()
    for i,name in enumerate(['HEALTH','ENERGY']):
        label(name,BARS[i]+103,49,14,'fff2d6')
    fg.alpha_composite(baked())
    at.alpha_composite(fg,(0,H))
    for j in range(5):at.alpha_composite(icon(j),(202+j*50,276))
    fresh(450,60)
    for i,name in enumerate(['J','SPACE','K','L','Q']):
        width=48 if i==1 else 21
        bevel(25+52*i-width*.5,0,width,19,3)
        label(name,25+52*i,9,11)
    for i in range(10): label(str(i),9+18*i,37,14)
    at.alpha_composite(baked(),(450,276))
    for i,c in enumerate([(202,10,17),(115,27,176),(224,134,40)]):
        h=14 if i!=2 else 6
        ty=374+i*18
        for x in range(520 if i==2 else 205):
            for y in range(h):
                a=.56+.47*sin((y+1)*pi/h)+.09*sin(x/31)+.03*cos(x/2)
                at.putpixel((x,ty+y),tuple(min(255,round(k*a+[18,64,10,0,0,0,0,0,0,0,0,0,9,34][y])) for k in c)+(255,))
    # The phone buttons use circular crops, independent of keyboard badges.
    mask=Image.new("L",(50,50))
    ImageDraw.Draw(mask).ellipse((0,0,49,49),255)
    for j in range(5):
        cut=at.crop((202+j*50,276,252+j*50,326))
        cut.putalpha(ImageChops.multiply(cut.getchannel("A"),mask))
        at.alpha_composite(cut,(536+54*j,367))
    return at


def proof(im):
    bg=Image.new('RGBA',(W,H),'#32303a')
    bg.alpha_composite(im.crop((0,0,W,H)))
    for i,x in enumerate(ORB):
        bg.alpha_composite(im.crop((i*94,276,i*94+94,370)),(x-47,23))
        bg.alpha_composite(im.crop((0,374+18*i,205,388+18*i)),(BARS[i],43))
    bg.alpha_composite(im.crop((0,410,349,416)),(170,122))
    bg.alpha_composite(im.crop((0,H,W,2*H)))
    for i,x in enumerate(ACTIONS):
        bg.alpha_composite(im.crop((202+i*50,276,252+i*50,326)),(x-25,64))
        bg.alpha_composite(im.crop((450+52*i,276,500+52*i,296)),(x-25,103))
    return bg


if __name__=="__main__":
    atlas().save("art/hud.png",optimize=True)
