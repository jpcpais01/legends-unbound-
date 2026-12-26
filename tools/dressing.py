"""Hand-set scenery. This is the single layout for the renderer, occluders,
masonry staining, cast shadows, map painting and collision checks.
"""
from pathlib import Path
from math import hypot, sin, cos, pi, tau
from random import Random
import json
import numpy as np
from PIL import Image,ImageDraw,ImageFilter
from plan import COURTS, NESTS, BRIDGES, ANCHOR, ROOT

ART=ROOT/'art'
# Width and depth of the solid foot in screen pixels. Offset from bitmap bottom
# accounts for the grass, steps or loose roots reaching past the actual base.
BASES={
    'glasshouse':(39,20,19),'stoker':(39,20,19),'meridian':(39,20,19),'herald':(39,20,19),
    'compass':(53,21,34),'grapnel':(52,17,51),
    'foredeck':(119,42,55),'mainsail':(102,34,69),'stern':(141,48,66),'cargo':(54,22,44),
    'coral':(66,31,44),
    'carillon0':(105,37,43),'carillon1':(99,37,43),'carillon2':(92,36,43),
    'kiln':(113,52,48),'spill':(30,14,15),'kopje':(21,14,14),
    'lanternvine':(30,14,15),'tinder':(21,14,14),
    'perch':(68,31,34),'perch_sun':(68,31,34),'perch_tide':(68,31,34),
    'reactor':(118,53,49),'moon':(90,36,39),'pillar':(39,20,19),
    'choir':(143,56,60),'chapel':(93,39,48),'orrery':(132,34,56),
    'sanctuary':(66,32,55),'wisteria':(68,31,53),'shroom':(23,14,14),
    'brazier':(28,16,24),'standard':(35,17,34),'battleflag':(35,17,34),'lamp':(25,14,13),
}
# Emissive features measured from the front of the sprite. Some are animated
# independently in landscape.gd. Radius, strength and tint describe the spill.
LIGHTS={
    'glasshouse':[(0,-184,'c05efb',97,.48)],
    'stoker':[(0,-136,'ff8438',92,.56),(0,-197,'ff7527',61,.32)],
    'meridian':[(0,-199,'53fbff',83,.62)],
    'herald':[(0,-176,'ff5969',78,.38)],
    'foredeck':[(92,-87,'38baff',118,.79),(-92,-228,'ff9538',128,.65),(-200,-241,'ffaa58',66,.47),
                (57,-141,'ff8750',83,.29),(-159,-327,'47caff',55,.36)],
    'stern':[(-77,-131,'38baff',116,.74),(-74,-262,'ff9039',161,.72),(88,-284,'ff9746',150,.66),
             (26,-477,'ffb244',89,.47)],
    'mainsail':[(0,-88,'26baff',148,.77),(-8,-269,'ffbd73',107,.24)],
    'grapnel':[(-37,-52,'ffa445',63,.45)],'compass':[(-55,-62,'ff8336',103,.65)],
    'cargo':[(60,-93,'ff863c',91,.78)],
    'coral':[(119,-147,'54f4ff',96,.64),(-16,-78,'40ede2',68,.39),(25,-368,'ff7b55',150,.29)],
    'carillon0':[(0,-212,'b97bff',78,.56),(0,-57,'be5fff',133,.6)],
    'carillon1':[(0,-212,'ff8c70',78,.56),(0,-57,'ff716b',133,.6)],
    'carillon2':[(0,-212,'6bffdf',78,.56),(0,-57,'52ffd5',133,.6)],
    'kiln':[(-18,-92,'ff5e1b',162,.83),(12,-308,'ff6d25',107,.62),(78,-276,'fa6b23',85,.59)],
    'spill':[(-24,-151,'ff8f5a',141,.74),(41,-112,'ff9451',103,.59)],
    'lanternvine':[(-30,-151,'ffae48',139,.71),(40,-120,'ffad45',101,.6)],
    'tinder':[(-9,-97,'ff8051',112,.67)],'trumpets':[(6,-95,'ff7543',91,.72)],
    'kopje':[(-9,-87,'ff8b55',124,.76)],'carpet':[(-5,-33,'ffa25d',83,.58)],
    'bud':[(0,-64,'c64dff',107,.72)],'geode':[(1,-54,'b45cff',109,.69)],
    'flint':[(0,-51,'ff9718',107,.72)],'spinel':[(7,-61,'ffb226',117,.74)],
    'fan':[(0,-41,'1deddd',103,.74)],'bells':[(0,-54,'1efede',108,.73)],
    'perch':[(0,-102,'b24aff',152,.78)],
    'perch_sun':[(0,-102,'ff9235',152,.78)],
    'perch_tide':[(0,-102,'39ffd5',152,.78)],
    'reactor':[(-39,-133,'ffba46',163,.83),(67,-263,'ffaa45',208,.63),(107,-66,'37f7df',104,.18)],
    'moon':[(0,-165,'e177ff',197,.86)],
    'choir':[(1,-242,'ff8739',218,.93),(1,-89,'ffba55',134,.74)],
    'orrery':[(0,-227,'5dfaff',222,.85),(-111,-116,'43cde5',102,.47),(112,-116,'3cffe2',111,.48)],
    'chapel':[(-17,-201,'ff466c',169,.73),(-17,-301,'ed61d9',167,.25)],
    'crown':[(0,-349,'ff71cd',164,.39),(-128,-151,'ff5080',123,.49),(128,-151,'ff5080',123,.49)],
    'lamp':[(0,-100,'62f8ed',121,.74)],
    'shroom':[(0,-127,'ff9656',154,.84)],
    'cap':[(10,-82,'ff9449',96,.78)],
    'purple':[(0,-51,'c449ff',107,.74)],
    'mint':[(0,-26,'20ffdb',103,.77)],
    'amber':[(0,-64,'ffae27',115,.76)],
    'brazier':[(0,-127,'ff8027',176,.95)],
    'waterlily':[(-4,-77,'00eada',94,.41)],
    'candle':[(6,-61,'ff7137',75,.56)],
    'rose':[(15,-77,'ff4968',62,.35)],
    'foxglove':[(9,-71,'d360ff',72,.45)],
    'sanctuary':[(-162,-146,'ff9746',104,.53),(-84,-211,'ff9746',125,.49),
                 (84,-178,'ff9746',132,.55),(165,-161,'ff9746',114,.59)],
    'wisteria':[(0,-322,'ad54fa',170,.28)],
}
# Front-foot anchors, relative to each island. Side transepts hold the tall
# silhouettes so all entrances keep a sightline through the center of the court.
SETS=[
    [
      (497,41,'reactor',1.02),(670,37,'lamp',.84),
      (-467,-29,'shroom',1.21),(-378,-58,'carpet',.91,1),(-469,43,'bells',.79),
      (-373,44,'bracken',.78),(-441,-1,'fern',.78),
      (-148,-189,'pillar',1.18),(-87,-198,'foxglove',.82),(-36,-237,'geode',.88),
      (27,-286,'fan',.97),(99,-204,'candle',.75),(66,-226,'cap',.82),
      (-105,209,'mint',.91),(-196,161,'bud',.79),(23,256,'pillar',.67,1),
      (113,202,'kopje',.73),(209,171,'fern',.74),(349,94,'bracken',.78),(405,74,'waterlily',.84),
      (614,71,'carpet',.76),(350,-115,'bracken',.74),(342,-97,'candle',.73),
    ],[
      (30,-188,'moon',1.09),(-157,-117,'bud',1.07),(-141,-127,'fern',.89),
      (158,-150,'foxglove',1.1),(202,-132,'bracken',.95),
      (-432,36,'wisteria',.95),(-359,64,'foxglove',1.08),(-425,76,'purple',.72),
      (-514,46,'bells',.8),(-483,82,'fern',.92),(-330,27,'lamp',.74),
      (464,15,'pillar',1.24),(396,41,'bracken',.99),(448,-35,'geode',.96),
      (386,74,'foxglove',.71),(-126,195,'rose',.92),(-51,233,'geode',.96,1),
      (24,213,'fern',1.),(122,201,'waterlily',.81),(-262,95,'rose',.72),
    ],[
      (-15,-182,'choir',1.01),(-203,-153,'spinel',.94),(191,-141,'brazier',.89),
      (11,-115,'candle',.84),(233,-122,'candle',.85),(-123,-154,'rose',.95),
      (-502,1,'pillar',1.24),(-382,23,'brazier',.96),(-443,-12,'flint',1.03),
      (-456,55,'candle',1.04),(-354,73,'rose',.88),
      (483,-11,'kiln',.84),(522,13,'amber',.81),(359,-69,'candle',.99),
      (396,8,'rose',.81),(-129,181,'candle',1.11),(-49,242,'spinel',.91,1),
      (115,193,'brazier',.78),(30,261,'bracken',.73),(-67,208,'rose',.74),
    ],[
      (-4,-222,'orrery',1.14),(-167,-175,'lamp',.87),(164,-201,'waterlily',.94),
      (-40,-194,'fan',.97),(-543,14,'pillar',1.41),(-457,-22,'lamp',1.11),
      (-535,84,'waterlily',.72),(-449,42,'fern',1.),(-369,42,'bells',.92),
      (514,-18,'pillar',1.35,1),(402,44,'lamp',1.04),(367,94,'waterlily',1.02),
      (528,41,'mint',.86),(-102,254,'lamp',.86),(109,252,'lamp',.86),
      (0,296,'waterlily',.96),(19,306,'fern',.76),
    ],[
      (0,-223,'crown',1.12),(-487,-121,'chapel',1.13),(490,-119,'chapel',1.15,1),
      (-286,-162,'standard',1.14),(286,-162,'standard',1.14,1),
      (-211,-131,'brazier',1.09),(211,-131,'brazier',1.09),
      (-704,-29,'pillar',1.49),(704,-20,'pillar',1.39,1),
      (-631,43,'rose',1.17),(611,54,'rose',1.2),(-547,91,'battleflag',1.05,1),
      (546,109,'battleflag',1.06),(-392,122,'brazier',.94),(421,110,'brazier',.95),
      (-143,298,'lamp',1.01),(143,300,'lamp',.97),(0,362,'rose',.84),
      (-373,-127,'rose',1.13),(378,-133,'rose',1.1),(-412,157,'bud',.71),(387,165,'geode',.74),
    ],[
      (-149,-94,'sanctuary',.93),(157,-135,'lanternvine',.96),(253,-93,'carpet',.73),
      (-48,-124,'waterlily',1.01),(-192,-34,'fern',.88),(-308,42,'tinder',.86),
      (-380,37,'bud',.74),(-240,83,'bells',.79),(-172,101,'waterlily',.81),
      (359,4,'spill',1.06,1),(252,-12,'bells',.87),(228,53,'fern',.92),
      (-64,158,'fan',.91),(5,206,'trumpets',1.05),(79,161,'rose',.84),(138,131,'bracken',.88),
    ],
    [(0,-30,'perch',.92),(-149,-7,'geode',.79),(-115,-47,'lamp',.71),(107,-49,'foxglove',.76),
     (-86,56,'fern',.84),(45,64,'rose',.72)],
    [(51,-22,'perch_sun',.92),(-44,68,'candle',.85),(164,4,'flint',.78),(115,39,'brazier',.57),
     (-18,-87,'rose',.82),(113,-33,'bracken',.66)],
    [(104,28,'perch_tide',.86),(-103,34,'mint',.7),(60,62,'carpet',.78),(114,48,'waterlily',.68),
     (-16,-83,'fern',.82),(27,75,'bracken',.68)],
]


# The two new landing sites are ordinary courts. Aeries keep their own
# identity in saves and are appended after all courts in the navigation mesh.
SETS[6:6]=[
    [(-300,35,'carillon0',.95),(0,-91,'carillon1',1.),(290,40,'carillon2',.93),
     (-214,-123,'waterlily',1.13),(311,-85,'waterlily',.97),
     (-412,4,'fern',1.13),(-146,-139,'foxglove',.82),(-36,-209,'mint',.84),
     (213,-151,'foxglove',.77),(119,212,'waterlily',.82),(-385,34,'bud',.78),
     (-442,-11,'waterlily',.93),(457,87,'cap',.8),(557,78,'coral',.866),
     (-230,69,'foxglove',.72),(332,163,'bracken',.75)],
    [(-448,-34,'foredeck',.99),(406,-59,'stern',.928),(33,-182,'mainsail',.94),
     (-532,75,'cargo',.88),(-185,-132,'grapnel',.95),(101,237,'compass',.81),
     (191,-145,'purple',.84),(-269,-33,'fern',.72),(-374,2,'bud',.79),
     (-504,-28,'mint',.81),(-142,-102,'foxglove',.74),
     (419,-24,'fan',.89),(263,-78,'mint',.67),(480,-21,'fern',.74),
     (96,234,'fern',.67),(-144,199,'bells',.87),(-457,138,'flint',.68)],
]


def project(u,v):
    return u-v,(u+v)*.5


def layout():
    out=[]
    def prop(room,x,y,name,scale,flip=0):
        out.append([room,round(x,2),round(y,2),name,round(scale,3),bool(flip)])
    for i,arr in enumerate(SETS):
        a,b,z=(COURTS+NESTS)[i]
        x,y=project(a,b)
        for dx,dy,name,scale,*fl in arr:
            flip=fl[0] if fl else 0
            sign=1 if not flip else -1
            X,Y=x+dx,y+dy
            design=name
            if name=='pillar' and 1<=i<=4:
                design=['glasshouse','stoker','meridian','herald'][i-1]
            prop(i,X,Y,design,scale,flip)
            if name in ('reactor','shroom','spill','lanternvine','pillar'):
                prop(i,X-11*sign*scale,Y+13*scale,'roots',scale*.63,flip)
            if name=='reactor':
                prop(i,X+86*sign*scale,Y+8*scale,'mint',scale*.92,flip)
                prop(i,X-113*sign*scale,Y-4*scale,'bracken' if i==0 else 'candle',scale*.68,flip)
            if name in ('shroom','spill','lanternvine'):
                prop(i,X+47*sign*scale,Y+9*scale,'purple' if i==0 else 'waterlily',scale*.65,flip)
                prop(i,X-36*sign*scale,Y+23*scale,'mint',scale*.65,flip)
    for i,(l,t,r,b) in enumerate(BRIDGES):
        normal=(r-l)<(b-t)
        delta=min(r-l,b-t)/2-(34 if i in (1,4) else 25)
        for sign in (-1,1):
            x,y=project((l+r)*.5+delta*sign*normal,(t+b)*.5+delta*sign*(1-normal))
            if i>=6 and sign==1:continue
            name=['purple','flint','mint','amber','rose','cap','foxglove','candle','waterlily','bells','foxglove','geode','fan'][i]
            if sign<0:
                name=['bud','lamp','bells','spinel','lamp','carpet','foxglove','candle','waterlily','bells','foxglove','geode','fan'][i]
            # The high lantern sits on the far rail only. On the near
            # rail a low crystal or rose cannot eclipse a level blade.
            scale=([.66,.59,.78,.62,.56,.67][i] if sign>0 else (.74 if i!=4 else .93))
            prop(len(COURTS)+len(NESTS)+i,x,y,name,scale,sign==1)
    return out


def emit():
    with (ART/'scenery.json').open('w') as f:
        json.dump({'base':BASES,'lamps':LIGHTS,'props':layout()},f,indent=1)
    for room,x,y,key,z,flip in layout():
        assert (ART/('decor_'+key+'.png')).exists(),key


def bedding(terrain):
    """Mark the ground with lichen, embedded rubble, leaf litter and tiny
    blooms. Handled at bake time to keep the runtime sprite count low."""
    rng=Random(6013)
    U=rng.uniform
    R=rng.randint
    C=rng.choice
    d=ImageDraw.Draw(terrain)
    AX,AY=ANCHOR

    def colour(base,light):
        return tuple(max(3,min(244,round(x+light))) for x in base[:3])
    def pebble(x,y,size,c):
        dark=colour(c,-26)
        w,h=size,max(2,size*.62)
        d.ellipse((x-w-2,y-h+1,x+w+3,y+h+3),fill=colour(c,-33))
        a,b,e,f,g=(x-w,y),(x-w*.4,y-h),(x+w*.64,y-h*.96),(x+w,y+1),(x+w*.6,y+h)
        d.polygon([a,b,e,f,g,(x-w*.4,y+h)],fill=dark)
        d.polygon([a,b,e,(x+w*.52,y+.4),(x,y+1)],fill=c)
        d.line([a,b,e],fill=colour(c,17))
        d.line([e,f,g],fill=colour(dark,11))
    def sprig(x,y,c,size):
        for j in range(R(4,8)):
            q=U(-1.06,1.06)
            h=size*U(.48,1.35)
            tip=x+h*sin(q),y-h*cos(q)
            m=x+sin(q)*h*.19-1,y-h*cos(q)*.65
            d.line([(x,y+1),m,tip],colour(c,-23),3)
            d.line([(x,y),m,tip],colour(c,R(1,14)),1)
            d.line([((tip[0]*2+m[0])/3,(tip[1]*2+m[1])/3),tip],colour(c,R(13,25)))
    def flake(x,y,c):
        sign=C((-1,1))
        d.line([(x-2,y+2),(x+3,y+1)],colour(c,-50),2)
        d.polygon([(x-3,y+1),(x,y-1),(x+3,y-sign),(x+1,y+1)],c)
        d.line([(x,y-1),(x+1,y-1)],colour(c,25))
    surfaces=[(65,73,43),(48,55,66),(86,64,43),(37,68,61),(57,37,48),(42,71,49),(39,73,71),(42,49,71)]
    petals=[[(159,107,80),(134,117,64)],[(167,98,156),(132,77,166)],[(182,93,42),(185,123,53)],
            [(98,143,145),(132,125,94)],[(139,37,58),(168,64,67)],[(166,97,54),(178,133,66)],
            [(231,118,144),(248,173,136)],[(98,134,173),(116,98,148)]]
    for room,dx,dy,k,z,flip in layout():
        if room>=len(COURTS)+len(NESTS):continue
        region=room if room<len(COURTS) else [1,2,5][room-len(COURTS)]
        cx=AX+dx
        cy=AY+dy
        r,h,off=BASES.get(k,(33,15,12))
        if k=='crown':continue
        r*=z
        h*=z
        cy-=off*z*.54
        c=surfaces[region]
        for j in range(10+round(r*.42)):
            t=U(0,tau)
            s=U(.56,1.45)
            x=round(cx+cos(t)*(r+12)*s)
            y=round(cy+sin(t)*(h+8)*s)
            if not terrain.getpixel((x,y))[3]:continue
            base=colour(c,R(-14,12))
            for n in range(R(3,10)):
                q=x+R(-9,9)
                p=y+R(-4,4)
                w=R(2,7)
                d.ellipse((q-w,p-1,q+w,p+R(1,4)),colour(base,R(-24,-4)))
            if j%3==0:pebble(x,y,R(3,8),colour((74,72,78),R(-17,13)))
            else:sprig(x,y,base,U(6,19))
            if R(0,4)==1:
                for q in range(R(3,7)):
                    flake(x+R(-8,8),y+R(-6,4),colour(C(petals[region]),R(-29,21)))
        for j in range(round(r*.49)):
            x=round(cx+U(-1.2,1.2)*r+rng.gauss(0,36))
            y=round(cy+U(-1.2,1.2)*h+rng.gauss(0,20))
            if 0<x<terrain.width and 0<y<terrain.height and terrain.getpixel((x,y))[3]:
                flake(x,y,colour(C(petals[region]),R(-32,4)))
    # Petals blown across the roads nearest the tall trees.
    for i,angle in [(1,.44),(2,2.4),(4,.77),(5,.33),(6,-.52)]:
        u,v,w=COURTS[i]
        X,Y=project(u,v)
        for group in range(21):
            t=U(0,tau)
            radius=w*U(.62,1.19)
            cx=AX+X+cos(t)*radius
            cy=AY+Y+sin(t)*radius*.5
            for j in range(R(3,14)):
                dx=rng.gauss(0,20)
                x=round(cx+dx)
                y=round(cy+rng.gauss(0,7)+dx*sin(angle)*.34)
                if terrain.getpixel((x,y))[3]:flake(x,y,colour(C(petals[i]),R(-39,11)))


def gild(terrain):
    """Project the actual silhouettes into the ground mask. Save a small
    irradiance map for moving actors so their light follows the stone."""
    from scipy.ndimage import gaussian_filter
    import math
    bedding(terrain)
    from tidepool import paint as irrigate
    irrigate(terrain)
    w,h=terrain.size
    ax,ay=ANCHOR
    covers=np.zeros((h,w),np.float32)
    light=np.zeros((h,w,3),np.float32)
    textures={}
    for i,dx,dy,k,z,flip in layout():
        x=round(ax+dx)
        y=round(ay+dy)
        r,n,e=[q*z for q in BASES.get(k,(36,14,9))]
        y0=y-round(e)
        if k not in textures:
            textures[k]=Image.open(ART/('decor_'+k+'.png')).getchannel('A')
        alpha=textures[k]
        aw,ah=alpha.size
        # Shear in the same direction as character and enemy shadows.
        f=z*(-1 if flip else 1)
        skew=.48
        flatten=.31
        pad=round(aw*z*.52+ah*z*skew+16)
        depth=round(ah*z*flatten+22)
        box=(pad*2,depth)
        origin=round(e*.33)
        c0=-pad/f+aw*.5+origin*skew/(flatten*f)
        mat=(1./f,-skew/(flatten*f),c0,0,-1./(z*flatten),ah-e/z+origin/(z*flatten))
        patch=alpha.transform(box,Image.Transform.AFFINE,mat,Image.Resampling.BILINEAR)
        shade=patch.filter(ImageFilter.GaussianBlur(2.1))
        a0=x-pad
        b0=y0-origin
        left,right=max(0,a0),min(w,a0+2*pad)
        top,bottom=max(0,b0),min(h,b0+depth)
        c=covers[top:bottom,left:right]
        weight=.49 if k in BASES or k=='crown' else .34
        soft=patch.filter(ImageFilter.GaussianBlur(6.2))
        cast=(np.asarray(shade)*.66+np.asarray(soft)*.34)*(weight/255)
        c[:]=np.maximum(c,cast[top-b0:bottom-b0,left-a0:right-a0])
        def grid(X,Y,rx,ry):
            a=slice(max(0,round(Y-ry)),min(h,round(Y+ry+1)))
            b=slice(max(0,round(X-rx)),min(w,round(X+rx+1)))
            u=np.arange(b.start,b.stop,dtype='f')[None,:]
            v=np.arange(a.start,a.stop,dtype='f')[:,None]
            return (a,b),((u-X)/rx)**2+((v-Y)/ry)**2
        if k=='crown':r,n,y0=159,32,y-53
        region,g=grid(x,y0+e*.26,r*1.95,n*2.39)
        shadow=(np.maximum(0,1-g)**2)*.73
        a=covers[region]
        a[:]=np.minimum(.86,np.maximum(a,shadow)+a*shadow*.24)
        for u,v,hexcol,size,gain in LIGHTS.get(k,[]):
            # A wide pool below high windows, a more concentrated pool under petals.
            centerx=x+u*f
            centery=y0+min(41,-v*z*.16)
            radius=size*z*1.43
            region,g=grid(centerx,centery,radius,radius*.61)
            col=np.array(tuple(bytes.fromhex(hexcol)),dtype='f')
            power=1. if k not in ['wisteria','chapel','crown','coral'] else .61
            light[region]+=np.maximum(0,1-g)[:,:,None]**3*col*gain*power*.39
    for y in range(0,h,128):
        span=np.s_[y:y+128,:]
        region=(0,y,w,min(h,y+128))
        data=np.asarray(terrain.crop(region)).copy()
        c=data[:,:,:3].astype('f')
        shadow=covers[span][:,:,None]
        c=c*(1-shadow*np.array([.88,.84,.71]))+shadow*[5,7,17]
        # Texture is preserved in the lamplight, right down to the mortar.
        c+=light[span]*(.25+.75*np.clip(c/106,0,1.4))
        data[:,:,:3]=np.uint8(np.clip(c,0,255))
        terrain.paste(Image.fromarray(data),region)
    # Downsample only the lighting lookup. 16 screen units per texel.
    coeff=light.reshape(h//16,16,w//16,16,3).mean(axis=(1,3))
    shade=covers.reshape(h//16,16,w//16,16).mean(axis=(1,3))
    values=np.array([126,125,132])+coeff*.47-shade[:,:,None]*[47,40,31]
    colors=np.uint8(np.clip(gaussian_filter(values,(1.6,1.6,0)),0,255))
    Image.fromarray(colors).save(ART/'lightmap.png')


if __name__=='__main__':
    emit()
