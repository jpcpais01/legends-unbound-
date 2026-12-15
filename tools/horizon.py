"""Paint the opening panorama in depth planes. Coordinates match the 960x540 stage."""
from pathlib import Path
from math import sin, cos, pi
from random import Random

import numpy as np
from PIL import Image, ImageDraw, ImageFont, ImageFilter

W,H = 1560,720
Y,X = np.indices((H,W),dtype='float32')
X -= 300
Y -= 90
rng = np.random.default_rng(1160)
rand = Random(213)
ri, ru, pick = rand.randint,rand.uniform,rand.choice
rgb = lambda h: tuple(bytes.fromhex(h))
def mix(a,b,t):
    return tuple(round(x+(y-x)*min(1,max(0,t))) for x,y in zip(rgb(a),rgb(b)))

def noise(w,h):
    grid = rng.normal(size=(h,w)).astype('float32')
    return np.asarray(Image.fromarray(grid).resize((W,H),Image.Resampling.BICUBIC))

def paint(layer,offset=(300,90)):
    brush = ImageDraw.Draw(layer)
    def pt(x,y):
        return round(x+offset[0]),round(y+offset[1])
    def poly(c,*points):
        brush.polygon([pt(*p) for p in points],rgb(c) if isinstance(c,str) else c)
    def line(c,*points,w=1):
        brush.line([pt(*p) for p in points],rgb(c) if isinstance(c,str) else c,w)
    def oval(c,x,y,rx,ry):
        brush.ellipse((*pt(x-rx,y-ry),*pt(x+rx,y+ry)),rgb(c) if isinstance(c,str) else c)
    def rect(c,x,y,u,v):
        brush.rectangle((*pt(x,y),*pt(u,v)),rgb(c) if isinstance(c,str) else c)
    return poly,line,oval,rect

def tint(arr,c,amount):
    arr += (np.array(rgb(c))-arr)*np.clip(amount,0,1)[:,:,None]

def sky():
    # Broken cloud shelves. Backlighting is strongest along the lower edges.
    distance = np.hypot(X-605,Y-157)
    angle = np.arctan2(Y-157,X-605)
    dust = noise(27,65)*.32 + noise(60,130)*.21 + noise(180,240)*.1
    cloud = sum(noise(13*2**j,13*2**j)*.58**j for j in range(7))
    bank = cloud + dust + .5*np.cos((Y+38*np.sin(X/118))/27)
    proximity = np.exp(-(distance/285)**2)
    bands = [-90,0,85,155,220,285,354]
    colors = list(map(rgb,['050e24','0a2846','296890','e58079','ffae69','fff09f','f38250']))
    light = np.stack([np.interp(Y+dust*6,bands,c) for c in zip(*colors)],axis=2)
    tint(light,'ff8c43',proximity*.94)
    tint(light,'ffec84',np.exp(-(distance/136)**2))
    # Tile the cloud density in X. At runtime the clouds travel behind the
    # citadel and their lit edges are evaluated relative to the fixed sun.
    field=bank[:392].copy()
    blend=np.linspace(0,1,160)
    field[:,:160]=field[:,-160:]*(1-blend)+field[:,:160]*blend
    Image.fromarray(np.uint8(np.clip(128+field[:,:-160]*52,0,255))).save('art/clouds.png')
    rays = (.5+.5*np.cos(angle*41+np.sin(angle*15)*2))**8
    glow = np.exp(-abs(distance-91)/34)
    light += (rays*glow)[:,:,None]*[52,48,31]+glow[:,:,None]*[28,35,18]
    # The broken gold rings echo the mark at the top of the logotype.
    tint(light,'ffe696',np.where((abs(distance-106)<.55)&(np.sin(angle*9)>.15),.9,0))
    tint(light,'fff6bb',(distance<92)*1.)
    tint(light,'ffbc52',(distance<89)*np.clip(.24+(Y-123)/150+dust*.11,0,1))
    light += (noise(139,360)*1.6+rng.normal(0,1.4,X.shape))[:,:,None]
    image=Image.fromarray(np.uint8(np.clip(light,0,255)))
    p,l,e,r=paint(image)
    for _ in range(680):
        x,y=ri(-300,1260),ri(-90,105)
        if abs(x-605)<110 or y>ri(15,106): continue
        c=pick(['6393b1','79b1cc','f7e5b3'])
        l(c,(x,y),(x,y))
        if ri(0,20)==0:
            l(c,(x-1,y),(x+1,y))
            l(c,(x,y-2),(x,y+2))
            l('ffffff',(x,y),(x,y))
    # Nonzero alpha keeps the sky RGB intact in the texture importer.
    # Opaque paint from this point forward occludes the cloud layer.
    image.putalpha(96)
    for k in range(4):
        # Recursive ridge profiles with long fractured sunlit slopes.
        x0=np.arange(W)
        ridge=np.interp(x0,[0,320,506,657,774,854,965,1076,1194,1350,1559],
            [200,146,209,127,230,263,280,213,122,216,157])+k*39
        for n in (10,30,75,170,400,850):
            ridge+=np.interp(x0,np.linspace(0,W,n),rng.normal(0,155/n**.71,n))
        ridge=np.clip(ridge,82+k*29,351)
        side=np.roll(ridge,6)-np.roll(ridge,-5)
        for j,y in enumerate(ridge):
            x=j-300
            shine=max(0,1-abs(x-620)/460)
            c=mix(['845476','56476b','2b3d5a','112841'][k],
                  ['ffaf76','e47a63','955065','453651'][k],shine)
            l(c,(x,y),(x,365))
            if k<2:
                bright=max(0,side[j]*(1 if x>620 else -1)+ri(-6,6))
                if bright>0:
                    l(mix('b77171','ffe3a2',shine*.7+bright*.025),(x,y),(x+(-1 if x>620 else 1)*bright*.87,y+bright*1.6))
            elif ri(0,3)==0 and y<345:
                h=ri(1,6)
                p(c,(x-1,y+2),(x,y-h),(x+2,y+2))
    return image

def spire(draw,x,y,w,h,near=True):
    p,l,e,r=draw
    side,stone,lit,roof,edge=('292440','51405a','ce7555','231d39','ffa454') if near else (
        '704052','9e5459','e68957','623250','ffc96e')
    left,right=x-w//2,x+w//2
    top=y-h
    r(side,left,top,right,y)
    r(stone,left,top,x-1,y)
    l(lit,(left,top),(left,y))
    for i in range(h//2):
        a,b=ri(left,right-2),ri(top,y)
        l(pick([side,stone,lit if a<x-2 else side]),(a,b),(a+1,b))
    for row in range(top+4,y-6,11):
        for a in range(left+2,right-1,4):
            c=pick(['ffcd6a','ff8f3a','291c38','301b33'])
            l(c,(a,row),(a,row+ri(1,4)))
    for row in [top,top+h//2,y-2]:
        r(side,left-1,row,right+1,row+1)
        l(lit,(left-1,row),(x,row))
    tip=top-w*ru(1.15,2.1)
    p(roof,(left-3,top),(x,tip),(right+3,top))
    p(stone,(left-2,top-1),(x,tip),(x-2,top-3))
    l(edge,(left-2,top),(x,tip))
    l(side,(x,tip+2),(x,tip-8))
    if w>=13:
        # Exposed poles receive moving pennants in home.gd.
        e('fff29b',x,tip-9,.55,.55)

def citadel(image):
    draw=paint(image)
    p,l,e,r=draw
    for i in range(56):
        x=ri(498,819)
        spire(draw,x,314,ri(5,13),ri(16,54),False)
    for x,y,w,h in [(565,290,11,56),(595,271,17,68),(620,246,13,70),(664,258,16,76),
                    (687,265,14,54),(705,264,13,46),(641,242,22,93)]:
        spire(draw,x,y,w,h,False)
    for j in range(2):
        for i in range(27):
            x=ri(542,725)
            h=int(ri(30,77)+(99-abs(x-638))*.5)
            spire(draw,x,291+27*j,ri(6,15),h,j==1)
    for x,y,w,h in [(632,242,10,87),(652,227,12,74),(642,218,16,99),(641,255,22,72),
                    (609,269,16,65),(678,281,17,64),(588,284,14,34),(699,286,13,39)]:
        spire(draw,x,y,w,h)
    # Great rose window and stepped buttresses.
    for rad,c in [(8,'2a1b37'),(6,'eb7737'),(4,'642637'),(2,'fff38a')]:
        e(c,641,215,rad,rad)
    for i in range(8):
        a=i*pi/4
        l('ffda6d',(641,215),(641+cos(a)*6,215+sin(a)*6))
    # Viaduct piers cut out against the atmospheric mountains.
    for start,end,at in [(334,625,288),(690,1000,282)]:
        for x in range(start,end,32):
            for k in range(32):
                base=at+9+round(20*(1-(1-((k-16)/16)**2)**.5))
                l('282438',(x+k,at),(x+k,base if 2<k<30 else 360))
                l('c56c52',(x+k,base),(x+k,base+1))
            l('e08550',(x+3,at+24),(x+3,360))
            r('35273c',x-4,at-5,x+4,at+7)
            l('faac67',(x-4,at-5),(x+4,at-5))
            for a in range(0,32,4):r('35273c',x+a,at-2,x+a+1,at)
    for k in range(4):
        for i in range(62):
            x=ri(516+k*9,761-k*9)
            y=237+round(abs(x-636)*.58)+ri(0,30)+k*17
            if y>340: continue
            b=x+ri(-32,24)
            w=ri(4,23)
            p(pick(['191d33','2c243d','3d2c47']),(x-w,y+20),(x,y),(x+w,y+8),(b+w,360),(b-w,360))
            p(pick(['664058','945451','482d44']),(x-w,y+20),(x,y),(b-w,360))
            l('b65c53',(x-w,y+19),(x,y))
            if ri(0,2)==0:
                spire(draw,x,y+7,ri(5,11),ri(10,25))
    for x,y in [(577,284),(596,260),(685,276),(722,294)]:
        spire(draw,x,y+5,16,33)
    # Gatehouse and stone curtain facing the water.
    for a,b,y in [(588,649,276),(649,692,269),(610,680,292)]:
        r('33263c',a,y,b,y+25)
        for i in range(a,b,4):
            r('33263c',i,y-3,i+1,y)
            l('a76347',(i,y-3),(i+1,y-3))
            if (i-a)%12==0:r('191c37',i,y+3,i+3,y+22)
            else: l(pick(['ff9744','6d4350']),(i,y+7),(i,y+9))
        l('e49152',(a,y),(b,y))
    for x in [611,667]:
        spire(draw,x,321,14,48)
    for x in [625,651]:
        spire(draw,x,323,12,29)
    for w,c in [(10,'7e4442'),(8,'e68a40'),(7,'211931'),(4,'ff9c35'),(2,'ffed88')]:
        p(c,(638-w,321),(638-w,307),(638,307-w),(638+w,307),(638+w,321))
    for j in range(13):
        l(pick(['865052','da8654','312339']),(631-j,320+j*2),(645+j,320+j*2))
    for i in range(198):
        x=ri(488,790)
        y=ri(340,355)+int(abs(x-638)*.052)
        if abs(x-638)<28 or y>353:continue
        p(pick(['181934','28213a','573044']),(x-18,y+3),(x+2,y-ri(1,8)),(x+10,y+5))
        if ri(0,5)==0:l('ff7131',(x,y),(x+2,y))
    for side in [-1,1]:
        for j in range(280):
            x=636+side*(158+j)
            y=337-80*min(1,j/55)+13*sin(j*.056)+ri(-6,6)
            c=mix('23203d','121e37',j/186)
            l(c,(x,y),(x,360),w=3)
            if ri(0,5)==0:pine(draw,x,y+11,ri(14,47),c)
    # Haze catches the reflected sunset between the city and the lake.
    light=np.array(image.convert('RGB'),dtype=float)
    tint(light,'ec8065',np.exp(-abs(Y-353)/29)*np.exp(-((X-630)/337)**2)*.91)
    waves=noise(75,478)+noise(220,685)*.36
    row=np.clip((798-Y*1.04+waves*3).astype(int),0,H-1)
    col=np.clip((X+300+waves*5).astype(int),0,W-1)
    water=light[row,col]*.73
    tint(water,'112340',np.clip((Y-345)/124,0,1)*.92)
    tint(water,'ffd083',np.exp(-((X-587)/89)**2)*np.clip(waves-.36,0,1))
    light[Y>=354]=water[Y>=354]
    result=Image.fromarray(np.uint8(light))
    result.putalpha(image.getchannel('A'))
    return result


def pine(draw,x,y,h,c):
    p,l,e,r=draw
    l(c,(x,y),(x,y-h),w=max(1,h//45))
    for i in range(h//3):
        length=ru(.15,.95)
        t=y-h+length*h
        d=pick([-1,1])*h*ru(.08,.27)*length**.6
        p(c,(x,t-h*.13),(x+d,t),(x+d*.4,t-h*.011),(x+d*.55,t+h*.022),(x,t))

def bluff():
    image=Image.new('RGBA',(W,H))
    draw=paint(image)
    p,l,e,r=draw
    for side in [-1,1]:
        for k in range(3):
            c=['192441','131932','0d1122'][k]
            for j in range(115):
                x=(470 if side<0 else 785)+side*(j*5+k*45)
                y=450+k*34-j*2.9+22*sin(j*.16+k)+ri(-12,10)
                p(c,(x-10,y),(x+10,y),(x+22,635),(x-25,635))
                pine(draw,x,y+18,ri(43,98)+j,c)
    # Dark strata break into the foreground. Leave a ledge under both boots.
    p('070c19',(600,650),(656,511),(705,484),(684,452),(725,431),(857,424),(993,414),(1300,469),(1300,650))
    for j in range(150):
        x=ri(672,1100)
        y=ri(446+max(0,734-x)//2,620)
        b=x-ri(0,54)
        w=ri(7,44)
        p(pick(['171327','0c1425','20182c']),(x-w,y+8),(x,y),(x+w,y+8),(b,y+90))
        p(pick(['2c1e30','261c31','121124']),(x-w,y+8),(x,y),(b,y+90))
        l(pick(['402536','5e3131','1a162d']),(x-w,y+8),(x,y))
    for x,y,w in [(694,455,58),(745,435,81),(819,438,53),(851,424,32),(949,439,51)]:
        p('141023',(x-16,y+2),(x+w*.4,y-8),(x+w,y),(x+w-21,y+48),(x+12,y+26))
        p('412239',(x-16,y+2),(x+22,y+3),(x+12,y+26))
        p('814039',(x-16,y+2),(x+w*.4,y-8),(x+w,y),(x+24,y+3))
        l('df7742',(x-16,y+2),(x+w*.4,y-8),(x+w*.7,y-4))
    image.save('art/bluff.png')
    # Flowers and overhanging branches can move without dragging the cliff.
    image=Image.new('RGBA',(W,H))
    p,l,e,r=paint(image)
    for i in range(530):
        x=ri(733,1049)
        if 760<x<839: continue
        y=ri(422,453)-int((x-858)*.14)
        if x>855:r('141022',x,y,x+2,y+56)
        u,v=x+ri(-3,12),y-ri(1,22)
        p(pick(['160f22','2d1925','7c2827','421825']),(x-2,y),(u,v),(x+1,y+1))
        if i%7==0:
            e(pick(['cf2828','ff4730','a4132a']),u,v,ri(1,3),ri(1,2))
            l('ff9653',(u-1,v-1),(u+1,v-1))
    # Spindly branches frame the upper corners.
    def branch(x,y,a,h,w):
        u,v=x+h*cos(a),y+h*sin(a)
        p('080e1d',(x,y-w),(u,v-w*.6),(u,v+w*.5),(x,y+w))
        if w>2:
            branch(u,v,a+ru(-.4,.4),h*.86,w*.68)
            branch(u,v,a+pick([-1,1])*ru(.52,1.05),h*.61,w*.49)
        else:
            for i in range(28):
                b,d=u+ri(-21,21),v+ri(-10,10)
                e(pick(['100f1f','291427','451529','78192b']),b,d,ri(1,6),ri(1,3))
    for j in range(6):
        branch(1160,ri(-74,130),pi+ru(-.45,.6),ri(48,85),ri(12,21))
        branch(-210,ri(-56,160),ru(-.6,.4),ri(45,76),ri(14,24))
    image.save('art/boughs.png')

def knight():
    # The trailing plume and cloak share wind. Plate boots remain on the ledge.
    figure=Image.new("RGBA",(368,260))
    p,l,e,r=paint(figure,(-658,-200))
    # Layered plate, a warm reflected edge on the left and blue fill from the lake.
    ink,iron,steel,edge='090a1a','202039','3e4863','8190a4'
    shade,gold,rim,hot='632e2a','bb7333','ffbd5b','fff2ae'
    p(ink,(768,317),(810,315),(825,370),(827,394),(837,420),(844,433),
      (839,437),(810,437),(806,414),(790,365),(777,394),(768,429),
      (758,435),(733,435),(735,427),(749,418),(754,382))
    for x,y,s in [(766,381,-1),(816,381,1)]:
        def plate(c,*points):
            p(c,*[(x+dx+s*dy*.31,y+dy) for dx,dy in points])
        plate(ink,(-13,-31),(11,-35),(10,-3),(12,8),(6,34),(11,45),(-10,44),(-12,14))
        plate(steel,(-10,-29),(7,-28),(8,-4),(-4,1),(-11,-9))
        plate(iron,(-6,-19),(8,-23),(7,-9),(2,-3))
        for t in [-21,-16,-11]:
            plate('a16a42',(-10,t),(7,t+4),(-11,t+1))
        plate(steel,(-10,1),(8,7),(4,33),(-7,36))
        plate(iron,(-4,10),(7,8),(5,30),(-3,34))
        plate(edge,(-9,6),(-4,12),(-7,32))
        plate(rim,(-10,4),(-8,10),(-9,31))
        plate(gold,(-10,33),(6,29),(6,33),(-10,36))
        plate(steel,(-8,37),(6,34),(8,41),(-10,41))
        plate(ink,(-13,-6),(-6,-12),(11,-4),(11,3),(-4,12),(-13,6))
        plate(gold,(-13,-4),(-6,-11),(10,-4),(8,3),(-4,9),(-12,4))
        plate(iron,(-10,-4),(-6,-9),(8,-3),(-4,7))
        plate(edge,(-10,-4),(-6,-9),(-5,3))
        plate(hot,(-13,-4),(-5,-11),(-11,-2),(-12,4))
    for x,y in [(733,433),(806,435)]:
        p(ink,(x,y),(x+3,y-7),(x+17,y-15),(x+30,y-12),(x+34,y-2),(x+29,y+2),(x,y+2))
        p(steel,(x+2,y-2),(x+4,y-6),(x+18,y-13),(x+27,y-10),(x+13,y-8))
        l(gold,(x+1,y-2),(x+15,y-4),(x+30,y-4))
        for j in range(3):
            a=x+8+j*4
            l(iron,(a,y-8-j*2),(a+4,y-4))
    l(hot,(734,430),(737,426),(748,420),(754,395))
    # Cuirass and faulds above the split tabard.
    p(ink,(752,289),(777,262),(811,265),(829,305),(817,331),
      (831,379),(809,370),(788,354),(774,379),(751,366),(764,325))
    p('6d1025',(772,331),(800,330),(787,364),(778,393),(768,371))
    p('c11c22',(773,350),(781,349),(776,383))
    p(steel,(752,292),(798,277),(789,313),(768,324))
    p(iron,(772,300),(804,287),(800,318),(774,326))
    for j in range(4):
        a,b=758+j*2,305+j*6
        p('15162e',(a,b),(a+28,b-4),(a+33,b+5),(a+4,b+7))
        l('735247',(a,b+4),(a+19,b+2),(a+27,b-2))
    p('492331',(760,328),(804,320),(810,329),(761,338))
    l(gold,(760,328),(804,321))
    for j in range(4):
        a,b=762-j*3,335+j*7
        p(ink,(a,b),(a+22,b-4),(a+22,b+9),(a+16,b+14),(a-3,b+7))
        p(steel,(a,b),(a+21,b-2),(a+15,b+10),(a-2,b+6))
        p(iron,(a+3,b+1),(a+20,b-3),(a+16,b+9))
        l(gold,(a-2,b+6),(a+16,b+11),(a+21,b+6))
        l(rim,(a-2,b+5),(a,b),(a+3,b+1))
    # Articulated gauntlet and hanging elbow guard.
    p(ink,(756,283),(777,288),(768,316),(766,330),(755,345),(756,353),
      (742,358),(734,351),(743,335),(745,315),(740,302))
    for j in range(6):
        a,b=746+min(j,2)*2-max(0,j-2)*3,300+j*7
        p(ink,(a-3,b-4),(a+18,b-3),(a+18,b+8),(a+11,b+13),(a-3,b+7))
        p(steel,(a-2,b-2),(a+15,b+1),(a+11,b+11),(a-1,b+5))
        p(iron,(a+4,b-2),(a+15,b-1),(a+12,b+10),(a+6,b+7))
        l(gold,(a-2,b+5),(a+10,b+10),(a+16,b+5))
        l(rim,(a-2,b+4),(a-2,b-1),(a+2,b))
    p(ink,(740,339),(754,345),(751,355),(740,357),(735,350))
    for j in range(3):
        a,b=741-2*j,341+4*j
        p(steel,(a,b),(a+5,b+1),(a+9,b+6),(a+2,b+5))
        l(rim,(a+3,b),(a,b),(a-1,b+2))
    # Cool blade, sunset along its cutting edge.
    p('25152c',(745,348),(740,355),(675,417),(710,376))
    p('84acbf',(744,351),(733,366),(675,417))
    p('fff5be',(742,352),(713,382),(675,417))
    l('ed8742',(675,417),(740,352))
    p('f1a03e',(720,347),(731,350),(744,362),(748,374),(743,368),(736,364),(725,354))
    l('ffe494',(720,347),(733,352),(745,366))
    e('572732',736,358,5,5)
    e('efb451',735,357,3,3)
    e('fff6b8',734,356,1,1)
    # Nightfall in three-quarter profile. The red slit sits under the
    # sculpted brow. Keep its silhouette clear of the plume's root.
    p(ink,(761,247),(766,234),(779,225),(796,228),(805,238),(805,262),
      (788,278),(767,276),(760,262))
    p(steel,(763,248),(769,235),(782,227),(797,232),(802,241),(789,254))
    p(edge,(764,247),(769,235),(782,228),(791,231),(779,233),(771,244))
    p('ffe5a0',(763,244),(768,234),(779,228),(772,236),(769,245))
    p(iron,(776,244),(786,233),(794,234),(800,239),(785,248))
    p(ink,(756,231),(770,245),(785,244),(814,220),(806,245),
      (797,259),(786,271),(769,277),(759,259))
    p(gold,(756,231),(771,247),(784,244),(812,222),(801,243),(787,249),(768,253))
    p(hot,(757,233),(770,245),(782,244),(807,226),(782,247),(769,249))
    p(shade,(770,250),(788,247),(804,235),(799,242),(769,254))
    p(gold,(790,253),(810,239),(801,254),(787,264))
    l(rim,(791,252),(807,242),(802,249))
    p(steel,(764,259),(785,253),(789,263),(771,276))
    p(iron,(769,260),(787,255),(789,263),(775,271))
    for j in range(4):
        a,b=772+3*j,260-j
        l(ink,(a,b),(a+1,b+7-j))
    l(gold,(765,258),(771,275),(790,263))
    p('fa2c12',(767,252),(787,249),(779,255),(768,257))
    l('fff49d',(768,254),(773,254),(782,251))
    p(gold,(763,253),(768,219),(774,244),(769,253),(771,274))
    p(hot,(763,251),(768,221),(768,244))
    p('640b1d',(764,244),(768,236),(772,244),(767,250))
    p('ff451c',(765,244),(768,238),(769,245),(767,248))
    e(hot,767,242,1,1)
    # A claw-shaped clasp and deep relief on the shoulder.
    p('4d0b22',(751,283),(767,267),(786,270),(801,258),(818,279),(801,299))
    p('be1921',(753,279),(765,266),(786,270),(800,262),(784,277))
    l('ff9737',(758,272),(765,265),(781,269),(788,269))
    p(ink,(737,304),(739,286),(753,272),(772,270),(788,287),(783,301),(759,312))
    p(gold,(738,301),(741,286),(753,273),(770,271),(785,286),(781,298),(759,309))
    p(steel,(742,299),(745,286),(755,276),(768,274),(782,287),(777,298),(759,305))
    p(iron,(746,299),(754,283),(767,277),(781,289),(776,297),(760,305))
    p(edge,(744,297),(746,286),(755,276),(765,275),(754,281))
    l(hot,(738,300),(741,286),(753,273),(769,271),w=2)
    l(rim,(739,300),(758,307),(778,299))
    p(gold,(751,294),(756,295),(762,280),(766,294),(775,289),(760,302))
    p(hot,(757,294),(762,281),(760,299))
    p('be1e22',(760,295),(763,291),(764,295),(760,298))
    for x,y in [(744,299),(751,302),(766,302),(773,299)]:
        e(rim,x,y,1,1)
    figure.save("art/sentinel.png")
    wind=Image.new("RGBA",figure.size)
    p,l,e,r=paint(wind,(-658,-200))
    # Raise the plume at its socket and separate its two streaming tails.
    p('571126',(778,229),(781,218),(798,208),(816,210),(855,226),(885,228),
      (860,233),(892,247),(853,241),(830,231),(839,244),(812,227),(793,221),(786,230))
    p('aa1624',(778,228),(784,215),(800,207),(815,208),(855,225),(875,227),
      (851,229),(873,239),(839,229),(816,217),(798,216),(785,228))
    p('f4371d',(779,226),(785,214),(801,207),(815,209),(846,223),(812,213),(796,212))
    l('ffae49',(779,226),(783,216),(797,207),(814,208),(827,213))
    l('fa6729',(790,219),(803,215),(821,219),(838,227))
    p('430d21',(776,286),(798,277),(819,282),(856,299),(912,289),(986,312),(954,313),
      (988,338),(945,330),(964,349),(936,340),(960,368),(931,360),(949,381),(904,372),
      (892,380),(870,375),(886,389),(851,380),(825,400),(809,390),(794,353),(784,317))
    p('921228',(776,286),(801,279),(818,283),(857,300),(912,291),(966,308),
      (932,305),(965,330),(928,320),(946,338),(918,328),(946,364),(917,352),
      (934,374),(906,366),(874,347),(897,373),(849,365),(820,393),(803,362))
    p('de2223',(777,286),(800,278),(815,282),(856,299),(907,290),(944,298),
      (904,295),(862,311),(821,303))
    p('fc3920',(779,286),(801,277),(817,285),(850,298),(804,286))
    p('630e22',(790,300),(858,313),(913,302),(930,312),(894,310),(862,329),(832,324))
    p('ce1921',(784,293),(836,318),(879,321),(913,313),(942,336),(909,325),(858,340),(830,331))
    p('370e21',(784,297),(810,328),(840,349),(853,363),(820,395),(803,357))
    p('ae1625',(785,296),(821,329),(844,344),(880,351),(850,350),(818,341))
    p('e12b22',(786,298),(817,323),(854,341),(838,338),(815,327))
    p('751027',(792,316),(821,353),(822,380),(811,362))
    p('490e22',(828,331),(877,343),(914,358),(890,353),(900,365),(867,345))
    l('ff8235',(777,286),(801,277),(811,280),(824,287),(857,299),(910,290))
    l('d88c36',(800,360),(814,385),(826,391),(851,373),(881,383))
    l('f29a3e',(785,286),(804,282),(856,304),(906,295),(926,297))
    l('56152b',(787,302),(823,339),(844,348),(877,351))
    l('f2993e',(800,354),(815,380),(827,385),(850,369),(876,378))
    p('be6529',(809,365),(821,373),(823,383),(817,378))
    p('731027',(815,371),(820,375),(821,380))
    # A golden sun embroidered into the folds.
    for i in range(12):
        a=pi*i/6
        u,v=cos(a),sin(a)
        l('d58535',(844+u*9+v*5,326+v*8),(844+u*(19 if i%3==0 else 14)+v*8,326+v*(18 if i%3==0 else 13)))
    p('ffb742',(837,317),(850,326),(850,336),(838,326))
    p('972126',(841,322),(847,326),(848,332),(841,327))
    wind.save("art/mantle.png")

def wordmark():
    """Emboss a two-line Cinzel mark with a winged sun and a long central blade."""
    size=(920,440)
    mark=Image.new("RGBA",size)
    p,l,e,r=paint(mark,(460,0))
    gold='ecad54'
    ivory='fff2bb'
    for s in (-1,1):
        for j in range(4):
            x=s*(157-26*j)
            y=26+21*j
            p('87461d',(s*29,75+j*8),(s*58,y+11),(x,y),(s*61,y+28))
            p(gold,(s*34,74+j*8),(s*61,y+12),(x,y),(s*65,y+21))
            l(ivory,(s*33,73+j*8),(s*57,y+11),(x,y),w=2)
        p(gold,(s*91,67),(s*344,87),(s*101,74))
        p(gold,(s*102,86),(s*235,93),(s*116,91))
        p(gold,(s*40,398),(s*346,401),(s*40,403))
        for x in (29,356):
            p(ivory,(s*x,396),(s*(x+6),401),(s*x,406),(s*(x-6),401))
    for j in range(32):
        a=j*pi/16
        b=62 if j%2==0 else 54
        l(gold,(cos(a)*42,73+sin(a)*42),(cos(a)*b,73+sin(a)*b),w=2)
    for rad,c in [(46,gold),(43,'29182b'),(38,'ffdf8a'),(34,'aa591c'),(31,'0f182b')]:
        e(c,0,73,rad,rad)
    for s,c in [(-1,ivory),(1,gold)]:
        p(c,(0,4),(s*11,66),(0,128))
        p(c,(0,74),(s*53,71),(s*13,82),(0,95))
        p(c,(0,380),(s*18,401),(0,424))
        p('291023',(0,386),(s*13,401),(0,417))
        p(c,(0,390),(s*9,401),(0,412))
    for w,h,c in [(14,23,'612719'),(10,18,'ffbd48'),(6,13,'da411c'),(3,8,'fff7ad')]:
        p(c,(0,73-h),(w,73),(0,73+h),(-w,73))
    for word,base,height,tracking in [('INFINITE',262,156,4),('KINGDOM',357,83,26)]:
        mask=Image.new("L",size)
        letters=[]
        for i,char in enumerate(word):
            scale=1.19 if i in (0,len(word)-1) and word=='INFINITE' else 1
            font=ImageFont.truetype(str(Path(__file__).resolve().parents[1]/'Cinzel.ttf'),round(height*scale))
            font.set_variation_by_axes([700])
            letters.append((char,font,font.getlength(char)))
        x=-.5*(sum(q[2] for q in letters)+tracking*(len(word)-1))
        for char,font,advance in letters:
            ImageDraw.Draw(mask).text((460+x,base),char,font=font,fill=255,anchor='ls')
            x+=advance+tracking
        for pad,drop,c in [(9,7,'110c1e'),(5,5,'733413'),(3,2,'ffd980'),(1,1,'864113')]:
            mark.paste(rgb(c),(0,drop,*[size[0],size[1]+drop]),mask.filter(ImageFilter.MaxFilter(pad)))
        value=np.asarray(mask,dtype=float)/255
        row=np.arange(440)
        levels=[0,.23,.49,.5,.75,1,1.04]
        palette=list(map(rgb,['fdd990','fffcd7','ffe595','ffc362','ee8c2f','ffd779','fff3bc']))
        gradient=np.stack([np.interp((row-base+height*.8)/(height*.8),levels,c) for c in zip(*palette)],axis=1)
        edge=30*(np.roll(value,-3,axis=0)-np.roll(value,3,axis=0))*2
        edge+=39*(np.roll(value,-3,axis=1)-np.roll(value,3,axis=1))
        edge+=rng.normal(0,5,value.shape)
        fill=np.clip(gradient[:,None,:]+edge[:,:,None],0,255)
        mark.paste(Image.fromarray(np.uint8(fill)),(0,0),mask)
    shadow=Image.new("RGBA",size,'#030514')
    shadow.putalpha(mark.getchannel("A").filter(ImageFilter.MaxFilter(11)).filter(ImageFilter.GaussianBlur(8)))
    shadow.alpha_composite(mark)
    shadow.save('art/logotype.png')

def aurelis(scene, rng):
    """Afternoon from the canal looking up at the Regent's rose window."""
    p,l,e,r=paint(scene,(0,0))
    ink='2e253f'
    gold='ffc054'
    cream='fff1b1'
    # Light cuts across successive banks of haze behind the white towers.
    for j in range(136):
        sky=mix('488caf','ffbf74',j/66)
        l(sky,(0,j),(679,j))
    sun_x,sun_y=446,42
    # Thin horizontal wisps cross the edge of the solar halo.
    pixels=scene.load()
    for x in range(sun_x-102,sun_x+102):
        for y in range(103):
            radius=((x-sun_x)**2+(y-sun_y)**2)**.5
            opacity=max(0.,1.-radius/102.)**1.25
            pixels[x,y]=tuple(round(v+(c-v)*opacity) for c,v in zip((255,235,153),pixels[x,y]))
    for j in range(83):
        a,b=rng.randint(300,670),rng.randrange(62)
        l(mix('a9bcc3','ffe5a0',b/43),(a,b),(a+rng.randrange(4,32),b))
    e('fff6b8',sun_x,sun_y,26,26)
    e('fffddf',sun_x,sun_y,24,24)
    for distance in range(2):
        for x in range(275,680,11):
            y=rng.randint(51,76)+distance*14
            h=rng.randint(8,28)
            r(['cc8675','9f5c5e'][distance],x-6,y,x+6,111)
            r(['f8b479','d98d65'][distance],x-6,y,x-2,105)
            p(['966b70','675272'][distance],(x-8,y),(x,y-h),(x+8,y))
            l('ffd98b',(x-8,y),(x,y-h))
    # Multi-tiered belfries with verdigris spires. Keep broad strokes
    # at thumbnail scale, reserving the brightest highlights for the front.
    def tower(x,y,w,bottom):
        h=int(2.5*w)
        r(ink,x-w,y,x+w,bottom)
        r('f4be74',x-w+2,y,x+w//3,bottom)
        r('a7584f',x+w//3,y,x+w-1,bottom)
        for i in [-.67,.12,.58]:
            a=x+int(i*w)
            d=int(w*.21)
            p('503759',(a-d,y+11),(a,y+6),(a+d,y+11),(a+d,y+31),(a-d,y+31))
            l(cream,(a-d-1,y+32),(a-d-1,y+11),(a,y+6))
            l('498699',(a,y+13),(a,y+27))
        for v in [y,y+4,y+33,y+38]:
            r(ink,x-w-2,v,x+w+2,v+2)
            l(cream,(x-w-2,v),(x+w+2,v))
        p('134359',(x-w-3,y-1),(x,y-h),(x+w+4,y-1))
        p('319290',(x-w-2,y-2),(x,y-h),(x-1,y-2))
        l('87d4bb',(x-w,y-3),(x,y-h))
        l('f5b746',(x,y-1),(x,y-h-5))
        e(cream,x,y-h-3,1,1)
    for x,y,w in [(392,63,12),(420,86,9),(475,67,13),(596,62,18),(621,45,11)]:
        tower(x,y,w,106)
    # North transept. Its rose and the roofline become live light
    # sources in home.gd, so keep the bearings registered between builds.
    x=536
    p('6d3c4c',(493,110),(493,49),(x,16),(577,49),(577,110))
    p('f6c67e',(496,106),(496,51),(x,19),(569,48),(569,106))
    p('287879',(493,52),(x,13),(582,47),(581,57),(x,24))
    for z,col in [(13,gold),(18,ink),(23,'ffed98')]:
        l(col,(491,34+z),(x,z),(581,34+z),w=2)
    for j in range(3):
        l('75454b',(x-34,86+6*j),(x+33,86+6*j),w=3)
        l(cream,(x-34,85+6*j),(x+33,85+6*j))
    for a in range(506,570,10):
        p('49314a',(a-3,104),(a-3,91),(a,86),(a+3,91),(a+3,104))
        l('fff490',(a,91),(a,97))
    tower(500,44,13,105)
    tower(574,40,13,105)
    for offset in (-1,1):
        a=x+offset*23
        tower(a,63,6,104)
    for radius,col in [(22,'b16b3f'),(21,cream),(19,ink),(17,'d38a35'),(16,'242853')]:
        e(col,x,61,radius,radius)
    for j in range(12):
        t=pi*j/6
        a,b=x+11*cos(t),61+11*sin(t)
        l(['64e6e2','ec5266','73b9ff'][j%3],(x+6*cos(t),61+6*sin(t)),(a,b),w=4)
        l(gold,(x+6*cos(t+.26),61+6*sin(t+.26)),(x+16*cos(t+.26),61+16*sin(t+.26)))
        e('fff7ac',a,b,1,1)
    e(ink,x,61,6,6)
    e(gold,x,61,5,5)
    e('fff8b6',x,61,3,3)
    # Reflected masonry breaks into small, uneven ribbons downstream.
    pixels=scene.load()
    for j in range(103,136):
        for a in range(264,680):
            b=round(a+sin(j*2.7+a*.044)*6+rng.uniform(-2,2))
            wall=pixels[min(679,b),205-j]
            sea=mix('5dbfb2','124661',(j-103)/32)
            pixels[a,j]=tuple(round(u*.34+v*.66) for u,v in zip(wall,sea))
        for _ in range(4):
            a=sun_x+rng.randint(-23,27)
            l(cream,(a,j),(a+rng.randint(2,12),j))
    # Two arcades emerge from the dark banks, framing an open canal.
    for a in [354,412,559,617]:
        for i in range(-29,30):
            y=119-round(20*max(0.,1-(i/25)**2)**.5)
            l('623946',(a+i,87),(a+i,y))
            l('e69751',(a+i,91),(a+i,y-4))
            l(cream,(a+i,y-5),(a+i,y-4))
        for v,c in [(86,ink),(87,gold),(90,'854351')]:
            l(c,(a-29,v),(a+29,v))
    for x,y in [(353,54),(637,60)]:
        for i in range(400):
            u,v=rng.uniform(-1,1),rng.uniform(-1,1)
            if u*u+v*v>1: continue
            a,b=x+u*52,y+v*42
            e(rng.choice(['7c2430','bd3227','df491c','ee681d']),a,b,7,5)
            l(rng.choice(['f96a28','ffc04a']),(a-4,b-4),(a+1,b-4))
        for i in range(45):
            a,b=x+rng.randint(-56,56),rng.randint(89,136)
            e(rng.choice(['642235','c43922','e77521']),a,b,6,3)


def strand(scene,rng):
    """Morning tide below the beacon of Starfall Strand."""
    p,l,e,r=paint(scene,(0,0))
    gold,light,ink='ffa538','fff7bb','202641'
    # Rose cloud banks behind a low morning sun and its path on the sea.
    for j in range(136):
        c=mix('348acc','ffdf92',j/68) if j<78 else mix('1eb9bb','0d4376',(j-78)/57)
        l(c,(0,j),(679,j))
    sun=463
    y,x=np.ogrid[:136,:680]
    glow=np.exp(-((x-sun)**2+(y-55)**2)/4300)*.95*(y<78)
    scene.paste(Image.fromarray(np.uint8(np.array(scene)*(1-glow[:,:,None])+np.array(rgb('ffec90'))*glow[:,:,None])))
    for u,v in [(381,23),(419,35),(502,24),(607,15)]:
        for i in range(36):
            a=u+rng.randint(-38,38)
            b=v-rng.randrange(9)+abs(a-u)//8
            e(rng.choice(['ffecba','fffce1','ffcf92']),a,b,rng.randrange(4,26),rng.randrange(1,4))
    e('ffe78a',sun,55,23,23)
    e('fff8cf',sun,55,20,20)
    for x in range(320,680):
        top=78-min(33,abs(x-sun)*.35)*(1+sin(x*.066)*.27)+rng.uniform(-1.5,1.5)
        l('ba8e86',(x,top),(x,78))
        l('82718a',(x,top*.6+34),(x,78))
    for j in range(78,136):
        for i in range(13):
            a=rng.randrange(290,680)
            l(rng.choice(['47e3d4','087c9c','3672a3']),(a,j),(a+rng.randrange(3,14),j))
        for i in range(3):
            a=sun+rng.randint(-9,9)+rng.uniform(-1,1)*(j-77)*.6
            l(mix('fff9b3','45d5c7',(j-79)/55),(a,j),(a+rng.randrange(1,10),j))
    # Headland broken into sunlit chalk faces and deep blue crevices.
    for x,y,w in [(399,71,38),(591,76,89),(634,97,77),(364,103,64)]:
        for j in range(-w,w+1):
            t=x+j
            a=y+8*abs(j/w)**4+1.6*sin(t*.4)+rng.uniform(-1,1)
            b=y+28+4*cos(t*.12)+rng.uniform(-2,2)
            band=cos(t*.41)+.55*sin(t*1.04)+.35*cos(t*.23)
            l(mix('26325c','926878',.5+.52*band),(t,a),(t,b))
            l(mix('704d54','ffe3a2',.4+.55*band),(t,a),(t,a+13+8*band))
            l('577547',(t,a-2),(t,a+3))
            l('f3c458',(t,a-3),(t,a-2))
            l('dcfff5',(t,b),(t+rng.randrange(1,6),b))
    def cypress(x,y,h):
        for j in range(h):
            s=(.4+.6*sin(2.5*j/h))*h*.11*rng.uniform(.72,1.1)
            l('103444',(x-s,y-h+j),(x+s,y-h+j))
            l('348052',(x-s-1,y-h+j),(x-s*.65,y-h+j))
            if rng.random()<.58: l('91b341',(x-s-1,y-h+j),(x-s,y-h+j))
    for x,y,h in [(386,73,34),(397,72,48),(408,72,22),(516,78,25),(602,77,43),(612,75,63),(620,77,42)]:
        cypress(x,y,h)
    def roof(x,y,w,h):
        p(ink,(x-w,y),(x,y-h),(x+w,y))
        p('2158a6',(x-w+2,y-2),(x,y-h+1),(x+1,y-2))
        for i in range(4,h-1,4):
            l('57bddd',(x-w*(1-i/h),y-i),(x-1,y-i))
        l(gold,(x-w,y),(x,y-h),(x,y))
        l(light,(x-w,y-1),(x,y-h-1))
        l(gold,(x,y-h-4),(x,y-h))
        e(light,x,y-h-3,1,1)
    # Cloister climbing the hill to the east of the beacon.
    for x,y,w,h in [(585,49,10,20),(572,60,14,18),(596,63,8,16),(559,56,8,16)]:
        r('9f5b48',x-w+2,y,x+w-2,76)
        r('ffda90',x-w+2,y,x,76)
        for u in (-4,3):
            l(ink,(x+u,y+4),(x+u,y+11),w=3)
            l(light,(x+u-2,y+5),(x+u-2,y+12))
        roof(x,y,w,h)
    # The lantern room is lit independently in the title scene.
    x=540
    for a,b,col in [(-18,18,ink),(-16,15,'ae644f'),(-16,6,'ffbe61'),(-15,-4,'fff0b0')]:
        p(col,(x+a,77),(x+a*.6,34),(x+b*.6,34),(x+b,77))
    for j in (46,59,72):
        l('703f4b',(528,j),(552,j),w=3)
        l(light,(527,j-1),(544,j-1))
    for j in (39,51,64):
        l(ink,(538,j),(538,j+5),w=4)
        l(gold,(538,j+1),(538,j+4))
    r(ink,527,22,553,36)
    r(gold,529,23,551,34)
    for u in [530,535,545,550]:
        l('943e33',(u,22),(u,35),w=2)
    e(light,540,29,4,5)
    roof(540,22,16,17)
    for j in (22,35,38):
        l(ink,(523,j),(557,j),w=2)
        l(light,(524,j-1),(556,j-1))
    for x,y,h in [(628,125,94),(646,124,111),(663,121,76),(371,131,82)]:
        cypress(x,y,h)
    # Poppies framing the surf.
    for i in range(410):
        x=rng.choice([rng.randrange(293,433),rng.randrange(570,680)])
        y=rng.randint(104,143)+max(0,104-abs(x-500))*.59
        l(rng.choice(['315947','17374a','739533']),(x,y),(x-4,y+12),w=3)
        if i%4==0:
            e('9d1c2a',x,y,4,3)
            e('fb4724',x,y-2,4,2)
            l('ffbc43',(x-3,y-3),(x,y-4))


def rillhaven(scene,rng):
    """The orchard road at first light, looking uphill to the abbey."""
    p,l,e,r=paint(scene,(0,0))
    light,gold,ink='fff6bb','ffb947','272340'
    for y in range(84):
        l(mix('599cb7','ffdb93',y/56),(0,y),(679,y))
    for _ in range(95):
        x,y=rng.randint(280,680),rng.randrange(53)
        l(mix('92ced3','fff5ad',y/48),(x,y),(x+rng.randint(6,54),y))
    y,x=np.ogrid[:136,:680]
    sky=np.array(scene,dtype=float)
    tint(sky,'ffda87',np.exp(-((x-456)**2+(y-38)**2)/4300))
    scene.paste(Image.fromarray(np.uint8(sky)))
    e('ffe78a',456,38,21,21)
    e('fffadb',456,38,19,19)
    for x in range(240,680):
        h=48+9*sin(x*.047)+4*sin(x*.15)+rng.uniform(-1,1)
        l('bc8981',(x,h),(x,84))
        l('70688a',(x,64+8*sin(x*.06)+rng.uniform(-3,1)),(x,84))
        l('384464',(x,74+5*sin(x*.032)+rng.uniform(-6,1)),(x,84))
    # Sun path on the river, broken by ripples of teal.
    for y in range(84,136):
        l(mix('65e7cc','046691',(y-84)/43),(0,y),(679,y))
        for _ in range(18):
            x=rng.randint(365,560)
            l(rng.choice(['078092','1bafab','4aede3']),(x,y),(x+rng.randint(3,14),y))
        for _ in range(4):
            x=456+rng.uniform(-1,1)*(9+(y-84)*.7)
            l(mix(light,'72dfcc',rng.random()*(y-84)/42),(x,y),(x+rng.randrange(2,11),y))
    # Stepped hill with an ochre path curling down from the west door.
    for y in range(63,136):
        t=(y-63)/72
        x=541-61*sin(t*3.1)+9*sin(t*12)+rng.uniform(-2,2)
        l('713e45',(x,y),(679,y))
        l(mix('dcbb47','38513d',t),(x+3,y),(679,y))
        for _ in range(36):
            u=x+rng.uniform(0,142)
            l(rng.choice(['957632','cd8b2f','b0ad4a']),(u,y),(u+3,y-2))
        u=531+26*t+17*sin(t*8)
        l('ba612e',(u-6-21*t*t,y),(u+5+21*t*t,y))
        l('ffda7e',(u-5-21*t*t,y),(u+4+21*t*t,y))
    for y in range(84,136):
        x=425+13*cos(y*.113)+rng.uniform(-1,1)
        l('68f0d7',(280,y),(x+3,y))
        l('673739',(280,y),(x,y))
        l('40543e',(280,y),(x-4,y))
    # Blue slate roofs and paired arched openings in the bell towers.
    for x,y,w,h in [(562,37,11,20),(584,46,9,15),(512,42,10,19),(546,31,13,26),(531,50,16,14)]:
        r('9f5747',x-w+2,y,x+w-2,66)
        r('ffcb84',x-w+2,y,x+3,66)
        l(light,(x-w+2,y),(x-w+2,66),w=2)
        p(ink,(x-w,y),(x,y-h),(x+w,y))
        p('23637c',(x-w+1,y),(x,y-h),(x+3,y))
        for j in range(3,h,4):
            l('61a7ab',(x-w*(1-j/h),y-j),(x+1,y-j))
        l(light,(x-w,y),(x,y-h-1),(x,y-h-4))
        for j in (y,y+12):
            l(ink,(x-w,j),(x+w,j),w=2)
            l(gold,(x-w,j-1),(x+3,j-1))
        for j in (-w+6,0,w-5):
            e(ink,x+j,y+5,1,2)
            r(ink,x+j-1,y+5,x+j+1,y+10)
            l(light,(x+j-2,y+5),(x+j-2,y+10))
    e(ink,531,58,5,6)
    r(ink,526,58,536,66)
    e(gold,531,57,2,2)
    # Twisted trunks under bunches of backlit leaves.
    for x,y,h in [(496,82,28),(570,83,30),(603,89,50),(416,105,42),(374,134,85),(624,130,101),(666,132,80)]:
        for i in (-1,1):
            l(ink,(x,y),(x-3*i,y-h*.33),(x+i*h*.23,y-h*.64),w=max(2,h//15))
            l('be6131',(x-2,y),(x-3*i-2,y-h*.33),(x+i*h*.23-2,y-h*.64))
        for _ in range(110):
            a=rng.uniform(-1,1)
            b=rng.uniform(-1,1)*(1-a*a)**.5
            u=x+a*h*.47
            v=y-h*(.77+b*.34)
            rad=rng.uniform(.035,.12)*h
            tone=round(2.2+1.6*b+a*(1 if x<456 else -1)+rng.uniform(-1,1))
            c=['40243a','712236','aa3225','de5022','fa8822','ffcd55'][max(0,min(5,tone))]
            e(c,u,v,rad,rad*.75)
            if tone>=3:
                l(gold,(u-rad*.6,v-rad*.6),(u,v-rad*.7))
                if h>40 and tone>=4:
                    e('fda48c',u+1,v,3,2)
                    e('ffe4c7',u,v-1,2,1)
    for _ in range(440):
        x=rng.choice([rng.randrange(312,423),rng.randrange(584,680)])
        y=142-abs(x-505)*.32+rng.randrange(27)
        l(rng.choice(['1e3942','505832','a88925']),(x,y),(x+3,y-8),w=2)
        if rng.random()<.19: e(rng.choice([light,'e95522',gold]),x+2,y-8,2,2)


def landscapes():
    """Miniature paintings for the map choices. Text sits on the left."""
    rng = Random(538)
    canvas = Image.new("RGB",(680,6*136))
    for k in range(6):
        scene=Image.new("RGB",(680,136))
        p,l,e,r=paint(scene,(0,0))
        if k==5:
            rillhaven(scene,rng)
        elif k==4:
            strand(scene,rng)
        elif k==3:
            aurelis(scene,rng)
        else:
            a,b=[('539fbd','ffd38c'),('130e29','7654a4'),('499abd','ffe6a3')][k]
            for j in range(136):
                l(mix(a,b,j/80),(0,j),(679,j))
            for _ in range(170):
                x,y=rng.randint(230,680),rng.randrange(65)
                l(mix(a,b,y/80+.18),(x,y),(x+rng.randint(5,68),y))
            e('fff6cd',470,47,24,24)
            for row,c in enumerate(['948097','625a79','30425b']):
                for x in range(200,680):
                    y=round(58+row*14+16*sin(x/48+row)+7*cos(x/20)+rng.uniform(-2,2))
                    l(c,(x,y),(x,136))
        if k==0:
            # Turquoise water, twin arches and scarlet pennants.
            for j in range(91,136):
                l(mix('5abeb3','092943',(j-91)/45),(200,j),(680,j))
                for _ in range(12):
                    x=rng.randint(295,670)
                    l(rng.choice(['316675','ffe0a2','abd6bd']),(x,j),(x+rng.randrange(12),j))
            for x in (439,551):
                for i in range(-56,57):
                    y=110-int(39*max(0,1-(i/48)**2)**.5)
                    l('412d32',(x+i,62),(x+i,y))
                    l('c88050',(x+i,67),(x+i,y-5))
                    l('ffe7a4',(x+i,y-8),(x+i,y-6))
                # Wedge stones catch the sun above the return of the arch.
                for j in range(17):
                    t=(j+.5)*pi/17
                    l('6e3d3b',(x+48*cos(t),110-40*sin(t)),(x+54*cos(t),110-46*sin(t)))
                p('442139',(x-7,66),(x+7,66),(x,79))
                p('ffc966',(x-5,66),(x+5,66),(x,77))
                e('357880',x,70,2,3)
            for x in range(350,652,9):
                l('643339',(x,54),(x,61),w=3)
                l('ffe494',(x-1,54),(x-1,61))
            l('643339',(350,54),(651,54),w=2)
            l('ffebaf',(350,53),(651,53))
            for j,c in enumerate(['ffebaf','9c5941','3c2832','e6a367','4a303e']):
                l(c,(335,59+j*2),(650,59+j*2),w=2)
            for x in [386,497,608]:
                r('362433',x-11,28,x+11,109)
                r('cc8350',x-9,28,x+1,108)
                p('213451',(x-15,29),(x,1),(x+15,29))
                p('326084',(x-14,28),(x,1),(x-3,28))
                for j in range(7,28,5):
                    l('426981',(x-j//2,j),(x+round(.49*j),j))
                l('ffcc7b',(x-14,28),(x,1),(x-3,28))
                l('f8ad5a',(x-11,34),(x-11,104))
                for j in (92,97,102):
                    l('754034',(x-10,j),(x+8,j))
                for j in range(4):
                    l('2c4657',(x-12+j*4,111+j*3),(x+12-j*2,111+j*3),w=2)
                for y in [29,33,57,99,105]:
                    l('ffe59f',(x-13,y),(x+13,y),w=2)
                p('a2172b',(x-7,35),(x+7,35),(x+7,74),(x,83),(x-7,74))
                p('630f27',(x+6,35),(x+7,74),(x,83),(x+3,64))
                l('ffc556',(x-7,35),(x-7,74),(x,83),(x+7,74))
                p('ffcd65',(x,39),(x+4,53),(x,64),(x-4,53))
                e('59b2c3',x,53,2,3)
            for x in (343,650):
                e('223242',x,107,37,8)
                for i in range(-4,5):
                    a=x+i*7
                    b=102+abs(i)+3*sin(i)
                    e('46424a',a,b,9,5)
                    e('848044',a,b-4,9,3)
                    l('e2a947',(a-7,b-4),(a-2,b-8))
                for d in (-1,1):
                    l('391f32',(x,105),(x+3*d,76),(x+26*d,46),w=6)
                    l('b06b4c',(x-3,104),(x+3*d-3,76),(x+26*d,46),w=2)
                for i in range(470):
                    u=x+rng.randint(-48,48)
                    v=rng.randint(12,82)+abs(x-u)*.5
                    e(rng.choice(['712133','c84223','e76922','8b2730','fead3d']),u,v,rng.randrange(2,9),3)
        elif k==1:
            r('12152e',0,0,679,135)
            for x in [350,426,506,586,662]:
                for i in range(-32,33):
                    top=5+int(abs(i)**1.11)
                    l('69588e',(x+i,top),(x+i,112))
                    l(mix('ae95fc','226191',abs(i)/28),(x+i,top+5),(x+i,105))
                for i in [-24,-12,0,12,24]:
                    l('201d45',(x+i,12+abs(i)),(x+i,105),w=3)
                for j in [52,81,104]:
                    l('2b2350',(x-32,j),(x+32,j),w=3)
                # Layered sandstone jambs and radiating rose tracery.
                for side in (-1,1):
                    for j,col in enumerate(('695479','b29ca6','1c203c')):
                        l(col,(x,3+j*2),(x+side*34,42+j*2),(x+side*34,107),w=2)
                for j in range(4):
                    y=64+10*j
                    for a in range(-24,26,12):
                        l('7659b1',(x+a,y),(x+a+6,y+5),(x+a+12,y))
                e('dac095',x,45,20,20)
                e('302054',x,45,19,19)
                for i in range(8):
                    t=pi*i/4
                    e('77ddfe',x+11*cos(t),45+11*sin(t),4,4)
                    e('d15966',x+15*cos(t+.39),45+15*sin(t+.39),2,2)
                    e('edfbff',x+10*cos(t),45+10*sin(t),1,2)
                e('ffecab',x,45,5,5)
                for j in range(5):
                    l('635780',(x-39,108+6*j),(x+39,108+6*j),w=2)
                u=x+39
                r('100f29',u-10,0,u+10,119)
                for i in [-7,-2,4]: l('625180',(u+i,0),(u+i,118),w=2)
                l('b0827f',(u-9,24),(u-9,112))
                for y in [7,21,89,99,114]:
                    r('947499',u-14,y,u+14,y+3)
                    l('f2b998',(u-14,y),(u+3,y))
                    l('33253e',(u-14,y+4),(u+14,y+4))
                p('e35825',(u-6,88),(u-2,76),(u,64),(u+7,85),(u,91))
                e('ffe283',u,85,4,7)
        elif k==2:
            for i,c in enumerate(['a2aa40','eca745','af5c26']):
                for x in range(200,680):
                    y=round(79+21*i+9*sin(x/54+i))
                    l(c,(x,y),(x,135))
                    for _ in range(3):
                        j=y+rng.randrange(20)
                        l(rng.choice(['ffdd67','cc8322','fff1aa']),(x,j),(x+3,j-6))
            # A river winds out of the distant fold in the wheat. Its
            # sunlit bank widens as it reaches the foreground.
            fields=Random(519)
            for x in range(376,564):
                y=74+5*sin(x/21)+1.4*cos(x/6)+min(15,max(0,420-x))+.8*sin(x*2.7)
                l('a29f4b',(x,y),(x,y+8))
                l('f7cd60',(x,y+3),(x,y+6))
            for y in range(75,136):
                v=(y-75)/60
                center=481-21*v+sin(v*7)*22
                w=2+v**1.5*29
                left=center-w+fields.uniform(-2,1)
                right=center+w+fields.uniform(-1,2)
                l('57463a',(left-4,y),(right+4,y))
                l('fdcf68',(left-6,y),(left-3,y))
                l(mix('a7f4ce','167995',v),(left,y),(right,y))
                if y%3:
                    a=center+fields.uniform(-.85,.45)*w
                    l('fef3ad',(a,y),(a+.46*w,y))
            for u,v in [(461,79),(447,83),(515,75),(533,71),(593,87),(625,84)]:
                for i in range(16):
                    a=u+fields.uniform(-7,7)
                    b=v+fields.uniform(-8,1)
                    e(fields.choice(['516837','69732c','937728']),a,b,4,3)
                    l('fdd45c',(a-3,b-2),(a,b-3))
            for x,y,z in [(423,88,.58),(567,110,1.)]:
                e('ae5a26',x+23*z,y-2,41*z,5*z)
                # Ochre render, dark return, timber braces and a copper roof.
                # home.gd turns each sail around its own bearing at y-54*z.
                def at(u,v):
                    return x+z*u,y+z*v
                p('543238',at(-25,0),at(-13,-65),at(14,-65),at(23,0))
                p('ffd78c',at(-22,0),at(-12,-65),at(-3,-63),at(-2,-4))
                p('ac6843',at(-2,-4),at(-3,-63),at(11,-65),at(19,-12))
                for u,v in [(-13,-17),(-6,-18),(10,-23),(9,-39)]:
                    l('442636',at(u,v),at(u,v-8),w=4)
                    l('ffe79c',at(u,v-2),at(u,v-7))
                for side in (-1,1):
                    l('693537',at(-3,-35),at(12*side,-59),w=3)
                for v in [-31,-27]:
                    l('412536',at(-25,v),at(-2,v+6),at(22,v-3),w=3)
                    l('ffb346',at(-25,v-1),at(-2,v+5),at(22,v-4))
                for i in range(-4,5):
                    l('583036',at(i*5-2,-38+7-abs(i)*2),at(i*5-2,-21-abs(i)*2))
                p('263249',at(-23,-62),at(0,-95),at(22,-62),at(-2,-54))
                p('685167',at(-23,-62),at(0,-95),at(-2,-54))
                l('ffbb60',at(-23,-62),at(0,-95),at(-2,-54))
                for j in range(1,6):
                    a=-95+j*6
                    l('a27b71',at(-j*4,a),at(-1,a+4))
                    l('425985',at(0,a+4),at(j*4,a))
                l('fff2ae',at(0,-95),at(-2,-54))
                for j in range(4):
                    a=-48+j*10
                    l('d79663',at(-12,a),at(-6,a+2))
                    l('6f3a31',at(10,a),at(16,a-2))
                l('fae284',at(-16,-28),at(-21,-6))
                p('492335',at(-10,-2),at(-10,-15),at(-7,-19),at(-4,-15),at(-4,-1))
                e('422639',x,y-54*z,5*z,5*z)
            for i in range(225):
                u,v=rng.randint(275,679),rng.randint(110,140)
                c,h=rng.choice(['a64b34','e69536','fdc35a']),rng.randrange(3,10)
                if u<420 or u>509: l(c,(u,v),(u+3,v-h))
            for x in range(320,680):
                if 420<x<510: continue
                y=121+8*sin(x/40)+fields.randrange(11)
                h=fields.randrange(3,11)
                l(fields.choice(['dbaa47','8d671d','ead64e']),(x,y),(x+3,y-h))
                if x%9==0: e(fields.choice(['ffde8a','d74725','e4c2fb']),x+3,y-h,2,2)
        # Keep a softly vignetted edge beneath the map title.
        y,x=np.ogrid[:136,:680]
        f=np.clip((x-240)/195,0,1)*np.clip((683-x)/49,0,1)*(.99-.38*((y-60)/80)**2)
        pixels=np.array(scene)*f[:,:,None]+np.array(rgb('10182b'))*(1-f[:,:,None])
        canvas.paste(Image.fromarray(np.uint8(pixels)),(0,136*k))
    canvas.save('art/regions.png')

if __name__ == '__main__':
    citadel(sky()).save("art/horizon.png")
    bluff()
    knight()
    wordmark()
    landscapes()
