"""One seamless mask for the fracture of the guardians.

Etch a coarse sheet of irregular polygons on a smaller scale of chips.
Both cling to the pigment of the part even when a wrist or wing turns.
"""
from pathlib import Path
import numpy as np
from PIL import Image,ImageDraw
from math import cos,sin,pi,tau
import atelier as A
from atelier import off,mid,trunk,dot,poly,line,band,LEAF,SEA,BRASS,MOSS
import pigment
from scipy.spatial import cKDTree
from scipy.ndimage import gaussian_filter

ART=Path(__file__).resolve().parents[1]/"art"


def fracture():
    rng=np.random.default_rng(907414717)
    side=256
    y,x=np.indices((side,side))
    u=x+8.1*np.sin(y*np.pi*4./side)
    v=y-7.3*np.sin(x*np.pi*2./side)
    uv=np.column_stack((u.ravel()%side,v.ravel()%side))
    uv=np.minimum(uv,side-1.e-7)
    def cells(count):
        seeds=rng.uniform(0.,side,(count,2))
        d,k=cKDTree(seeds,boxsize=side).query(uv,k=2)
        value=rng.uniform(.09,.98,count)[k[:,0]]
        edge=np.minimum(1.,(d[:,1]-d[:,0])*.77)
        return (value*(.58+.42*edge)).reshape(side,side)
    main=cells(407)
    fine=cells(1857)
    wind=gaussian_filter(rng.normal(size=main.shape),3.8,mode="wrap")
    energy=main*.86+fine*.102+wind*.47
    # Uniformly distributed coverage. Two offset rows of platelets catch
    # light as each piece cracks open, then vanish over the same duration.
    order=np.argsort(energy.ravel(),kind="stable")
    data=np.zeros(side*side,dtype=np.uint8)
    data[order]=np.linspace(3,252,len(order)).round().astype(np.uint8)
    return Image.fromarray(data.reshape((side,side)))


PETAL=A.palette("221434 392057 6a297c bc3a88 ec6aab ff98b6 fffbcd")
CYAN=A.palette("192242 1f4561 207291 29a7bc 72dbd2 b0ffe4 fffff2")
GOLD=A.palette("281834 743542 c9653e f19847 ffd376 fff8aa fffffa")
WIDTH,HEIGHT=158,126
ROOT=(77,106)


def grow(t,lo=0.,hi=1.):
    v=max(0.,min(1.,(t-lo)/(hi-lo)))
    return v*v*(3.-2.*v)


def leaflet(start,end,r,pal,roll=0):
    if r<.52:return
    q=band(start,end,r)
    edge=[start,q(.23,-.83+roll*.62),q(.58,-.87+roll),end,
          q(.61,.71+roll),q(.24,.56+roll*.63)]
    poly(pal[2],*edge,edge=pal[0])
    poly(pal[4],start,q(.26,-.77),q(.55,-.61+roll),end,q(.44,roll))
    line(pal[5],q(.17,roll*.3),q(.54,roll-.15),q(.96,0))
    line(pal[6],q(.31,-.77+roll*.69),q(.57,-.8+roll),end)
    if r>3:
        line(pal[3],q(.29,.27),q(.44,roll),q(.42,roll+.48))
        line(pal[5],q(.47,roll),q(.7,roll+.22))


def cup(center,r,pal,v,turn):
    if r<1.:return
    x,y=center
    # Five long sepals open below the second tier of pointed petals.
    petals=[]
    for layer,count in enumerate((5,5)):
        for j in range(count):
            angle=j*tau/count+.38*turn+layer*.626
            z=sin(angle)
            spread=(.31+.93*v)*(1.-.315*layer)
            tip=(x+cos(angle)*r*spread,
                 y+r*(z*.45*spread-.97+.63*v-.17*layer))
            petals.append((z+.167*layer,tip,layer))
    for z,tip,layer in sorted(petals):
        if z>0:continue
        leaflet(center,tip,r*(.39-.173*layer),pal,turn*.17)
    oval=off(center,0,-r*(.27+.11*(1.-v)))
    for i in range(-2,3):
        q=off(oval,(i-.2)*r*.133,-(.83-.138*abs(i))*r*v)
        line(BRASS[3],center,q,w=2)
        line(GOLD[5],oval,q)
        dot(GOLD[7],q,1.3,1.9)
    for z,tip,layer in sorted(petals):
        if z<=0:continue
        leaflet(center,tip,r*(.39-.173*layer),pal,-turn*.23)
    dot(pal[5],off(center,0,-.08*r),r*.17,r*.11)
    dot(GOLD[7],off(center,-1,-1))
    dot(pal[6],off(center,r*.17,-.37*r))


def flower(t):
    sheet=Image.new("RGBA",(WIDTH,HEIGHT))
    A.pen=ImageDraw.Draw(sheet)
    A.ANCHOR=ROOT
    v=grow(t,0.,.54)
    # A rosette of curled, glaucous foliage and a splayed root fan.
    stems=[(-1,-51,-37,.101,8.,PETAL),(1,49,-49,.21,9.,CYAN),
           (0,5,-82,-.01,13.,PETAL),(-1,-20,-64,.195,6.,GOLD),
           (1,24,-33,.13,7.5,PETAL)]
    if v>.021:
        dot(LEAF[1],(0,0),18.*v,6.*v)
        for i in range(11):
            a=i*tau/11-.2
            q=(v*(24.+8.*sin(4.*i))*cos(a),v*(15.*sin(a)-4.))
            trunk(MOSS,(0,0,3.*v),(*off(mid((0,0),q),-2,-1),1.81*v),(*q,.2))
            if i%2:leaflet(q,off(q,8.*cos(a)*v,-9.*v),4.*v,LEAF,.4*cos(a))
    for j in range(9):
        a=j*2.399
        n=grow(t-j*.014,.0,.32)
        q=(n*cos(a)*(37.+7.*sin(a)),n*18.*sin(a)-16.*n)
        leaflet((0,-4),q,7.*n,SEA if j%3 else LEAF,.4*cos(a))
    for j,(sign,bx,by,delay,scale,pal) in enumerate(stems):
        k=grow(t,delay,.58+delay*.66)
        if k<.03:continue
        wind=sin(7.*t+.37*j)*k*k*3.
        reach=bx*k+wind
        y=by*k
        edge=[(0.,-1.,4.7*k)]
        for i in range(1,11):
            u=i/10.
            x=reach*(u+.134*sin(u*tau))+cos(u*5.+j)*u*k*2.
            edge.append((x,y*u-max(0.,1.-k)*k*6.,k*(3.25-2.27*u)))
        trunk(LEAF,*edge)
        line(MOSS[6],*[off(p,-1,0) for p in edge[2:6]])
        for i in (3,5,7,8):
            side=1 if (i+j*3)%4<2 else -1
            q=edge[i][:2]
            growth=grow(k,i*.055,.53+i*.055)
            target=off(q,side*(15.-i*.76)*growth,-(9.+sin(i)*5.)*growth)
            leaflet(q,target,(5.1-.27*i)*growth,MOSS if j%2 else LEAF,.21*side)
        origin=edge[-1][:2]
        rosette=grow(t,.27+delay,.675+delay)
        open_v=grow(t,.445+delay,.83+delay*.7)
        cup(origin,scale*rosette,pal,open_v,sign or .65)
    for j in range(6):
        w=grow(t-j*.014,.12,.43)
        q=(w*(j-2.5)*13.,w*((-1.)**j*8.-6.))
        leaflet((0,6),q,6.*w,LEAF if j%2==0 else SEA,.41*sin(j))
    for j in range(13):
        a=j*2.45
        f=grow(t,.15+.17*sin(a),.44)
        x,y=f*33.*cos(a),f*13.*sin(a)
        if f>.2:dot(MOSS[5+(j%3)],(x,y),1.02)
    A.ANCHOR=(224,240)
    return sheet


def growth():
    result=Image.new("RGBA",(WIDTH*8,HEIGHT*5))
    for j in range(40):
        sprig=flower(j/39.)
        box=sprig.getbbox()
        assert not box or (box[0]>=1 and box[1]>=1 and box[2]<WIDTH and box[3]<HEIGHT),box
        result.paste(sprig,(WIDTH*(j%8),HEIGHT*(j//8)))
    return result


if __name__=="__main__":
    fracture().save(ART/"fracture.png")
    pigment.publish(growth(),"regrowth")
