"""Rebuild character rigs, clothing, paintings and stonework in memory.

All imported palette masks must preserve every stitch, including
transparency. The 3D meshes must match the rig at the wrist and tip.
"""
from pathlib import Path
import json
import tempfile
import zstandard
import sys
import numpy as np
from PIL import Image

ROOT=Path(__file__).resolve().parents[1]
ART=ROOT/'art'
sys.path.insert(0,str(ROOT/'tools'))
import hero
import vestments
import pigment
import catchlight
import sculpture


def materials():
    sheet=Image.open(ART/'relief.png')
    items=json.loads((ART/'relief.json').read_text())
    light=Image.open(ART/'lit.png')
    patches=json.loads((ART/'lit.json').read_text())
    masks=np.zeros(sheet.size[::-1],bool)
    scene=json.loads((ART/'scenery.json').read_text())
    locks={'binding','emberseal','dewseal','kingseal'}
    locks.update(k+side for k in ['luna','ember','dew','king'] for side in ['west','east'])
    locks.update(k+str(j) for k in ("voice","clapper") for j in range(3))
    stills={'standard','battleflag'}
    silks={'bandstand','regalia','wingsilk'}
    props={s[3] for s in scene['props']}
    assert stills.issubset(props)
    assert (props-stills) | silks | {'door','veil'} | locks == set(items)
    for name,(x,y,w,h) in items.items():
        assert x>1 and y>1 and x+w<sheet.width and y+h<sheet.height
        assert not masks[y-1:y+h+1,x-1:x+w+1].any()
        masks[y:y+h,x:x+w]=True
        a=np.array(Image.open(ART/('decor_'+name+'.png')))
        b=np.array(sheet.crop((x,y,x+w,y+h)))
        assert np.array_equal(a[:,:,:3],b[:,:,:3])
        assert np.array_equal(a[:,:,3]!=0,b[:,:,3]!=0)
        assert b[:,:,3].max()<=225
    for name,(x,y,w,h,dx,dy) in patches.items():
        assert name in items and x>0 and y>0 and x+w<light.width and y+h<light.height
    # Every opaque foreground picket must replace its own baked pixel.
    panels=json.loads((ART/"parapets.json").read_text())
    import plan
    floor=Image.open(ART/"paving.png")
    import masonry
    layout=json.loads((ART/"deck.json").read_text())
    deck=Image.open(ART/"deck.png")
    packed,expected=masonry.fold(floor)
    assert layout==expected and deck.size==packed.size and deck.tobytes()==packed.tobytes()
    assert tuple(layout['size'])==floor.size and max(deck.size)<=4096
    assert deck.width*deck.height < floor.width*floor.height*.62
    restored=Image.new('RGBA',floor.size)
    occupied=Image.new('1',deck.size)
    for x,y,w,h,u,v in layout['blocks']:
        assert 0<u and 0<v and u+w<deck.width and v+h<deck.height
        guard=(u-1,v-1,u+w+1,v+h+1)
        assert not occupied.crop(guard).getbbox()
        occupied.paste(1,guard)
        assert deck.crop(guard).tobytes()==floor.crop((x-1,y-1,x+w+1,y+h+1)).tobytes()
        restored.paste(deck.crop((u,v,u+w,v+h)),(x,y))
    assert restored.tobytes()==floor.tobytes()
    saved=(floor.width*floor.height-deck.width*deck.height)*4/1048576
    print(len(layout['blocks']),'stone courses and all margins exact. Saved %.2f MiB'%saved,flush=True)
    del restored,packed,deck,occupied
    rails=Image.open(ART/"parapets.png")
    for x,y,w,h,dx,dy,z,road in panels:
        stamp=np.asarray(rails.crop((x,y,x+w,y+h)))
        u=dx+plan.ANCHOR[0]
        v=dy+plan.ANCHOR[1]
        mask=stamp[:,:,3]>0
        assert np.all(stamp[:,:,3][mask]==255)
        assert np.array_equal(stamp[mask],np.asarray(floor.crop((u,v,u+w,v+h)))[mask])
    print(len(items),'relief paintings, full ink and silhouette,',len(patches),'sources',flush=True)
    return sheet


def wardrobe(lut):
    import courier, radiance
    keys = {'arcs' if k==0 else f'arcs{k}' for k in range(lut.height)}
    assert keys == {f.stem for f in ART.glob("arcs*.png")}
    assert len(vestments.LOOMS)==len(vestments.RIBBONS)==len(radiance.TRAILS)==lut.height-1
    for i in range(lut.height):
        trace=Image.open(ART/("arcs.png" if i==0 else f"arcs{i}.png"))
        assert trace.size==(384,384)
        assert trace.tobytes()==radiance.weave(i,write=False).tobytes()
        if i:
            stripe=Image.open(ART/f"ribbon{i}.png")
            assert stripe.tobytes()==vestments.tapestry(i-1,write=False).tobytes()
    # Decoding keeps this check independent of the installed zstd version.
    def decode(path):
        data=json.loads((path/"watch.json").read_text())
        pack=(path/"terrace.folio").read_bytes()
        assert data["tile"]==8 and len(data["poses"])==180
        for key in ["coats","hilts","trains"]:
            sheet=[]
            for pos,count,w,h in data[key]:
                raw=zstandard.ZstdDecompressor().decompress(pack[pos:pos+count])
                if key=="trains":
                    assert len(raw)==w*h*4
                else:
                    assert len(raw)==w*h*2 and w==2048 and h<=2048
                    encoded=np.frombuffer(raw,"<u2").reshape(h,w)
                    atlas=encoded[96:].reshape(-1,8,256,8).transpose(0,2,1,3)
                    cells=atlas.reshape(-1,8,8)
                    assert not cells[0].any()
                    layouts=encoded[:96].reshape(-1,1024)
                    assert layouts.max()<len(cells)
                    assert not layouts[180:].any()
                    for row in layouts[:180]:
                        assert np.count_nonzero(row)>14
                    assert np.all((cells<=1)|(cells>=32768))
                sheet.append((w,h,raw))
            data[key]=sheet
        return data
    with tempfile.TemporaryDirectory() as folder:
        courier.main(Path(folder))
        assert decode(ART)==decode(Path(folder))
    print(lut.height,"complete costumes, cover poses, silk and sword trails exact",flush=True)
    return keys


def light_brushes():
    page=Image.open(ART/'auras.png')
    assert page.size==(512,256)
    for x,name in [(0,'bloom'),(256,'lightning')]:
        solo=Image.open(ART/(name+'.png'))
        assert page.crop((x,0,x+256,256)).tobytes()==solo.tobytes()
    assert page.getpixel((128,128))==(255,255,255,255)
    print("Both light stamps match and the highlight stays white.",flush=True)


def windows():
    import houselights
    panes=houselights.Windows()
    atlas,frames=houselights.pack(panes.build())
    assert len(frames)>=130 and {f[6] for f in frames}==set(range(11))
    image=Image.open(ART/'casements.png')
    assert image.size==atlas.size and image.tobytes()==atlas.tobytes()
    assert json.loads((ART/'casements.json').read_text())==[list(f) for f in frames]
    assert len(panes.drawn)==np.count_nonzero(np.asarray(atlas)[64:,:,3])
    print(len(frames),"lantern rooms,", len(panes.drawn),"exposed pixels on the finished masonry",flush=True)


def run():
    light_brushes()
    windows()
    sculpture.run()
    lut=Image.open(ART/'swatches.png')
    table=[lut.getpixel((x,0)) for x in range(lut.width)]
    assert table==[hero.pal[i] for i in catchlight.STITCHES]
    expected=catchlight.radiance(write=False)
    with Image.open(ART/"incidence.png") as tex:
        assert tex.size==expected.size and tex.tobytes()==expected.tobytes()
    assert np.array_equal(np.asarray(lut),np.asarray(lut)[:,catchlight.STITCHES])
    assert lut.tobytes()==vestments.pages(hero.pal).tobytes()
    wear=lut.crop((0,0,lut.width,lut.height-1))
    assert wear.tobytes()==vestments.table(hero.pal).tobytes()
    trails=wardrobe(wear)
    relief=materials()
    # Also validate every RGBA value against the drawing CRC saved
    # before indexing, including the alpha used to cast a shadow.
    flight=[Image.open(ART/(p+'.png')) for p in (*pigment.PAGES,'starfins')]
    assert pigment.table().tobytes()==Image.open(ART/'pigment.png').tobytes()
    pixels=0
    for name,sheet in zip(pigment.PAGES,flight[:-1],strict=True):
        rgba=pigment.expand(sheet)
        assert np.array_equal(rgba[:,:,3],np.asarray(pigment.alpha(name)))
        pixels+=sheet.width*sheet.height
    print(pixels,'actor pixels, exact RGBA. Saved %.2f MiB'%(pixels*3/1048576),flush=True)
    # A full revolution and the two pairs of clapping hands. Repaint
    # every joint and check the two independently projected shadows.
    import waltz
    import candle
    ink=Image.fromarray(pigment.expand(Image.open(ART/'waltz.png')))
    shadow=Image.open(ART/'marble.png').getchannel('A')
    assert ink.size==(2016,2044) and shadow.size==(1656,744)
    for k in range(waltz.CELS):
        x,y=k%12*168,k//12*146
        surface=Image.new('L',(138,62))
        assert ink.crop((x,y,x+168,y+146)).tobytes()==waltz.cel(k,shadow=surface).tobytes()
        x,y=k%12*138,k//12*62
        assert shadow.crop((x,y,x+138,y+62)).tobytes()==surface.tobytes()
    for guest in (0,1):
        for k in range(24):
            x,y=k*82,(12+guest)*146
            assert ink.crop((x,y,x+82,y+146)).tobytes()==waltz.cel(k,guest).crop((43,0,125,146)).tobytes()
    page=Image.open(ART/'candle.png')
    pins=json.loads((ART/'candle.json').read_text())
    for k in range(64):
        part,joints=candle.draw(k)
        assert joints==pins[k]
        x,y=k%16*88,k//16*128
        assert page.crop((x,y,x+88,y+128)).tobytes()==part.tobytes()
    print('144 partner poses and shadows, 48 guest poses and 64 lantern poses exact.',flush=True)
    spell=Image.open(ART/'spells.png')
    front=Image.open(ART/'embers.png')
    ink=Image.open(ART/'fire_ink.png')
    hearth=Image.open(ART/'hearth.png')
    assert hearth.mode=='L' and hearth.size==(256,4096)
    assert hearth.getextrema()==(0,13)
    # Both active columns of fire roll from the last row back to the
    # first. The outer texels of every frame must be fully extinguished.
    for j in range(32):
        for i in range(2):
            s=hearth.crop((128*i,128*j,128*(i+1),128*(j+1)))
            x,y,r,b=s.getbbox()
            assert min(x,y,128-r,128-b)>0
    assert front.mode=='L' and front.size==(1440,82*21)
    assert ink.size==(14,1) and ink.getpixel((0,0))[3]==0
    assert front.getextrema()==(0,13)
    # These are the reserved live pose, shadow and flight targets
    # matched by swatches.gdshader at vertex time.
    dynamic=((324,352),(460,440),(460,504),(208,144),(424,418),
             (744,696),(392,468),(448,328))
    for other in ART.glob("*.png"):
        with Image.open(other) as tex:
            for w,h in dynamic:
                assert max(abs(1.-w/tex.width),abs(1.-h/tex.height))>.002,other
            if other.stem=='candle':
                assert tex.size==(1408,512) and tex.mode=='L'
                assert tex.getextrema()[1]<len(hero.pal)
            else:
                assert abs(1.-1408/tex.width)>.004,other
            if max(abs(1.-384/tex.width),abs(1.-384/tex.height))<.004:
                assert other.stem in trails|{"undertow","thunderhead","tide"},other
            if max(abs(1.-512/tex.width),abs(1.-256/tex.height))<.004:
                assert other.stem=='auras',other
            if max(abs(1.-256/tex.width),abs(1.-256/tex.height))<.004:
                assert other.stem in ("bloom","lightning","sunlace","fracture"),other
            for im in flight+[relief,front,spell,hearth]:
                if Path(im.filename)==other:continue
                assert max(abs(1.-im.width/tex.width),abs(1.-im.height/tex.height))>.004,other


if __name__=="__main__":
    run()
