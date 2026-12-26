"""Bellwater's wind-pruned coral cherry.

Broad planes of plum shade break into sunlit sprays of five-petal flowers.
The red streamers suspended between the two boughs are votive ribbons.
"""
from math import sin, cos, pi, tau
import scenery as s
import botany as garden
from scenery import curve, morph, line, poly, tube, oval, dot, pt, gem, glow, mix
from botany import rng, R, U, C

HEART = ['130e1c','201626','342031','4e2d38','7e4646','b16857','d49873']
PLUM = ['140f21','291831','3c1f37','602441','8c2f4b','bd4358','ea6765','ffa474','ffe1a1']
CORAL = ['1c1323','39162e','612338','8d3746','bf4247','e56453','ff885a','ffb574','ffe9bd']
METAL = ['180f1a','3a1c24','623135','985139','bf8645','f8ba6e','fff0b0']


def bloom(x,y,d,buds,t):
    # The outer petal pairs break the top contour.
    a=U(0,pi)
    for k in range(5):
        angle=a+tau*k/5.
        dx,dy=cos(angle),sin(angle)*.83
        tip=pt(x+d*dx,y+d*dy)
        a1=pt(x+d*(dx*.66-dy*.48),y+d*(dy*.66+dx*.44))
        a2=pt(x+d*(dx*.57+dy*.39),y+d*(dy*.57-dx*.4))
        shade=min(8,t+int(dy<-.34))
        poly([(x,y),a1,tip,a2],buds[shade],None)
        if k%2==1:line([a1,tip],buds[max(2,shade-1)])
    dot(x,y,CORAL[8])


def spray(x,y,w,h,tone,buds):
    # Long groups of cool foliage on the sheltered sides, then warm,
    # angular plumes of flowers pointed toward the west.
    def mark(dx,dy):
        return pt(x+dx*w,y+dy*h-dx*h*.23+cos(4.*dx)*h*.15)
    for j in range(15):
        dx=U(-.82,.82)
        dy=U(-.51,.44)*(1.-dx*dx)
        b=U(.15,.43)
        q=max(1,int(tone-1.6*dy-1))
        oval(*mark(dx,dy),w*b,buds[q],h*b*1.12)
    leaves=[]
    for i in range(round(w*h*.064)):
        a=U(0,tau)
        r=U(.0,1.08)**.54
        dx=r*cos(a)
        dy=.87*sin(a)*r
        q=int(tone+.8-dy*1.35+U(-1.16,.94)-dx*.55)
        q=min(6,max(1,q))
        leaves.append((q,*mark(dx,dy)))
    for q,u,v in sorted(leaves,key=lambda k:-k[2]):
        d=R(5,12)
        top=R(2,6)
        crest=(u+d*.39,v-top)
        poly([(u-d,v+1),(u-d*.38,v-2),(u,v-1),crest,(u+d*.67,v-top+1),
                (u+d*.52,v-1),(u+d,v-1),(u+d*.37,v+2),(u-d*.17,v+3)],buds[q],None)
        if R(1,3)!=1:line([(u-d+1,v+1),(u-1,v-1),crest],buds[q+1])
        if R(1,4)==1:
            line([(u-2,v+2),(u+3,v+1)],buds[q-1])
            dot(u+3,v-3,buds[q+2])
    for j in range(round(w*h*.0119)):
        x1=U(-.92,.94)
        y1=U(-.86,.46)*(1.-.42*x1*x1)
        a,b=mark(x1,y1)
        q=round(tone-y1+.6)
        if j%3==0:
            line([(a-6,b+4),(a-2,b+1),(a+2,b),(a+5,b-3)],buds[q-1])
            bloom(a,b,R(2,4),buds,q+1)
            bloom(a+4,b-4,R(2,3),buds,q+1)
        else:
            oval(a,b,1.5,buds[q],1)
            dot(a+2,b-2,buds[q+1])


def prayers(path):
    cord=[curve(path,i/44) for i in range(45)]
    line(cord,METAL[0],4)
    line(cord,METAL[3],2)
    for j in range(1,44,2):
        line([cord[j-1],cord[j]],METAL[5])
    for j in [5,10,14,28,33,38]:
        x,y=cord[j]
        c=CORAL if j%3 else PLUM
        gem(x,y+3,4,4,METAL[5])
        d=U(14,32)
        poly([(x-4,y+6),(x+3,y+5),(x+5,y+d),(x+2,y+d-2),(x,y+d+3)],c[4])
        line([(x-2,y+7),(x-1,y+14),(x+.5,y+d-1)],c[6])
        for k in [9,12,16]:dot(x+1,y+k,METAL[5])
    x,y=cord[21]
    line([(x,y),(x,y+21)],METAL[2],4)
    line([(x-1,y),(x-1,y+21)],METAL[5])
    for k in range(3):gem(x,y+6*k,3,4,METAL[5])
    gem(x,y+34,16,24,METAL[4])
    gem(x,y+34,11,19,garden.TIDE[3])
    gem(x,y+34,8,15,garden.TIDE[5])
    gem(x,y+34,3,9,garden.TIDE[7],None)
    for i in (-1,1):
        for k in (22,45):
            line([(x+i*16,y+34),(x+i*21,y+k),(x+i*14,y+k+1)],METAL[1],3)
            line([(x+i*15,y+34),(x+i*21,y+k)],METAL[5])
        for k in (2,7):
            line([(x,y+53),(x+i*k,y+76-k*1.4)],CORAL[4],2)
    gem(x,y+60,4,6,METAL[5])
    glow(x,y+34,32,'4aeef9',.48)
    return pt(x,y+34)


def elder():
    garden.begin(536,434,"coral")
    limb=[
        (27,[(261,392),(206,304),(366,285),(308,206),(381,206),(446,190)]),
        (23,[(278,385),(215,295),(346,261),(213,178),(252,122),(156,124)]),
        (15,[(263,320),(303,252),(229,257),(131,257),(117,211),(72,235)]),
        (13,[(280,290),(339,243),(280,126),(372,174),(445,120)]),
        (10,[(271,208),(270,147),(212,139),(86,196),(125,162)]),
        (8,[(270,215),(242,169),(351,180),(299,76),(359,92)]),
        (8,[(303,200),(318,102),(237,131),(224,91),(266,51)]),
        (8,[(261,304),(221,325),(198,250),(177,294),(132,268)]),
        (7,[(317,240),(406,219),(368,206),(439,158),(475,160)]),
        (5,[(245,190),(227,134),(134,117),(186,65)]),
        (6,[(257,185),(204,178),(212,250),(117,210)]),
        (4,[(198,248),(159,199),(195,167),(142,151)]),
    ]
    ends=[]
    for j,(_,p) in enumerate(limb):
        x,y=p[-1]
        ends.append((x,y))
        spray(x-8,y+7,41,23,1,PLUM)
    for j,(r,p) in enumerate(limb):
        tube(p,(r,.96),HEART)
        for k in range(5):
            u=.18+.137*k+U(-.06,.084)
            side=(-1)**k
            a=curve(p,u)
            x,y=b=curve(p,u+.11)
            tip=(x+side*R(18,44),y-R(3,31))
            tube([a,b,(x+side*5,y-17),tip],(min(4.5,r*.38),.53),garden.OLD)
            if k%2:
                garden.fan(*tip,.32,garden.JADE)
                for dx in [-4,0,6]:bloom(tip[0]+dx,tip[1]-R(1,9),3,CORAL,R(4,6))
            else:
                tube([morph(b,tip,.6),(x+side*18,y+12),(x+side*23,y+9)],(1.7,.32),HEART)
        if j<4:
            for t in (.26,.33,.41,.69):
                x,y=curve(p,t)
                tube([(x-7,y+3),(x-11,y-6),(x+3,y-17),(x,y-21)],(2.7,.6),garden.OLD)
                garden.fan(x-5,y-5,.38,garden.JADE)
    # Braided roots around the base of the terrace.
    for j in range(13):
        v=(-1)**j
        z=R(46,102)
        q=393+R(-8,23)
        b=R(373,397)
        p=[(259+v*R(3,15),R(331,363)),(254+v*12,b),(268+v*47,b-7),
           (263+v*39,399),(269+v*(z-19),q-4),(269+v*z,q)]
        tube(p,(R(7,15),1.),HEART if j%3 else garden.OLD)
        if j%2==0:garden.fan(*p[-2],.54)
    # Two narrows in the crown preserve the outline of the bell.
    tube([(293,257),(324,249),(347,221),(338,207)],(5,.7),HEART)
    tube([(412,202),(439,217),(451,217),(469,196)],(3,.7),HEART)
    prayers([(325,242),(390,285),(452,204)])
    for i in range(23):
        angle=i*tau/23
        x=268+cos(angle)*U(43.,80.)
        y=386+sin(angle)*U(14.,21.)
        garden.fan(x,y,U(.28,.61),garden.JADE)
        if i%4==0:garden.lily(x,y,7,garden.HEATHER)
    for i in range(4):
        k=357+5*i
        line([(233,k-15),(248,k-8),(269,k-6),(280,k-13)],METAL[2],4)
        line([(233,k-16),(249,k-9),(266,k-7),(280,k-14)],METAL[5])
    gem(252,357,9,13,METAL[4])
    gem(252,356,6,9,garden.TIDE[4])
    gem(251,355,3,6,garden.TIDE[6],None)
    # Sheltered clusters, swept tips and the reflected gold rim.
    for i in [3,0,7,10,11,9,2,4,1,8,5,6]:
        x,y=ends[i]
        for j in range(4):
            u=x+R(-29,22)
            v=y+R(-12,11)+12-j*7
            scale=min(1.,(u-11)/68.,(520.-u)/68.)
            if scale<.43:continue
            if (i==6 and v<32) or i==8 and u>475:continue
            shade=2+(j//2)+int(i in (1,5,6,9))-(1 if i in (0,7,10) else 0)
            spray(u,v,scale*R(29,60),scale*R(17,32),shade,CORAL if i in (5,6,9) or j>2 else PLUM)
    x,y,r,b=s.im.getbbox()
    assert min(x,y,s.im.width-r,s.im.height-b)>=1,(x,y,r,b)
    s.finish(2)


if __name__=="__main__":
    elder()
