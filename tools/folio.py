"""One independently decodable page per facing, across all three swords.

The game loads only the equipped sword's ink, soles, shadow and gallery.
The artist's drawings never pass through an RGB quantizer or block codec.
Run python3 tools/folio.py to build all pages from the three skeletons.
"""
from pathlib import Path
import struct
import json
from math import pi
import os
from concurrent.futures import ProcessPoolExecutor
import numpy as np
from PIL import Image
import zstandard
import hero
from sheets import Sheets
from penumbra import Shade
from catchlight import stitch

WIDTH=1408
NAMES=('starcut','glassreed','stormkeel')
ROOT=Path(__file__).resolve().parents[1]
OUT=ROOT/'art'
FACINGS=16
MOVES=sum(n for state,n in hero.STATES)
PORTRAITS=20
VERSION=2
BOOK="courier.folio"


def shelve(parts,width):
    x=y=1
    high=0
    def rank(item):
        # Expose repeated trim, boot and shadow rows to the compressor
        # without touching the palette or changing a texture lookup.
        index,(image,at)=item
        return -image.height,at[5]//11,index//17,at[4]//12,index
    for _,(part,at) in sorted(enumerate(parts),key=rank):
        if x+part.width+1>width:
            y+=high+2
            x=1
            high=0
        at[0],at[1]=x,y
        x+=part.width+2
        high=max(high,part.height)
    height=y+high+1
    assert height<=4096,(len(parts),height)
    sheet=Image.new("L",(width,height))
    for part,at in parts:
        sheet.paste(Image.frombytes("L",part.size,part.tobytes()),(at[0],at[1]))
    return sheet


def rectangles(atlas,shade=None):
    sheet=shelve(atlas.pieces,WIDTH)
    for left,right in atlas.shared:
        left[:2]=right[:2]
    data=[]
    for i,(meta,parts) in enumerate(atlas.frames):
        if shade:meta+=shade.pieces[i][1]
        data.extend((*meta,len(parts)))
        for part in parts:data.extend(part[:6])
    return sheet,data


def plates(style,heading):
    hero.WEAPON=style
    hero.DENSITY=1
    angle=heading*pi/8.
    feet=Shade()
    glove=[]
    atlas=Sheets("hero.png",pal=hero.pal,strip=21)
    for state,n in hero.STATES:
        for i in range(n):
            t=hero.at_time(state,n,i)
            _,tip,grip,knot,hilt,end=hero.paint(angle,state,t,feet,glove)
            feet.crop()
            anchor=list(map(round,tip+grip+knot+hilt+end))
            atlas.append(stitch(hero.im,hero.pal),hero.ORIGIN,anchor)
    shadow=shelve(feet.pieces,768)
    sheet,data=rectangles(atlas,feet)
    hero.DENSITY=2
    portrait=Sheets("hero.png",pal=hero.pal,strip=32)
    center=hero.xy((0,0))
    for beat in range(PORTRAITS):
        _,tip,grip,knot,*_=hero.paint(angle,'idle',beat/PORTRAITS)
        portrait.append(hero.im,center,[round(x*2) for x in tip+grip+knot])
    close,near=rectangles(portrait)
    hero.DENSITY=1
    return (sheet,shadow,close),data+near,glove


def raw(parts,data):
    sizes=[v for part in parts for v in part.size]
    meta=np.array([*sizes,len(data),*data],dtype='<i4')
    return meta.tobytes()+b''.join(im.tobytes() for im in parts)


def encode(index):
    heading,level=index
    blocks=[]
    hand=None
    for style in range(len(NAMES)):
        parts,data,glove=plates(style,heading)
        blocks.append(raw(parts,data))
        if hand is None:hand=glove
        else:assert hand==glove
    # Compress adjacent sets together so a shared shoulder, foot or fold
    # is stored once. The decoder only retains one of the three drawings.
    merged=b''.join(blocks)
    result=zstandard.ZstdCompressor(level=level,write_checksum=True).compress(merged)
    print(heading,len(merged),len(result),flush=True)
    pack=struct.pack('<5I',len(merged),len(result),*map(len,blocks))
    return pack+result,hand


def read(source,style):
    with open(Path(source)/BOOK,'rb') as f:
        version,slots,rows,keys,portraits=struct.unpack('<5I',f.read(20))
        assert (version,slots,rows,keys,portraits)==(VERSION,len(NAMES),FACINGS,MOVES,PORTRAITS)
        assert 0<=style<slots
        for i in range(rows):
            n,c,*sizes=struct.unpack('<5I',f.read(20))
            assert sum(sizes)==n
            blocks=zstandard.ZstdDecompressor().decompress(f.read(c),max_output_size=n)
            assert len(blocks)==n
            start=sum(sizes[:style])
            content=blocks[start:start+sizes[style]]
            head=np.frombuffer(content,dtype='<i4',count=7).tolist()
            data=np.frombuffer(content,dtype='<i4',offset=28,count=head[-1]).tolist()
            k=28+4*len(data)
            pages=[]
            for j in range(0,6,2):
                size=tuple(head[j:j+2])
                end=k+size[0]*size[1]
                pages.append(Image.frombytes("L",size,content[k:end]))
                k=end
            assert k==len(content)
            yield pages,data
        assert not f.read(1)


def build(output,level=20,workers=3):
    outfile=Path(output)/BOOK
    glove=[]
    blocks=[]
    with ProcessPoolExecutor(max_workers=workers) as pool:
        for data,hand in pool.map(encode,[(i,level) for i in range(FACINGS)]):
            blocks.append(data)
            glove.extend(hand)
    (Path(output)/"glove.json").write_text(json.dumps(glove,separators=(',',':')))
    outfile.write_bytes(struct.pack('<5I',VERSION,len(NAMES),FACINGS,MOVES,PORTRAITS)+b''.join(blocks))
    print(outfile.name,"%.3f MiB"%(outfile.stat().st_size/1048576),flush=True)


if __name__=="__main__":
    build(os.environ.get('FOLIO_OUT',OUT),int(os.environ.get('FOLIO_LEVEL',20)),
          int(os.environ.get('FOLIO_CPU',3)))
