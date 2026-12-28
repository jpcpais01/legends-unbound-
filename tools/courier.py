"""Bind the 3D terrace performances and their long trailing silks.

The phone can show the moving cover while the live geometry is still
being loaded. The same models, shoulder hinges and hilt coordinates are
used in both. Each equipped outfit needs one page of cloth and one of
steel, independent of how many other combinations the player owns.
"""
from math import sin,cos,tau
from pathlib import Path
from random import Random
import json
import zstandard as zstd
from vestments import LOOMS, RIBBONS, flight
from PIL import Image,ImageDraw
import numpy as np
from tableau import COAT, ARM, sitting

ART=Path(__file__).resolve().parents[1]/'art'
FRAMES=180
TILE=8
ACROSS=256
LEAD=96
SPAN=28


def embroider(draw,slot):
    """Continue the recovered bolt's story across the long windward end."""
    def stitch(points,c,w=1):
        draw.line(points,fill='#'+c,width=w,joint='curve')
    def glint(x,y):
        stitch([(x-2,y),(x+2,y)],'ffebae')
        stitch([(x,y-3),(x,y+3)],'fff1bc')
        draw.point((x,y),'#ffffff')
    if slot==5:flight(draw,True)
    if slot==1:
        for thread in [0,5,11]:
            stitch([(x,30+thread+9*sin(.057*x+.4)) for x in range(75,324)],'74d3aa')
        for x,y in [(86,36),(159,25),(262,32)]:
            p=[(x-18,y),(x-10,y-5),(x,y-4),(x+6,y-2),(x+14,y-6),
               (x+11,y),(x+16,y+5),(x+5,y+2),(x-8,y+5)]
            draw.polygon(p,'#e19145','#703247')
            stitch([(x-15,y),(x-10,y-3),(x-4,y-2),(x,y+1),(x+6,y)],'ffefac',2)
            draw.point((x-11,y),'#502545')
            glint(x-24,y-6)
    if slot==2:
        rng=Random(1704)
        for j in [-1,1]:
            p=[(x,round(31+j*(4+cos((x-81)*.062)*8)+rng.uniform(-5,5))) for x in range(39,350,13)]
            stitch(p,'445dba',5)
            stitch(p,'8ae4fa',2)
            stitch(p,'c1fbff')
            for x,y in p[1::6]:glint(x,y)
    if slot==3:
        stitch([(x,31+cos((x-93)*.054)*10) for x in range(41,333)],'f8ad5a')
        for x,y in [(88,37),(162,22),(219,38)]:
            for j in (-1,1):
                draw.polygon([(x,y),(x+j*17,y-11),(x+j*14,y-1),(x+j*7,y+1),
                              (x+j*10,y+6),(x+j*3,y+9)],'#ff9d39','#ae3531')
                stitch([(x+j,y+1),(x+j*8,y-2),(x+j*12,y-7)],'ffe988',2)
                stitch([(x+2*j,y+2),(x+7*j,y+6)],'ffbf6a')
                draw.point((x+10*j,y-2),'#fcc771')
            glint(x,y)
    if slot==4:
        stitch([(22,31),(334,31)],'ffe595')
        for x in range(30,320,16):
            for j in (-1,1):
                stitch([(x,31),(x+9,31+j*9),(x+26,31+j*16)],'ff9d6c',4)
                stitch([(x,31),(x+9,31+j*9),(x+26,31+j*16)],'ffd894')
        for x in range(74,325,72):
            draw.polygon([(x-14,31),(x,19),(x+14,31),(x,43)],'#832c58','#ffeca2')
            draw.polygon([(x-8,31),(x,22),(x+8,31),(x,40)],'#ac4272','#c17164')
            glint(x,31)



def train(slot):
    # A silk selvage full of the night sky, cut to a trailing fork.
    r=Random(1703)
    h,w=62,388
    y,x=np.mgrid[:h,:w].astype('f')
    u=x/(w-1)
    v=2.*y/(h-1)-1.
    end=(1.-u)*w
    wave=(v+.22*np.cos(u*11+4*v))
    k=.54+.5*np.cos(wave*5+u*7)
    ridge=np.exp(-((v+.04+.16*np.cos(u*6))/.48)**2)
    gradient=np.array([list(bytes.fromhex(c)) for c in ['b6ffff','06c3ff','3d56bb','312787','69267b','291748']])
    if slot:
        gradient=np.array([list(bytes.fromhex(c)) for c in RIBBONS[slot-1]])
        stops=[0.,.07,.21,.38,.55,.8,1.]
    else:stops=[0.,.12,.33,.54,.79,1.]
    colors=np.stack([np.interp(u,stops,k) for k in gradient.T],axis=-1)
    flare=np.exp(-((u-.16)/.18)**2)*(.51+.49*k)
    ink=colors*(.41+.38*k+.43*ridge)[...,None]+(flare[...,None])*[15,46,87]
    neb=.33+.39*np.sin(u*19+v*5)*np.cos(u*28-v*6)
    ink+=(neb*ridge*u)[...,None]*[65,12,109]
    selvedge=(abs(v)>.91)|(abs(abs(v)-.77)<.024)
    edge=(u>.245)&selvedge
    ink[edge]=np.array([153.,83.,187.])*(.6+.61*k[edge,None])
    if slot:
        ink[edge]=gradient[1]*(.42+.47*k[edge,None])
        if slot in (3,4):ink[...,2]*=.84
        if slot==5:
            tone=(np.clip(1.-abs(u-.257)*8.,.0,1.)*.58*(~edge))[...,None]
            ink=ink*(1.-tone)+tone*np.array([3.,90.,87.])
    ink[abs(v)>.967]=[20,8,46]
    alpha=np.where(end>34*np.exp(-(v*.97-.18)**2/.25),255,0)
    tex=Image.fromarray(np.uint8(np.dstack([ink,alpha]).clip(0,255)))
    draw=ImageDraw.Draw(tex)
    for i in range(302):
        px=r.randrange(8,w-15)
        py=r.randrange(5,h-5)
        if alpha[py,px]==0:continue
        color=r.choice(['#f394ff','#92eaff','#ffd7a3','#ffffff','#b789fe'])
        draw.point((px,py),color)
        if i%23==1:
            draw.line((px,py-2,px,py+2),color)
            draw.line((px-1,py,px+1,py),'#ffffff')
    if slot:embroider(draw,slot)
    return tex


class Plates:
    """The first 96 rows hold two frame maps side by side per row.
    The rest is an exact dictionary of eight-pixel squares. One sample
    fetches the square and one fetches its colour. No phone-side unpack
    and no need to reissue hundreds of triangles every frame.
    """
    def __init__(self,box):
        self.box=box
        self.tiles={bytes(TILE*TILE*2):0}
        self.layout=np.zeros((LEAD,ACROSS*TILE),dtype='<u2')
        self.frames=0

    @staticmethod
    def encode(figure):
        rgba=np.asarray(figure)
        # 32 discrete levels per channel plus one special outline.
        rgb=rgba[:,:,:3]
        small=np.rint(rgb*(31./255.)).astype('<u2')
        ink=(rgb==[9,7,26]).all(axis=-1)
        assert np.all(ink|(np.rint(small*(255./31.))==rgb).all(axis=-1))
        assert not np.any((rgba[:,:,3]>0)&(rgba[:,:,3]<255))
        word=(small[:,:,0]<<10)|(small[:,:,1]<<5)|small[:,:,2]|32768
        return np.where(rgba[:,:,3],np.where(ink,1,word),0).astype('<u2')

    def print_frame(self,figure):
        w,h=figure.size
        assert (w,h)==(self.box[2]-self.box[0],self.box[3]-self.box[1])
        a=np.pad(self.encode(figure),((0,-h%TILE),(0,-w%TILE)))
        pieces=a.reshape(a.shape[0]//TILE,TILE,-1,TILE).transpose(0,2,1,3)
        idx=self.frames
        off=(idx%2)*1024
        assert pieces.shape[1]<=SPAN and pieces.shape[0]*SPAN<=1024
        for v,u in np.argwhere(pieces.any(axis=(2,3))):
            i=self.tiles.setdefault(pieces[v,u].tobytes(),len(self.tiles))
            self.layout[idx//2,off+v*SPAN+u]=i
        self.frames+=1

    def seal(self):
        assert self.frames==FRAMES and FRAMES<=LEAD*2
        high=(len(self.tiles)+ACROSS-1)//ACROSS
        assert LEAD+high*TILE<=2048
        sheet=np.zeros((high*ACROSS,TILE,TILE),dtype='<u2')
        sheet[:len(self.tiles)]=np.frombuffer(b"".join(self.tiles),'<u2').reshape(-1,TILE,TILE)
        out=sheet.reshape(high,ACROSS,TILE,TILE).transpose(0,2,1,3)
        return np.vstack((self.layout,out.reshape(high*TILE,ACROSS*TILE)))


def main(output=ART):
    # Keep one selected outfit and blade resident. Each part can be
    # read independently. The cover never loads the field's animations.
    arms=[Plates(ARM) for _ in range(3)]
    cloaks=[Plates(COAT) for _ in range(len(LOOMS)+1)]
    threads=[train(i) for i in range(len(cloaks))]
    frames=[]
    for j in range(FRAMES):
        dressed,weapons,marks=sitting(tau*j/FRAMES)
        frames.append(marks)
        for book,page in zip(cloaks,dressed):book.print_frame(page)
        for book,page in zip(arms,weapons):book.print_frame(page)
    book=dict(poses=frames,body=COAT,grip=ARM,tile=TILE,period=3.)
    enc=zstd.ZstdCompressor(level=16)
    with (output/'terrace.folio').open('wb') as f:
        for name,group in [('coats',cloaks),('hilts',arms),('trains',threads)]:
            book[name]=[]
            for page in group:
                if isinstance(page,Plates):
                    page=page.seal()
                    size=page.shape[::-1]
                else:size=page.size
                buf=enc.compress(page.tobytes())
                book[name].append([f.tell(),len(buf),*size])
                f.write(buf)
    (output/'watch.json').write_text(json.dumps(book,separators=(',',':'))+'\n')


if __name__=="__main__":main()
