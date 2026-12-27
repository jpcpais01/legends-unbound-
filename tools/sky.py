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
from depth import starsea
starsea()
m=np.exp(-((x-688)/385)**2-((y-430)/193)**2)*np.clip(.46+.14*noise+.23*fractal(66),0,1)
im=Image.new("RGBA",(w,h),'white')
# Fade to exact transparency on every border of the moving mist.
m*=np.sin(np.pi*x/(w-1))**2*np.sin(np.pi*y/(h-1))**2
im.putalpha(Image.fromarray(np.uint8(255*m)))
im.resize((410,225)).save('art/vapor.png')
y,x=np.mgrid[-128:128,-128:128]/127.5
dist=np.hypot(x,y)
auras=Image.new("RGBA",(512,256))
for name,alpha in [('bloom',(.5*np.exp(-dist*dist*11)+.50*np.exp(-dist*dist*2.7))*(1-dist**3)),('lightning',np.exp(-dist*dist*9)*.3+np.exp(-abs(x)*63-abs(y)*4)+np.exp(-abs(y)*83-abs(x)*3))]:
    im=Image.new('RGBA',(256,256),'white')
    im.putalpha(Image.fromarray(np.uint8(np.clip(alpha,0,1)*255)))
    im.save('art/'+name+'.png')
    auras.paste(im,(0 if name=='bloom' else 256,0))
auras.save('art/auras.png',optimize=True)
from insignia import launch_icons
launch_icons()
