"""Compile the three independent, camera-free animation tracks.

Matrices are three affine rows per joint. The tip, grip, silk pin, cowl,
open hand and two soles are in the same model space. Project the sixteen
usual headings once here as a fast path for deterministic sword contacts.
No texture pages, mirrored headings or display resolution are baked in.
"""
from pathlib import Path
import struct
from math import atan2, cos, sin, tau
import os
from concurrent.futures import ProcessPoolExecutor
import numpy as np
import zstandard
import motion
from clearance import finish
from jointwork import HOOD, JOINTS

NAMES=('starcut','glassreed','stormkeel')
ROOT=Path(__file__).resolve().parents[1]
OUT=ROOT/'art'
FACINGS=16
MOVES=sum(n for state,n in motion.STATES)
MARKS=7
VERSION=3
BOOK='courier.folio'
SPEC=(VERSION,len(NAMES),FACINGS,MOVES,JOINTS,MARKS)


def anchors(rig):
    return [rig.point,rig.grip,rig.knot,rig.joints[HOOD,:,3],
            rig.left,rig.soles[1],rig.soles[-1]]


def project(pins,angle):
    a=atan2(sin(angle)/.695,cos(angle))
    c,s=cos(a),sin(a)
    f,r,h=np.moveaxis(np.asarray(pins,dtype=np.float64),-1,0)
    x=f*c-r*s
    y=(f*s+r*c)*.695
    def mark(i):return x[...,i],y[...,i]-h[...,i]
    def ground(i):return x[...,i],y[...,i]
    def boot(i):return *ground(i),h[...,i]
    frame=np.stack([*mark(0),*mark(1),*mark(2),*ground(1),*ground(0),
                    *mark(3),*mark(4),h[...,2],h[...,4],*boot(5),*boot(6)],axis=-1)
    return np.copysign(np.floor(abs(frame)+.5),frame).astype('<i4')


def solve(slot):
    rigs=finish(slot)
    matrices=[rig.joints for rig in rigs]
    pins=[anchors(rig) for rig in rigs]
    marks=np.array(pins,dtype='<f4')
    return (np.array(matrices,dtype='<f4'),marks,
            np.stack([project(marks,i*tau/FACINGS) for i in range(FACINGS)]))


def palms(frames):
    start=0
    for state,count in motion.STATES:
        if state=='kindle':
            return frames[:,start:start+count,[12,13,15]].reshape(-1,3).tolist()
        start+=count
    raise AssertionError("Missing greeting")


def encode(task):
    slot,level=task
    body,pins,frames=solve(slot)
    stream=body.tobytes()+pins.tobytes()+frames.tobytes()
    packed=zstandard.ZstdCompressor(level=level,write_checksum=True).compress(stream)
    print(NAMES[slot],len(stream),len(packed),flush=True)
    return struct.pack('<2I',len(stream),len(packed))+packed,palms(frames)


def read(source,style):
    with open(Path(source)/BOOK,'rb') as f:
        assert struct.unpack('<6I',f.read(24))==SPEC
        assert 0<=style<len(NAMES)
        for i in range(len(NAMES)):
            n,c=struct.unpack('<2I',f.read(8))
            if i!=style:
                f.seek(c,1)
                continue
            block=zstandard.ZstdDecompressor().decompress(f.read(c),max_output_size=n)
            assert len(block)==n
        assert f.tell()==f.seek(0,2)
    a=48*MOVES*JOINTS
    b=a+12*MOVES*MARKS
    body=np.frombuffer(block[:a],dtype='<f4').reshape(MOVES,JOINTS,3,4)
    pins=np.frombuffer(block[a:b],dtype='<f4').reshape(MOVES,MARKS,3)
    keys=np.frombuffer(block[b:],dtype='<i4').reshape(FACINGS,MOVES,22)
    return body,pins,keys


def build(output,level=18,workers=3):
    outfile=Path(output)/BOOK
    glove=None
    with ProcessPoolExecutor(max_workers=workers) as pool:
        blocks=[]
        for data,hand in pool.map(encode,[(i,level) for i in range(len(NAMES))]):
            blocks.append(data)
            if glove is None:glove=hand
            else:assert hand==glove
    outfile.write_bytes(struct.pack('<6I',*SPEC)+b''.join(blocks))
    print(outfile.name,"%.3f MiB"%(outfile.stat().st_size/1048576),flush=True)


if __name__=="__main__":
    build(os.environ.get('FOLIO_OUT',OUT),int(os.environ.get('FOLIO_LEVEL',18)),
          int(os.environ.get('FOLIO_CPU',3)))
