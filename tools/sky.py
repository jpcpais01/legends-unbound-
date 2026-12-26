"""Generate the star sea, mist, light falloffs and launcher artwork."""
from PIL import Image,ImageDraw,ImageFilter
import numpy as np
from math import cos,sin,pi
from random import Random
r=Random(601)
rng=np.random.default_rng(7467)
w,h=1376,860
def fractal(d,seed=0):
    field=rng.normal(size=(h//d,w//d)).astype('float32')
    return np.array(Image.fromarray(field).resize((w,h),Image.Resampling.BICUBIC))
y,x=np.mgrid[0:h,0:w]
noise=sum(fractal(d)*((d/145)**.36) for d in (180,94,50,24,12,6,3))
nebula=np.exp(-((y-690+.24*x+noise*21+85*np.cos(x/209))/215)**2)
fog=np.maximum(0,(noise+1.6))*.17
stain=np.exp(-((x-250)/650)**2)
glow=nebula*(.40+fog*.79)
rgb=np.array([5,6,19])+glow[:,:,None]*[17,24,59]+(fog*nebula*stain)[:,:,None]*[23,9,38]+(np.maximum(0,noise)*1.3)[:,:,None]*[1,1.3,1.95]
bg=Image.fromarray(np.uint8(rgb.clip(0,255)))
d=ImageDraw.Draw(bg)
for _ in range(2880):
    i,j=r.randrange(w),r.randrange(h)
    v=(.14+r.random()**3*.85)*(.55+float(glow[j,i])*.65)
    c=r.choice([(163,185,255),(174,219,251),(245,216,255),(113,122,248)])
    c=tuple(min(255,round(a*v)) for a in c)
    d.point((i,j),c)
    if v>.74:
        d.line((i,j-1,i,j+1),c);d.line((i-1,j,i+1,j),c)
        d.point((i,j),(242,238,255))
bg.quantize(220,dither=0).save('art/sea.png')
m=np.exp(-((x-688)/385)**2-((y-430)/193)**2)*np.clip(.46+.14*noise+.23*fractal(66),0,1)
im=Image.new("RGBA",(w,h),'white')
# Fade to exact transparency on every border of the moving mist.
m*=np.sin(np.pi*x/(w-1))**2*np.sin(np.pi*y/(h-1))**2
im.putalpha(Image.fromarray(np.uint8(255*m)))
im.resize((410,225)).save('art/vapor.png')
y,x=np.mgrid[-128:128,-128:128]/127.5
dist=np.hypot(x,y)
for name,alpha in [('bloom',(.5*np.exp(-dist*dist*11)+.50*np.exp(-dist*dist*2.7))*(1-dist**3)),('lightning',np.exp(-dist*dist*9)*.3+np.exp(-abs(x)*63-abs(y)*4)+np.exp(-abs(y)*83-abs(x)*3))]:
    im=Image.new('RGBA',(256,256),'white')
    im.putalpha(Image.fromarray(np.uint8(np.clip(alpha,0,1)*255)))
    im.save('art/'+name+'.png')
# Celestial brass crown, inlaid amethyst and gold-edged blade.
im=bg.crop((45,210,237,402)).convert('RGBA')
d=ImageDraw.Draw(im)
for rad,c,wid in [(91,'#2d1734',9),(90,'#81563d',4),(89,'#ffec9f',1),(85,'#d69843',2),(76,'#674666',1),(70,'#fdac68',2),(67,'#fff5b7',1)]:
    d.ellipse((96-rad,96-rad,96+rad,96+rad),outline=c,width=wid)
for n in range(48):
    a=pi*n/24
    def p(l,ang=0): return (96+l*cos(a+ang),96+l*sin(a+ang))
    d.polygon((p(81),p(72,.037),p(58 if n%4 else 36),p(72,-.037)),'#ffda80' if n%2 else '#bd6b40')
medallion=im.copy()
im=Image.new("RGBA",(192,192))
d=ImageDraw.Draw(im)
for s in [-1,1]:
    def poly(pts,c):
        d.polygon([(96+s*u,v) for u,v in pts],c)
    poly([(0,14),(20,79),(10,132),(0,151)],'#f1c891')
    poly([(0,21),(16,81),(0,112)],'#e4ffff' if s==1 else '#bcfbff')
    poly([(0,27),(12,78),(0,105)],'#509fe1' if s==1 else '#8052cf')
    poly([(0,120),(64,74),(53,115),(13,134),(0,176)],'#4c2554')
    poly([(0,119),(63,74),(48,109),(9,131),(0,174)],'#ed9c42')
    poly([(0,119),(63,74),(48,99),(0,125)],'#fff3ad')
    poly([(0,90),(18,119),(0,148)],'#fbeaa9')
    poly([(0,95),(14,119),(0,142)],'#ca68ff' if s==1 else '#563cb7')
d.line((96,16,96,98),'#ffffff',2)
Image.alpha_composite(medallion,im).save('art/star.png')
# Leave space for the Android launcher mask and parallax motion.
background=bg.crop((0,100,432,532)).convert("RGBA")
ring=medallion.resize((310,310),Image.Resampling.NEAREST)
mask=Image.new("L",ring.size)
ImageDraw.Draw(mask).ellipse((6,6,304,304),255)
background.paste(ring,(61,61),mask)
background.save('art/star_background.png')
blade=im.resize((302,302),Image.Resampling.NEAREST)
overlay=Image.new("RGBA",(432,432))
overlay.alpha_composite(blade,(65,65))
overlay.save('art/star_foreground.png')
mono=Image.new('RGBA',overlay.size,'white')
mono.putalpha(overlay.getchannel('A'))
d=ImageDraw.Draw(mono)
for r in (126,132):
    d.ellipse((216-r,216-r,216+r,216+r),outline='white',width=4)
d.polygon([(216,227),(232,253),(216,282),(200,253)],fill=(0,0,0,0))
mono.save('art/star_monochrome.png')
