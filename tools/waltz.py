"""The people at the first dance, painted on a common floor.

One revolution is twelve alternating footfalls. A shoe is pinned in the
room's coordinates during its support phase. The hands on the open side
of the hold are a single point for both dancers. The back hand rests on
the partner and is painted on the appropriate side of their coat.
"""
from math import sin, cos, pi, tau, sqrt
from PIL import Image, ImageDraw, ImageChops

import atelier as art
import post
from atelier import (Frame, INK, CHALK, INDIGO, VELVET, BRASS, BONE,
    LEATHER, PITCH, off, mid, organic, diamond,
    line, trunk, dot, arc, palette, poly)

PEARL=palette('412843 825367 b77e7e e5b393 f7d5aa ffebbe fffbe1')
LACE=palette('613652 905574 c59291 ecb598 ffdb9f ffe7be fffff3')
PINK=palette('4b1833 93293e c34255 f36359 ffaf70 ffd991 ffffcd')
CLOUD=palette('252044 303465 3662a7 408ed4 5ac0e7 94edff e5fffb')
TAILS=palette('110f23 1f1b33 302644 463c62 645397 ab8ca6 f7bf90')
HORIZON=.36
WIDTH=168
HEIGHT=146
AX,AY=WIDTH//2,122
CELS=144
R=21.


def ease(t):
    return t*t*(3.-2.*t)


def mix(a,b,x):
    return tuple(m+n*x-m*x for m,n in zip(a,b))


def step(t):
    bar=t*tau/3.
    # A long step and a turn, two shorter steps, then change leading foot.
    return t*tau/12-.465+.14*sin(bar-.62)+.031*sin(bar*2.-.42)


def turn(theta,x,y,z):
    return x*cos(theta)-y*sin(theta),x*sin(theta)+y*cos(theta),z


def floor_at(t,j,other):
    return turn(step(t)+pi*other,-R+1.6*cos(t*tau/3),6.3*j,.0)


def boot_at(t,j,other):
    gait=(t+.08-int(j==1))%2.
    at=t-gait
    lead=at+.47
    a=floor_at(lead,j,other)
    if gait<=1.05:
        return a,step(lead)+pi*other,.0
    b=floor_at(lead+2.,j,other)
    u=(gait-1.05)/.95
    lift=sin(u*pi)
    x,y,z=mix(a,b,ease(u))
    return (x,y,z+5.25*lift),step(lead+2.*ease(u))+pi*other,lift


def project(p):
    return p[0],p[1]*HORIZON-p[2]


def ik(a,b,length,away):
    # Rotate the knee or elbow towards its pole without shortening either
    # half of the limb, even at the crossing step in profile.
    v=[n-m for m,n in zip(a,b)]
    norm=max(.01,sum(f*f for f in v))
    axis=sum(u*f for u,f in zip(away,v))/norm
    pole=[u-f*axis for u,f in zip(away,v)]
    h=sqrt(max(.0,length**2-.25*norm)/max(.001,sum(u*u for u in pole)))
    return tuple(x+w*h for x,w in zip(mix(a,b,.5),pole))


def rose(p,size):
    for i in range(5):
        a=tau*i/5.
        q=off(p,cos(a)*size*.6,sin(a)*size*.48)
        dot(PINK[2],q,.63*size,.52*size)
        dot(PINK[5 if i>=3 else 4],off(q,.0,-.55),.45*size,.38*size)
    dot(PINK[1],p,.47*size,.43*size)
    dot(BRASS[6],off(p,-.4,-.68),.34*size)


def tails(f,t):
    """Two tapered swallow tails are sewn just behind the side seams."""
    sides=sorted((-1,1),key=lambda j:f(-5,j*8.,32)[1])
    for j in sides:
        def q(i,k,y):return project(f(i,j*k,y))
        swing=3.4*sin(t*tau/3.-.52)
        tip=q(-23.+swing,9.+sin(t*tau/3.),16.+j*1.6)
        corner=q(-13.+swing*.6,12.,23.)
        inner=q(-15.+swing,2.,23.)
        a=q(-8.,1.,45.)
        b=q(1.,10.,46.)
        c=q(-3.,12.,32.)
        d=q(-12.,1.,34.)
        poly(INDIGO[1],a,b,c,corner,tip,inner,d,edge=INK)
        poly(INDIGO[2],a,b,c,corner,off(tip,1,-2.),d)
        poly(INDIGO[3],b,c,corner,mid(tip,corner),mid(a,d))
        line(BRASS[5],mid(a,d,.2),mid(b,c,.2),c,corner,tip)
        line(INDIGO[5],mid(a,b,.38),mid(c,d,.54),inner)
        dot(BRASS[6],c)
        diamond(BRASS,mid(corner,tip),1.9,2.4)
    q=project(f(-9.,0.,42.))
    dot(BRASS[4],q,2.,1.4)
    dot(BRASS[7],off(q,-1,-1))


def gown(f,t):
    """Project successive tiers of fluted silk, with a train behind Lio."""
    number=26
    def p(i,v):
        a=tau*i/number
        pleat=cos(a*number*.5)*v
        radius=10.-1.4*pleat+14.*v**1.32
        flow=v*v*(-2.7+1.8*cos(t*2.-v))
        flare=max(.0,-cos(a+.29))**2
        r=radius+flare*10.*v*v
        z=47.-43.*v+v*v*(pleat+1.4*sin(3.*a+v*5.-3.2*t))
        return f(r*cos(a)+flow-2.*v, (.9*radius)*sin(a)+v*v*4.6,z)
    order=sorted(range(number),key=lambda i:p(i+.5,.8)[1])
    for i in order:
        top,rim,edge=[p(i,w) for w in (.0,.58,1.)]
        rt,rr,re=[p(i+1,w) for w in (.0,.58,1.)]
        x=(rim[0]+rr[0])*.5-f(0,0,20)[0]
        u=min(6,max(2,round(5.-x*.051+(.58 if i%2 else -.76))))
        poly(PEARL[u-1],*map(project,[top,rt,rr,re,edge,rim]))
        poly(PEARL[u],*map(project,[top,rt,rr,p(i+1,.89),p(i+.22,.89),rim]))
        line(PEARL[2],project(edge),project(re))
        line(BRASS[4],project(p(i,.92)),project(p(i+1,.92)))
        if i%2:
            line(PEARL[7],project(p(i,.73)),project(p(i,.92)))
            dot(BRASS[6],project(p(i,.86)),.9)
            diamond(PINK,project(p(i,.765)),1.6,2.6)
        line(LACE[6],project(p(i,.975)),project(p(i+1,.975)))



def shoe(pos,theta,lift,costume):
    heel=project(pos)
    toe=off(heel,10.*cos(theta),HORIZON*10.*sin(theta)+lift*3.1)
    dot(INK,off(heel,0,-1),4.,2.)
    trunk(costume,(*off(heel,0,-7),4.),(*off(heel,.0,-3.1),4.4),
          (*off(mid(heel,toe),0,-2.62),3.2),(*off(toe,.0,-1.7),1.85))
    dot(costume[5],off(toe,-.4,-3.),1.8,.7)
    line(costume[1],heel,toe)


def rear(pivot,angle,bride):
    hair=post.CURL if bride else post.FROST
    organic(hair,pivot,12.+int(not bride),13.,rough=0)
    right=1 if cos(angle)>.0 else -1
    yaw=abs(cos(angle))
    if yaw>.3:
        ear=off(pivot,9.3*right,4)
        dot((post.COPPER if bride else post.LINEN)[4],ear,2.,3.)
        if bride:
            line(BRASS[5],ear,off(ear,0,6))
            dot(BRASS[7],off(ear,0,6),1.3)
        else:
            start=off(pivot,11.*right,3)
            trunk(hair,(*start,2.1),(*off(start,1.*right,6),2.65),
                  (*off(pivot,12.*right,12.+7*yaw),.4))
    if bride:
        bun=off(pivot,-cos(angle)*5.,-12.-sin(angle))
        organic(hair,bun,10.,8.,rough=0)
        for k in range(8):
            a=tau*k/8
            organic(hair,off(bun,8.*cos(a),4.5*sin(a)),4.,3.,rough=0)
        for i in range(-2,3):
            organic(hair,off(pivot,4.4*i,5.3-abs(i)),4.3,4.,rough=0)
        arc(BRASS[6],off(bun,.0,-1.),10.,6.,.15,pi-.15)
    else:
        for i in range(-2,3):
            root=off(pivot,4*i,1.3-abs(i))
            trunk(hair,(*root,3.8),(*off(root,.3*i,5.),3.8),(*off(root,.94*i,11.),.3))
        cap=off(pivot,0,-11.7)
        organic(VELVET,cap,13.,8.,lean=-2.6,rough=0)
        arc(VELVET[6],cap,12.,7.,pi*1.12,pi*1.67)
        band=off(pivot,0,-10.)
        arc(LEATHER[2],band,12.,3.,.0,pi,5)
        arc(post.APRON[4],band,12.,3.,.0,pi,2)
        dot(BRASS[5],off(band,-1,2),1.5)
        if yaw>.59:
            q=off(band,right*11,1.)
            dot(INDIGO[2],q,2.,4.,BRASS[5])
            dot(INDIGO[6],q)


def tie(f,t):
    # Sky blue for Sena. Both loose ends flow from the same knot, with
    # the tips following an older point on the turn.
    def at(j,u):
        return project(f(-11.-u*(16.+j*3.)+3.*sin(u*pi),j*(5.+u*2.)+
            22.*u**1.4+u*5.*sin(2.*tau/3.*t-6.*u+j),95.-u*(42.+7.*j)+
            2.67*sin(t*tau/3.-6.1*u+j)*u))
    knot=project(f(-11.,0,95.))
    for j in [-1,1]:
        pts=[(*at(j,i*.1),2.3-.85*cos(i*.94+j)) for i in range(11)]
        trunk(CLOUD,*pts,hard=True)
        for k in range(0,10,3):dot(CLOUD[6],pts[k])
        a=project(f(-12.,j*10.,98.))
        b=project(f(-13.,j*9.,91.))
        trunk(CLOUD,(*knot,1.8),(*a,3.85),(*b,3.),(*knot,1.4))
        line(CLOUD[7],knot,a)
    diamond(BRASS,knot,2.6,3.8)
    dot(CLOUD[6],knot,.9)


def coat(f,woman):
    fabric=PEARL if woman else INDIGO
    def p(a,b,c):return project(f(a,b,c))
    waist=p(0,0,45.)
    collar=p(0,0,69.)
    trunk(fabric,(*waist,9.5 if woman else 12),(*p(0,0,53.),9. if woman else 11.),
        (*p(0,0,64.),11.3 if woman else 14.),(*collar,10.))
    dot(BRASS[2],waist,10.,3.7)
    arc(BRASS[5],off(waist,0,-1),10.,2.,.0,pi,3)
    arc(BRASS[7],off(waist,0,-1),9.,2.,.0,pi)
    if f(8,0,55)[1]>f(0,0,55)[1]-.5:
        line(fabric[1],p(10,0,46),p(11,0,64),w=2)
        if woman:
            poly(LACE[6],p(6,-8,69),p(9,0,61),p(6,8,69),p(2,0,70))
            for j in [-1,1]:
                line(BRASS[5],p(7,8*j,68),p(11,0,59),p(10,0,47))
            rose(p(11,0,60),2.9)
        else:
            for j in (-1,1):
                line(BRASS[6],p(4,10*j,68),p(12,2*j,60),p(13,1*j,46))
                for k in range(3):dot(BRASS[6],p(12,3*j,50.+4*k),1.)
        diamond(BRASS,p(10,0,45),2.68,3.7)
    else:
        arc(fabric[2],collar,11.,7.,.1,pi-.1,3)
        arc(BRASS[5],collar,10.,7.,.1,pi-.1)
        diamond(BRASS,p(-11,0,57),3.,5.)
        for j in (-1,1):line(fabric[5],p(-7,8*j,49),p(-11,0,58))
    dot((post.COPPER if woman else post.LINEN)[4],p(0,0,74),5.4,6.)


def arm(f,side,end,woman):
    shirt=PEARL if woman else INDIGO
    hand=post.COPPER if woman else post.LINEN
    root=f(.0,side*(10.3 if woman else 12.5),66.7)
    dy=f(-7.,20.*side,50.)
    pole=[u-v for u,v in zip(dy,root)]
    elbow=ik(root,end,19.36 if woman else 20.25,pole)
    p=project(root)
    m=project(elbow)
    q=project(end)
    sleeve=off(mid(p,m,.64),.0,.38)
    trunk(shirt,(*p,6.),(*sleeve,5.4),(*m,4.3))
    organic(shirt,p,6.7,6.2,rough=0)
    arc(BRASS[5],off(p,0,.7),5.5,4.,.1,pi-.27)
    trunk(shirt,(*m,4.2),(*mid(m,q,.41),4.52),(*mid(m,q,.86),3.72))
    band=mid(m,q,.77)
    trunk(BRASS,(*mid(m,q,.68),4.56),(*band,4.48),(*mid(m,q,.86),4.1))
    dot(CHALK,off(band,-1.,-.6),.84)
    organic(hand,q,4.,3.6,rough=0)
    line(hand[6],off(q,-1.7,-.4),off(q,1.,-.84))
    dot(BONE[7],off(q,2.,-2.))

def partner(t,other):
    bar=t*tau/3.
    a=step(t)+pi*other
    sway=1.5*sin(t*pi+other*pi)
    lift=.87*sin(t*tau-1.11)-2.36*cos(bar-.28)+other*1.9
    def p(i,j,k):
        # The shoulders lead the feet and the skirt drags behind.
        blend=min(1.,k/64.)
        offset=blend*(2.5+.7*sin(bar))
        twist=(blend-.58)*(.21+.21*sin(bar+.92))
        x,y,_=turn(twist,i,j,k)
        return turn(a,-R+offset+x+1.6*cos(bar),y+sway*blend,
            k+lift*blend)
    return p


def dance(t,shadow):
    angle=step(t)
    bar=t*tau/3.
    close=turn(angle,2.1*sin(bar),-29.-2.4*sin(bar+.6),63.+5.7*sin(bar-.75))
    pair=[partner(t,man) for man in range(2)]
    layers=[]
    def add(depth,paint,*args):
        layers.append((depth,paint,args,other))
    for other in (0,1):
        f=pair[other]
        body=f(0,0,54)[1]
        a=angle+pi*other
        twist=a+.11+.16*sin(bar+.83)
        eye=twist+.25*cos(bar+.42)
        near=1. if cos(twist)>.0 else -1.
        head=project(f(2.+1.4*cos(bar),0.,85.6+.7*sin(t*tau/3.-1.4)))
        def face(woman,c,q):
            if sin(c)<-.22:
                rear(q,c,woman)
            else:
                h=Frame(c*16/tau)
                post.head(h,q,1 if woman else 2,bar,.68*sin(bar),int(t*12) in ([38,39,125] if woman else [3,4,91,92]))
            if woman:
                rose(off(q,-6,-12),3.7)
                rose(off(q,-10,-10),2.6)
                dot(BRASS[7],off(q,-12,-12))
        if other:
            add(body+(-9. if sin(a)>.0 else 13.),tie,f,t)
        if not other:
            def leg(hip,ankle,theta,lift):
                knee=ik(hip,ankle,22.,turn(theta,1.,.0,.13))
                u,v,w=map(project,[hip,knee,ankle])
                trunk(TAILS,(*u,6.1),(*mid(u,v),6.4),(*v,4.27))
                trunk(PITCH,(*v,4.4),(*mid(v,w,.48),4.83),(*w,3.8))
                shoe((ankle[0],ankle[1],ankle[2]-5.),theta,lift,LEATHER)
                dot(BRASS[4],off(w,0,-1.7),2.9,1.3)
            for s in (-1,1):
                boot,theta,lift=boot_at(t,s,other)
                hip=f(0,s*5.8,43.)
                ankle=(boot[0],boot[1],boot[2]+5.)
                add(body-4.+s*near,leg,hip,ankle,theta,lift)
        add(body-1.,gown if other else tails,f,t)
        add(body,coat,f,other)
        add(body+2.,face,other,eye,head)
        for side in (-1,1):
            # One pair is clasped, the other rests on the back/shoulder.
            open_side=(side==2*other-1)
            end=close if open_side else pair[1-other](4.42,-side*11.54,67. if other else 54.)
            sleeve=f(2,side*16.,57.)[1]
            layer=.61*sleeve+.39*end[1]
            # Do not let the far sleeve cross the front of the jacket.
            if (sleeve-body)*near*side>.0:
                if near==side:layer=max(layer,body+1.25)
                else:layer=min(layer,body-1.25)
            add(layer,arm,f,side,end,other)
    if shadow is None:
        for _,paint,args,_ in sorted(layers,key=lambda order:order[0]):paint(*args)
        return
    # The partners cross from front to back twice. Project each complete
    # silhouette from its own patch of floor rather than flipping the
    # finished drawing around an invisible line between their shoes.
    pen=art.pen
    masks=[Image.new('RGBA',(WIDTH,HEIGHT)) for _ in range(2)]
    pencils=[ImageDraw.Draw(im) for im in masks]
    for _,paint,args,owner in sorted(layers,key=lambda order:order[0]):
        art.pen=pen
        paint(*args)
        art.pen=pencils[owner]
        paint(*args)
    art.pen=pen
    for i,mask in enumerate(masks):
        foot=project(pair[i](0,0,0))
        dx=(foot[0]-40.)*.00159
        slope=-.31
        # A soft lip of warm stone between the heel and its cast.
        stretch=foot[1]+13.
        forward=(1.,dx/slope,AX-69.-dx*stretch/slope,
                 0.,1./slope,AY+foot[1]-stretch/slope)
        ink=mask.getchannel('A').transform((138,62),Image.Transform.AFFINE,forward)
        shadow.paste(ImageChops.lighter(shadow,ink))
        slit=ImageDraw.Draw(shadow)
        n=69+foot[0]
        if i:slit.ellipse((n-19,stretch-4,n+19,stretch+6),255)
        else:
            for j in [-1,1]:
                heel=boot_at(t,j,0)[0]
                x,y=heel[0]+69,heel[1]*HORIZON+13.
                slit.ellipse((x-5,y-2,x+7,y+3),255)


def spectator(k,finn):
    t=k*tau/24.
    # Finn bounces on his good shoe. Perrin keeps the three beats.
    clap=max(.0,cos(3.*t))**1.3
    lift=(2.6*sin(t*3.-.93)+1.85*sin(t) if finn else .96*cos(t*3.-.25)+.85*sin(t))
    angle=2.14 if finn else 5.86
    frame=Frame(angle+sin(t)*.57)
    base=Frame(angle)
    cloth=post.SURF if finn else TAILS
    skin=post.FRECKLES if finn else post.COPPER
    def q(i,j,z):return frame(i,j,z+lift*min(1.,z/45.))
    for s in base.order:
        hip=q(0,5.*s,42.)
        a=base(3.,7.*s,6.)
        knee=mid(off(hip,-2,0),a,.53)
        trunk(PITCH,(*hip,6.5),(*knee,5.),(*a,3.5))
        shoe(turn(base.angle,3.,7.*s,.0),base.angle,0.,LEATHER)
        line(BRASS[5],off(a,-3,-9.),off(a,1,-7.),off(a,3,-8.))
    trunk(cloth,(*q(0,0,27.),15.),(*q(0,0,48.),9.9),(*q(0,0,66.),14.3))
    for y in (30,32):arc(BRASS[5],q(0,0,y),13.,3.,.0,pi)
    for s in (-1,1):
        coatp=[q(4.,s*10,66),q(10,s*4,55),q(11,s*1.,46)]
        line(BRASS[6],*coatp)
        for j in range(3):dot(BRASS[5],q(12.,s*3.,46.+4*j),1.)
    arc(BRASS[2],q(0,0,43.),10.,2.,0,pi,4)
    arc(BRASS[6],q(0,0,44.),10.,2.,0,pi)
    diamond(BRASS,q(9,0,43.),3.8,4.7)
    hands=[]
    for j in base.order:
        root=q(0.,j*11.7,66.)
        midp=q(11.,j*(14.-4.*clap),46.+2.7*clap)
        end=q(24.+2.*sin(t),j*(12.42-11.42*clap),57.+9.61*clap)
        if finn:
            midp=q(10.,j*(13.6+sin(t)),57.+6.2*sin(t))
            end=q(17.+5.*cos(t*3.),j*(17.4+5.25*sin(t*3.)),76.+5.21*sin(t+.6))
        trunk(cloth,(*root,5.8),(*midp,4.84),(*mid(midp,end,.75),4.62))
        organic(cloth,root,6.4,6.4,rough=0)
        dot(BRASS[4],mid(midp,end,.77),4.3,3.1)
        arc(BRASS[6],mid(midp,end,.78),3.8,2.6,pi,2*pi)
        hands.append(end)
    head=q(2.,0,85.8)
    dot(skin[3],q(0,0,73.),5.6)
    if finn:post.head(frame,head,0,t,.48*sin(3.*t),k==15)
    else:
        organic(post.CURL,head,13.,14.)
        organic(skin,off(head,-2.,2.),10.55,11.,rough=0)
        def h(x,y):return off(head,x,y+1.*sin(t))
        poly(skin[4],h(-12,0),h(-11,9),h(-5,12),h(2,10),h(7,-4),h(-5,-6))
        poly(skin[5],h(-12,2),h(-11,9),h(-7,10),h(-1,5),h(0,-2))
        for x in (-10,-2):
            line(post.CURL[1],h(x-2,-1),h(x,-2),h(x+2,-1))
            line(skin[1],h(x-1,2),h(x+2,2))
            if k!=13:
                dot(CHALK,h(x,3),1.2,.69)
                dot(INK,h(x-.9,3),.52,1.1)
                dot(CHALK,h(x-.9,2))
        line(skin[2],h(-7,7),h(-3,8),h(0,6))
        dot(skin[6],h(-7,5))
        organic(skin,h(8,3),2.85,3.6)
        for i in range(5):
            theta=i*.76+.14
            tuft=h(10*cos(theta)-2,-7.-5.*sin(theta))
            organic(post.CURL,tuft,5.7,5.3,rough=0)
        for i in range(3):
            start=h(7-4*i,-8.-1.6*i)
            end=h(-2-5*i,1-2*i)
            trunk(post.CURL,(*start,4.),(*off(mid(start,end),1.1,-.8),3.3),(*end,.1))
        trunk(post.CURL,(*h(7,-9),5.),(*h(6,-2),3.9),(*h(5,6),.32))
        rose(q(4.,-7,65),3.9)
    for end in hands:
        organic(skin,end,4.,4.47,rough=0)
        line(skin[6],off(end,-2,-1.),off(end,0,-2.5),off(end,2,-2.6))


def cel(k,other=None,shadow=None):
    im=Image.new("RGBA",(WIDTH,HEIGHT))
    art.pen=ImageDraw.Draw(im)
    art.ANCHOR=(AX,AY)
    art.FORESHORTEN=HORIZON
    if other is None:dance(k*12./CELS,shadow)
    else:spectator(k,other)
    x,y,r,b=im.getbbox()
    assert min(x,y,WIDTH-r,HEIGHT-b)>0,(k,x,y,r,b)
    return im


def paint():
    album=Image.new('RGBA',(WIDTH*12,HEIGHT*14))
    inlay=Image.new("L",(138*12,62*12))
    for k in range(CELS):
        shadow=Image.new("L",(138,62))
        im=cel(k,shadow=shadow)
        inlay.paste(shadow,(k%12*138,k//12*62))
        album.paste(im,(k%12*WIDTH,k//12*HEIGHT))
    for person in (0,1):
        for k in range(24):
            full=cel(k,person)
            assert full.getbbox()[0]>AX-41 and full.getbbox()[2]<AX+41
            im=full.crop((AX-41,0,AX+41,HEIGHT))
            album.paste(im,(k*82,HEIGHT*(12+person)))
    art.pigment.publish(album,'waltz')
    # A two-colour page is cheaper than a large RGBA projection.
    layer=Image.new("RGBA",inlay.size,"#170c29")
    layer.putalpha(inlay)
    layer.save(art.ART/"marble.png",compress_level=8)


if __name__=='__main__':paint()
