"""The Ember Choir's falcon. Draw the same articulated flight from
sixteen bearings. Front and back fans overlap according to depth."""
from math import cos, sin, tau
from PIL import Image, ImageDraw

SIZE = 68
COUNT = 16
GOLD = ("240e2c", "4b1938", "882039", "c32b28", "fc4c1f", "ff8431",
        "ffbf39", "ffed6b", "fffaaa", "ffffed", "508ed4", "81ffff")
DEW = ("140c36", "271353", "4a2a8b", "474ad1", "3681ff", "21bcfd",
       "40eef4", "81ffff", "d9ffff", "ffffff", "fe753d", "ffff98")


def mix(p, q, amount):
    return tuple(a+(b-a)*amount for a,b in zip(p,q))


def cell(bearing, phase):
    # Right-handed local frame. Forward, starboard, height above back.
    ux, uy = cos(bearing), sin(bearing)
    def project(p):
        x,y,z = p
        d = uy*x+ux*y
        return (round(SIZE*.5+ux*x-uy*y),round(SIZE*.5+.695*d-.719*z))
    def depth(p):
        x,y,z = p
        return .719*(uy*x+ux*y)+.695*z
    pic = Image.new("L", (SIZE,SIZE))
    d = ImageDraw.Draw(pic)
    t = phase
    torso = 1.16*sin(t-.7)
    def feather(base, end, width, dark, tone, glow, edge, proportion=.56):
        x,y=project(base)
        a,b=project(end)
        dx,dy=a-x,b-y
        r=max(.8,(dx*dx+dy*dy)**.5)
        nx,ny=-dy/r,dx/r
        def at(u,v):
            return round(x+dx*u+nx*width*v),round(y+dy*u+ny*width*v)
        shell=[at(.0,-.52),at(proportion-.13,-1),at(.83,-.6),at(1.,.0),
               at(.66,.65),at(.27,.98),at(.0,.56)]
        d.polygon(shell,dark,outline=1)
        d.polygon([at(.0,-.3),at(.31,-.59),at(.79,-.56),at(.99,.0),
                   at(.61,.43),at(.26,.39)],tone)
        d.polygon([at(.07,.1),at(.61,-.3),at(.79,-.45),at(.94,.0),
                   at(.52,.14)],glow)
        d.line([at(.61,-.76),at(.84,-.4),at(1.,0)],edge)
    def roundel(p,r,pal):
        x,y=project(p)
        w,h=r
        d.ellipse((x-w,y-h,x+w,y+h),pal[0],outline=1)
        if w>=2 and h>=2:
            d.ellipse((x-w+1,y-h+1,x+w-1,y+h-1),pal[1])
            d.ellipse((x-w+2,y-h+1,x+w-1,y),pal[2])
    def tail():
        for i in (-2,2,0):
            end=(-21.-abs(i)*2.8+1.6*cos(t+i*.71),i*(2.9+.56*cos(t-.26)),
                 -1.+1.9*sin(t-abs(i)*.27)+abs(i)*1.3)
            feather((-4.,i*.62,torso),end,2.8,2,4 if i else 5,6 if i else 8,9)
    def body():
        base=project((-9,0,torso))
        front=project((7,0,torso+1))
        d.line((base,front),1,10)
        d.line((base,front),3,8)
        d.line((base,front),5,6)
        for k in (-6,-2,2,5):
            roundel((k,0,torso+(k+4)*.1),(3 if k<0 else 4,4),
                    (2,4,6 if k>=2 else 5))
        neck=project((3,0,torso+4))
        d.line((neck,project((-6,0,torso+3))),7,2)
        d.line((neck,project((-2,0,torso+3))),8)
    def head():
        lift=torso*.65
        eye=(9,0,lift+3)
        # A downward hook, streaked eye mask and upturned crest.
        for side in [-1,1]:
            feather(eye,(2,4.2*side,10+lift),2.6,2,4,6,8)
        roundel(eye,(5,5),(2,5,7))
        x,y=project(eye)
        f=1 if ux>=0 else -1
        if uy>-.58:
            tip=project((17,0,lift+1))
            end=project((16,0,lift-2))
            d.polygon([(x-2*f,y+1),(x+3*f,y-1),tip,end,
                       (x+4*f,y+3),(x+1*f,y+4)],3,1)
            d.line([(x+2*f,y),(x+4*f,y+1),tip],8,2)
            d.point(tip,9)
        for side in [-1,1]:
            forward=ux*side
            if forward<-.4 or uy<-.8:continue
            base=project(((11 if abs(ux)>.52 else 10),3.4*side,lift+4.8))
            px,py=base
            d.line((project((6,4.8*side,lift+5)),(px+f,py+1)),2,3)
            d.line(((px-f,py-1),(px,py),(px+f,py)),1,2)
            d.line(((px-f,py-1),(px,py)),12)
            d.line((project((7,4.2*side,lift+7)),(px+f,py-2)),9)
        if uy<-.35:
            d.line([(x,y-4),(x,y-1),(x-3*f,y+1)],8)
    def wing(side):
        # The elbow leads the wrist. The primaries trail both and
        # draw closer together on the way back up.
        root=(1.,side*2.,torso+2.)
        back=(1.-cos(t-.55))*.5
        a=sin(t)*.93+.19
        elbow=(-2.-back*1.7,side*(3.+7.*cos(a)),3.+7.*sin(a))
        b=sin(t-.39)*1.08+.07
        wrist=(5.-back*4.,elbow[1]+side*7.8*cos(b),elbow[2]+7.8*sin(b))
        def plume(j):
            angle=sin(t-.77-j*.082)*1.20-.16
            tip=(wrist[0]+4.-j*4.05-back*5.,
                 wrist[1]+side*((14.-j*1.52)*cos(angle)+.48),
                 wrist[2]+(14.-j*1.38)*sin(angle))
            base=mix(wrist,elbow,j*.22)
            return base,tip
        inside=(elbow[0]-7.,side*8.,elbow[2]-.6)
        hull=[root,(root[0]-8.,root[1],root[2]),inside,plume(3)[1],
              plume(1)[1],plume(0)[1],wrist]
        d.polygon([project(p) for p in hull],3,1)
        for j in range(3,-1,-1):
            base,tip=plume(j)
            feather(base,tip,3.4,2,4,5 if j>1 else 6,
                    8 if j<2 else 7)
        hand=[root,(root[0]-6.,root[1],root[2]),inside,mix(elbow,plume(2)[1],.54),
              mix(wrist,plume(1)[1],.31),wrist]
        d.polygon([project(p) for p in hand],3,outline=2)
        for i in [3,2,1]:
            d.line([project(p) for p in (root,elbow,wrist)],[8,6,5][i-1],i+1)
        d.line([project(p) for p in (root,elbow,wrist)],9)
        x,y=project(wrist)
        d.polygon([(x-2,y),(x,y-3),(x+2,y),(x,y+3)],6,4)
        d.point((x,y),9)
    parts=[(depth((-14,0,torso)),tail),(depth((0,0,torso)),body),
           (depth((10,0,torso+3.)),head)]
    for s in (-1,1):
        up=sin(t-.35)
        parts.append((depth((.0,12.*s,4.+9.*up)),lambda k=s:wing(k)))
    for _,paint in sorted(parts,key=lambda p:p[0]):
        paint()
    assert pic.getbbox()[0]>0 and pic.getbbox()[1]>0 and max(pic.getbbox())<SIZE
    return pic


def palette_page():
    result=Image.new("L",(SIZE*16,SIZE*COUNT*2))
    for k in range(COUNT):
        for h in range(16):
            p=cell(h*tau/16,k*tau/COUNT)
            result.paste(p,(SIZE*h,SIZE*k))
            result.paste(p.point(lambda x:x+12 if x else 0),(SIZE*h,SIZE*(COUNT+k)))
    img=Image.new("P",result.size)
    img.paste(result)
    img.putpalette(b''.join(bytes.fromhex(c) for c in ("000000",)+GOLD+DEW))
    img.info["transparency"]=0
    return img.convert("RGBA")


def paint():
    import pigment
    pigment.publish(palette_page(),"firebird")


def sounds():
    import numpy as np
    from music import time, env, noise, phase, step, TAU
    from resonance import start_bank
    from eastwind import close

    r=start_bank(70054)
    t=time(.854)
    # A muted rustle rises into a split cry on release.
    n=step(t/.31)
    f=493.+731.*n+21.*n*np.sin(84.*t)-816.*step((t-.285)/.347)
    x=noise(t,715,4125)*env(t,.008,.072,.149)*.203
    for at,k in ((.0,.73),(.051,.62),(.159,.91),(.279,1.),(.465,.58)):
        x+=noise(t,178,1501)*env(t,at,.019,.042)*k
        x+=noise(t,1648,5876)*env(t,at+.013,.009,.041)*k*.34
    for i,weight in enumerate((.34,.069,.021)):
        x+=np.sin(phase(f*(i+1)))*env(t,.057,.086,.211)*weight
    x+=np.cos(phase(119.+173.*np.exp(-22.*np.maximum(t-.285,.0))))*env(t,.278,.003,.088)
    close("flight",x,-24.,.41)
    # Light ash riding the two sides of the broken spell.
    t=time(.51)
    x=noise(t,291.,3318.)*env(t,.0,.0013,.064)
    x+=np.sin(phase(94.+138.*np.exp(-44.*t)))*env(t,.0,.001,.076)*1.5
    for i in range(13):
        at=r.uniform(.01,.219)
        x+=noise(t,1029.,7406.)*env(t,at,.001,.021)*r.uniform(.12,.5)
    for i in range(5):
        h=r.uniform(700.,2397.)
        x+=np.sin(t*h*TAU)*env(t,r.uniform(.011,.096),.0014,.064)*.132
    close("ashfall",x,-23.,.29)


if __name__=="__main__":
    paint()
    sounds()
