"""Wind-separated foreground planes of the opening panorama, in stage pixels."""
from math import cos, sin
from random import Random

from PIL import ImageDraw


class Brush:
    def __init__(self, image, seed):
        self.draw = ImageDraw.Draw(image)
        self.rng = Random(seed)

    @staticmethod
    def points(path):
        return [(round(x)+300, round(y)+90) for x,y in path]

    def p(self, color, *path):
        self.draw.polygon(self.points(path), '#'+color)

    def l(self, color, *path, width=1):
        self.draw.line(self.points(path), '#'+color, width)

    def leaf(self, color, x, y, dx, dy, breadth=.23, edge=None):
        mid = x+dx*.5, y+dy*.5
        a = mid[0]+dy*breadth, mid[1]-dx*breadth
        b = mid[0]-dy*breadth, mid[1]+dx*breadth
        self.p(color, (x,y), a, (x+dx,y+dy), b)
        if edge:
            self.l(edge, a if dx>0 else b, (x+dx,y+dy))


def evergreens(brush):
    """Four receding spurs. Only the needles facing the lake pick up the dawn."""
    p,l = brush.p,brush.l
    u,ri = brush.rng.uniform,brush.rng.randint
    for side in (-1,1):
        shore = 468 if side<0 else 806
        for depth,(base,blue,sun) in enumerate([
            ('202841','27344a','966451'), ('132338','172c3c','524040'),
            ('0b1628','102130','342c35'), ('070f1d','0a1724','262230')]):
            d = 710
            while d > depth*35-10:
                x = shore+side*d
                foot = 458+depth*47-min(d,550)*.44+12*sin(d*.041+depth)
                h = min(d,440)*.21+ri(49,102)+depth*12
                crown = foot-h
                width = u(.10,.19)*h
                toe = min(491,x+width+43) if side<0 else x+width
                p(base,(x-width,foot-24),(x+width,foot-24),
                  (toe,foot+132),(toe,640),(x-width,640))
                p(base,(x,crown),(x+width*.62,foot),(x-width*.62,foot))
                l(base,(x,crown),(x,foot),width=2)
                for s in (-1,1):
                    for j in range(1,int(h*.24)):
                        t = j/(h*.24)
                        y = crown+t*h
                        dx = s*width*t**.65*u(.52,1.22)
                        tip = x+dx,y+abs(dx)*u(.36,.86)
                        lit = s==-side and ri(0,7)==0 and t<.48
                        color = sun if lit else blue if ri(0,2)==0 else base
                        green = blue if s==-side and t<.58 and j%5!=0 else base
                        p(green,(x+dx*.15,y-4),(x+dx*.47,y),tip,(x,y+abs(dx)*.93+4))
                        l(color,(x+dx*.75,tip[1]-1),tip)
                        for k in range(3):
                            a = u(.47,1)
                            b = x+a*dx
                            c = y+a*(tip[1]-y)
                            p(green,(b,c-1),(b+s*u(2,5),c+u(2,7)),(b-s*2,c+4))
                d -= ri(8,12)+depth*3

    # Low, broken silhouettes keep the spur from ending in a straight wall.
    p('0b172a',(364,535),(442,466),(480,488),(472,501),(495,516),
      (489,522),(493,552),(461,610),(374,641))
    p('0c1525',(332,525),(414,471),(449,492),(458,521),(482,532),(478,649),(325,640))
    p('09101e',(300,538),(406,498),(443,512),(465,544),(480,561),(440,650),(220,650))
    for x,y,w in [(474,462,11),(467,480,19),(473,496,18),(484,511,14),
                  (445,507,14),(454,515,16),(474,528,18),(383,503,24),
                  (411,498,20),(425,500,24)]:
        p('0d1729',(x-w,y+8),(x,y),(x+w,y+7),(x-3,y+40))
        p('1a2235',(x-w,y+8),(x,y),(x+w,y+7),(x-1,y+11))
        p('162237',(x-1,y+11),(x+w,y+7),(x-3,y+40))
        l('794839',(x,y),(x+w*.48,y+3),(x+w*.8,y+5))
    for j in range(110):
        x = ri(410,485)
        y = 485+(x-440)*.51+ri(-15,8)
        shade = brush.rng.choice(['102035','101f2a','142737','102036'])
        brush.leaf(shade,x,y,ri(-9,9),-ri(3,14),.36)


def schist(brush):
    """Cleaved flints with a reflective upper plane and a narrow, warm bevel."""
    p,l = brush.p,brush.l
    u,ri,pick = brush.rng.uniform,brush.rng.randint,brush.rng.choice
    p('070c19',(598,643),(654,517),(717,457),(746,436),(1010,412),(1280,380),(1280,643))

    def flint(x,y,w,h,light):
        left = x,y
        peak = x+w*.4,y-w*.15
        corner = x+w*.73,y-w*.13
        right = x+w,y-w*.05
        lip = x+w*.33,y+2
        a = x+w*.23,y+h*.38
        b = x+w*.06,y+h*.73
        c = x+w*.74,y+h*.7
        floor = x+w*.51,y+h
        p('090f1d',left,peak,corner,right,c,floor,b,a)
        p('151f31',lip,right,(x+w*.85,y+h*.28),a,b)
        p('0e1828',lip,(x+w*.67,y),(x+w*.38,y+h*.63),b)
        p('243044',a,lip,(x+w*.41,y+h*.05),b)
        p('111829',a,b,(x+w*.11,y+h*.23))
        p(('1a2233','302634','503037')[light],left,lip,a)
        p(('243345','543844','8e5142')[light],left,peak,corner,right,lip)
        p(('334158','754537','be7040')[light],left,peak,corner,(x+w*.16,y))
        bevel = ('505063','ba693d','ffcd72')[light]
        l(bevel,left,peak,corner)
        l(('343144','834237','d08048')[light],left,(x+w*.1,y+1),lip)
        for j in range(round(w*.17)):
            t = u(.07,.82)
            v = y-w*.22*min(t,.34)+ri(-1,1)
            l(pick([bevel,'423540','48313b']),(x+w*t,v),(x+w*t+ri(1,4),v-1))
        l('090e1b',(x+w*.85,y+h*.15),(x+w*.49,y+h*.27),
          (x+w*.51,y+h*.32),(x+w*.39,y+h*.38))
        l('384152',(x+w*.51,y+h*.3),(x+w*.64,y+h*.26))

    for row in range(6):
        x = 607+row*17
        while x<1260:
            w = ri(44,103)
            y = 618-row*30+ri(-8,9)
            flint(x,y,w,ri(53,118),int(x<664+row*15))
            x += round(w*u(.55,.93))
    for block in [(658,522,62,69,1),(680,487,60,74,1),(738,480,88,81,0),
                  (818,470,61,72,0),(717,466,62,80,0),(672,459,74,62,2),
                  (703,447,76,41,2),(785,445,78,56,1),(746,450,59,57,1)]:
        flint(*block)

    # A shallow stair under both boots. Leave slivers of light between
    # their shadows, then break the cast over the front edge of the rock.
    p('172030',(709,441),(740,427),(812,427),(869,422),(897,442),(842,458),(804,448),(729,454))
    p('905645',(709,441),(740,427),(812,427),(869,422),(875,439),(779,446))
    p('c5844f',(709,441),(740,427),(785,427),(751,432))
    l('ffcc74',(709,441),(726,434),(740,427),(796,427))
    p('d89350',(773,431),(791,427),(840,427),(817,431))
    p('e7974e',(709,441),(732,438),(774,444))
    l('f5b560',(709,441),(741,443))
    p('432f3e',(733,435),(763,432),(861,425),(901,442),(823,449),(790,446))
    p('ae6943',(766,433),(804,429),(809,437),(833,443),(814,444))
    l('f9b760',(767,433),(795,430),(804,430))
    l('512f37',(779,445),(782,442),(795,440),(790,438),(797,436))
    for x,y in [(733,435),(806,437)]:
        p('111324',(x,y),(x+26,y-3),(x+64,y+8),(x+39,y+10))
        p('070c17',(x-4,y),(x+20,y-5),(x+47,y+1),(x+10,y+2))
    p('0b101f',(774,445),(798,443),(822,449),(807,451),(799,474),(795,451))
    l('ce7446',(823,447),(842,444),(853,444))
    for x,y in [(718,440),(734,442),(771,442),(784,435),(797,438),(819,445),(698,453),(702,452)]:
        l('241c2a',(x-1,y),(x+7,y+1))
        p('5c3740',(x-2,y),(x,y-2),(x+4,y))
        l('ffb853',(x-2,y),(x,y-2),(x+1,y-2))


def finish_bluff(image):
    image.paste((0,0,0,0), (0,0,*image.size))
    brush = Brush(image, 1730)
    evergreens(brush)
    schist(brush)
    roots(brush)
    cliff_garden(brush)


def canopy(brush):
    """Forks of a copper beech. The lower rim breaks into small lit sprays."""
    u,ri,pick = brush.rng.uniform,brush.rng.randint,brush.rng.choice
    p,l,leaf = brush.p,brush.l,brush.leaf

    def spray(x,y,s,warm):
        palette = (['0a1722','0e2229','143537','274b40','986036','ffc262'],
                   ['171523','321629','5a1d2c','8d2630','c94029','ff9c45'])[warm]
        for j in range(48):
            t = u(-1,1)
            a = x+s*t*19
            b = y+u(-11,11)*(1-t*t)+t*5
            size = u(6,16)
            dx = size*u(-.1,1)*s
            dy = size*u(-.32,1)
            light = int(t*1.1 + (b-y)*.12 + u(.3,2.4))
            k = min(4,max(0,light))
            edge = palette[k+1] if k>2 and ri(0,2)==0 else None
            if k==4 and edge:
                edge = 'ffbf61'
            leaf(palette[k],a,b,dx,dy,u(.14,.41),edge)

    def branch(x,y,s,length,w,angle,depth):
        dx,dy = s*length*cos(angle),length*sin(angle)
        a,b = x+dx*.6+dy*.14,y+dy*.6-dx*.09
        end = x+dx,y+dy
        p('080e19',(x,y-w),(a,b-w*.8),(end[0],end[1]-w*.6),
          (end[0],end[1]+w*.6),(a,b+w*.72),(x,y+w))
        if w>2:
            l('21202a',(x,y+w*.77),(a,b+w*.59),end,width=round(w*.31))
            l('703831',(x,y+w),(a,b+w*.72),(end[0],end[1]+w*.6))
        if depth:
            branch(*end,s,length*u(.68,.82),w*.61,angle+u(-.35,.31),depth-1)
            fork = angle + pick([-1,1])*u(.42,1.08)
            branch(a,b,s,length*u(.51,.73),w*.51,fork,depth-1)
        elif ri(0,5):
            spray(*end,s,ri(0,2)!=0)

    # Limbs hang from the upper edge even on wide screens.
    for x,s in [(-167,1),(1056,-1)]:
        def trunk(*offsets):
            return [(x+dx*s,y) for dx,y in offsets]
        p('080e19',*trunk((-36,-90),(95,-90),(64,-46),(11,-8),(23,33),
                          (45,81),(31,105),(3,122),(-43,201),(-63,213),
                          (-21,96),(-30,60),(-14,-4)))
        p('1a1b29',*trunk((50,-90),(91,-90),(19,-16),(7,-4),(-4,-13)))
        p('211f2a',*trunk((7,-15),(19,29),(37,73),(40,92),(23,66)))
        l('75372c',*trunk((95,-90),(64,-46),(12,-9),(23,33),(40,70)))

    for x,y,s,h,w,a,d in [
            (-173,-40,1,80,15,.20,4), (-175,45,1,68,16,.47,4),
            (-131,99,1,60,8,-.25,4), (-211,186,1,65,21,-.31,4),
            (1058,-37,-1,83,18,.27,4), (1044,91,-1,53,12,-.56,4),
            (1066,53,-1,58,14,.60,4), (1108,194,-1,62,18,-.34,4)]:
        branch(x,y,s,h,w,a,d)

    branch(-136,47,1,86,17,-.23,4)
    branch(-120,95,1,71,13,.13,4)
    branch(1007,-52,-1,76,15,.36,4)
    branch(1032,100,-1,53,9,-.35,4)

    # Slender, sagging runners below the arch, with paired new leaves.
    for a,b,y,h in [(879,944,26,38),(935,1021,71,44),(-57,68,87,36),
                    (-116,22,121,63)]:
        prev = a,y
        for j in range(1,21):
            t = j/20
            x = a+(b-a)*t
            v = y+h*(4*t*(1-t)) + sin(t*10)*1.8
            l('120f20',prev,(x,v))
            prev = x,v
            if ri(0,3):
                leaf(pick(['301726','181629','64222c']),x,v,(-1)**j*u(2,8),u(3,10),.3)


def roots(brush):
    """Exposed roots thread through the seams in the rock face."""
    p,l = brush.p,brush.l
    for path in [
        [(993,411),(963,434),(931,437),(907,451),(874,451),(848,459),
         (840,471),(822,479),(815,499),(800,512)],
        [(921,443),(897,462),(865,468),(858,485),(859,498),(849,522)],
        [(900,455),(882,483),(884,503),(872,510)],
        [(991,426),(943,445),(929,468),(906,475),(891,491),(894,505),(881,530)],
        [(878,451),(866,458),(839,460),(815,466),(804,487)]]:
        for i,((x,y),(a,b)) in enumerate(zip(path,path[1:])):
            w = (len(path)-i)*.95
            p('080d19',(x-w,y-w),(x+w*1.5,y+w*1.4),(a+w,b+w),(a-w,b-w))
            p('36202a',(x-w,y-w),(x,y+w*.16),(a,b),(a-w*.8,b-w*.8))
            l('533036',(x-w,y-w),(a-w*.8,b-w*.8))
            l('181623',(x-w*.4,y-w*.5),(a,b))
    # Hair roots and split ends.
    for path in [[(823,479),(813,482),(810,487),(795,492)],
                 [(902,461),(889,465),(886,472),(874,477)],
                 [(883,501),(871,506),(866,514),(858,519)],
                 [(858,493),(851,496),(850,502),(837,506),(835,513)],
                 [(909,474),(909,481),(898,491),(903,501)]]:
        l('080c16',*path,width=3)
        l('402832',*path[:-1])


def wildflowers(brush):
    u,ri,pick = brush.rng.uniform,brush.rng.randint,brush.rng.choice
    p,l,leaf = brush.p,brush.l,brush.leaf
    p('091420',(849,449),(882,421),(920,424),(970,407),(1150,381),
      (1150,421),(1050,424),(1004,438),(981,455),(930,446),(884,443))

    def tussock(x,y,height,light):
        for j in range(round(height*1.4)):
            h = height*u(.22,1)
            a = x+ri(-16,15)
            b = y+ri(-4,1)
            dx = u(-.4,.85)*h
            mid = a+dx*.25,b-h*.62
            tint = pick(['102a2b','153334','254132','0c1b27']) if light else pick(['091621','0e252a','0a1422'])
            p(tint,(a-1,b),mid,(a+dx,b-h),(a+2,b))
            if light and ri(0,3)==0:
                l(pick(['746639','ce7935','ffc155']),(a+dx*.6,b-h*.85),(a+dx,b-h))

    for row in range(4):
        for x in range(862,1140,16):
            y = 422-.14*(x-858)+ri(-6,4)+row*8
            tussock(x,y,ri(9,24),row<2)
    for x,y,h in [(851,427,10),(795,429,8),(727,448,11),(729,454,7),(854,458,13),(895,454,15)]:
        tussock(x,y,h,True)

    def poppy(x,y,size):
        dx = u(-5,12)
        a,b = x+dx,y-u(2.2,5.4)*size
        l('526239',(x,y),(x+dx*.27,b+size*2),(a,b))
        leaf('395237',x+dx*.22,b+size*2.7,-size,size*-.8,.25,'88813a')
        p('721629',(a-size,b-size*.5),(a+size,b-size*.6),(a+size*.4,b),(a,b+1))
        leaf('d52522',a,b,-size,-size*.87,.41,'ff8c35')
        leaf('fb4724',a,b,size,-size,.45,'ffbc52')
        l('45102a',(a-1,b-1),(a,b-1))

    for x,y,n in [(853,427,3),(888,421,5),(923,414,3),(959,412,6),(1009,405,5),(738,452,2)]:
        for i in range(n):
            poppy(x+ri(-11,11),y+ri(-5,6),u(2,5))

    for x,y,h in [(755,462,29),(848,466,39),(888,456,24),(922,456,32),(940,456,38)]:
        for j in range(7):
            a = u(-.2,.9)
            radius = u(.4,1)*h
            prev = x,y
            for k in range(1,11):
                t = k*.1
                dx = radius*cos(a)*t
                dy = radius*(t*.62 - t*t*.69 + t*sin(a))
                here = x+dx,y-dy
                l('204033',prev,here)
                if k>1:
                    length = radius*(1-t*.7)*.34
                    for s in (-1,1):
                        angle = a+s*.98-t*.7
                        leaf(pick(['142f30','254838','182f2c']),*here,
                             length*cos(angle),-length*sin(angle),.19,
                             '94703e' if s>0 and ri(0,6)==0 else None)
                prev = here


def finish_boughs(image):
    image.paste((0,0,0,0), (0,0,*image.size))
    brush = Brush(image, 8605)
    canopy(brush)
    wildflowers(brush)


def cliff_garden(brush):
    """Tiny mats of sedum hug the seams, below the wind-blown meadow."""
    ri,u,pick = brush.rng.randint,brush.rng.uniform,brush.rng.choice
    for x,y,w in [(637,534,16),(670,512,11),(690,486,12),(720,480,12),
                  (740,471,5),(702,454,9),(791,474,11),(786,482,6),
                  (839,460,10),(866,480,8),(913,469,18),(908,491,8),
                  (459,480,14),(403,494,23),(440,511,23),(479,510,9),
                  (413,503,18),(375,510,11),(466,530,16),(490,511,7),
                  (974,457,17),(988,466,14),(1015,443,18),(1046,437,15)]:
        for j in range(w*4):
            a = x+u(-w,w)
            b = y+abs(x-a)*.36+ri(-4,6)
            h = u(2,7)
            dx = u(-4,6)
            lit = a<765 and ri(0,6)==0
            bright = 'bb6336' if x>600 else '744238'
            c = pick(['12242b','0e1c25','091622','142b31'])
            brush.leaf(c,a,b,dx,-h,.29,bright if lit else None)
