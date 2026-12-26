"""The pilgrim star, title lettering, Android AdaptiveIcon and boot mark."""
from math import sin, cos, pi, tau
from random import Random
from pathlib import Path
from PIL import Image, ImageDraw, ImageFont, ImageFilter
import numpy as np
from scipy import ndimage as nd

ART=Path(__file__).resolve().parents[1]/'art'
FONT=ART.parent/'fonts'/'cinzel.ttf'
BRASS=['190f22','3b1a2a','74352c','b4512d','e99042','febe67','ffe696','fffde1']
GOLD=['210d25','693340','a75a47','d48954','f4ba60','fed181','ffe99f','fffde6']
FROST=['100722','20123d','392773','5a3dba','4657cf','428ddc','7beafc','ffffff']
VOID='08051b'


def rgb(c):
    return tuple(bytes.fromhex(c))


def interpolation(steps,plane):
    return np.stack([np.interp(plane,[v for v,c in steps],ch)
                     for ch in np.array([rgb(c) for v,c in steps]).T],axis=-1)


def layer(im,mask,ink):
    q=Image.new('RGBA',im.size,'#'+ink)
    q.putalpha(Image.fromarray(np.uint8(np.clip(mask*255,0,255))))
    im.alpha_composite(q)


def spot(q,x,y,h,s,c,k):
    yy,xx=np.ogrid[:q.height,:q.width]
    layer(q,k*np.exp(-((xx-x)/h)**2-((yy-y)/s)**2),c)


def sky():
    y,x=np.mgrid[-216:216,-216:216]
    rng=np.random.default_rng(815)
    r=Random(519)
    q=Image.fromarray(np.zeros((432,432,4),dtype='uint8'),'RGBA')
    def gust(n):
        return np.array(Image.fromarray(rng.normal(size=(n,n)).astype('f')).resize((432,432),Image.Resampling.BICUBIC))
    gas=sum(gust(n)*v for n,v in [(7,.42),(13,.21),(34,.185),(89,.135),(230,.048)])
    rho=np.hypot(x,y)
    energy=(np.exp(-((y+x*.68+gas*33-31)/63)**2)
                *(.56+.36*gas*np.exp(-rho/330))+.27*np.exp(-rho**2/134**2))
    arr=interpolation([(0,'08051a'),(.19,'120d38'),(.28,'230949'),
                          (.43,'382375'),(.58,'6742b4'),(.85,'872ba0'),(1.13,'ca53ae')],energy)
    arr+=np.array([3,5,9])*gas[...,None]
    q=Image.fromarray(np.uint8(arr.clip(0,255))).convert('RGBA')
    d=ImageDraw.Draw(q)
    for i in range(396):
        a,b=r.randrange(432),r.randrange(432)
        c=r.choice(['313275','4e52bc','a299ff','cfa2db','9cfdf8','ffffff'])
        d.point((a,b),'#'+c)
        if i%29==0:
            d.line((a-2,b,a+2,b),'#'+c)
            d.line((a,b-3,a,b+3),'#'+c)
            d.point((a,b),'#ffffff')
    spot(q,226,223,86,120,'498cdf',.46)
    spot(q,199,149,57,51,'1eebff',.31)
    return q


def star():
    # Keep every essential facet within Android's 66dp safe circle.
    # The hairline rays and outer rings can travel a little further.
    q=Image.new("RGBA",(432,432))
    d=ImageDraw.Draw(q)
    o=216
    def p(i,v,s=1):return round(o+i*s),round(o+v)
    def line(c,*pts,w=1):
        d.line(pts,'#'+c,w,joint="curve")
    def poly(c,*pts):
        d.polygon(pts,'#'+c)
    def circle(radius,c,w=1):
        d.ellipse((p(-radius,-radius),p(radius,radius)),outline='#'+c,width=w)
    for rad,k,w in [(139,0,3),(135,5,1),(130,3,3),(128,7,1),(126,0,5),
                    (114,5,3),(111,0,3),(108,2,2),(96,4,1)]:
        circle(rad,BRASS[k],w)
    for i in range(48):
        t=i*tau/48
        def v(rad,dt=.0):
            return p(rad*cos(t+dt),rad*sin(t+dt))
        size=1.+(i%3==0)
        poly(GOLD[1],v(137),v(119,.045),v(100),v(119,-.045))
        poly(GOLD[4],v(136),v(118,.036),v(110-int(size)*4),v(118,-.036))
        poly(GOLD[6],v(135),v(118,.024),v(115))
        if i%3==0:line(GOLD[6],v(93),v(105))
        if i%6==0:
            poly(GOLD[1],v(116),v(89,.105),v(23),v(89,-.105))
            poly(GOLD[5],v(112),v(89,.07),v(23),v(89,-.07))
            poly(GOLD[7],v(112),v(89,.07),v(58))
    for s in [-1,1]:
        def face(color,*xy):poly(color,*[p(a,b,s) for a,b in xy])
        # Large upswept wings taper into three distinct brass vanes.
        face(VOID,(0,-26),(83,-46),(137,-94),(128,-20),(100,12),
             (131,10),(101,58),(51,84),(20,79),(0,128))
        for dx,dy,z in [(12,39,.63),(5,23,.81),(0,0,1.)]:
            def fold(c,*xy):
                face(c,*[(dx+u*z,dy+v) for u,v in xy])
            fold(BRASS[0],(3,-19),(99,-44),(126,-72),(120,-25),
                 (82,14),(33,29),(5,57))
            fold(BRASS[2],(8,-16),(89,-31),(124,-61),(115,-26),
                 (75,9),(30,28),(8,52))
            fold(BRASS[5],(12,-14),(91,-32),(124,-62),(97,-25),
                 (61,-9),(6,2))
            fold(BRASS[7],(10,-17),(87,-34),(125,-64),(92,-33),(29,-12))
            fold(BRASS[4],(80,-10),(113,-37),(110,-23),(75,6),(44,18))
            fold(BRASS[0],(40,-8),(79,-20),(55,-4),(37,4))
            fold(FROST[4 if dy else 5],(41,-6),(65,-13),(45,0))
        face(GOLD[2],(0,137),(21,68),(67,59),(26,84))
        face(GOLD[6 if s==1 else 4],(0,133),(18,72),(59,62),(21,80))
        face(VOID,(0,-150),(31,-62),(57,-17),(84,4),(43,25),(0,123))
        face(GOLD[5],(0,-141),(31,-53),(49,-15),(74,4),(39,18),(0,108))
        face(GOLD[7 if s<0 else 4],(0,-141),(28,-32),(73,4),(33,11),(0,100))
        face(GOLD[1],(0,-114),(24,-34),(57,1),(30,13),(0,98))
        face(FROST[4],(0,-101),(22,-28),(45,0),(24,10),(0,86))
        face('52f6fd' if s<0 else '34b8fb',(0,-101),(21,-26),(0,2))
        face('1882d6' if s<0 else '3159bb',(0,1),(19,-24),(45,0),(21,10))
        face('4232a8' if s<0 else '892db4',(0,6),(25,11),(0,86))
        face('b4ffff' if s<0 else '91dfff',(0,-88),(8,-12),(43,2),(8,11),(0,64))
        face('ffffff',(0,-72),(6,-9),(36,1),(6,8),(0,45))
    return q


def launch_icons():
    skyplane=sky()
    crest=star()
    skyplane.save(ART/'star_background.png',compress_level=8)
    crest.save(ART/'star_foreground.png')
    base=Image.alpha_composite(skyplane,crest).crop((61,61,371,371))
    base.resize((192,192),Image.Resampling.LANCZOS).save(ART/'star.png')
    # A two-colour cutout with a deliberate void around the inner star.
    q=Image.new("RGBA",(432,432))
    d=ImageDraw.Draw(q)
    C='white'
    d.ellipse((96,96,336,336),outline=C,width=9)
    for s in [-1,1]:
        def plate(c,*pts):d.polygon([(216+x*s,216+y) for x,y in pts],c)
        for k in range(3):
            plate(C,(36,-19+k*29),(127-k*7,-66+k*43),(105-k*8,-29+k*43),(37,2+k*29))
    cut=(0,0,0,0)
    for w,h,c in [(77,145,cut),(61,131,C),(32,77,cut)]:
        d.polygon([(216+x*w,216+y*h) for x,y in [(0,-1),(.41,-.18),(1,.0),
                                                         (.4,.19),(0,.91),(-.4,.19),(-1,.0),(-.41,-.18)]],c)
    q.save(ART/'star_monochrome.png')
    crest.crop((64,64,368,368)).resize((152,152),Image.Resampling.LANCZOS).save(ART/'badge.png')

def gild(mask):
    rng=np.random.default_rng(815)
    a=np.asarray(mask,dtype='f')/255.
    u=a>.48
    dist=nd.distance_transform_edt(u)-nd.distance_transform_edt(~u)
    y,x=np.mgrid[:mask.height,:mask.width]
    # Inner edge catches the light from the left. A second bevel on the
    # other side has a thinner cool reflection from the valley below.
    tint=interpolation([(4,'c06949'),(16,'ffe589'),(35,'fee7a7'),(46,'ffffff'),
              (50,'fffcd7'),(59,'eaaa56'),(72,'b9663e'),(98,'f7c178'),(130,'ffdd86')],
              y+3.*np.sin(x/61)+2.*np.sin(x/9.3))
    energy=nd.gaussian_filter(np.clip(dist-1.,-1.,4.),.87)
    gy,gx=np.gradient(energy)
    tint+=(.48*gx+.72*gy)[...,None]*132.
    tint+=rng.normal(0,4,x.shape)[...,None]
    im=Image.new("RGBA",mask.size)
    layer(im,.8*nd.gaussian_filter(np.maximum(a,np.roll(a,6,axis=0)),4),VOID)
    layer(im,.94*nd.maximum_filter(np.roll(a,4,axis=0),9),'040219')
    layer(im,np.roll(a,4,axis=0),'481936')
    layer(im,np.roll(a,3,axis=0),'7c433b')
    layer(im,nd.maximum_filter(a,4),'3f1b35')
    layer(im,nd.maximum_filter(a,2),'fff1bf')
    fill=Image.fromarray(np.uint8(tint.clip(0,255))).convert('RGBA')
    fill.putalpha(mask)
    im.alpha_composite(fill)
    return im


def letters(word,target,weight,gaps):
    font=ImageFont.truetype(str(FONT),228)
    font.set_variation_by_axes([weight])
    mask=Image.new("L",(round(sum(font.getlength(l) for l in word)+sum(gaps))+80,360))
    d=ImageDraw.Draw(mask)
    x=15
    for i,c in enumerate(word):
        d.text((x,229),c,255,font=font,anchor='ls')
        x+=font.getlength(c)+gaps[i]
    cut=mask.crop(mask.getbbox())
    return cut.resize(target,Image.Resampling.LANCZOS)


def lettering():
    # Keep the gold block compact and strong against bright stars.
    size=(618,140)
    mask=Image.new('L',size)
    mask.paste(letters('STARFALL',(547,86),575,[4,-14,8,2,-14,7,5,0]),(36,20))
    d=ImageDraw.Draw(mask)
    # Tiny engraving and the strokes of a broken star surround the word.
    # Contrasts of weight still read at a half-resolution title size.
    def jewel(x,y,w,h):
        d.polygon([(x,y-h),(x+w*.31,y-h*.28),(x+w,y),(x+w*.27,y+h*.34),
                    (x,y+h),(x-w*.25,y+h*.31),(x-w,y),(x-w*.27,y-h*.31)],255)
    for k in (-1,1):
        a=309
        def v(dx):return a+k*dx
        d.polygon([(v(7),6),(v(171),8),(v(86),9),(v(7),8)],255)
        d.polygon([(v(26),125),(v(155),125),(v(243),123),(v(172),127),(v(26),127)],255)
        d.polygon([(v(26),124),(v(40),119),(v(83),119),(v(42),121)],255)
        d.line((v(270),30,v(277),21,v(288),21),255,1)
        jewel(v(294),21,5,8)
        jewel(v(284),92,3,5)
        jewel(v(19),126,4,5)
    jewel(309,126,11,13)
    # Jewel above a word, legible at a distance against the sky.
    im=gild(mask)
    im.save(ART/'wordmark.png')
    q=Image.new('RGBA',(604,51))
    sub=letters('THE SHATTERED SPIRE',(391,24),517,[32,28,21,30,31,34,30,27,24,30,28,28,32,31,30,24,31,28,25])
    shade=Image.new('RGBA',sub.size,'#ffdea2')
    shade.putalpha(sub)
    q.alpha_composite(shade,(106,14))
    d=ImageDraw.Draw(q)
    for s in (-1,1):
        def p(x,y):return (302+x*s,y)
        d.polygon([p(218,26),p(291,25),p(271,27)],'#d4935f')
        for xx,z in [(206,5),(215,2)]:
            d.polygon([p(xx,26-z),p(xx+z,26),p(xx,26+z),p(xx-z,26)],'#ffda89')
        d.line([p(223,21),p(239,21),p(242,24)],'#9b6063')
    q.save(ART/'subtitle.png')


def wings():
    q=Image.new('RGBA',(690,224))
    d=ImageDraw.Draw(q)
    x=345
    for s in [-1,1]:
        def p(u,v):return round(x+s*u),round(116+v)
        def poly(c,*pts):d.polygon([p(*a) for a in pts],'#'+c)
        def stroke(c,*pts):d.line([p(*a) for a in pts],'#'+c)
        # Star lines taper towards either edge.
        for steps in [[(85,-6),(167,-4),(327,-6),(233,-3),(105,-3)],
                      [(103,4),(148,2),(271,5),(146,4)],
                      [(112,-15),(182,-11),(137,-11)]]:
            poly(GOLD[4],*steps)
        for k in range(3):
            y=(k-1)*26-3
            points=[(66,y*.37),(121+k*18,y),(170+k*44,y),(181+k*44,y-5)]
            stroke('53344b',*points)
        for j in [17,21,37,42,67,89]:
            h=(j/89)**.31
            a0=pi*.12+pi*j/146
            def pt(t):
                return 104*cos(t)*h,-104*sin(t)*h+9
            stroke(GOLD[1 if j<37 else 2],*[pt(i*.013+a0) for i in range(-19,13)])
        for k in range(5):
            a=116+k*7
            t=k*3
            poly(GOLD[3],(a-3,-9-t),(a+2,-17-t),(a,-10-t))
        for a,b,w in [(97,-5,4),(162,3,5),(243,-4,4),(297,-5,2),(203,-29,2)]:
            poly(GOLD[5],(a,b-w),(a+w,b),(a,b+w),(a-w,b))
            d.point(p(a,b),'white')
        for k in range(3):
            a=86+9*k
            u0=pi*(-.18-k*.04)
            stroke(GOLD[2 if k else 5],*[(a*cos(u0+.017*i),a*sin(u0+.017*i)) for i in range(55)])
    q.save(ART/'rays.png')


if __name__=="__main__":
    launch_icons()
    lettering()
    wings()
