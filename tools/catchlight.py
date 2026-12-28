"""Light on the moving cast of Starfall.

The player sheet stores which way each little fold of cloth faces in spare
palette entries. This costs no extra samples at runtime. Direction is taken
from complete drawings, before they are trimmed, cut up and shared.

The moving figures supply their surface normals directly. The
lighting field itself stores the signed contribution of the windows, lanterns
and flowers along each axis. A violet lamp and an opposing orange one can
pick out different sides of a character standing between them.
"""
from pathlib import Path
import numpy as np
from PIL import Image
from scipy.ndimage import gaussian_filter

ART=Path(__file__).resolve().parents[1]/'art'

# 38 base shades + 8 views of 27 shades. Skip the self-lit gems and sword
# core, specular whites and deep internal contour.
BEVEL=(2,3,4,5,6,7,8,9,10,11,12,13,15,16,17,19,20,21,22,23,24,31,32,34,35,36,37)
STITCHES=np.array(list(range(38))+list(BEVEL)*8,dtype=np.uint8)
PEN=np.full((9,38),-1,dtype=np.int16)
PEN[0]=np.arange(38)
for k in range(1,9):
    PEN[k,list(BEVEL)]=np.arange(38+(k-1)*len(BEVEL),38+k*len(BEVEL))
PEN=np.where(PEN<0,PEN[0],PEN).astype(np.uint8)


def fold(s):
    """Shape the outer lip first and only lightly chase the smaller details."""
    phi=gaussian_filter(s,1.32,mode="constant",radius=3)
    y,x=np.gradient(phi)
    return -x,-y


def stitch(image,ink):
    # Allow for an empty margin even on frames with a near-vertical blade.
    assert image.mode=="P"
    x,y,r,b=image.getbbox()
    src=np.pad(np.asarray(image.crop((x,y,r,b))),4)
    colors=np.asarray(ink,np.float32)
    light=np.max(colors[:,:3],axis=1)/255.
    stone=(src>0).astype(np.float32)+light[src]*.91
    a,c=fold(stone)
    high=np.maximum(abs(a),abs(c))
    threshold=np.maximum(.073,high*.421)
    dx=np.sign(a).astype('b')*(abs(a)>threshold)
    dy=np.sign(c).astype('b')*(abs(c)>threshold)
    k=dx+3*dy+4
    k=np.where(k==4,0,k+(k<4))
    marked=PEN[k,src][4:-4,4:-4]
    patch=Image.frombytes('P',(r-x,b-y),marked.tobytes())
    result=Image.new("P",image.size)
    result.paste(patch,(x,y))
    return result


def radiance(write=True):
    import plan,dressing
    scale=16
    w,h=plan.W//scale,plan.H//scale
    field=np.zeros((h,w,2,3),np.float32)
    u,v=np.meshgrid((np.arange(w)+.5)*scale-plan.ANCHOR[0],
                    (np.arange(h)+.5)*scale-plan.ANCHOR[1])
    lamps=0
    for _,x,y,k,f,flip in dressing.layout():
        for sx,sy,tint,r,weight in dressing.LIGHTS.get(k,[]):
            reach=r*f*1.72+54.
            # Halfway from the light toward its pool on the pavement.
            # High lanterns reach down, except on the far side of the room.
            rx=x+sx*f*(-1 if flip else 1)-u
            ry=y+sy*f*.82-v
            y0=y-dressing.BASES.get(k,(0,0,20))[2]*f-59
            inside=np.square(rx/reach)+np.square((y0-v)/(reach*.83))
            fall=np.square(np.maximum(0.,1.-inside))
            attenuation=weight*fall/np.sqrt(1730.+rx*rx+ry*ry)
            col=np.array(list(bytes.fromhex(tint)),np.float32)/255.
            field[:,:,0]+=np.expand_dims(rx*attenuation,-1)*col
            field[:,:,1]+=np.expand_dims(ry*attenuation,-1)*col
            lamps+=1
    packed=np.uint8(np.rint(128+126*np.tanh(field*1.19)))
    data=np.concatenate((packed[:,:,0],packed[:,:,1]),axis=1)
    output=Image.fromarray(data)
    if write:output.save(ART/'incidence.png',optimize=True)
    print(lamps,"lights at",data.shape)
    return output


if __name__=="__main__":
    radiance()
