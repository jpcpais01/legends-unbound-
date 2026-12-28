"""Indexed sculpture for the Courier and the armory.

Distances are in the same units as the motion rig. Each vertex belongs to
one articulated piece. The tool writes positions, normals, bone and paint,
never a camera-facing drawing. Nothing here runs on the phone.
"""
from pathlib import Path
from math import cos, sin, tau
import struct
import numpy as np
import zstandard
from PIL import Image
import vestments
from hero import colors


# Each enamel has a shadow, a diffuse midtone, a narrow arc of reflected
# light and a polished lip. Small accents borrow the wearer's actual dyes.
(INK, UNDER, KID, BRONZE, GILT, DAMASK, PLATE, LINING,
 VELVET, GLASS, GEM, FROST, IRON, VIOLET, AZURE, SKY,
 TIDE, OPAL, WIND, SEA, NIGHT, COPPER, MOON, BLUE,
 QUILL, DUSK, RED, LACE, PEARL, SALT, FLAME, LIGHT) = range(32)

# References into the six looms, then fixed colours for each blade.
RAMPS = [
    (0,0,0,0,0,1,1,1), (0,1,1,2,2,3,4,5),
    (0,8,8,9,9,10,11,12), (8,8,9,10,10,11,12,13),
    (8,9,10,11,12,12,13,17), (8,30,30,31,31,32,12,13),
    (1,2,3,4,5,6,7,16), (0,33,34,35,36,5,6,7),
    (1,18,19,20,21,22,23,24), (1,29,25,26,26,27,28,17),
    (29,25,26,27,28,17,17,17), (14,14,15,16,16,17,17,17),
    # Starcut, midnight glass with a heart of starlight
    '09091b 18173a 292251 443c78 7375a8 a3b7dc d1eaff f7fdff',
    '0d1029 221f58 443192 6542be 9163e8 c495ff e8d0ff fff3ff',
    '0d1342 172964 314992 416eca 4eaeff 77e5ff c6ffff fcfffb',
    '1a3973 2661ac 2ca9ef 42deff 77ffff b3ffff efffff fffff5',
    # Glassreed, green-blued steel and mother of pearl
    '0d1426 14394a 1b576c 21848b 2abcb1 76eddb b3fff1 f3fff7',
    '111430 26345b 2b6279 6594a0 92cbcc b3efe7 e7fff0 fffff5',
    '19476b 19719b 26a3bb 2addd7 70ffdc b3fff0 eefff7 fffff0',
    # Stormkeel, dark steel, bronze and ice
    '090c1c 10182d 16274b 1c4066 265a86 4786b6 89c1dd dcfff5',
    '050517 090c20 11152f 191f42 303960 635686 7794b8 b5ecfb',
    '1b101f 452038 803942 b75e45 e7964e fbc56e ffe38c fffbcd',
    '0f1329 23274a 36436b 51688f 728fb9 98c7e9 b4f2ff fdfff7',
    '071447 102972 1349a3 1869d8 248bff 44cfff 7bffff f0ffff',
    (1,3,5,6,19,21,22,23), (0,1,33,34,35,36,6,7),
    (8,9,30,30,31,32,12,13), (1,14,15,16,6,7,23,24),
    (1,14,15,15,16,16,17,17), (19,20,21,22,23,23,24,17),
    (8,9,10,11,12,13,13,17), (25,26,27,28,28,17,17,17)
]


def palette():
    raw = bytearray()
    for slot, cloth in enumerate([colors] + [ink.split() for ink in vestments.LOOMS+[vestments.UNSENT]]):
        for ramp in RAMPS:
            if isinstance(ramp,str):
                row = ramp.split()
                if slot == 6:
                    # An Unsent echoes the exact profile with the stamp's red ink.
                    row = [cloth[k] for k in (0,29,25,26,26,27,28,17)]
            else:
                row = [cloth[k] for k in ramp]
            assert len(row) == 8
            for hex_color in row:
                raw.extend(bytes.fromhex(hex_color+'ff'))
    assert len(raw) == 7*256*4
    return bytes(raw)


def unit(v):
    v = np.asarray(v,dtype=float)
    return v / max(1.e-10,float(np.linalg.norm(v)))


def along(a,b):
    v = unit(np.subtract(b,a))
    y = unit(np.cross((0,0,1) if abs(v[2]) < .899 else (1,0,0),v))
    return y, np.cross(v,y)


def sample(path,steps):
    """Sample a Bezier in model space. Rich curves cost no extra bones."""
    points = np.array(path,float)
    out = []
    for t in np.linspace(0,1,steps+1):
        p = points
        while len(p)>1:
            p = (1-t)*p[:-1] + t*p[1:]
        out.append(p[0])
    return np.array(out)


def ellipse(center,y,z,n=12,phase=0.):
    a = phase + np.arange(n)*tau/n
    return np.array(center)+np.cos(a[:,None])*y+np.sin(a[:,None])*z


def rings(path,radii,depths=None,n=10,normal=(0,0,1),phase=0):
    """Parallel hoops around a spine. Useful for leather and gold wire."""
    if np.isscalar(radii):radii=[radii]*len(path)
    if depths is None:depths=radii
    if np.isscalar(depths):depths=[depths]*len(path)
    path = np.asarray(path)
    assert len(radii)==len(depths)==len(path)
    result=[]
    prev=None
    for i,(p,r,w) in enumerate(zip(path,radii,depths)):
        d=unit(path[min(i+1,len(path)-1)]-path[max(0,i-1)])
        if prev is None:
            v=np.cross(normal,d)
            if np.linalg.norm(v)<.001:v=along(p,p+d)[0]
        else:
            v=prev-d*np.dot(d,prev)
        v=unit(v)
        result.append(ellipse(p,v*r,np.cross(d,v)*w,n,phase))
        prev=v
    return np.array(result)


def chase(vertices,indices):
    """Darken recesses by the solid angles of nearby faces on each part.

    The smaller hemisphere is the outside of a two-sided piece. Baking
    this term into the enamel, in local space, leaves the shadow under
    each plate fixed to its rim as it turns. No screen noise or runtime
    ambient occlusion texture, and an arm never bakes onto the chest.
    """
    points=vertices[:,:3]
    normal=vertices[:,3:6]
    joints=vertices[:,6]
    facets=indices.reshape(-1,3)
    # Distant ornaments should not shade a larger component.
    shade=np.zeros(len(vertices))
    for bone in np.unique(joints):
        on_bone=np.nonzero(joints==bone)[0]
        tri=points[facets[joints[facets[:,0]]==bone]]
        mid=tri.mean(axis=1)
        axes=np.cross(tri[:,1]-tri[:,0],tri[:,2]-tri[:,0])
        lengths=np.linalg.norm(axes,axis=1)
        axes/=np.maximum(1.e-7,lengths[:,None])
        area=lengths/tau
        for start in range(0,len(on_bone),128):
            ids=on_bone[start:start+128]
            co=points[ids]
            # Reject most of the other end of a long blade or cloak.
            use=((mid>co.min(axis=0)-17.) & (mid<co.max(axis=0)+17.)).all(axis=1)
            rays=mid[use][None,:,:]-co[:,None,:]
            d2=np.einsum("ijk,ijk->ij",rays,rays)+.081
            nd=np.einsum("ijk,ik->ij",rays,normal[ids])
            inclination=np.abs(np.einsum("ijk,jk->ij",rays,axes[use]))
            # Projected disk, soft falloff of about one cuff width.
            projected=area[use][None,:]*inclination
            flux=projected/(d2*(d2+area[use][None,:]))/(1.+d2/39.)
            bright=np.sum(flux*np.maximum(.0, nd-.13),axis=1)
            dim=np.sum(flux*np.maximum(.0,-nd-.13),axis=1)
            shade[ids]=np.minimum(bright,dim)
    # Glazing, lettering and veins of light retain their own emission.
    emissive=np.isin(vertices[:,7],[GEM,FROST,LIGHT,SKY,BLUE,WIND])
    correction=.234*(1.-np.exp(-.966*shade))
    vertices[:,8]-=np.round(correction*np.where(emissive,.24,1.),5)


class Model:
    def __init__(self):
        self.splits={}
        self.bone=0
        self.layer=0
        self.triangles=[]

    def tri(self,k,a,b,c,light=.0,normals=None):
        p=np.array((a,b,c),dtype=float)
        if normals is None:
            normal=unit(np.cross(p[1]-p[0],p[2]-p[0]))
            if np.dot(normal,normal)<.5:return
            normals=np.tile(normal,(3,1))
        v=np.empty((3,10),dtype=float)
        v[:,:3]=p
        v[:,3:6]=normals
        v[:,6:]=[self.bone,k,light,self.layer]
        self.triangles.append(v)

    def quad(self,k,a,b,c,d,light=.0):
        self.tri(k,a,b,c,light)
        self.tri(k,a,c,d,light)

    def fan(self,k,points,light=.0,center=None):
        if center is None:center=np.mean(points,axis=0)
        for a,b in zip(points,np.roll(points,-1,axis=0)):
            self.tri(k,a,b,center,light)

    def shell(self,k,wire,light=.0,closed=True,caps=False,smooth=True):
        """Loft sections. Smooth normals only around the ring, along it a
        bevel must meet its neighbour in a deliberate crease.
        """
        wire=np.asarray(wire,float)
        if closed:wire=np.concatenate([wire,wire[:,:1]],axis=1)
        if caps:
            self.fan(k if np.isscalar(k) else k[0],wire[0,:-1][::-1],light)
            self.fan(k if np.isscalar(k) else k[-1],wire[-1,:-1],light)
        du=wire[1:,:-1]-wire[:-1,:-1]+wire[1:,1:]-wire[:-1,1:]
        dv=wire[1:,1:]-wire[1:,:-1]+wire[:-1,1:]-wire[:-1,:-1]
        normals=np.cross(dv,du)
        normals /= np.maximum(1.e-10,np.linalg.norm(normals,axis=-1,keepdims=True))
        if smooth:
            prior=np.roll(normals,1,axis=1)
            if not closed:prior[:,0]=normals[:,0]
            m=normals+prior
            m/=np.maximum(1.e-10,np.linalg.norm(m,axis=-1,keepdims=True))
            n=np.roll(m,-1,axis=1)
            if not closed:n[:,-1]=normals[:,-1]
        else:m=n=normals
        for i,(a,b) in enumerate(zip(wire,wire[1:])):
            paint=k if np.isscalar(k) else k[i]
            for j in range(len(a)-1):
                left,right=m[i,j],n[i,j]
                self.tri(paint,a[j],a[j+1],b[j],light,(left,right,left))
                self.tri(paint,b[j],a[j+1],b[j+1],light,(left,right,right))

    def lathe(self,k,profiles,n=12,light=.0,smooth=True,phase=.0):
        # Ring positions along the hilt measured from the index knuckle.
        wire=[ellipse((x,0,0),(0,r[0],0),(0,0,r[-1]),n,phase) for x,*r in profiles]
        self.shell(k,wire,light,caps=True,smooth=smooth)

    def tube(self,k,path,radius,depth=None,n=7,light=.0,normal=(0,0,1),smooth=True,caps=True):
        self.shell(k,rings(path,radius,depth,n,normal),light,caps=caps,smooth=smooth)

    def oval(self,k,center,radii,light=.0,n=12,sides=6,axes=None,smooth=True):
        p=np.array(center)
        r=np.asarray(radii)
        rotation=np.eye(3) if axes is None else np.asarray(axes)
        a=np.arange(n)*tau/n
        t=np.linspace(-tau*.25+.0001,tau*.25-.0001,sides+1)[:,None]
        sphere=np.stack((np.cos(t)*np.cos(a),np.cos(t)*np.sin(a),
                         np.sin(t)*np.ones_like(a)),-1)
        rings=p+(sphere*r)@rotation
        if not smooth:
            self.shell(k,rings,light=light,smooth=False)
            return
        normals=(sphere/r)@rotation
        normals/=np.linalg.norm(normals,axis=-1,keepdims=True)
        for i in range(sides):
            for j in range(n):
                b=(j+1)%n
                for indices in (((i,j),(i,b),(i+1,j)),((i+1,j),(i,b),(i+1,b))):
                    points=[rings[x] for x in indices]
                    self.tri(k,*points,light=light,normals=[normals[x] for x in indices])

    def binary(self):
        # Weld identical corners. UV and paint discontinuities deliberately
        # keep separate normals, so fine seams survive on mobile GPUs.
        source=np.concatenate(self.triangles)
        assert np.isfinite(source).all()
        # Shared upper slots in repousse.gdshader. The compact format
        # never assigns an ink to a low byte distorted by GLES sRGB.
        ramp,layer=source[:,7],source[:,9]
        assert np.all((layer>=1)&(layer<=15))
        assert np.all(np.where(layer<4,ramp<24,(ramp<12)|(ramp>=24)))
        w,index=np.unique(np.round(source,6),axis=0,return_inverse=True)
        chase(w,index)
        normals=w[:,3:6]
        assert np.all(np.abs(np.linalg.norm(normals,axis=1)-1)<.0001)
        # Conservative articulated bounds, in the coordinates of the
        # corresponding joints. Split the taper from the crossguard so
        # a long thrust can still be cropped tightly down its length.
        boxes=[]
        for bone in np.unique(w[:,6]):
            v=w[w[:,6]==bone,:3]
            parts=[v]
            if bone in self.splits:
                spec=self.splits[bone]
                for axis,stops in (spec if isinstance(spec,list) else [spec]):
                    bins=[]
                    for piece in parts:
                        cuts=np.digitize(piece[:,axis],stops)
                        bins.extend(piece[cuts==i] for i in np.unique(cuts))
                    parts=bins
            elif bone==0:
                intervals=np.digitize(v[:,0],[-6.,21.,57.,85.,109.,121.] if np.max(v[:,0])>111. else [-6.,21.,57.])
                parts=[v[intervals==i] for i in np.unique(intervals)]
            for p in parts:
                lo,hi=np.min(p,axis=0),np.max(p,axis=0)
                boxes.append(struct.pack('<I6f',int(bone),*((hi+lo)*.5),*((hi-lo)*.5)))
        data=[struct.pack('<3I',len(w),index.size,len(boxes)),*boxes]
        for field in [w[:,:3],normals,w[:,6:8],w[:,8:]]:
            data.append(field.astype('<f4').tobytes())
        data.append(index.astype('<i4').tobytes())
        return b''.join(data)


def weave():
    # Keep the original painted thread at native precision. The live
    # ribbon stores a weave coordinate and a moving band of light.
    home = Path(__file__).resolve().parents[1] / "art"
    atlas = Image.new("RGBA", (256, 32 * 6))
    for k in range(6):
        path = home / (f"ribbon{k}.png" if k else "sky_silk.png")
        tile = Image.open(path).convert("RGBA")
        assert tile.size == (152, 32)
        atlas.paste(tile, (0, k * 32))
    return atlas.tobytes()


def regalia():
    """Three additional rows for the watch, the king and the foundry.
    Keep the cut edges lighter than the hammered surfaces surrounding them.
    """
    navy = "0b0a1e 13152e 1b2445 253962 334e80 557aae 85b4d7 c4effb"
    blue = "0d0e25 121d42 193167 204882 3567ad 5f8ee3 99ccfe ecf8ff"
    tin = "0d1022 1c223c 2a3451 424e72 63749d 90a5c9 c4dff4 f0fcff"
    mirror = "15122c 2d2c4a 434869 5b6991 8293b7 b3c8e3 e2f6ff fffbfa"
    bronze = "1b0e1c 371a25 5e2e2f 8d4a39 be7049 e79c5d fbc883 fff6b5"
    gilt = "271022 4b2430 733338 a95e3e df8648 f1b767 ffe38e fffff0"
    jet = "090816 110c20 1b132e 251c38 3f2a4c 614164 94687c dba9af"
    garnet = "150921 2d0b26 510d2a 791337 a52147 d23757 f96563 ffb771"
    pool = "09152a 0d254c 0d426a 1079a1 1cb9ce 46edef a1fff9 eaffff"
    rose = "290e24 581032 85153b c31f47 fa345e ff627c ffb294 fff6c5"
    verdigris = "091c24 0d2f3a 145151 156c64 27846f 53ada0 9be5c2 f6ffdb"
    flame = "4b141e 851c22 b73527 ea5e24 ff8f31 ffc257 fff29b fffff8"
    inks=palette()
    banks=[]
    for steel,border,cloth,jewel,bright in [(navy,mirror,blue,pool,tin),(jet,gilt,garnet,rose,bronze),
                                            (jet,bronze,verdigris,flame,gilt)]:
        row=bytearray(inks[:1024])
        for k,ramp in enumerate([None,jet,None,bronze,border,bright,steel,cloth,cloth,jewel,jewel,mirror,
                                  tin,jet,steel,jewel,navy,gilt,jewel,jet,bright,bronze,mirror,jewel,
                                  jet,cloth,garnet,bright,mirror,jewel,gilt,jewel]):
            if ramp is None:continue
            bits=b"".join(bytes.fromhex(item+"ff") for item in ramp.split())
            assert len(bits)==32
            row[32*k:32*(k+1)]=bits
        banks.append(bytes(row))
    return b"".join(banks)


def store(filename,models,threads=False):
    inks=palette()
    if threads:
        from spectra import banks
        inks+=weave()+regalia()+banks()
    parts=[inks]+[model.binary() for model in models]
    data=b''.join(parts)
    stream=zstandard.ZstdCompressor(level=17,write_checksum=True).compress(data)
    filename=Path(filename)
    filename.write_bytes(struct.pack('<4sIII',b'INK3',len(data),len(models),len(inks)//1024)+stream)
    print(filename.name, [len(m.triangles) for m in models],'triangles,',len(stream),'bytes')
