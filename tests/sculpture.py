"""Verify the ink, bounds, grips and depth of every shipped 3D figure.

Rebuild in memory. An update to compression alone should leave no diff.
Run on its own or as part of tests/artwork.py.
"""
from pathlib import Path
from concurrent.futures import ProcessPoolExecutor
import struct
import sys
import numpy as np
from PIL import Image
import zstandard

ROOT=Path(__file__).resolve().parents[1]
sys.path.insert(0,str(ROOT/'tools'))
import edgework
import folio
import goldsmith
import jointwork as j
import motion

ART=ROOT/'art'


def test_track(slot):
    body,pins,keys=folio.read(ART,slot)
    for loaded,source in zip((body,pins,keys),folio.solve(slot),strict=True):
        assert loaded.shape==source.shape
        assert np.isfinite(loaded).all()
        assert np.array_equal(loaded,source),folio.NAMES[slot]
    # The same gesture must reach the same spot with all three swords.
    # Check the model-space hand as well as every projected cache entry.
    _,reference,standard=folio.read(ART,0)
    assert folio.palms(keys)==folio.palms(standard)
    greet=np.asarray([state=='kindle' for state,n in motion.STATES for _ in range(n)])
    assert np.array_equal(pins[greet,4],reference[greet,4])
    # The sword, the first arm's wrist and the hand are all colocated.
    # An orthonormal basis prevents a profile view stretching the blade.
    hand=body[:,j.HAND]
    assert np.array_equal(hand,body[:,j.BLADE])
    grip=pins[:,1]
    assert np.array_equal(hand[:,:,3],grip)
    assert np.array_equal(body[:,j.ARM,:,3],grip)
    assert np.array_equal(body[:,j.LEFT_HAND,:,3],pins[:,4])
    assert np.array_equal(body[:,j.HOOD,:,3],pins[:,3])
    assert np.linalg.det(body[:,:,:,:3]).min()>.65
    axes=hand[:,:,:3]
    assert np.max(abs(axes.transpose(0,2,1)@axes-np.eye(3)))<.000001
    assert np.allclose(np.linalg.det(axes),1.)
    # Only a planted Sunburst is allowed to bury the tip. Intersect
    # the tang's forward ray with the deck, then project that point.
    aim=axes[:,:,0]
    depth=aim[:,2]
    reach=edgework.LENGTHS[slot]
    lengths=np.full(folio.MOVES,reach)
    lengths[depth<0]=np.minimum(reach,-grip[depth<0,2]/depth[depth<0])
    counts=[state for state,count in motion.STATES for _ in range(count)]
    sunk=np.flatnonzero(lengths<reach-.0001)
    assert len(sunk)>=4 and all(counts[i]=='nova' for i in sunk)
    assert np.max(abs(pins[:,0]-(grip+lengths[:,None]*aim)))<.00002
    assert pins[:,:,2].min()>=-.00001
    # Independent screen-space projection from the three-dimensional
    # pins. Preserve both axes and the foreshortening of a thrust.
    for i,poses in enumerate(keys):
        angle=i*np.pi/8
        forward=np.array((np.cos(angle),np.sin(angle)/.695))
        forward/=np.linalg.norm(forward)
        c,s=forward
        projected=pins@np.array(((c,.695*s),(-s,.695*c),(0.,-1.)))
        for k,pos in enumerate((0,2,4,10,12)):
            assert abs(poses[:,pos:pos+2]-projected[:,k]).max()<=.500001
    return f"{folio.NAMES[slot]} • {len(body)} poses, {len(sunk)} floor contacts, {keys.shape[0]*keys.shape[1]} projections"


def models(name):
    if name=='steel':
        import blades
        return blades.swords()
    if name=='raiment':
        import raiment
        return [raiment.model()]+[raiment.appointment(i) for i in range(6)]
    if name=='watch':
        import watch, flights, pinion
        return [watch.soldier(),watch.soldier(True),watch.warden(),pinion.wing()]+flights.ordnance()
    import fauna
    assert name=='fauna'
    return fauna.figures()


def test_models(name):
    figures=models(name)
    src=(ART/(name+'.folio')).read_bytes()
    sig,size,count,rows=struct.unpack_from('<4sIII',src,0)
    assert sig==b'INK3' and count==len(figures)
    raw=zstandard.ZstdDecompressor().decompress(src[16:],max_output_size=size)
    assert size==len(raw)
    inks=goldsmith.palette()
    if name=='steel':
        import spectra,oryn
        inks+=goldsmith.weave()+goldsmith.regalia()+spectra.banks()
        motifs=np.frombuffer(oryn.inlay(),'<u4')
        marks=Image.open(ART/'starfins.png')
        assert marks.mode=='L' and motifs[np.asarray(marks)].tobytes()==oryn.membrane().tobytes()
    assert len(inks)==rows*1024 and inks==raw[:len(inks)]
    start=len(inks)
    total=0
    for part,figure in enumerate(figures):
        data=figure.binary()
        assert raw[start:start+len(data)]==data,(name,part)
        start+=len(data)
        n,t,k=struct.unpack_from('<3I',data,0)
        assert n>16 and k>0 and t==len(figure.triangles)*3
        total+=t//3
        boxes=[struct.unpack_from('<I6f',data,12+28*i) for i in range(k)]
        at=12+28*k
        def read(d,offset):
            return np.frombuffer(data,'<f4',n*d,at+n*offset*4).reshape(n,d)
        v,normal,joint,inlay=read(3,0),read(3,3),read(2,6),read(2,8)
        f=np.frombuffer(data,'<i4',t,at+40*n).reshape(-1,3)
        assert f.min()==0 and f.max()==n-1
        assert np.isfinite(v).all() and np.isfinite(inlay).all()
        assert abs(np.linalg.norm(normal,axis=1)-1.).max()<.0001
        # The fox brush has a strand of paired hoops. Keep every
        # triangle between adjacent cross sections. Plates remain rigid.
        span=np.ptp(joint[f,0],axis=1)
        if name=='fauna' and part==8:
            links=f[span>0]
            assert len(links)==18*12*2 and span.max()==1
            assert joint[links,0].min()==26 and joint[links,0].max()==44
        elif name=='fauna' and part==12:
            # Eighteen moving darts including the last-to-first seam,
            # two pairs of veils, each on six continuous crossbars.
            q=joint[f[span>0],0]
            seam=tuple(sorted(set(zip(q.min(axis=1),q.max(axis=1)))))
            expected=[(k,k+1) for k in range(16,45) if k not in (33,39)]
            assert set(seam)==set([*expected,(16,33)])
            assert len(q)==18*11*2+4*5*5*2
        else:assert not span.any()
        assert np.array_equal(joint,np.rint(joint)) and joint.min()>=0
        assert joint[:,0].max()<(48 if name=='fauna' else j.JOINTS)
        assert joint[:,1].max()<32
        assert inlay[:,1].min()>=1 and inlay[:,1].max()<=15
        covered=np.zeros(n,bool)
        for bone,*box in boxes:
            ids=np.flatnonzero(joint[:,0]==bone)
            assert len(ids)>0
            covered[ids]|=(abs(v[ids]-box[:3])<=np.array(box[3:])+.00003).all(axis=1)
        assert covered.all(),(name,part)
        if name=='steel':
            assert np.all(joint[:,0]==j.BLADE)
            assert abs(v[:,0].max()-edgework.LENGTHS[part])<.0001
            assert v[:,0].min()<-15.
            # Both the bevels and the cutting edge have geometry.
            mid=(v[:,0]>25.)&(v[:,0]<60.)
            for dim in [1,2]:
                assert normal[mid,dim].min()<-.4 and normal[mid,dim].max()>.4
    assert start==size
    return f"{name} • {len(figures)} models, {total:,} triangles, bounds and inks exact"


def run():
    with ProcessPoolExecutor(max_workers=3) as pool:
        for report in pool.map(test_track,range(len(folio.NAMES))):print(report,flush=True)
        for report in pool.map(test_models,['steel','raiment','watch','fauna']):print(report,flush=True)


if __name__=="__main__":
    run()
