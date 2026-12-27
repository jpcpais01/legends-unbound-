"""Pack the painted islands without allocating all the empty sky on a phone."""
import json
from pathlib import Path
import numpy as np
from PIL import Image

ART = Path(__file__).resolve().parents[1]/'art'
WIDTH = 3840
ROW = 64
CELL = 8


def courses(image):
    # Include every nonzero byte, even transparent RGB along an eave.
    w,h=image.size
    assert image.mode=='RGBA' and w%CELL==h%ROW==0
    used=np.asarray(image).reshape(h//ROW,ROW,w//CELL,CELL,4).max(axis=(1,3,4))
    for y,row in enumerate(used):
        x=np.flatnonzero(row)
        if not len(x):continue
        # A few air pixels between neighbouring stones cost less than
        # two more triangles. Split only where an actual gap opens.
        for group in np.split(x,np.where(np.diff(x)>4)[0]+1):
            start=int(group[0]*CELL)
            yield start,y*ROW,int((group[-1]+1)*CELL-start),ROW


def fold(image):
    ends=[]
    blocks=[]
    for x,y,w,h in sorted(courses(image),key=lambda entry:-entry[2]):
        assert w+2<=WIDTH
        row=next((k for k,end in enumerate(ends) if end+w+2<=WIDTH),len(ends))
        if row==len(ends):ends.append(0)
        blocks.append([x,y,w,h,ends[row]+1,row*(ROW+2)+1])
        ends[row]+=w+2
    atlas=Image.new('RGBA',(max(ends),len(ends)*(ROW+2)))
    assert max(atlas.size)<=4096
    for x,y,w,h,u,v in blocks:
        # Store the actual adjacent stones in a one-pixel apron. A
        # fractional edge may be owned by either triangle on mobile.
        atlas.paste(image.crop((x-1,y-1,x+w+1,y+h+1)),(u-1,v-1))
    return atlas,dict(size=list(image.size),blocks=blocks)


def publish(image):
    sheet,layout=fold(image)
    sheet.save(ART/'deck.png',compress_level=4)
    (ART/'deck.json').write_text(json.dumps(layout,separators=(',',':'))+'\n')


if __name__=='__main__':
    publish(Image.open(ART/'paving.png'))
