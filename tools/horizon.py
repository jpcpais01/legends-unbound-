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
    ink='090b1a'
    rim='ffcd75'
    steel='374465'
    p(ink,(770,325),(813,323),(823,364),(825,403),(838,435),(810,436),
      (803,397),(791,367),(779,390),(766,429),(738,435),(744,425),(755,418),(760,379))
    for x,y,s in [(772,382,-1),(815,382,1)]:
        def plate(c,*points):
            p(c,*[(x+dx+s*dy*.31,y+dy) for dx,dy in points])
        plate(steel,(-10,-24),(7,-23),(7,-5),(-2,5),(-10,1))
        plate('141629',(-5,-19),(8,-25),(6,-6),(-2,4))
        plate('9c5439',(-10,-7),(4,-4),(3,3),(-7,6))
        plate('27243c',(-9,-5),(3,-1),(-1,11),(-10,5))
        plate('435373',(-10,6),(6,10),(-1,39),(-8,37))
        plate('1c1e39',(-6,9),(7,7),(4,37),(-4,37))
        plate('665341',(-8,32),(5,30),(6,36),(-10,38))
        plate(rim,(-10,5),(-7,11),(-8,32))
        plate('a37947',(-10,38),(6,36),(5,39),(-7,40))
    l(rim,(739,432),(743,426),(754,421),(759,402),(762,385),(761,375),(770,343))
    l('8d5144',(744,432),(764,429),(768,422))
    l('67505b',(811,430),(823,426),(837,432))
    # Cuirass, segmented flanks and the near gauntlet.
    p(ink,(755,309),(754,294),(775,279),(800,277),(823,290),(831,332),
      (811,342),(822,372),(796,369),(789,359),(781,373),(759,365),(771,333))
    p(steel,(759,311),(772,294),(783,333),(774,340))
    for j in range(5):
        a,b=771-j*2,331+j*7
        p('292337',(a,b),(a+18,b-4),(a+14,b+10),(a-3,b+6))
        l('935332',(a,b),(a+7,b+2),(a+14,b+2))
        l(rim,(a-2,b+6),(a+1,b))
    p('120e22',(763,291),(749,306),(753,323),(744,334),(742,353),(754,352),(769,329),(777,298))
    p('394162',(755,305),(767,315),(762,331),(754,325))
    for a,b in [(750,313),(752,320),(751,328),(748,334),(745,340)]:
        p('29283d',(a,b),(a+13,b+4),(a+9,b+10),(a,b+5))
        l('a66439',(a,b),(a+7,b+4),(a+13,b+4))
        l(rim,(a,b+5),(a,b),(a+3,b+2))
    p(ink,(746,339),(754,348),(749,357),(738,352))
    p('394463',(743,344),(750,349),(746,353),(740,350))
    l('ff9436',(745,343),(740,348),(742,351))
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
    # Back of the winged helm.
    p(ink,(773,280),(766,261),(771,247),(782,241),(799,242),(807,251),(804,269),(796,284))
    p(steel,(768,265),(772,249),(785,243),(797,244),(803,252),(792,264))
    p('839bb3',(768,260),(773,248),(789,243),(779,251),(774,262))
    p('fef3bf',(769,257),(772,247),(787,242),(775,250))
    p('15162e',(781,259),(798,246),(805,253),(801,273),(781,279))
    p('cb7332',(766,257),(784,260),(785,264),(768,264))
    l(rim,(767,258),(783,261))
    p('81f9ff',(769,264),(778,265),(773,267))
    l('ffa148',(773,278),(768,269),(767,259),(771,249))
    for k in range(3):
        a,b=807-2*k,243+8*k
        p('b26233',(784,262+k*3),(a,b),(a-7,b+12),(787,272))
        l('ffdf80',(784,262+k*3),(a,b))
    e('482434',786,264,5,5)
    e('ffaa45',786,263,3,3)
    e('fffbc3',785,262,1,1)
    # Mantle collar and raised left pauldron.
    p('520d22',(763,285),(771,275),(790,279),(804,270),(816,285),(808,301),(777,302))
    p('cd2223',(765,284),(772,275),(792,279),(806,273),(790,285))
    l('ffb239',(766,281),(773,275),(787,278))
    p(ink,(746,309),(748,294),(761,285),(777,284),(787,300),(768,316))
    p('7f442f',(746,306),(750,294),(763,286),(778,286),(784,297),(767,311))
    p('516080',(751,303),(754,293),(764,287),(774,288),(781,296),(767,308))
    p('1a1932',(759,301),(770,289),(777,292),(782,300),(767,307))
    l('ffda74',(747,308),(749,295),(762,286),(778,286),(784,294),w=2)
    l('ffc451',(749,303),(767,311),(780,304))
    p('ffd78c',(751,300),(754,293),(763,288))
    p('e68431',(762,301),(768,293),(768,303),(779,300),(767,307))
    figure.save("art/sentinel.png")
    wind=Image.new("RGBA",figure.size)
    p,l,e,r=paint(wind,(-658,-200))
    p('691024',(778,243),(780,233),(793,224),(819,226),(839,238),(863,242),(849,246),
      (871,255),(843,252),(825,244),(835,255),(811,241),(796,237),(788,244))
    p('cc2125',(778,242),(782,230),(799,223),(817,225),(841,238),(855,239),(845,243),
      (867,252),(832,243),(814,232),(794,234),(784,242))
    l('ff9133',(778,241),(780,231),(794,223),(817,225),(826,229),w=2)
    l('f24125',(788,232),(805,228),(822,232),(842,244))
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
    # A golden sun embroidered into the folds.
    for i in range(12):
        a=pi*i/6
        u,v=cos(a),sin(a)
        l('d58535',(844+u*9+v*5,326+v*8),(844+u*14+v*8,326+v*13))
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
    for word,base,height,tracking in [('LEGENDS',262,156,-2),('UNBOUND',357,83,23)]:
        mask=Image.new("L",size)
        letters=[]
        for i,char in enumerate(word):
            scale=1.19 if i in (0,len(word)-1) and word=='LEGENDS' else 1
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

if __name__ == '__main__':
    citadel(sky()).save("art/horizon.png")
    bluff()
    knight()
    wordmark()
