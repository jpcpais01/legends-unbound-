"""Light a row of rooms beneath each recovered island.

Coordinates come from the original stonecutters in undercity.py. Keep only
panes whose coloured glass or dark recess is still visible in the finished
masonry. Railings, vines, mullions and crossing ledges stay in front.
"""
from collections import Counter
import json
from math import sin, cos, pi, tau
from random import Random

from PIL import Image, ImageDraw

import undercity as city
from paving import Edge, edges, AREAS, BRIDGES, ART, ANCHOR


class Windows:
    def __init__(self):
        self.deck=Image.open(ART/'paving.png').convert("RGBA")
        self.windows=[]
        self.drawn=set()

    def include(self,loc,x0,y0,x1,y1,h,colors,scale,tower):
        w=x1-x0+1
        if w<4 or h<13:return
        y=min(y0,y1)
        height=abs(y1-y0)+h
        pen=Image.new("RGBA",(w,height))
        room=set()
        window=self.deck.load()
        for u in range(w):
            x=x0+u
            if not 0<=x<self.deck.width:continue
            if u in (w//2,w//2+1):continue
            t=(u+.5)/w
            top=round(y0+(y1-y0)*u/(w-1))
            for v in range(h):
                row=top+v
                if not 0<=row<self.deck.height or (x,row) in self.drawn:continue
                if window[x,row][:3] not in colors:continue
                # A tiny bevel on the reveal and a band of old glass near
                # the sill. The shader needs the room coordinates even
                # where a strand of ivy covers several panes.
                s=(v+.5)/h
                edge=min(u,w-u-1,v,h-v-1)
                tint=235 if edge>1 else (187 if edge==1 else 126)
                if v in (h//3,h//3*2):tint=round(tint*.73)
                pen.putpixel((u,row-y),(round(t*255),round(s*255),tint,255))
                room.add((x,row))
        if len(room)<max(30,w*h*.23):return
        self.drawn.update(room)
        seed=Random(x0*19231+loc*3131+y0*131)
        self.windows.append((pen,(x0-ANCHOR[0],y-ANCHOR[1],loc,round(scale*100),
                                  int(tower),seed.randrange(1,253))))

    def lancet(self,e,middle,at,r,h,dye,lit):
        loc,_=city.local(e)
        colors={city.NIGHT}
        if lit:
            core=city.mix(city.NIGHT,dye,.46)
            for k in range(4):
                c=city.mix(core,city.NIGHT,k*.174)
                colors.add(c)
                if k in (0,2):colors.add(city.col(c,12))
            colors.discard(city.NIGHT)
        inset=r-3
        start=at+r+8
        self.include(loc,*e.point(middle-inset,start),*e.point(middle+inset,start),
                     h-r-12,colors,.51 if lit else .94,False)

    def alcove(self,e,loc,pane,hi,low,lit):
        colors={city.NIGHT}
        if lit:
            dim=city.mix(city.NIGHT,city.COLORS[loc],.37)
            for k in range(4):
                c=city.mix(dim,city.COLORS[loc],.12*sin(k*pi*.39))
                colors.update([c,city.col(c,22)])
            colors.discard(city.NIGHT)
        start=hi+16
        self.include(loc,*pane(.17,start),*pane(.83,start),
                     round(low-start-4),colors,.46 if lit else .81,True)

    def build(self):
        # The same footprint pass, with a discard target for the stone.
        sink=ImageDraw.Draw(Image.new('RGB',(1,1)))
        for room in AREAS:
            if room in BRIDGES:continue
            for spec in edges(room,AREAS):
                e=Edge(room,spec,False)
                if not e.front:continue
                city.gallery(e,sink,[],self)
                city.crown(e,sink,[],self)
        return self.windows


def night_watch():
    """Two tiny shadow plays. A baker and the keeper of a storm lamp."""
    sheet=Image.new("RGBA",(512,64))
    shade=(255,0,0,255)
    lamp=(16,255,0,255)
    for role in range(2):
        for frame in range(16):
            beat=tau*frame/16
            lift=round(abs(sin(beat)))
            z=12-lift
            layer=Image.new("RGBA",(32,32))
            d=ImageDraw.Draw(layer)
            # Ankles trade places while the shoulders carry a load.
            for f in (beat,beat+pi):
                ankle=round(13+4.5*sin(f))
                toe=32-round(max(0.,2*cos(f)))
                d.line([(13,z+11),(15+round(2*sin(f)),z+16),(ankle,toe),(ankle+2,toe)],shade,3)
            d.polygon([(9,z),(15,z-1),(18,z+5),(16,z+10),(18,z+15),
                       (9,z+14),(7,z+15),(10,z+8)],shade)
            d.ellipse((10,z-7,16,z),shade)
            d.point((17,z-3),shade)
            if role==0:
                d.ellipse((9,z-8,17,z-5),shade)
                d.ellipse((11,z-9,15,z-6),shade)
                # The baker carries a loaf at chest height.
                d.ellipse((18,z+1,26,z+6),shade)
                d.line([(12,z+3),(15,z+7),(23,z+6)],shade,3)
                d.line([(10,z+4),(9,z+11),(12,z+17)],shade,2)
            else:
                d.polygon([(8,z-5),(13,z-11),(18,z-6),(20,z-5)],shade)
                d.line([(6,z-5),(20,z-5)],shade,2)
                tail=round(1.7*cos(2*beat+.75))
                d.polygon([(13,z),(6,z+3),(2,z+9+tail),(6,z+6+tail),(10,z+5)],shade)
                d.line([(13,z+1),(17,z+6),(22,z+3)],shade,3)
                x=22+round(sin(beat+.4))
                d.line([(22,z+3),(x,z+6)],shade)
                d.rectangle((x-2,z+6,x+2,z+11),shade)
                d.rectangle((x-1,z+7,x+1,z+10),lamp)
                d.line([(10,z+2),(9-round(sin(beat)*4),z+9)],shade,2)
            sheet.paste(layer,(32*frame,32*role))
    return sheet



def pack(rooms):
    atlas=Image.new("RGBA",(512,1024))
    atlas.paste(night_watch(),(0,0))
    x,y=2,66
    high=0
    frames=[]
    for pane,info in sorted(rooms,key=lambda entry:-entry[0].height):
        w,h=pane.size
        if x+w+2>atlas.width:
            x=2
            y+=high+3
            high=0
        high=max(high,h)
        assert y+h+2<atlas.height
        atlas.paste(pane,(x,y))
        frames.append((x,y,w,h,*info))
        x+=w+3
    return atlas.crop((0,0,512,y+high+2)),frames


if __name__=="__main__":
    panes=Windows()
    atlas,frames=pack(panes.build())
    print(len(frames),Counter(q[6] for q in frames),len(panes.drawn),atlas.size)
    atlas.save(ART/'casements.png',optimize=True)
    (ART/'casements.json').write_text(json.dumps(frames,separators=(',',':'))+'\n')
