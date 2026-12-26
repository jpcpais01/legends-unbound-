"""Light in the growth planes of the Spire's amber and purple quartz.

All colouring is local to the individual cut. The detached picture is
stamped into the scenery before the jeweller sets the bronze collars.
"""
from math import ceil, hypot
from random import Random

import numpy as np
from PIL import Image, ImageDraw


SOURCES = {"reactor", "kiln", "amber", "purple", "bud", "geode", "flint", "spinel"}
SUN = "180f22 30152a 512030 6d2e2c 963b22 b25920 d27b24 ea9c32 fabc43 ffd76b fff6b4 fffff2"
VEIL = "120c24 231137 361643 511d62 592587 7733aa 983fba b553db d482f1 ebadfa ffdffe ffffff"


def ramp(colors):
    return np.array([list(bytes.fromhex(value)) for value in colors.split()], dtype=np.uint8)


def cut(surface, x, y, tx, ty, radius, amber, bias=0):
    """Asymmetric chisel point, growing triangular inclusions and cracks."""
    dx, dy = tx-x, ty-y
    h = hypot(dx, dy)
    if h < .01:
        return
    size = int(ceil(radius*1.3+6))
    left = int(min(tx,x))-size
    top = int(min(ty,y))-size
    w = int(abs(dx))+2*size
    b = int(abs(dy))+2*size
    rng = Random(f'{tx}/{ty}/{radius}/{amber}')
    dye = ramp(SUN if amber else VEIL)
    colours = [tuple(row) for row in dye.tolist()]
    outline = (15, 11, 27)
    # A long point forms in a different environment to one crushed up
    # against another rock. Rotate the cut a little, even within a fan.
    pitch = rng.uniform(-.135,.19)
    split = rng.uniform(-.27,.043)
    shoulder = rng.uniform(.536,.699)
    a, d = (rng.uniform(.61,.74), -.89), (rng.uniform(.65,.79), .92)
    b1 = (shoulder,split-.27)
    c = (rng.uniform(.56,.74),.38+split*.39)
    foot = [(-.03,-.73),(.01,split-.29),(.076,.41+split*.46),(.042,.77)]
    crown = [a,b1,c,d]
    topmost = (1.,.0)
    chiselled = (rng.uniform(.9,.965), pitch*.42)
    nx, ny = -dy*radius/h, dx*radius/h

    def pt(k):
        u,v = k
        return round(x-left+dx*u+nx*v),round(y-top+dy*u+ny*v)

    def mix(p,q,t):
        return (p[0]+(q[0]-p[0])*t,p[1]+(q[1]-p[1])*t)

    # Work in the mineral's own coordinates. Each side intercepts the
    # same former tip at a different depth due to total internal reflection.
    yy,xx=np.mgrid[0:b,0:w].astype('f')
    px,py=xx+left-x,yy+top-y
    U=(px*dx+py*dy)/(h*h)
    V=(py*dx-px*dy)/(h*radius)
    seed=rng.random()*6.2
    scratch=np.sin(U*7.+seed)*.031+np.cos(V*13.+seed)*.014
    ripple=np.sin(14.*U+2.7*V+seed)*.32
    # Quiet areas inside each plane are important at display size. The
    # strata read as steps of colour even in a half-size field guide.
    salt = rng.uniform(-.19,.28)
    sunward = max(-1.,min(1.,dx/h-.23))
    mass = 1.13*U+.23*V+salt+1.11*bias-.39
    glass = Image.new("RGBA",(w,b))
    pen = ImageDraw.Draw(glass)
    border = [pt(k) for k in foot+crown[-1:]+[topmost,a]]
    pen.polygon(border,outline)
    pen.line(border+[border[0]],outline,width=4 if radius>13 else 3,joint='curve')

    def pane(vertices, illumination):
        area=Image.new("L",(w,b))
        ImageDraw.Draw(area).polygon([pt(k) for k in vertices],255)
        index=np.clip(np.floor(illumination+.5),1,11).astype(np.int32)
        glass.paste(Image.fromarray(dye[index]),(0,0),area)

    def side(index,u,v):
        # Coordinates along and across one surface.
        return mix(mix(foot[index],crown[index],u),mix(foot[index+1],crown[index+1],u),v)

    def stroke(k,points,weight=1):
        col=colours[k] if isinstance(k,int) else k
        pen.line([pt(p) for p in points],fill=col,width=weight)

    def chip(k,points):
        pen.polygon([pt(p) for p in points],fill=colours[k])

    planes = [5.11+.53*sunward,3.76-.49*sunward,2.3-.17*sunward]
    slopes = [-.285,.247,.167]
    for j in range(3):
        q = U-V*slopes[j]
        phantom=U+.256*np.abs(V-.14)+scratch*.5
        heat=mass+planes[j]+(1.7-j)*.46*V+ripple
        heat+=np.where(q<.32, -.69,.18)
        heat+=np.where((phantom>.39)&(phantom<.51),.83,-.1)
        heat+=np.where(q>.59,-.84,.0)
        heat+=np.where(U<.12,-1.34,.0)
        heat+=np.where((phantom>.54)&(phantom<.562),1.27,.0)
        pane([foot[j],crown[j],crown[j+1],foot[j+1]],heat)
        # A double cleave inside the stone. The break is bright where
        # it meets an arris and darkens in the middle of the crystal.
        p=lambda u,v:side(j,u,v)
        k=5-j
        t=rng.uniform(.31,.67)
        chip(k+1,[p(.1,.12),p(t,.13),p(t+.083,.72),p(t-.133,.44)])
        chip(k-1,[p(.02,.85),p(t-.076,.29),p(.18,.93)])
        if j!=1 or radius>=12:chip(k+1,[p(t+.083,.72),p(.953,.057),p(.816,.185)])
        if radius>10:
            stroke(k+2,[p(.273,.05),p(.712,.06)])
            stroke(k+1,[p(.89,.43),p(.962,.42)])
            stroke(k-1,[p(.57,.65),p(.74,.67)])
        if j==1:
            chip(7,[p(.91,.03),p(.797,.53),p(.709,.171)])
            chip(3,[p(.827,.63),p(.899,.51),p(.705,.934)])
        for k in range(2 if radius>17 else int(radius>=11 and j!=2)):
            t=rng.uniform(.26,.86)
            u=rng.uniform(-.16,-.052)
            cutline = [p(t,.027),p(t+u*.36,.24),p(t+u*.31,.34),p(t+u,.73)]
            stroke(3+j,cutline)
            stroke(8-j,cutline[:2])
            if radius>17:
                stroke(7-j,[p(t-.01,.017),p(t-u*.55,.218),p(t-u*.612,.27)])
                stroke(6-j,[cutline[-2],p(t+u*.774,.496),p(t+u*.892,.639)])
        if radius>11:
            for n in range(round(radius*.21)):
                t=rng.uniform(.18,.9)
                v=rng.uniform(.12,.89)
                stroke(rng.choice((4,5,7,9))-j,[p(t,v),p(t+rng.uniform(.002,.06),v)])

    # The long axis is a warm scattering volume. The cap reflects cool
    # daylight and a second, fainter image of the broken front edge.
    light = 2.57*U+mass*.82+.45*np.cos(5*V-2.6*U)+ripple-.35
    for j in range(3):
        k = (5.74,4.32,1.98)[j]+pitch
        pane([crown[j],topmost,crown[j+1]], k+light+(.19-j)*V)
    chip(8 if bias>=0 else 6,[a,mix(topmost,a,.22),mix(b1,a,.27)])
    chip(7,[c,mix(b1,c,.77),mix(c,topmost,.6)])
    chip(5,[c,mix(d,c,.44),mix(c,topmost,.38)])
    chip(9,[chiselled,topmost,mix(c,topmost,.8)])
    stroke(6,[foot[0],a,topmost])
    stroke(8,[mix(foot[1],b1,.34),b1,topmost])
    stroke(9,[mix(foot[2],c,.23),c,topmost])
    stroke(5,[mix(foot[3],d,.49),d,topmost])
    stroke(7+bias,crown)
    stroke(9,[mix(a,b1,.32),b1,mix(b1,c,.38)])
    stroke(9+bias,[mix(foot[1],b1,.64),mix(foot[1],b1,.78)])
    stroke(8,[mix(d,c,.77),c,mix(foot[2],c,.94)])
    stroke(11,[topmost,mix(topmost,a,.64)],2 if radius>14 else 1)
    stroke(10,[topmost,mix(topmost,d,.47)])
    if radius>12:
        for tip,minor in ((b1,c),(c,d)):
            stroke(10,[mix(tip,minor,.146),tip,mix(tip,topmost,.09)])
        u,v=pt(b1)
        pen.line((u-1,v,u+2,v),colours[11])
        pen.line((u,v-3,u,v+2),colours[11])

    surface.paste(glass,(left,top),glass)
