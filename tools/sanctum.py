"""Observatory architecture. Each piece is drawn at game scale in its own local frame."""
from math import sin,cos,pi,tau
import scenery as s
from scenery import block,disc,stone,pipe,tube,morph,line,poly,gem,oval,dot,glow,shift,mix,ivy,crystal,ink,pt

BRASS=['120f1a','251a1d','41282a','764533','a8693e','df984e','fad480','fff4c1']
BRONZE=['0c111d','1f1b27','393039','524138','896645','bf9865','f5cd82','ffeabd']
IRON=['0c0d1d','171828','272638','3b394b','535160','7c7680','ada5a0','e0d1b3']
MARBLE=['0d1222','141d30','223043','354658','526270','838f91','b3bcac','e4dbc4']
GLASS=['0d0e25','241337','5d2250','a93256','ef5d56','ffa361','ffe293','fff7b4']
SEA=['0c0f1f','0b1b2c','132742','1f5465','218d9b','36c4c6','66f4e3','e2ffff']
STORM=['100f1f','281c33','411c45','69336e','ad4fa1','dd65b6','ffa7d4','ffe2cf']
SUN=['190d1c','50172a','892134','c83d28','e06823','ffab38','ffdf76','fffce4']


def ring(x,y,r,rx=1,ry=1,tilt=0,lo=0,hi=tau,metal=BRONZE,toothed=False):
    def p(i,w=r): return x+rx*w*cos(i),y+ry*w*sin(i)+tilt*w*cos(i)
    for k,l in [(0,9),(2,6),(4,4),(1,2)]:
        line([p(lo+(hi-lo)*i/144) for i in range(145)],metal[k],l)
    line([p(lo+(hi-lo)*i/144,r-2) for i in range(145)],metal[6],1)
    if toothed:
        for i in range(65):
            t=tau*i/64
            if lo<=t<=hi:
                line([p(t,r-7 if i%4==0 else r-5),p(t,r+3)],metal[1],5)
                line([p(t,r-6 if i%4==0 else r-4),p(t,r+2)],metal[5],3)
                dot(*p(t,r-4),metal[7])


def lancet(x,y,h,w,col=GLASS,tilt=0,metal=BRONZE):
    """High ribbed window with faceted stained glass, two splines to the apex."""
    def p(i,j):return (x+i,y-j+i*tilt)
    rise=h-1.6*w
    def border(d):
        return [p(i*(w+d),j) for i,j in [(-1,0),(-1,rise),(-.83,rise+.56*w),(0,h+d),
                                         (.83,rise+.56*w),(1,rise),(1,0)]]
    for i,k,z in [(8,0,4),(6,3,4),(5,5,2),(4,1,1),(3,2,2),(2,4,1)]:
        line(border(i),metal[k],z)
    poly(border(0),col[1])
    for sign in (-1,1):
        for j in range(4):
            bottom=(j*.25)*(h-w)-1
            top=bottom+(h-w)*.25-2
            q0,q1,q2=(1.34*sign,(w-2)*sign,w*.48*sign)
            k=3+j%2
            poly([p(q0,bottom),p(q0,top),p(q1,bottom+(top-bottom)*.56)],col[k],None)
            poly([p(q1,bottom),p(q0,bottom),p(q1,bottom+(top-bottom)*.56)],col[2+j%3],None)
            poly([p(q0,top),p(q1,top-2),p(q1,bottom+(top-bottom)*.56)],col[4-j%2],None)
            line([p(q0,bottom),p(q1,bottom+(top-bottom)*.56),p(q0,top)],col[6])
            line([p(q1,bottom),p(q1,top)],col[4])
            dot(*p(q2,top-2),col[7])
        poly([p(0,h),p(sign*w,rise),p(0,rise-.52*w)],col[5 if sign==1 else 4])
    line([p(0,h-4),p(0,0)],ink,2)
    gem(x,y-h*.52,w*.51,w*.98,col[5],metal[1])
    gem(x,y-h*.52,w*.30,w*.62,col[7],None)
    line([p(-w-5,0),p(w+5,0)],metal[1],4)
    line([p(-w-5,0),p(w+5,0)],metal[5])
    glow(x,y-h*.47,w*2.35,col[4],.34,h*.6)


def pillar(x,y,r,h,stonepal=IRON,metal=BRONZE,fluted=True):
    """Octagonal shaft, base and archivolt. Side recesses face opposite ways."""
    S=stonepal
    def stage(z,w,t,c):
        palette=metal if c==-1 else S
        def p(a,off):return x+w*cos(a),y-z+.43*w*sin(a)-off
        vs=[j*pi/4 for j in range(9)]
        poly([p(a,t) for a in vs],palette[4] if c==-1 else shift(palette[5],c))
        for i in range(4):
            a,b=vs[i],vs[i+1]
            k=[2,3,4,3][i]
            tint=palette[k] if c==-1 else shift(palette[k],c)
            poly([p(a,0),p(b,0),p(b,t),p(a,t)],tint,ink)
            line([p(a,t-1),p(b,t-1)],shift(tint,29))
            if t>19 and fluted and i in (1,2):
                for v in (.23,.49,.77):
                    start=morph(p(a,3),p(b,3),v)
                    line([start,(start[0],start[1]-t+7)],palette[1],3)
                    line([start,(start[0],start[1]-t+7)],palette[4])
    for z,sz,t,c in [(0,1.05,8,2),(8,.98,7,-4),(15,.87,8,-1),(23,.76,h-42,0),(26,.79,4,-1),
                     (h-32,.77,4,-1),(h-19,.87,7,-2),(h-12,1.,6,-1),(h-6,1.04,7,5)]:
        stage(z,r*sz,t,c)
    for i in range(5):
        cx=x+s.R.uniform(-r*.53,r*.53)
        cy=y-s.R.uniform(20,h-11)
        line([(cx,cy),(cx+2,cy-2),(cx+2,cy-4)],S[2])


def fleche(x,y,r,h,col=IRON,metal=BRONZE):
    for i in range(4):
        a,b=i*pi*.25,(i+1)*pi*.25
        def p(a,t):return x+r*cos(a)*(1-t),y+.5*r*sin(a)*(1-t)-h*t
        poly([p(a,0),p(b,0),(x,y-h)],col[[1,2,4,3][i]])
        for t in (.11,.26,.38,.49,.61):
            line([p(a,t),p(b,t)],col[1],2)
            line([p(a,t+.018),p(b,t+.018)],col[4])
        line([p(a,0),(x,y-h)],metal[4],2)
        line([p(b,0),(x,y-h)],metal[6])
    for i in range(3):
        a=y-h+i*4-7
        oval(x,a,3+i,metal[5],3,metal[1])
    gem(x,y-h-15,4,11,metal[6])
    dot(x,y-h-19,metal[7])


def window_rose(x,y,r,col,tilt=0):
    def p(a,m=1.): return x+m*r*cos(a),y+r*m*(sin(a)+cos(a)*tilt)
    poly([p(i*pi/96) for i in range(192)],col[0])
    for j in range(12):
        t=tau*j/12.
        outer=[p(t-.14,.54),p(t-.23,.78),p(t,.98),p(t+.23,.78),p(t+.14,.54)]
        poly(outer,col[3+j%2])
        poly([outer[1],outer[2],p(t,.72)],col[6],None)
        poly([outer[3],outer[4],p(t,.72)],col[2],None)
        pts=[p(t,.13),p(t+.19,.46),p(t+.115,.67),p(t,.76),p(t-.115,.67),p(t-.19,.46)]
        poly(pts,col[2],BRASS[1])
        for k in range(5):
            poly([pts[k],pts[k+1],p(t,.46)],col[[4,6,4,3,5][k]],None)
        poly([p(t,.22),p(t+.072,.44),p(t,.62),p(t-.072,.44)],col[6],None)
        line([p(t+.25,.37),p(t+.26,.93)],ink,3)
        dot(*p(t,.51),col[7])
    ring(x,y,r,tilt=tilt,toothed=True)
    for i in range(8):
        t=tau*i/8
        pts=[p(t,.6 if not i%2 else .41),p(t+.38,.19),p(t+.78,.41),p(t-.38,.19)]
        poly([pts[0],pts[1],(x,y),pts[3]],col[4])
        poly([pts[0],pts[1],(x,y)],col[7],None)
    disc(x,y,r*.16,.01,1,True)
    glow(x,y,r*.72,col[4],.37)


def solar_organ():
    s.start(432,416,'choir')
    x=217
    for j in range(3):
        block(x,409-10*j,193-j*6,11,192-j*6,'503e3a')
    # A vault of brass flue pipes, the taller pipes low in pitch.
    for sign in (-1,1):
        for j in range(7):
            a=x+sign*(31+21*j)
            y=300-abs(a-x)*.12
            z=47+sin(j*.8)*35+abs(3-j)*13
            r=10 if j%2==0 else 8
            for i in range(-r,r+1):
                k=[1,3,5,4,3,3,2,2,1][round((i+r)*4/r)]
                line([(a+i,y),(a+i,z)],BRASS[k])
            line([(a-r*.57,y),(a-r*.57,z)],BRASS[6])
            for yy in (z,z+8,y-69):
                oval(a,yy+3,r+2,BRASS[3],(r+1)*.52,ink)
                oval(a,yy,r+2,BRASS[5],(r+2)*.49,ink)
                oval(a,yy,r-1,BRASS[1],(r-1)*.41)
                line([(a-r*.5,yy+3),(a-r*.33,yy+3)],BRASS[7])
            poly([(a-r*.72,y-44),(a-r*.61,y-32),(a+r*.61,y-32),(a+r*.72,y-44)],ink)
            line([(a-r*.63,y-32),(a+r*.63,y-32)],BRASS[5])
    for i in range(2):
        block(x,366-i*11,151+i*3,13,151+i*3,'694a34')
    for sign in (-1,1):
        a=x+sign*148
        pillar(a,328,40,164,IRON,BRASS)
        lancet(a,291,92,12,SUN,sign*-.09)
        fleche(a,164,39,88,IRON,BRASS)
        for i in range(4):
            pipe([(a+sign*9,309-i*7),(a+sign*67,279-i*6),(a+sign*54,199-i*9),(a,226-i*11)],7)
        disc(a,276,24,.12,.87,True)
    # The stone rib around the resonator.
    x0,y0=x,174
    for j in range(18):
        def arc(k,w):return x0+cos(k*pi/9)*w,y0+sin(k*pi/9)*w
        stone([arc(j,85),arc(j,113),arc(j+1,113),arc(j+1,85)],shift('524047',s.R.randint(-15,8)))
    ring(x,y0,110,metal=BRASS)
    window_rose(x,y0,84,SUN)
    gem(x,68,17,45,'845437')
    gem(x,69,11,34,'282131')
    gem(x,70,6,24,'fcaa3f',None)
    gem(x,70,3,18,'fff7bd',None)
    for sign in (-1,1):
        # Canted choir pedestal. Key bed and a narrow fall of vermilion cloth.
        block(x,349,105,66,33,'413136',sign)
        for i in range(14):
            xx=x+sign*i*7
            yy=347-i*7*.39
            poly([(xx,yy),(xx+sign*7,yy-3),(xx+sign*7,yy-35),(xx,yy-32)],BRASS[4 if i%3==0 else 3])
            line([(xx+sign*1,yy-1),(xx+sign,yy-29)],BRASS[5])
            p=[(xx-4*sign,yy-38),(xx+sign*3,yy-41),(xx+sign*15,yy-32),(xx+sign*8,yy-29)]
            poly(p,'c19868')
            line(p[2:],BRASS[7],2)
            if i%7 not in (2,6):
                line([(xx+sign*2,yy-41),(xx+sign*8,yy-36)],ink,4)
        for i in (0,1):
            disc(x+sign*(101-i*25),301+i*11,15,.16,.72,True)
    # A bronze keel ties the two manuals into the stained glass. Riveted
    # stands stop the two horizontal tops reading as unlit stone boxes.
    for sign in (-1,1):
        a=x+sign*104
        line([(x,273),(a,232)],BRONZE[1],6)
        line([(x,273),(a,232)],BRONZE[5],2)
        line([(x,285),(a,244)],BRONZE[5],1)
        for i in range(13):
            xx=x+sign*(5+i*8)
            yy=280-i*3.13
            gem(xx,yy,3,4,BRONZE[4],BRONZE[1])
            dot(xx-1,yy-2,BRONZE[7])
        pipe([(x+14*sign,312),(x+34*sign,254),(x+78*sign,272),(x+108*sign,239)],4,BRASS)
        disc(x+sign*85,243,12,-.1,.81,True)
        for i in range(5):
            xx=x+sign*(28+i*8)
            yy=266-i*3
            line([(xx,yy),(xx+4*sign,yy-17-i*2)],BRASS[1],5)
            line([(xx,yy),(xx+4*sign,yy-17-i*2)],BRASS[4],3)
            dot(xx+4*sign,yy-17-i*2,BRASS[7])
    disc(x,301,19,.1,.79)
    disc(x,327,32,.08,.91,True)
    for i in range(15):
        a=s.R.randint(58,350)
        s.sprout(a,386-abs(x-a)*.4,s.R.uniform(.46,1.1))
    for sign in (-1,1):
        tube([(x+sign*148,306),(x+sign*115,314),(x+sign*174,369),(x+sign*202,335)],(8,.8))
        ivy(x+sign*165,154,61)
        ivy(x+sign*128,290,29)
    glow(x,168,112,'ffac41',.14)
    s.finish(2)

def gable():
    s.start(295,432,'chapel')
    # A cross-section of the shattered west transept. Windows remain open
    # to the heavens between the buttresses and broken stones hang above.
    for j in range(3):block(140,426-j*12,118-j*3,13,116-j*4,'34303e')
    block(130,382,97,219,92,'282538')
    for sign in (-1,1):
        for i in range(1,11):
            n=i*20
            line([(130,384-n),(130+sign*84,351-n)],'181524')
        for i in range(2):
            x=130+sign*(25+i*40)
            y=334-10*i
            lancet(x,y,156-10*i,11,GLASS,sign*-.38,IRON)
        for k in (0,1,2):
            x=130+sign*(94+k*8)
            y=349+k*8
            block(x,y,25-k,148-k*44,18,'383446',sign)
        pillar(130+sign*91,352,25,229,IRON)
        fleche(130+sign*91,125,24,76)
        ivy(130+sign*105,132,88)
        ivy(130+sign*82,138,41)
        for k in range(2):
            block(130,380-k*5,94,5,11,'4b4959',sign)
        for j in range(4):
            w=96-j*4
            yr=366-8*j
            line([(130,yr),(130+sign*w,yr-.39*w)],IRON[1],7)
            line([(130,yr-2),(130+sign*w,yr-2-.39*w)],IRON[4],4)
            line([(130,yr-4),(130+sign*w,yr-4-.39*w)],BRONZE[5],1)
        for j in (20,48,76):
            xx=130+j*sign
            yy=347-j*.39
            gem(xx,yy,7,12,IRON[2],BRONZE[4])
            gem(xx,yy,3,7,GLASS[3])
        for i in range(9):
            x=130+sign*(i+1)*11
            s.sprout(x,397-i*4,s.R.uniform(.4,.8))
    # Facade and a second gable offset behind the front plane.
    for k in range(5,0,-1):
        a,b=130+7*k,35-3*k
        poly([(a-96,b+112),(a,b),(a+100,b+114),(a+73,b+146),(a-80,b+145)],'28263a')
        line([(a-97,b+112),(a,b),(a+100,b+114)],'635150',5)
        line([(a-97,b+111),(a,b),(a+100,b+113)],'a38669')
    # Fish-scale slate roofing recedes towards the shattered parapet.
    for j in range(13):
        for i in range(5):
            def roof(t,q):
                return 130+t*92+q*35,36+t*98-q*15
            a,b=j/13,(j+1)/13.
            l,r=i/5,(i+1)/5.
            colour=shift(IRON[3],s.R.uniform(-13,10))
            poly([roof(a,l),roof(a,r),roof(b,r),roof(b,l)],colour,IRON[1])
            line([roof(b,l),roof(b,r)],IRON[4])
    line([roof(0,0),roof(0,1),roof(1,1)],BRONZE[5],2)
    poly([(37,136),(130,36),(222,136),(219,162),(130,193),(37,158)],'393647',ink,3)
    for sign in (-1,1):
        for j in (0,8,12):
            line([(130,36+j),(130+sign*92,134+j)],BRONZE[4+j//6],3)
    ring(130,131,62)
    window_rose(130,131,55,STORM)
    pillar(130,377,22,166,IRON)
    for sign in (-1,1):
        line([(130+sign*81,156),(130,196)],BRONZE[4],5)
        line([(130+sign*81,155),(130,195)],BRONZE[6],1)
        ivy(130+sign*38,178,32)
        ivy(130+sign*62,166,38)
    gem(130,197,17,30,BRONZE[3])
    gem(130,197,11,23,IRON[1],BRONZE[5])
    gem(130,197,5,13,GLASS[6],None)
    glow(130,197,20,'ff4550',.63)
    for sign in (-1,1):
        tube([(130,302),(130+sign*37,320),(130-sign*12,397),(130+sign*112,361)],(5,.78))
        disc(130+sign*96,298,16,sign*-.09,.83,True)
        ivy(131+sign*69,132,39)
        ivy(131+sign*9,217,27)
    disc(130,335,19,.13,.83,True)
    for i in range(6):
        s.sprout(130+i*12-28,392-i*2,.7)
    s.finish(2)


def anvil():
    s.start(116,142,'brazier')
    pillar(58,118,36,65)
    for z,r,h in [(59,17,9),(54,26,13),(45,32,14),(37,39,13),(34,43,9)]:
        oval(58,z,r,BRASS[3],h,BRASS[0],2)
        oval(58,z-3,r,BRASS[5],h,BRASS[1])
        oval(58,z-4,r-4,'361724',h-3,ink)
    for i in range(5):
        a=pi*(i+.33)/5
        gem(58+34*cos(a),43+sin(a)*11,4,11,'c58943')
    for z,r,col in [(31,35,'a93d31'),(32,31,'de552d'),(33,24,'ffad51'),(33,16,'ffea8b')]:
        oval(58,z,r,col,r*.16)
    glow(58,34,32,'ff9c21',.65)
    for j in range(4):
        s.sprout(58+s.R.randint(-40,42),123-s.R.randint(0,7),.56)
    s.finish(2)


def standard():
    s.start(144,314,'standard')
    pillar(62,280,36,89,IRON)
    pillar(62,196,23,119)
    fleche(62,81,23,47)
    for i in range(3):
        y=105+i*3
        line([(9,y),(127,y-22)],BRONZE[1+i*2],5-i)
    for x,y in [(10,108),(126,87)]:gem(x,y,7,10,'cea46c')
    for i in range(68):
        x=i+35
        y=108-(x-9)*.18
        l=125+29*(1.-abs(i-34)/34.)+sin(i*.18)*2
        if i in (0,1,5,6,62,65,66):c='c69757'
        else:c=mix('391328','98223f',.49+.27*sin(i*.23)+.2*cos(i*.49))
        line([(x,y),(x,y+l)],c)
        line([(x,y+l-3),(x,y+l)],BRASS[5])
    for i in range(5):
        x=37+i*15
        line([(x,111-(x-9)*.18),(x,103-(x-9)*.18)],'181425',5)
        line([(x,111-(x-9)*.18),(x,103-(x-9)*.18)],BRONZE[5],2)
    for sign in (-1,1):
        line([(68,123),(68+sign*24,164),(68,203)],'e5b36c')
        poly([(68,127),(68+sign*9,173),(68+sign*20,147),(68+sign*15,181),(68,192)],BRONZE[5])
        line([(68,192),(68+sign*15,181),(68+sign*20,147)],'eed28a')
    gem(68,173,8,26,'9a2542')
    gem(68,173,4,14,'f9c96b')
    gem(68,223,3,6,'faba68')
    ivy(40,200,45)
    s.sprout(50,282,.9)
    s.finish(1)


def orrery():
    s.start(336,372,'orrery')
    for i in range(5):
        block(168,366-i*8,103-i*8,9,101-i*8,MARBLE[3])
    for sign in (-1,1):
        pillar(168+sign*112,309,39,115,MARBLE)
        disc(168+sign*112,253,23,-sign*.17,.74,True)
        a=168+sign*112
        tube([(a,267),(a+sign*32,273),(a-sign*44,318),(a+sign*26,308)],(6,1))
        s.crystal(a,198,a+sign*27,127,13,SEA)
        ivy(a+16,195,36)
    pillar(168,317,39,75,MARBLE)
    # The ecliptic, horizon and meridian circle have different inclinations.
    x,y=168,145
    ring(x,y,123,1,.95,0,metal=MARBLE,toothed=True)
    ring(x,y,107,.99,.96,.04,metal=BRONZE)
    ring(x,y,104,.95,.37,.45,pi,tau,IRON)
    ring(x,y,121,.58,.91,-.21,pi,tau,BRONZE)
    for j in range(12):
        t=tau*j/12.
        x1=x+cos(t)*115
        y1=y+sin(t)*110
        gem(x1,y1,8,13,BRONZE[4])
        gem(x1,y1,4,7,SEA[5])
        dot(x1-1,y1-1,'c9ffff')
    # Luminous caged moon, brass longitude marks and small relief basins.
    for j in range(61,1,-1):
        k=1-(j/61)**1.54
        oval(x-16*k,y-18*k,j,mix('102039','89e4da',k))
    for j in range(48):
        t=s.R.uniform(0,tau)
        r=s.R.uniform(7,48)
        xx=x+cos(t)*r
        yy=y+sin(t)*r
        shade='33889b' if xx+yy>305 else 'a2ffe4'
        line([(xx,yy),(xx+4,yy-1),(xx+s.R.randint(3,10),yy+2)],shade,2)
    for i in (-1,1):
        line([(x+cos(t*pi/80)*60,y+i*sin(t*pi/80)*60) for t in range(81)],SEA[6],2)
    ring(x,y,104,.95,.37,.45,0,pi,IRON)
    ring(x,y,121,.58,.91,-.21,0,pi,BRONZE)
    for x,y,r in [(83,115,13),(231,155,15),(168,256,17)]:disc(x,y,r,.14,.91,True)
    glow(168,145,86,'2bd9ff',.31)
    for x,y in [(73,232),(250,204),(124,273),(214,273),(201,341),(84,321)]:s.sprout(x,y,.76)
    s.finish(1.7)


def perch():
    # Suspended cloisonné cages. The two supports are grown from leaves
    # in the first court, hammered brass in the second and shell in the third.
    for j,key in enumerate(('perch','perch_sun','perch_tide')):
        s.start(216,204,key)
        x,y=108,170
        col=(STORM,SUN,SEA)[j]
        metal=(BRONZE,BRASS,MARBLE)[j]
        stonepal=(IRON,IRON,MARBLE)[j]
        def p(a,r=49,h=0):return x+cos(a)*r,y+.43*r*sin(a)-h
        def plinth(h,t,r,n,material):
            vs=[k*tau/n for k in range(n+1)]
            poly([p(a,r,h+t) for a in vs],material[4],ink,2)
            for k in range(n//2):
                a,b=vs[k:k+2]
                base=material[int(3.2-.92*cos(a+.35))]
                poly([p(a,r,h),p(b,r,h),p(b,r,h+t),p(a,r,h+t)],base)
                line([p(a,r,h+t-1),p(b,r,h+t-1)],shift(base,42))
                line([p(a,r,h+2),p(b,r,h+2)],shift(base,-19))
                if t>8:
                    gap=.042
                    line([p(a+gap,r,h+3),p(a+gap,r,h+t-2)],material[4])
                    for l in range(3):
                        q=p(a+s.R.uniform(.12,.22),r,h+s.R.uniform(2,t-2))
                        dot(*q,shift(base,s.R.randint(-16,21)))
        plinth(-2,10,64,12,stonepal)
        plinth(9,8,56,12,stonepal)
        plinth(17,5,50,12,BRONZE)
        plinth(22,38,43,12,stonepal)
        for t in range(6):
            a=(t+.5)*pi/6
            q=p(a,42,37)
            line([p(a-.12,42,28),p(a,42,47),p(a+.12,42,28)],metal[1],3)
            line([p(a-.1,42,29),p(a,42,46),p(a+.1,42,29)],metal[5])
            line([p(a,42,28),p(a,42,39)],col[4],2)
            dot(*p(a,42,38),col[7])
        plinth(51,5,46,16,BRONZE)
        plinth(56,7,50,16,stonepal)
        plinth(64,5,54,16,metal)
        # Hind edge of the bowl and the openwork frame beyond it.
        qx,qy=x,54
        ring(qx,qy,39,1.,1.,.0,0,tau,metal)
        # Open the negative space around a free-flying star moth.
        for r,k,width in [(48,0,4),(48,4,2),(47,6,1),(32,5,1)]:
            line([(x+r*cos(a),qy+r*sin(a)) for a in [pi*(.91+i*1.18/100) for i in range(101)]],metal[k],width)
        for k in range(11):
            a=pi*(1.+k*.1)
            w=5 if k%2 else 3
            q=(x+43*cos(a),qy+43*sin(a))
            oval(*q,w,metal[3],w,ink,1)
            gem(*q,w-1,w+1,col[6])
            dot(q[0]-1,q[1]-1,col[7])
        for sign in (-1,1):
            # Inner arch of the wing. Broader near the socket, tapering
            # to a single bevel at the outermost feather.
            def tip(r,h):return x+sign*r,h
            for k in range(5):
                if j==0:
                    u=67+7*k
                    v=19+16*k
                elif j==1:
                    u=55+11*k
                    v=11+20*k
                else:
                    u=62+8*k
                    v=29+15*k
                base=tip(32,115+5*k)
                chest=tip(58+k*3,84+9*k)
                edge=tip(51+k*3,85+9*k)
                cap=tip(u,v)
                side=tip(u+3,v+17-j*4)
                pts=[base,edge,tip(52+k*3,64+9*k),cap,side,chest,tip(60,106+5*k)]
                poly(pts,metal[3],ink,2)
                poly([base,edge,cap,chest],metal[5],None)
                poly([base,edge,cap,tip(56+k*3,87+9*k)],metal[2],None)
                line([tip(43,104+6*k),tip(55+k*3,82+8*k),cap],metal[7])
                line([tip(43,108+6*k),chest,side],metal[1],2)
                for n in range(4):
                    f=.18+n*.124
                    a=morph(side,chest,f)
                    b=morph(cap,edge,f+.11)
                    line([a,b],metal[4])
                    dot(*morph(a,b,.44),metal[6])
                if j==0:
                    gem(*chest,3,7,col[4],metal[0])
                    gem(*chest,1,3,col[6],None)
                elif j==1:
                    line([tip(49,102+4*k),morph(side,chest,.82)],col[5])
                else:
                    a0=tip(u+2,v+7)
                    oval(*a0,3,col[3],3,metal[6])
                    dot(a0[0],a0[1]-1,col[7])
            q=tip(47,114)
            oval(*q,13,metal[5],16,ink,2)
            oval(*q,9,metal[1],12,metal[7])
            gem(*q,6,10,col[4],metal[3])
            gem(*q,3,6,col[7],None)
            line([tip(48+28*(i*.1),121+2.3*i+7*sin(i*.1*pi)) for i in range(11)],metal[4],2)
            for i in range(11):
                a=i*.1
                uv=tip(48+28*a,121+23*a+7*sin(a*pi))
                oval(*uv,1.9,metal[2],2,ink)
                dot(uv[0],uv[1]-1,metal[6])
                dot(uv[0],uv[1],metal[5])
            gem(*tip(76,148),4,8,col[6])
            if j==2:ivy(*tip(40,130),36)
        for r,g,k,c in [(50,19,0,1),(48,17,5,0),(44,15,2,0),(40,13,0,1),(38,11,2,1),(31,9,4,1),(23,7,5,1),(13,4,6,1)]:
            oval(x,102,r,(col if c else metal)[k],g)
        for i in range(32):
            a=tau*i/32
            px,py=x+cos(a)*46,102+sin(a)*16
            line([(px,py),(px+2*cos(a),py+sin(a))],metal[6])
        glow(x,101,32,col[5],.39,13)
        for sign in (-1,1):
            q=[(x+sign*u,v) for u,v in [(3,168),(43,148),(48,134),(32,143),(0,128)]]
            poly(q,metal[3])
            line(q[:3],metal[6],2)
            line([q[1],q[3],q[4]],metal[4])
            for i in range(3):
                gem(x+sign*(18+10*i),148-i*2.7,3,4,col[4])
        gem(x,151,15,24,metal[4],ink)
        gem(x,151,12,19,metal[6],metal[1])
        gem(x,151,8,16,col[3],metal[1])
        gem(x,151,5,12,col[6],None)
        gem(x,151,2,8,col[7],None)
        glow(x,150,15,col[5],.37)
        for sign in (-1,1):
            for i in range(3):
                s.sprout(x+sign*(35+10*i),182-8*i,.54+.14*sin(i))
        s.finish(1.7)


def gate():
    """A pair of copper doors with the royal eclipse emblem. The doors,
    veil and arch share an aperture and a threshold in world space.
    """
    s.start(96,275,'door')
    def edge(i):
        # Semicircular top on vertical jambs, seen from the courtyard.
        x=i-96
        return pt(i,103-(96**2-x*x)**.5)
    poly([edge(i) for i in range(97)]+[(96,275),(0,275)],'231d32')
    for j in range(8):
        x=j*12
        y=edge(x)[1]
        poly([edge(i) for i in range(x,x+13)]+[(x+12,275),(x,275)],shift('342636',s.R.randint(-7,5)))
        line([(x+2,y),(x+2,272)],'6e453c')
        for k in range(3):
            offset=x+s.R.randint(4,9)
            base=s.R.randint(y+3,249)
            line([(offset,base),(offset-1,base+8),(offset,base+16)],'221a29')
    for w in (5,13,28):
        z=96-w
        arc=[pt(96-z*cos(a*pi/128),103-z*sin(a*pi/128)) for a in range(65)]
        pts=[(w,273)]+arc
        for c,r in [(ink,9),('60443a',7),('b78246',4),('533b2d',2)]:
            line(pts,c,r)
    for y in (95,198,256):
        line([(1,y),(96,y)],ink,12)
        line([(1,y),(96,y)],BRASS[3],8)
        line([(1,y-3),(96,y-3)],BRASS[5],2)
        for j in range(7):
            oval(8+j*14,y,2,BRONZE[5],2,ink)
        stone([(0,y-6),(35,y-6),(63,y),(35,y+7),(0,y+7)],BRONZE[3])
        disc(23,y,8)
    for j in (0,1,2):
        line([(95-4*j,10),(95-4*j,268)],BRONZE[2+j],3)
    for t in range(12):
        a=tau*t/12
        def p(off,r): return 96+r*cos(a+off),136+r*sin(a+off)
        poly([p(.2,43),p(0,71 if t%2 else 83),p(-.2,43),p(0,34)],BRONZE[3])
        line([p(.2,43),p(0,71 if t%2 else 83)],BRONZE[6],2)
    for r in (48,36):ring(96,136,r,metal=BRONZE)
    disc(96,136,35,.01,1.)
    gem(96,136,18,31,BRONZE[5])
    gem(96,136,12,24,'812641')
    gem(96,136,6,16,'ff445d',None)
    glow(96,136,25,'fc3169',.64)
    s.finish(1.43)
    s.start(386,414,'crown')
    x=193
    y=184
    # Lower stair extends 32 pixels towards the player in front of the opening.
    for j in range(4):
        w=154-j*10
        z=403-j*10
        p=[(x-w,z),(x-w+8,z-8),(x+w-8,z-8),(x+w,z)]
        stone([(x-w,z),(x+w,z),(x+w,z+8),(x-w,z+8)],IRON[2])
        stone(p,IRON[4])
        line([(x-w,z),(x+w,z)],BRONZE[5])
        for i in range(-2,3):
            line([(x+46*i,z-6),(x+46*i,z-1)],'373241')
        line([(x-65,z-3),(x+65,z-3)],'721e39',8)
        line([(x-68,z+4),(x+68,z+4)],'4c1529',5)
        for sign in (-1,1):
            line([(x+sign*64,z-8),(x+sign*65,z+7)],BRONZE[5],2)
    for sign in (-1,1):
        a=sign*126+x
        # Both faces of a pair of fluted double piers.
        pillar(a,357,47,181,IRON,BRONZE)
        pillar(x+sign*162,334,22,209,IRON)
        fleche(x+sign*162,127,23,71)
        lancet(a,316,106,13,STORM)
        for j in range(5):
            stone([(x+sign*86,191+j*34),(x+sign*102,186+j*34),
                   (x+sign*102,221+j*34),(x+sign*86,226+j*34)],IRON[2])
        for j in range(2):
            line([(x+sign*(86+j*5),192),(x+sign*(86+j*5),357)],BRONZE[4+j],2)
    def p(i,r):return x+r*cos(pi*i/32),y-r*sin(pi*i/32)
    for n in range(16):
        for r,q in [(136,32),(104,18)]:
            c=shift(IRON[3] if r==136 else BRONZE[3],s.R.randint(-9,8))
            stone([p(2*n,r),p(2*n+2,r),p(2*n+2,r-q),p(2*n,r-q)],c)
            if r==136:
                t=2*n+1
                poly([p(t-.7,119),p(t,135),p(t+.7,119),p(t,109)],BRONZE[3],BRONZE[5])
                dot(*p(t,123),BRONZE[7])
    ring(x,y,135,hi=pi*2,lo=pi,metal=BRONZE)
    ring(x,y,88,hi=pi*2,lo=pi,metal=BRONZE)
    for sign in (-1,1):
        a=x+sign*128
        pillar(a,186,35,75,IRON)
        fleche(a,118,32,55)
        disc(a,175,25,.03,.81,True)
        ivy(a+sign*19,188,42)
        ivy(a-sign*9,205,20)
        tube([(a+sign*4,327),(a+sign*44,364),(a-sign*44,358),(a+sign*57,386)],(9,.53))
        for j in range(6):s.sprout(a+s.R.randint(-29,29),351+s.R.randint(-6,17),s.R.uniform(.62,1.1))
        for j in range(3):
            t=16+sign*(3+j*2)
            line([p(t,132),p(t,158)],ink,6)
            line([p(t,134),p(t,166)],BRONZE[5],3)
            gem(*p(t,157),5,12,BRONZE[6])
    for sign in (-1,1):
        poly([(x+sign*69,43),(x+sign*33,61),(x,9),(x,94),(x+sign*48,96)],BRONZE[3],ink,3)
        line([(x+sign*69,43),(x+sign*33,61),(x,9)],BRONZE[6],2)
    window_rose(x,65,41,STORM)
    for j in range(3):
        gem(x,20,11-3*j,18-j*4,[BRONZE[4],STORM[3],STORM[6]][j])
    s.finish(1.5)



if __name__ == "__main__":
    gate()
    solar_organ()
    orrery()
    gable()
    standard()
    anvil()
    perch()
