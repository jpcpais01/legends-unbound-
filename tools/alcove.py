"""Twilight and daybreak in the high gallery.
The suspended city and vault are painted separately from the animated
duelist and his companions. The two skies share exactly the same horizon.
"""
from pathlib import Path
from math import cos,sin,pi,ceil,tau,hypot
from random import Random
from PIL import Image,ImageDraw,ImageFilter,ImageChops
import numpy as np
from cartography import halo

ROOT=Path(__file__).resolve().parents[1]
OUT=ROOT/'art'
W,H=464,570
Y,X=np.mgrid[:H,:W]


def rgb(c):
    return np.array(list(bytes.fromhex(c)))


def clouds(scale,rng):
    a=Image.fromarray(rng.normal(size=(ceil(H/scale),ceil(W/scale))).astype('f'))
    return np.asarray(a.resize((W,H),Image.Resampling.BICUBIC))


def evening(dawn):
    r=Random(13981)
    rng=np.random.default_rng(1285)
    y=(Y+X*.07)
    rad=np.hypot(X-304,Y-161)
    fade=np.clip(y/H,0.,1.)
    c=['1a081a','793542','b76c59','ffcd82','8b3172','301f39'] if dawn else ['080a22','161c4a','3a3285','974898','32336d','162144']
    wash=np.stack([np.interp(fade,[0.,.20,.35,.55,.73,1.],pal) for pal in np.array(list(map(rgb,c))).T],axis=-1)
    cuts=clouds(43,rng)+clouds(24,rng)*.7+clouds(7,rng)*.21+clouds(3,rng)*.14
    reef=clouds(45,rng)+clouds(17,rng)*.42+clouds(9,rng)*.21
    key=154+45*np.cos(X/118)+cuts*9.
    u=np.exp(-((y-key)/111)**2)
    soft=np.clip(.57+reef*.37,.1,2.1)*u*np.clip(cuts*.43+.77,.17,1.6)
    wash+=soft[...,None]*rgb('2a1025' if dawn else '0e2457')
    wash+=np.exp(-(rad**2)/107**2)[...,None]*rgb('a36318' if dawn else '287b76')
    wash+=np.maximum(0,(cuts*.38+1.)*np.exp(-((y+X*.47-387)/35)**2))[...,None]*rgb('320f08' if dawn else '221227')
    # A thin screen of saffron clouds curls above the sea of stars.
    for j in range(19):
        at=178+9*j+r.uniform(-4,4)+np.cos(X/97+3.1*j)*5.-cuts*2.7
        pulse=np.clip((1.-np.abs(y-at)/np.maximum(2.,7.+reef*3.)).clip(0,1)*np.maximum(0.,np.sin(X/79-j*1.1)),0,1)
        wash+=pulse[...,None]*rgb('2b1f1b' if dawn else '0b111c')
        wash-=np.roll(pulse,2,axis=0)[...,None]*rgb('1e0f02' if dawn else '130a19')
    wash+=rng.normal(0,1.5,(H,W,1))
    img=Image.fromarray(np.uint8(wash.clip(0,255))).convert('RGBA')
    d=ImageDraw.Draw(img)
    for i in range(530):
        x,y=r.randint(0,W-1),r.randint(0,393)
        if dawn and i%3:continue
        color=r.choice(['#73cbf8','#fbffdf','#ffcea6','#e68fff'])
        d.point((x,y),color)
        if r.random()<.033:
            halo(img,(x,y),color,6,.35)
            d.line((x,y-2,x,y+2),'#a2cae1')
            d.line((x-1,y,x+1,y),'#ffffff')
    # The silver moon becomes a solar disc after the ascent.
    x,y=304,161
    radius=47
    shape=(rad<radius)
    globe=np.clip(1.-rad/radius,.0,1.)
    stone=(cuts*.12+clouds(13,rng)*.04+clouds(4,rng)*.02)
    if dawn:
        val=rgb('fff1a7')+(globe+stone*.51)[...,None]*rgb('6c7754')
    else:
        k=np.clip((X-x)*.009-(Y-y)*.008+.3+stone*.8,.0,1.)
        val=rgb('4198d8')+k[...,None]*rgb('b5b54f')
        val+=np.maximum(0,(1.-globe*6))[...,None]*rgb('23a461')
    disc=Image.fromarray(np.uint8(val.clip(0,255)))
    img.paste(disc,mask=Image.fromarray(np.uint8(shape)*255))
    if not dawn:
        d=ImageDraw.Draw(img)
        for i in range(25):
            k=r.uniform(0,tau)
            s=r.uniform(3,41)
            cx=round(x+s*cos(k))
            cy=round(y+s*sin(k))
            amp=r.randint(1,4)
            base=img.getpixel((cx,cy))
            d.arc((cx-amp,cy-amp,cx+amp,cy+amp),57,221,tuple(min(255,v+12) for v in base[:3]))
    tone='#fff8c4' if dawn else '#a7fff5'
    for k,j in [(0,1),(3,.54),(13,.71),(15,.35)]:
        rr=radius+k
        col=tuple(round(a*(j*.62+.31)) for a in rgb(tone[1:]))
        d.arc((x-rr,y-rr,x+rr,y+rr),106,298,col)
        d.arc((x-rr,y-rr,x+rr,y+rr),-56,86,col)
    for i in range(45):
        ang=tau*i/45
        cr=62
        px,py=round(x+cos(ang)*cr),round(y+sin(ang)*cr)
        if i%5==0:
            d.line((px,py,px+cos(ang)*6,py+sin(ang)*6),tone)
        else:d.point((px,py),tone)
    return img


def horizon(img,dawn):
    r=Random(830)
    # Far spires etched into the sky haze and stronger silhouettes near the rail.
    for i,(x,y,w,alpha) in enumerate([(227,218,588,.45),(-50,258,270,.57),(319,222,381,.82),(-167,191,368,.94)]):
        a=Image.open(OUT/('deep%d.png'%(i%3)))
        local=a.resize((w,round(w*.726)),Image.Resampling.LANCZOS)
        ink=['83515a','45203a','512640','2f182c'] if dawn else ['292058','292249','221541','1d1538']
        wash=Image.new('RGBA',local.size,'#'+ink[i])
        lit=ImageChops.add(wash,local,scale=1.14)
        lit.putalpha(local.getchannel('A').point(lambda k:round(k*alpha)))
        img.alpha_composite(lit,(x,y))
    # Short viaducts link the nearest towers. Keep the hero silhouette open.
    d=ImageDraw.Draw(img)
    for start,length,high,step,tone in [(264,167,326,-.19,'#45213d' if dawn else '#1c1835'),(38,133,259,.13,'#39243d' if dawn else '#141633')]:
        def anchor(t,h=0):return (start+t,round(high+step*t+h))
        for t in range(length):
            off=t%36-18
            depth=8+round((.5+.5*cos((18-off)*pi/18))*21)
            if abs(off)>16:depth+=23
            d.line((anchor(t,0),anchor(t,depth)),tone)
            if t%5==1:d.line((anchor(t,0),anchor(t,-4)),tone)
            if t%18==0:d.line((anchor(t,2),anchor(t,-9)),tone)
            if t%36==0:d.point(anchor(t,-10),'#ffc383')
        d.line((anchor(0,-4),anchor(length,-4)),tone)


        # Buttresses at the ends of the hanging viaducts taper into mist.
        x,h=anchor(length if start==38 else 0)
        for k in (-1,1):
            t=34 if k==1 else 23
            p=x+k*10
            d.polygon([(p-8,h+5),(p-7,h-t),(p,h-t-18),(p+7,h-t),(p+7,h+67),(p,h+98),(p-7,h+50)],tone)
            d.line([p-9,h-t,p+9,h-t],tone,3)
            d.line([p-7,h-t-1,p,h-t-18],'#856175' if dawn else '#665280')
            for n in range(3):
                d.line([p-4+n*4,h-t+5,p-4+n*4,h-t+10],'#ffaa6c' if n!=1 else '#e39e8f')
            d.line((p,h-t-17,p,h-t-28),tone)
            d.polygon([(p,h-t-28),(p+11,h-t-24),(p+6,h-t-23),(p+9,h-t-18),(p,h-t-21)],'#762341' if dawn else '#491c58')
        d.polygon([(x-8,h+10),(x-7,h-51),(x,h-86),(x+8,h-51),(x+9,h+60),(x,h+110)],tone)
        d.line((x-8,h-50,x+8,h-50),tone,3)
        d.line((x-3,h-46,x-3,h-36),'#ffbd72',1)
        d.line((x+1,h-46,x+1,h-36),'#ffbd72',1)
        d.line((x,h-84,x,h-99),tone)
        d.line((x-4,h-91,x+4,h-91),tone)
        halo(img,(x-1,h-41),'#fb9746',8,.27)
        for k in range(4):
            q=x+k*8-13
            d.line((q,h+52,q,h+r.randint(67,107)),tone)
        fog='#ffaf92' if dawn else '#9766c1'
        halo(img,(x,h+92),fog,56,.48)


def ribs(img):
    d=ImageDraw.Draw(img)
    r=Random(73094)
    ink='#080815'
    dark='#191727'
    slate='#272636'
    edge='#4e4450'
    light='#a97558'
    shadow='#4d3130'
    gold='#e6ac64'
    high='#ffefa5'
    rose='#ef4d5f'
    jade='#65e8d8'
    def disk(x,y,a,c):
        d.ellipse((x-a,y-a,x+a,y+a),c)
    for sign in (-1,1):
        def at(x,y):return round(W/2.0+sign*x),round(y)
        def poly(points,c,outline=None):d.polygon([at(*v) for v in points],c,outline=outline)
        def line(points,c,w=1):d.line([at(*v) for v in points],c,w,joint='curve')
        def item(x,y,w,h,c,col=gold):
            p=[(x-w,y),(x,y-h),(x+w,y),(x,y+h)]
            poly(p,c,ink)
            poly([(x-w+2,y),(x,y-h+1),(x,y+1)],col)
            line(p[:3],light)
            line([(x,y),(x,y+h-2)],shadow)
        def arch(dx=0):
            return [(184+dx,451),(184+dx,176),(178+dx,142),(159+dx,103),(119+dx,68),(70+dx,42),(0,15-dx*.4)]
        poly(arch()+[(0,-5),(246,-5),(246,455)],dark)
        for dist,c,w in [(0,ink,10),(0,slate,6),(-1,light,2),(4,ink,3),(8,edge,2),(15,ink,4),(17,light,2),(22,ink,4),(35,edge,2),(46,ink,3),(51,light,2)]:
            line(arch(dist),c,w)
        for i in range(9):
            def arcpoint(k):
                return 184-184*(k/9)**1.39,186-172*(k/9)**.67
            if i>=1:
                x,y=arcpoint(i)
                if i>=7:item(x,y-9,4,8,slate)
        # Hanging velvet drapery gathered by a weighted sash.
        # Pull the hem inwards along curved silk folds, with a metallic
        # brocade border sewn to the lower edge.
        def front(t):
            return 106+72*t**1.42+6*sin(t*pi)
        for y in range(0,218):
            t=y/213
            l=front(t)
            width=130.-71*t**1.6
            for n in range(ceil(width)):
                xx=l+n
                v=n/width
                fold=4.74*v+.131*sin(t*4.76+.97*v)
                k=sin(tau*fold)
                k=.44+.28*k+.27*k*k+.09*sin(2*tau*fold-.45)
                k*=.88+.12*sin(2.34*t+v*1.3)
                k+=.032*r.random()
                if sin(tau*fold+.87)<-.95:k*=.49
                c=(round(21+121*k),round(7+30*k),round(23+43*k))
                d.point(at(xx,y),c)
        for j,c in [(0,ink),(1,light),(2,gold),(3,shadow),(4,light),(5,ink),(8,shadow),(13,light),(15,ink)]:
            line([(front(t/213)+j,t) for t in range(216)],c,1)
        for j in range(19):
            v=7+j*10
            px=front(v/213)+10
            line([(px-3,v-4),(px+4,v-1),(px+2,v+5)],gold)
            for x in (4,13):disk(*at(px+x-9,v),1,high)
        for x,y in [(163,57),(171,78),(175,107),(185,172),(191,141)]:
            item(x,y,4,9,shadow,light)
        for k,c in [(0,edge),(3,shadow),(6,light)]:
            pts=[(front(t/213)+18+k+(125.-70*(t/215)**1.5)*.24,t) for t in range(196)]
            line(pts,c,1)
        # Central embroidered comet.
        for j in range(16):
            t=j*tau/16
            u,v=at(173,104)
            def rays(theta,b):return u+sign*(.7*b*cos(theta)+.25*b*sin(theta)),v+b*sin(theta)
            length=25 if j%4 else 36
            d.polygon([rays(t,length),rays(t-.18,11),rays(t+.18,11)],gold if j%2==0 else edge)
            d.line([rays(t,10),rays(t,length)],shadow)
        for j,c in [(14,shadow),(12,gold),(11,'#4e142c'),(8,light),(6,'#641231'),(4,rose)]:
            d.ellipse((u-j,v-j,u+j,v+j),c)
        item(173,104,4,9,light,high)
        poly([(186,202),(181,241),(166,338),(171,378),(212,425),(221,219)],'#56102e',ink)
        for t in range(11):
            n=t*3
            line([(187+.63*n,201),(179+.31*n,269),(168+n,349),(173+n,379),(213+n*.3,421)],['#291126','#90213e','#621330'][t%3],3)
        for t in (0,4,7):
            line([(186+t,203),(168+t,331),(168+t,364),(178+t,382),(212+t,426)],light if t!=4 else gold,1)
        line([(184,216),(171,359),(194,414)],rose)
        for j in range(4):
            line([(167,201+j*4),(191,198+j*4),(220,171+j*4)],gold if j%2 else shadow,2)
        item(173,204,8,16,light,high)
        item(173,204,4,9,rose,high)
        # Stone piers with lamp cord and brass quatrefoils.
        x=213
        for a,b,c in [(-11,21,ink),(-8,16,edge),(-6,13,slate),(-1,11,dark),(2,8,ink)]:
            poly([(x+a,75),(x+b,75),(x+b,449),(x+a,449)],c)
        # Pier capital hiding the return of the drape.
        for j,c in [(71,ink),(76,slate),(79,shadow),(81,light),(84,edge)]:
            line([(x-15,j),(x+8,j-4),(x+28,j+2)],c,3)
        for y in (95,111,141,245,342,385,407):
            poly([(x-14,y),(x+23,y-8),(x+23,y),(x-14,y+8)],slate,ink)
            line([(x-14,y+1),(x+24,y-6)],light)
        item(216,297,7,26,light)
        for i in range(16):
            disk(*at(191,211+6*i),2,shadow)
            disk(*at(190,210+6*i),1,gold)
        item(191,322,9,23,dark)
        item(191,322,5,14,jade,high)
        halo(img,at(191,322),'#51ffd1',17,.45)
        for x,y in [(137,14),(181,256),(211,301),(177,163)]:
            item(x,y,3,7,edge,high)
    for radius,c in [(30,ink),(27,light),(25,dark),(20,gold),(18,ink)]:
        disk(232,15,radius,c)
    for i in range(8):
        def p(a,h):return 232+cos(a)*h,15+sin(a)*h
        t=tau*i/8
        d.polygon([p(t,22),p(t+.39,5),p(t-.39,5)],gold)
        d.line([p(t,21),p(t-.39,5)],high,1)
    for k,c in [(9,ink),(7,light),(5,'#256880'),(3,jade),(1,high)]:disk(232,15,k,c)

def balcony(im,dawn,stage=0):
    d=ImageDraw.Draw(im)
    r=Random(68)
    dark='#110e1e'
    lime='#73bfab'
    shadow='#272133'
    gold='#eaab56'
    soft='#fbd787'
    edge='#835140'
    copper='#4d302c'
    wheat='#b1805e'
    curb=['#131223','#4b3546','#988075','#5b424c','#291f2e','#67494b','#19131f','#ae805a']
    # Open balustrade with paired lancets.
    for i in range(-9,9):
        x=W//2+i*29
        y=386-stage+round(abs(i+.5)**1.89*.57)
        long=[(x,y+41),(x,y+12),(x+14,y+3),(x+29,y+12),(x+29,y+41)]
        for j,c in [(8,dark),(6,shadow),(4,copper),(1,wheat)]:d.line(long,c,j)
        d.line((x,y-2,x+29,y-2),dark,6)
        d.line((x,y-4,x+29,y-4),gold)
        d.line((x,y-1,x+29,y),edge)
        d.ellipse((x-3,y+1,x+3,y+7),dark,outline=edge)
        if i%2==0:
            d.line((x,y-5,x,y-19),dark,5)
            d.line((x-1,y-9,x-1,y-21),gold)
            d.polygon([(x-5,y-21),(x,y-32),(x+5,y-21),(x,y-14)],copper,outline=dark)
            d.polygon([(x-3,y-21),(x,y-27),(x+3,y-21),(x,y-17)],soft)
            halo(im,(x,y-22),'#ffb84c',13,.58)
    d.rectangle((0,424-stage,W,570),dark)
    for k,j in enumerate((0,2,7,9,10,14,20,22)):
        d.line((0,428+j-stage,W,428+j-stage),curb[k],2)
    for x in range(-90,560,39):
        d.line((W*.5+(x-W*.5)*.49,428-stage,x,583),shadow)
    for i in range(9):
        d.line((0,457+i*i*2-stage,W,457+i*i*2-stage),shadow)
    x,y=232,434-stage
    def rim(rad,h,fill=None,border=None,width=1):
        d.ellipse((x-rad,y+h-round(rad*.25),x+rad,y+h+round(rad*.25)),fill,outline=border,width=width)
    for z in range(34,-1,-1):
        c=curb[z%8] if z<8 or z>26 else shadow
        rim(171-12*(int(z>7 and z<=26)),z,c)
    for i in range(18):
        t=(i+.5)*pi/18
        m=x+157*cos(t)
        n=y+round(157*.25*sin(t))
        d.line((m,n+9,m,n+25),dark,2)
        d.line((m+1,n+10,m+1,n+25),copper)
    for z,c in [(169,wheat),(167,dark),(163,gold),(160,dark),(157,edge),(151,copper),(140,dark),(137,edge),(112,copper),(108,dark),(99,edge),(68,dark),(49,copper)]:
        rim(z,0,None,c,1)
    for i in range(24):
        t=tau*i/24
        def v(rad,k=0):return round(x+cos(t+k)*rad),round(y+sin(t+k)*rad*.25)
        d.line([v(164),v(172)],dark,2)
        d.polygon([v(134),v(99,.12),v(62),v(99,-.12)],copper if i%2 else edge,outline=dark)
        d.line([v(132),v(99,.096)],wheat)
        d.line([v(138),v(155)],wheat)
    for i in range(70):
        t=tau*i/70
        xx=x+157*cos(t)
        yy=y+40*sin(t)
        d.point((xx,yy),soft)
    for sign in (-1,1):
        for j in range(4):
            px=round(W/2+sign*(183+18*j))
            py=477-stage+r.randint(-8,8)
            h=r.randint(52,101)
            rr=r.randint(6,10)
            d.ellipse((px-rr-3,py-2,px+rr+3,py+5),dark)
            d.rectangle((px-rr,py-h,px+rr,py),dark)
            for du,c in [(-rr+1,edge),(-rr+4,wheat),(-2,copper),(1,shadow),(rr-2,'#2c1423')]:
                d.line((px+du,py-h,px+du,py-1),c,3)
            d.ellipse((px-rr,py-h-3,px+rr,py-h+3),wheat,outline=gold)
            d.line((px,py-h,px,py-h-9),dark,2)
            a=r.randint(-6,7)
            d.polygon([(px-4,py-h-6),(px-3,py-h-14),(px+a,py-h-24),(px+5,py-h-13),(px+4,py-h-6)],'#ff951a')
            d.line((px,py-h-6,px+a,py-h-20),'#fffac4',3)
            halo(im,(px,py-h-9),'#ff9b27',19,.59)
            d.point((px,py-h-13),'#ffffff')
    for i in range(160):
        px=r.uniform(12,W-12)
        py=r.gauss(468-stage,11)
        if abs(px-W*.5)<141 and py<478-stage:continue
        color=r.choice(['#ab293b','#481627','#c15f39','#663321'])
        d.polygon([(px,py),(px+5,py-1),(px+7,py+1),(px+3,py+2)],color)
        d.point((px+3,py),wheat)
    if stage:
        # A copper armillary at the rim. Four tracery windows echo
        # the sword rack in the little room beyond the landing.
        for side in (-1,1):
            for j in range(3):
                sx=232+side*(111+38*j)
                sy=499-(2-j)*2
                d.line((sx-18,sy-7,sx-12,sy-12,sx,sy-14,sx+12,sy-12,sx+18,sy-7),edge,2)
                for dx in (-17,17):
                    d.line((sx+dx,sy-7,sx+dx,sy+19),copper,2)
                    d.line((sx+dx+1,sy-7,sx+dx+1,sy+19),edge)
                for rw,rh,c in [(14,20,copper),(11,17,shadow),(7,13,edge),(5,11,dark),(2,6,gold)]:
                    d.polygon([(sx-rw,sy+3),(sx,sy+4-rh),(sx+rw,sy+3),(sx,sy+rh+4)],c)
                d.line((sx-2,sy+3,sx,sy-2),soft)
                halo(im,(sx,sy+2),'#f38e48',13,.23)
        for t in range(14):
            angle=.26+(pi-.52)*t/13
            sx=x+165*cos(angle)
            sy=y+41*sin(angle)+19
            d.line((sx-3,sy,sx,sy+5,sx+3,sy,sx,sy-5,sx-3,sy),copper)
            d.line((sx-2,sy,sx,sy-4,sx+2,sy),wheat)
            d.line((sx,sy-2,sx,sy+2),'#66efd2')
        rim(159,1,None,wheat,1)
        rim(150,0,None,'#2c5355')
        for side in (-1,1):
            for t in range(9):
                angle=.27+.134*t
                x0=x+side*148*cos(angle)
                y0=y+37*sin(angle)
                d.line((x0-4,y0,x0+4,y0),'#55a2aa')
                d.point((x0,y0),'#d0fff2')
        halo(im,(x,y),'#3284cf',76,.11)
    # A quiet area for the live name of the court.
    mask=np.minimum(1,np.maximum(.0,(Y-418)/101.))**2.4
    im.paste('#080713',mask=Image.fromarray(np.uint8(mask*224)))


def alcove(dawn,stage=0):
    out=evening(dawn)
    horizon(out,dawn)
    ribs(out)
    balcony(out,dawn,stage)
    # Quantised values with restrained texture bind fine cuts and large
    # expanses of velvet without dither in the sky.
    raw=np.array(out.convert("RGB"),dtype=float)
    mask=np.maximum(np.clip((abs(X-232)-127)/42,.0,1.),np.clip((Y-375)/58,.0,1.))
    raw+=np.random.default_rng(864).normal(0,2.4,(H,W,1))*mask[...,None]
    return Image.fromarray(np.uint8(raw.clip(0,255)))


if __name__=='__main__':
    img=Image.new("RGB",(W*3,H))
    for k in (0,1):img.paste(alcove(k),(k*W,0))
    img.paste(alcove(False,33),(W*2,0))
    img.save(OUT/"alcove.png")
