"""Print the field book seals directly from the final jointed creatures.

Use the same relative joint positions as the study poses. The miniature
artist can choose another light, crop and viewing angle for each face.
"""
import json
import os
import struct
import subprocess
from functools import lru_cache
from math import cos,sin,pi
import numpy as np
from PIL import Image
from scipy.ndimage import maximum_filter
import zstandard
from pigment import ART
from cameo import barycentric

# Dominant head, ornaments, azimuth, elevation, framing multiplier.
FRAMES=[
    ([1,2,19,20], 1.243, .281, 1.016),
    ([1,2], 1.868, .05, 1.078),
    ([1,2,3,4], 1.791, .18, 1.116),
    ([1,2,3,10], 1.341, .411, 1.063),
    ([1,2,3,30,31], 1.917, .122, 1.21),
    ([4], 1.046, .146, 1.156),
    ([4], 2.01, .137, 1.092),
    ([2,3,44,45], 1.238, .21, 1.054),
    ([0,1,2,9,10], 2.044, .473, 1.078),
    ([4], 1.233, .086, 1.132)]


@lru_cache(maxsize=3)
def cabinet(stem):
    src=(ART/(stem+'.folio')).read_bytes()
    signature,n,count,pages=struct.unpack_from('<4sIII',src,0)
    assert signature==b'INK3'
    raw=zstandard.ZstdDecompressor().decompress(src[16:],max_output_size=n)
    assert len(raw)==n
    palette=np.frombuffer(raw,'u1',pages*1024).reshape(-1,32,8,4)
    at=pages*1024
    pieces=[]
    for i in range(count):
        v,f,boxes=struct.unpack_from('<3I',raw,at)
        at+=12+28*boxes
        columns=[]
        for d in [3,3,2,2]:
            columns.append(np.frombuffer(raw,'<f4',v*d,at).reshape(v,d))
            at+=4*v*d
        indices=np.frombuffer(raw,'<u4',f,at)
        at+=4*f
        pieces.append(np.concatenate(columns,axis=1)[indices].reshape(-1,3,10))
    assert at==n
    return palette,pieces


def poses():
    # The geometry is already assembled. Only read an offline list of
    # rotations and translations here, never a project save or a screen.
    cmd=[os.environ.get('GODOT','godot'),'--headless','--audio-driver','Dummy','--script','tools/faces.gd']
    output=subprocess.check_output(cmd,cwd=ART.parent,timeout=60,text=True)
    records=[json.loads(line[len("IMPRESSION"):]) for line in output.splitlines() if line.startswith("IMPRESSION")]
    assert len(records)==len(FRAMES)
    return records


def miniature(i,seat):
    stem,index,row,matrices=seat
    poses=np.asarray(matrices).reshape(-1,3,4)
    mesh=cabinet(stem)[1][index]
    keys,yaw,elevation,gain=FRAMES[i]
    mesh=mesh[np.isin(mesh[:,0,6],keys)].astype(float)
    if i==8:mesh=mesh[(mesh[:,0,6]!=0)|(mesh[:,:,0].mean(axis=1)>29.)]
    frame=poses[mesh[:,0,6].astype(int)]
    points=mesh[:,:,:3]@frame[:,:,:3].transpose(0,2,1)+frame[:,None,:,3]
    normal=mesh[:,:,3:6]@np.linalg.inv(frame[:,:,:3])
    # Move the camera relative to the skull. Keep the jaw and
    # every mobile ear on their real hinges in the sample.
    heading=poses[keys[0],:,:3]
    points=points@heading
    normal=normal@heading
    z=np.array([sin(yaw)*cos(elevation),cos(yaw)*cos(elevation),sin(elevation)])
    x=np.array([cos(yaw),-sin(yaw),.0])
    axes=np.stack([x,np.cross(z,x),z],axis=1)
    view=points@axes
    lo=view.min(axis=(0,1))
    hi=view.max(axis=(0,1))
    factor=gain*49./max((hi-lo)[:2])
    offset=np.array([37. if i==8 else 35.,[34.,34.,32.,33.,33.,36.,36.,35.,33.,37.][i],.0])
    view=(view-.5*(lo+hi))*factor+offset
    X,Y,face,bary,depth=barycentric(view,72,72)
    colour=cabinet("steel")[0][row]
    pigment=mesh[face,0,7].astype(int)
    light=(mesh[face,:,8]*bary).sum(axis=1)
    n=(normal[face]*bary[:,:,None]).sum(axis=1)@axes
    n/=np.maximum(.00001,np.linalg.norm(n,axis=1))[:,None]
    n[n[:,2]<.0]*=-1.
    edge=np.clip(1.-n[:,2],.0,1.)
    warm=np.maximum(.0,n@[-.63,-.646,.42])
    moon=np.maximum(.0,n@[.714,-.66,.214])
    light+=.162+.336*warm+.177*moon+.157*edge**2
    flash=n@[-.242,-.466,.842]
    light+=.226*np.exp(-((flash-.943)*17.2)**2)
    light+=.161*np.isin(pigment,[9,10,31])
    light+=.051*np.isin(pigment,[2,3,6,7,24,27])
    tones=np.clip(np.floor(light*8.01),0,7).astype(int)
    ink=colour[pigment,tones,:3].astype(float)
    relief=np.full((72,72),-999.)
    relief[Y,X]=depth
    pen=maximum_filter(relief,size=3)
    ridge=np.maximum(.0,pen[Y,X]-depth)
    soften=np.where(np.isin(pigment,[9,10,31]),.17,.77)
    ink*=1.-np.minimum(soften,np.maximum(.0,(ridge-1.11)/4.21))[:,None]
    ink+=edge[:,None]**3*moon[:,None]*[14.,39.,54.]
    out=np.zeros((72,72,4),dtype='uint8')
    out[pen>-998.]=(9,7,23,255)
    out[Y,X,:3]=np.clip(ink*1.12+.5,.0,255.).astype('uint8')
    out[Y,X,3]=255
    return Image.fromarray(out)


def seals():
    return [miniature(i,actual) for i,actual in enumerate(poses())]
