"""Engraved title and the two menu inlays, drawn at twice display scale."""
from math import cos, sin, tau
from pathlib import Path
import numpy as np
from PIL import Image, ImageDraw, ImageFont, ImageFilter

def metal(size, stops, seed):
    w,h=size
    y,x=np.ogrid[:h,:w]
    noise=np.random.default_rng(seed)
    t=y/(h-1.)
    table=np.array([list(bytes.fromhex(c)) for c in stops])
    body=np.stack([np.interp(t,np.linspace(0,1,len(stops)),v) for v in table.T],axis=-1)
    brushed=noise.normal(0,2.1,(h,w))+noise.normal(0,1.35,(h,1))
    value=body+(brushed+5*np.cos(x*.033+t*4))[...,None]
    return np.uint8(value.clip(0,255))


def star(d,x,y,w,h):
    d.polygon([(x-w,y),(x,y-h),(x+w,y),(x,y+h)],'#93421f','#321820')
    for s in (-1,1):
        for v in (-1,1):
            d.polygon([(x,y),(x+s*(w-1),y),(x,y+v*(h-2))],
                      ('#fff5b7' if s<0 else '#e99540') if v<0 else
                      ('#ffd980' if s<0 else '#b45d24'))


def sigil(im):
    d=ImageDraw.Draw(im)
    x,y=460,79
    def at(r,n):
        return round(x+r*cos(tau*n/48)),round(y+r*sin(tau*n/48))
    # Swept feathers have an ivory face and a recessed copper return.
    for sign in (-1,1):
        def pt(i,j):return x+sign*i,y+j
        for n in range(5):
            u,v=210-n*34,-49+n*27
            coords=[pt(27,4*n-17),pt(54,13*n-28),pt(u,v),pt(82-n*6,n*14-9),pt(35,n*7+4)]
            d.polygon(coords,'#a05229','#371d27',2)
            d.polygon([coords[0],coords[1],coords[2],pt(72-n*5,n*14-16)],'#ffcc77')
            d.line(coords[:3],'#fff4c4',2)
            d.line(coords[3:],'#f4af53',1)
        for k in range(3):
            d.polygon([pt(117,1+k*9),pt(333-51*k,8+k*7),pt(108,5+k*9)],'#d3924b')
        for u in (235,258,348):
            star(d,*pt(u,8),4 if u!=348 else 6,7 if u!=348 else 12)
    for n in range(48):
        d.line((at(43,n),at(60 if n%3==0 else 51,n)),'#efaa56',2 if n%3==0 else 1)
    for r,c in [(46,'ffdd84'),(43,'763322'),(41,'191626'),(36,'c98139'),(35,'153442'),(31,'0d1d2b')]:
        d.ellipse((x-r,y-r,x+r,y+r),'#'+c)
    d.arc((x-45,y-45,x+45,y+45),194,340,'#fffada',3)
    for n in range(3,48,6):
        d.polygon([at(13,n-3),at(35,n),at(13,n+3)],'#34707a','#f7be64')
    star(d,x,y,55,12)
    star(d,x,y,13,75)
    for r,c in [(12,'4b1f26'),(10,'fff298'),(8,'e96827'),(5,'a5261c')]:
        d.polygon([(x-r,y),(x,y-round(1.48*r)),(x+r,y),(x,y+round(1.48*r))],'#'+c)
    d.line([(x-2,y-6),(x-4,y),(x,y+1)],'#ffedd1',2)


def wordmark():
    size=(920,440)
    mark=Image.new('RGBA',size)
    sigil(mark)
    for word,base,height,tracking in [('INFINITE',280,151,7),('KINGDOM',399,106,23)]:
        mask=Image.new('L',size)
        letters=[]
        for i,char in enumerate(word):
            scale=1.16 if i in (0,len(word)-1) else 1
            font=ImageFont.truetype(str(Path(__file__).resolve().parents[1]/'Cinzel.ttf'),round(height*scale))
            font.set_variation_by_axes([640])
            letters.append((char,font,font.getlength(char)))
        x=(size[0]-sum(q[2] for q in letters)-tracking*(len(word)-1))*.5
        for char,font,advance in letters:
            ImageDraw.Draw(mask).text((x,base),char,font=font,fill=255,anchor='ls')
            x+=advance+tracking
        for pad,drop,c in [(11,9,'130f1d'),(7,6,'49212a'),(5,4,'a75921'),(3,0,'ffe9a1'),(1,1,'703719')]:
            mark.paste('#'+c,(0,drop,size[0],size[1]+drop),mask.filter(ImageFilter.MaxFilter(pad)))
        value=np.asarray(mask,dtype='f')/255
        plate=metal((920,height),['d58136','fbc870','fffddc','fff1b7','e5a152','b05e25','efad51','ffed9d'],height)
        fill=np.zeros((440,920,3),'f')
        fill[base-height+9:base+9]=plate
        for n,strength in [(1,54),(4,19)]:
            for axis in (0,1):
                fill+=strength*(np.roll(value,-n,axis)-np.roll(value,n,axis))[...,None]
        mark.paste(Image.fromarray(np.uint8(fill.clip(0,255))),(0,0),mask)
    shadow=Image.new('RGBA',size,'#030915')
    shadow.putalpha(mark.getchannel('A').filter(ImageFilter.MaxFilter(11)).filter(ImageFilter.GaussianBlur(9)))
    shadow.alpha_composite(mark)
    shadow.save('art/logotype.png')


def inlay(teal):
    w,h=672,132
    x,y=w//2,64
    im=Image.new('RGBA',(w,h))
    d=ImageDraw.Draw(im)
    def frame(a,b,step=0):
        return [
                (x-a,y+step),(x-a+b,y-b+step),(x+a-b,y-b+step),(x+a,y+step),
                (x+a-b,y+b+step),(x-a+b,y+b+step)]
    for pad,drop,c in [(6,4,'080b16'),(4,0,'8e572b'),(3,0,'ffdc8d'),(1,0,'4a2920'),(-1,0,'1a1820'),(-5,0,'dc9543'),(-7,0,'66331e')]:
        d.polygon(frame(308+pad,50+pad,drop),'#'+c)
    mask=Image.new('L',(w,h))
    ImageDraw.Draw(mask).polygon(frame(299,41),255)
    stops=['18394a','214759','123545','0a2432','0b202e','173442'] if teal else [
           'da8d3c','ffda83','ffedb7','ffe2a0','efb65c','cb7d32','fff3c1']
    fill=metal((w,h),stops,123).astype('f')
    gain=1.-(.34 if teal else .19)*np.linspace(-1,1,w)**4
    im.paste(Image.fromarray(np.uint8(fill*gain[None,:,None])),(0,0),mask)
    for sign in (-1,1):
        def pt(u,v):return x+sign*u,y+v
        for v in [-1,1]:
            for n in range(3):
                root=pt(239+n*10,3*v)
                end=pt(173+n*24,(34-7*n)*v)
                d.polygon([root,pt(222+n*10,18*v),end,pt(229+n*6,7*v)],'#ac7642' if teal else '#b1652e')
                d.line([root,pt(224+n*10,15*v),end],'#f8cb7a' if teal else '#fff7ce',2)
            d.line([pt(285,0),pt(247,38*v),pt(140,38*v)],'#508386' if teal else '#ffec9f',2)
        for i in [188,204,217]:star(d,*pt(i,0),3,5)
        for r,c in [(27,'160e18'),(24,'edaf55'),(21,'502620'),(17,'fff3b7'),(15,'261c22')]:
            d.polygon([pt(266-r,0),pt(266,-r),pt(266+r,0),pt(266,r)],'#'+c)
        for b,c in [(1,'#589994' if teal else '#af3118'),(-1,'#bcffeb' if teal else '#ffcf65')]:
            d.polygon([pt(254,0),pt(266,12*b),pt(278,0)],c)
        star(d,*pt(266,0),4,7)
        d.line([pt(292,0),pt(327,0)],'#d69b45',2)
        star(d,*pt(328,0),6,9)
    return im


def buttons():
    out=Image.new('RGBA',(672,264))
    for k in range(2):out.alpha_composite(inlay(k),(0,132*k))
    out.save('art/title_inlays.png')
