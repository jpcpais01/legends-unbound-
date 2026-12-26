"""Fulgurites and ball lightning for the Wreck.

The return stroke lights the same ionised vein twice. Trunks form slowly,
forks race away, then only the cooling outline of the channel remains.
The thin arc from the yoke is painted along +X, point at the right.
"""
from math import sin, cos, pi, tau
import numpy as np
from random import Random
from PIL import Image, ImageDraw
from scipy.ndimage import gaussian_filter
import pigment

SIZE=(1536,1576)
# Each ramp is written without alpha blending two indexed colours
# together. The energy of a spark selects one of these exact inks.
FILAMENT=[(0,'180f45',0),(.09,'2c2596',58),(.19,'304cef',108),(.32,'218df9',172),
          (.44,'4ae0ff',213),(.62,'c5fcff',246),(.85,'fffce2',255),(1.,'fffff8',255)]
WICK=[(0,'25173d',0),(.1,'304b9a',77),(.23,'3d87c3',137),(.36,'5372f6',184),
      (.58,'6ed9ff',255),(.71,'bffbff',255),(.87,'ffdaff',255),(1.,'fffcdf',255)]
BURN=[(0,'18152d',0),(.13,'1e122b',43),(.36,'110d27',127),(.64,'0f0b20',197),
      (.84,'090b20',245),(.86,'371c30',255),(1.,'101125',255)]


def ink(grid,key,n=68):
    ramp=[]
    a=np.linspace(0,1,n)
    for channel in range(4):
        anchors=[(k,(*bytes.fromhex(color),alpha)[channel]) for k,color,alpha in key]
        ramp.append(np.rint(np.interp(a,*zip(*anchors))))
    table=np.array(ramp,dtype=np.uint8).T
    table[0]=0
    return Image.fromarray(table[np.rint(np.clip(grid,0.,1.)*(n-1)).astype('u1')])


def falloff(x,lo,hi):
    u=np.clip((x-lo)/(hi-lo),0.,1.)
    return (3.-2.*u)*u*u


def channel(a,b,r,depth,drag=.23):
    # A flash can hook back in height. Displace the midpoint in
    # the local perpendicular plane at progressively smaller scales.
    if depth<1:return [a,b]
    dx,dy=b[0]-a[0],b[1]-a[1]
    f=r.uniform(.347,.653)
    shear=r.uniform(-drag,drag)
    mid=(a[0]+dx*f-dy*shear,a[1]+dy*f+dx*shear)
    left=channel(a,mid,r,depth-1,drag*.96)
    right=channel(mid,b,r,depth-1,drag*.91)
    return left[:-1]+right


def filament(size,points,r,pivot=1.,stroke=1.,fingertips=22):
    width,height=size
    core=Image.new('L',size)
    twigs=Image.new('L',size)
    leaf=ImageDraw.Draw(twigs)
    pen=ImageDraw.Draw(core)
    for j in range(len(points)-1):
        heat=min(255,round(244*pivot*(.92+.19*r.random())))
        pen.line(points[j:j+2],heat,max(1,round(stroke*(2.15+.83*r.random()))))
        if j%5==1:pen.line(points[j:j+2],253,1)
    for j in range(fingertips):
        index=r.randrange(1,len(points)-2)
        p=points[index]
        side=-1 if r.random()<.5 else 1
        size=r.uniform(12.,69.)*stroke
        d=points[index+2][0]-p[0],points[index+2][1]-p[1]
        magnitude=max(.01,(d[0]**2+d[1]**2)**.5)
        v=d[0]/magnitude,d[1]/magnitude
        x,y=v[0]*size,v[1]*size
        end=(p[0]+x*.92-side*y,p[1]+y*.92+side*x)
        fork=channel(p,end,r,4,.236)
        amp=r.uniform(.41,.72)
        for k in range(16):
            heat=round(236.*(1.-k/17.)**.53*amp)
            leaf.line(fork[k:k+2],heat,2 if k<=1 and j%4 else 1)
        if j%3==0:
            s=fork[6]
            end=(s[0]+x*.54,s[1]+y*.42)
            leaf.line(channel(s,end,r,3,.36),60,1)
    veins=np.asarray(core,dtype='f')/255.
    sprigs=np.asarray(twigs,dtype='f')/255.
    x=veins+sprigs*.97
    fog=gaussian_filter(x,1.79)*.724+gaussian_filter(x,5.)*.618+gaussian_filter(x,15.)*.773
    return x+.84*fog,veins


def shaft(seed,echo):
    w,h=192,504
    r=Random(seed*28993+38992)
    points=[]
    for i in range(6):
        x=r.uniform(-29.,29.)+(-1)**i*r.uniform(7.,23.)
        points.append((96+x,i*77.+r.uniform(-23.,19.)))
    points+= [(r.uniform(78,127),445),(96,493)]
    route=[points[0]]
    for i,(p,end) in enumerate(zip(points,points[1:])):
        route.extend(channel(p,end,r,4,.224)[1:])
    if echo:
        # Keep the trunk. Burn out some of the first forks, and cast
        # out a few secondary leaders with a much thinner core.
        for j in range(1,len(route)-3):
            p=route[j]
            route[j]=p[0]+1.7*sin(j*.47)+.9*r.gauss(.0,1.),p[1]
        r=Random(1391243+seed*179)
    charge,core=filament((w,h),route,r,.79 if echo else 1.,.51 if echo else 1.16,22 if echo else 37)
    y,x=np.indices((h,w))
    charge*=falloff(x,1.,19.)*falloff(x,190.,174.)*falloff(y,1.,148.)*falloff(y,501.,492.)
    # An electric streamer above the wet boards. The condensed strike
    # against the deck is a separate animation timed by its own clock.
    return ink(charge,FILAMENT)


def chain(seed,lod=0):
    # Three inks for the same arc. A hairline drawn at the scale of
    # a ship's mast breaks into dots between two nearby opponents.
    w,h,stroke,forks=((384,96,.86,17),(192,80,.97,12),(96,48,.9,6))[lod]
    r=Random(seed*4391+65839)
    y,x=np.indices((h,w))
    knots=[(4,48),(70,r.uniform(28.,67.)),(115,r.uniform(33.,71.)),
           (221,r.uniform(28.,61.)),(290,r.uniform(31.,61.)),(379,48)]
    route=[knots[0]]
    for p,q in zip(knots,knots[1:]):
        route+=channel(p,q,r,4,.23)[1:]
    path=[(4+(u-4)*(w-9)/375.,h*v/96.) for u,v in route[::1<<lod]]
    charge,_=filament((w,h),path,r,.88,stroke,forks)
    charge*=falloff(y,1.,h*.15)*falloff(y,h-2.,h*.86)*falloff(x,1,6)*falloff(x,w-2,w-7)
    return ink(charge,WICK)


def impact(i):
    # Follow the vapor jets, retracing what the light filaments touched.
    w,h=256,196
    r=Random(900737)
    u=i/18.
    mask=Image.new('L',(w,h))
    d=ImageDraw.Draw(mask)
    at=(128,126)
    for j in range(28):
        t=(u-r.uniform(-.041,.19))/r.uniform(.611,.989)
        a=r.uniform(.0,tau)
        reach=r.uniform(51,119)
        upward=r.uniform(22.,105.)
        bend=r.uniform(-22.,22.)
        age=max(.0,min(t,1.))
        def p(f,o=.0):
            wave=1.-(1.-f)**2.4
            x=cos(a)*reach*wave+o+.96*bend*sin(pi*f)
            y=sin(a)*reach*.31*wave-upward*(f*3.47-3.49*f*f)
            return at[0]+x,at[1]+y
        shape=r.uniform(.023,.16)
        gain=r.uniform(.52,1.19)
        if t<.0 or t>1.:continue
        point=p(age)
        start=max(.0,age-shape)
        k=1.-age**1.8
        heat=round(min(253,245*gain*k))
        path=[p(f) for f in np.linspace(start,age,5)]
        d.line(path,heat,max(1,round(2.9*k)))
        d.line(path[-3:],min(254,round(heat*1.4)),1)
        if j%2==1 and k>.5:
            x,y=point
            d.polygon([(x-2,y),(x,y-6*k),(x+2,y),(x,y+4*k)],min(255,heat+42))
    # Vapor vents through the plank seams. The splinters peel
    # upward one by one, then the smaller sparks carry on alone.
    if u<.35:
        for j in range(11):
            a=r.uniform(.0,tau)
            height=r.uniform(17.,62.)
            launch=r.uniform(-.082,.041)
            speed=r.uniform(.171,.304)
            wing=r.uniform(16.,65.)*cos(a)
            radius=r.uniform(2.2,6.)+1.93*sin(2*a)
            age=max(.0,min((u-launch)/speed,1.))
            if age<=.0 or age>=1.:continue
            def q(f,side=.0):
                p=1.-(1.-f)**2.4
                dx=wing*p+6.*sin(f*3.1)
                dy=sin(a)*p*16.-height*p+8.*f*f
                return at[0]+dx+side*radius*(1.-age),at[1]+dy+side*wing*.057
            core=(1.-age)**.424
            heat=round(246*core)
            d.polygon([q(.0),q(age*.58,1.),q(age),q(age*.24,-1.)],heat)
            d.line([q(age*.33),q(age*.63),q(age)],round(255*core**.64),1)
    jet=np.asarray(mask,dtype='f')/255.
    y,x=np.indices((h,w))
    a=(x-at[0])**2
    b=(y-at[1])**2
    strike=(np.exp(-.0026*a-.0016*b)+np.exp(-.00051*a-.061*b)+np.exp(-.054*a-.00095*b))
    grid=jet+gaussian_filter(jet,1.7)*.8+gaussian_filter(jet,7.)*.79
    grid+=.88*strike*max(0.,1.-u*4.43)**1.13
    grid*=falloff(x,1.,15.)*falloff(x,254.,240.)*falloff(y,1.,17.)*falloff(y,194.,182.)
    return ink(grid,FILAMENT)


def mark(seed,lit):
    r=Random(820831+seed*519)
    im=Image.new('L',(192,144))
    d=ImageDraw.Draw(im)
    center=(96,72)
    for j in range(13):
        t=.11*j+tau*j/13+r.uniform(-.15,.15)
        radius=r.uniform(51.,81.)
        end=(96+cos(t)*radius,72+sin(t)*radius*.695)
        points=channel(center,end,r,4,.214)
        for k,(p,q) in enumerate(zip(points,points[1:])):
            u=k/15.
            d.line([p,q],round(245-166*u),max(1,round(4.2*(1.-u))))
            if k%4!=3:continue
            t+=r.uniform(-1.7,1.7)
            tip=q[0]+cos(t)*11.,q[1]+sin(t)*9.
            d.line(channel(q,tip,r,2,.29),round(161-83*u),1)
    x=np.asarray(im,dtype='f')/255.
    y,z=np.indices((144,192))
    fog=np.exp(-.00089*(z-96)**2-.0023*(y-72)**2)
    if lit:
        grid=x*.97+gaussian_filter(x,1.94)*.93+fog*.21
    else:
        grid=x+gaussian_filter(x,4.7)*1.13+fog*.63
    grid*=falloff(y,1,15)*falloff(y,142,129)*falloff(z,1,12)*falloff(z,190,181)
    return ink(grid,WICK if lit else BURN)


def main():
    page=Image.new('RGBA',SIZE)
    def place(im,x,y):
        box=im.getbbox()
        assert box and min(box[0],box[1],im.width-box[2],im.height-box[3])>=1, (x,y,box)
        page.paste(im,(x,y))
    for i in range(8):
        place(shaft(i//2,i%2),192*i,0)
        place(chain(i),384*(i%4),504+96*(i//4))
        place(mark(i//2,i%2),192*i,1284)
        place(chain(i,1),192*i,1448)
        place(chain(i,2),96*i,1528)
    for i in range(18):
        place(impact(i),256*(i%6),696+196*(i//6))
    pigment.publish(page,"squall")


if __name__=="__main__":
    main()
