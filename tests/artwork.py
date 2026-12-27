"""Check every exported costume pose against its native-resolution drawing.

Run with python3 tests/artwork.py after rebuilding art. Godot normally
expands paletted PNGs. The masks in this project stay single channel on
the GPU. Their lookup must preserve every stitch, including transparency.
"""
from pathlib import Path
from math import pi
import json
import tempfile
import zstandard
import sys
from concurrent.futures import ProcessPoolExecutor
import numpy as np
from PIL import Image,ImageFilter

ROOT=Path(__file__).resolve().parents[1]
ART=ROOT/'art'
sys.path.insert(0,str(ROOT/'tools'))
import hero
import vestments
import pigment
import catchlight
import folio
from penumbra import Shade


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


def blade_visible(style,angle,state,t,tip,grip):
    """Measure exposed length in the projected blade's own direction.

    Use a second render without steel so that bright cloth, the gauntlet
    and glints on the hood cannot be mistaken for an unobstructed sword.
    """
    painted=np.asarray(hero.im)
    module,key=((hero,'steel'),(hero.edgework,'reed'),(hero.edgework,'keel'))[style]
    draw=getattr(module,key)
    try:
        setattr(module,key,lambda *unused:None)
        hero.paint(angle,state,t)
        y,x=np.nonzero(painted!=np.asarray(hero.im))
    finally:
        setattr(module,key,draw)
    x=x-hero.ORIGIN[0]-grip[0]
    y=y-hero.ORIGIN[1]-grip[1]
    axis=np.subtract(tip,grip)
    u=axis/np.linalg.norm(axis)
    along=x*u[0]+y*u[1]
    # The first seven pixels include the hilt.
    return np.unique(np.rint(along[along>7])).size


def validate(style):
    """Assemble exported regions over a blank slate as the game does."""
    hero.WEAPON=style
    size=0
    occupancy=np.zeros((600,660),dtype=np.bool_)
    study=np.zeros((600,660),dtype=np.bool_)
    hand=[]
    opposite=[]
    visible=1000
    for i,((paint,shadow,close),data) in enumerate(folio.read(ART,style)):
        opposite.append([])
        key=0
        assert paint.width==close.width==folio.WIDTH and shadow.width==768
        size+=sum(p.width*p.height for p in (paint,shadow,close))
        k=0
        shade=Shade()
        for density,states in [(1,hero.STATES),(2,[("idle",folio.PORTRAITS)])]:
            hero.DENSITY=density
            anchor=hero.xy((0,0))
            portrait=density==2
            src=close if portrait else paint
            for state,n in states:
                for j in range(n):
                    t=hero.at_time(state,n,j)
                    if portrait:
                        _,tip,grip,knot,*more=hero.paint(i*pi/8,state,t)
                    else:
                        _,tip,grip,knot,*more=hero.paint(i*pi/8,state,t,shade,hand)
                        opposite[i].append(round(knot[1]))
                        if i>=8:
                            height=-.5*(opposite[i-8][key]+round(knot[1]))
                            assert abs(height-shade.knot_height)<=.500001, (style,i,state,t,height,shade.knot_height)
                        key+=1
                    expected=[round(a*density) for xy in (tip,grip,knot) for a in xy]
                    assert data[k:k+6]==expected,(style,state,t)
                    k+=6
                    if not portrait:
                        assert data[k:k+4]==[round(a) for xy in more for a in xy]
                        k+=4
                        shade.crop()
                        piece,coords=shade.pieces[-1]
                        x,y,w,h=data[k:k+4]
                        assert coords[2:]==data[k+2:k+12]
                        assert shadow.crop((x,y,x+w,y+h)).tobytes()==piece.tobytes()
                        k+=12
                    dest=Image.new("L",hero.im.size)
                    count=data[k]
                    assert count>0
                    k+=1
                    used=set()
                    for part in range(count):
                        x,y,w,h,dx,dy=data[k:k+6]
                        if not portrait:
                            # The live visibility shader addresses one entry
                            # per 21px band using this frame's first row.
                            if part==0:top=dy
                            for row in range((dy-top)//21,(dy+h-top-1)//21+1):
                                assert 0<=row<12 and row not in used
                                used.add(row)
                        assert x>=1 and y>=1 and x+w<src.width and y+h<src.height
                        portion=src.crop((x,y,x+w,y+h))
                        dest.paste(portion,(anchor[0]+dx,anchor[1]+dy))
                        if portrait or state in ('idle',0,1,2,"link0","link1"):
                            target=occupancy if portrait else study
                            target[360+dy:360+dy+h,330+dx:330+dx+w]|=np.asarray(portion)>0
                        k+=6
                    if portrait:
                        assert dest.tobytes()==hero.im.tobytes()
                    else:
                        assert dest.tobytes()==catchlight.stitch(hero.im,hero.pal).tobytes()
                        indices=catchlight.STITCHES[np.asarray(dest)]
                        assert indices.tobytes()==hero.im.tobytes()
                        if state in ("idle","walk","run","rest","kindle") or str(state).startswith(("step","carry")):
                            length=blade_visible(style,i*pi/8,state,t,tip,grip)
                            assert length>=(16 if state=="kindle" else 28),(style,i,state,j,length)
                            if state!="kindle":visible=min(visible,length)
        assert k==len(data)
    assert hand==json.loads((ART/"glove.json").read_text())
    gallery(occupancy,study)
    print(folio.NAMES[style],folio.MOVES*folio.FACINGS,'drawings and shadows,',
          folio.FACINGS*folio.PORTRAITS,'portraits, %.2f MiB'%(size/1048576),
          visible,'exposed pixels at minimum carry',flush=True)


def gallery(occupancy,study):
    """Every visible costume pixel must clear every pet pose, at any yaw."""
    y,x=np.nonzero(occupancy)
    assert (abs(x-330)<=215).all() and (y-360<=36).all() and (y-360>=-280).all()
    y,x=np.nonzero(study)
    assert (abs(x-330)*1.30<203).all()
    assert ((y-360)*1.30+116<238).all() and ((y-360)*1.30+116>-151).all()
    animal=np.zeros((120,220),dtype=np.bool_)
    hides=Image.open(ART/'lumen.png')
    pages=json.loads((ART/'lumen.json').read_text())
    for x,y,w,h,dx,dy,_,_ in pages['evening']:
        animal[80+dy:80+dy+h,110+dx:110+dx+w]|=np.array(hides.crop((x,y,x+w,y+h)))>0

    margin=np.asarray(Image.fromarray(occupancy).filter(ImageFilter.MaxFilter(7)))
    dx,dy=-139,25
    assert not np.any(animal & margin[360+dy-80:360+dy+40,330+dx-110:330+dx+110])
    assert len(pages['evening'])==44
    print(folio.FACINGS*folio.PORTRAITS*len(pages['evening']),'gallery pairs clear of one another',flush=True)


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
        for key in ["coats","hilts","trains"]:
            sheet=[]
            for pos,count,w,h in data[key]:
                raw=zstandard.ZstdDecompressor().decompress(pack[pos:pos+count])
                assert len(raw)==w*h*4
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
    with ProcessPoolExecutor(max_workers=3) as pool:
        list(pool.map(validate,range(len(folio.NAMES))))
    lut=Image.open(ART/'swatches.png')
    table=[lut.getpixel((x,0)) for x in range(lut.width)]
    assert table==[hero.pal[i] for i in catchlight.STITCHES]
    for key,made in [("facets",catchlight.faces),("incidence",catchlight.radiance)]:
        expected=made(write=False)
        with Image.open(ART/(key+".png")) as tex:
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
        if name in pigment.ARCHIVE:
            assert pigment.decode(ART/f"{name}_ink.folio")==(sheet.size,sheet.tobytes())
        rgba=pigment.expand(sheet)
        assert np.array_equal(rgba[:,:,3],np.asarray(pigment.alpha(name)))
        pixels+=sheet.width*sheet.height
    print(pixels,'actor pixels, exact RGBA. Saved %.2f MiB'%(pixels*3/1048576),flush=True)
    # A full revolution and the two pairs of clapping hands. Repaint
    # every joint and check the two independently projected shadows.
    import firebird
    assert pigment.expand(Image.open(ART/"firebird.png")).tobytes()==firebird.palette_page().tobytes()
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
    for other in ART.glob("*.png"):
        with Image.open(other) as tex:
            if other.stem=='candle':
                assert tex.size==(folio.WIDTH,512) and tex.mode=='L'
                assert tex.getextrema()[1]<len(hero.pal)
            else:
                assert abs(1.-folio.WIDTH/tex.width)>.004,other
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
