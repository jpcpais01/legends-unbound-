"""Make one alpha silhouette per motion and heading using the live rigs.

Run after tools/beasts.py and a Godot import. The only intermediate file
is a disposable stream of bone transforms. There is no runtime readback.
"""
from pathlib import Path
from PIL import Image,ImageFilter
from math import floor,ceil
import json
import os
import subprocess
import tempfile
import sys
from atelier import ART
REDUCTION=3


def raster(form,alpha):
    size=640
    work=Image.new("L",(size,size))
    half=size//2
    for i in range(0,len(form),10):
        x,y,w,h,a,b,c,d,e,f=form[i:i+10]
        det=a*e-b*d
        if abs(det)<.00001:continue
        # Compose directly into a clipped high-resolution shadow. A minuscule
        # filter footprint is enough to close the seams between feather tips.
        u,v,w,h=map(int,(x,y,w,h))
        x0=floor(c+min(0,w*a)+min(0,h*b))
        y0=floor(f+min(0,w*d)+min(0,h*e))
        x1=ceil(c+max(0,w*a)+max(0,h*b))
        y1=ceil(f+max(0,w*d)+max(0,h*e))
        assert -half<x0 and x1<half and -half<y0 and y1<half
        p=x0-c
        q=y0-f
        inv=(e/det,-b/det,(p*e-q*b)/det,-d/det,a/det,(a*q-d*p)/det)
        part=alpha.crop((u,v,u+w,v+h))
        im=part.transform((x1-x0,y1-y0),Image.Transform.AFFINE,inv,Image.Resampling.NEAREST)
        work.paste(255,(half+x0,half+y0,half+x1,half+y1),im)
    box=work.getbbox()
    assert box
    x,y,r,b=box
    x=(x//REDUCTION-2)*REDUCTION
    y=(y//REDUCTION-2)*REDUCTION
    r=(r//REDUCTION+3)*REDUCTION
    b=(b//REDUCTION+3)*REDUCTION
    frag=work.crop((x,y,r,b)).resize(((r-x)//REDUCTION,(b-y)//REDUCTION),Image.Resampling.BOX)
    frag=frag.filter(ImageFilter.GaussianBlur(.54))
    return frag,[0,0,frag.width,frag.height,x-half,y-half]


def build(n):
    alpha=Image.open(ART/'beasts.png').getchannel("A")
    with tempfile.TemporaryDirectory() as folder:
        stream=Path(folder)/"joints"
        subprocess.run(["godot","--headless","--audio-driver","Dummy","-s","tools/casts.gd","--",str(stream),str(n)],
                       cwd=ART.parent,env={**os.environ,'STARFALL_PAINT':'1','XDG_DATA_HOME':folder},check=True,timeout=60)
        with stream.open() as f:
            info=json.loads(next(f))
            count=info["steps"]
            frames=[raster(json.loads(line),alpha) for line in f]
    assert len(frames)==n*16*sum(count)+len(info["extras"])*16*len(info["marks"])
    # The origins are in full-sized pixels, the runs in small samples.
    atlas_width=4088
    x=y=2
    high=0
    order=sorted(frames,key=lambda pair:(-pair[0].height,-pair[0].width))
    for im,pos in order:
        if x+im.width+2>atlas_width:
            x=2
            y+=high+2
            high=0
        pos[:2]=[x,y]
        x+=im.width+2
        high=max(high,im.height)
    assert y+high+2<=4096,y+high+2
    atlas=Image.new("L",(atlas_width,y+high+2))
    for im,pos in frames:atlas.paste(im,tuple(pos[:2]))
    atlas.save(ART/'casts.png',compress_level=7)
    info.update(ratio=REDUCTION,regions=[pair[1] for pair in frames],forms=n)
    (ART/'casts.json').write_text(json.dumps(info,separators=(',',':')))
    print("Baked",len(frames),"shadows",atlas.size,"%.1f MiB"%(atlas.width*atlas.height/1048576))


if __name__=="__main__":
    build(int(sys.argv[1]) if len(sys.argv)>1 else 9)
