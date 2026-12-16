"""Small-scale metalwork and silk for the knight on the title ledge."""
from math import cos, sin, pi
from PIL import Image, ImageDraw, ImageOps
import numpy as np
from scipy.interpolate import PchipInterpolator


def brush(image):
    """Use the same stage coordinates as the figure in horizon.py."""
    tool = ImageDraw.Draw(image)

    def xy(points):
        return [(round(x)-658, round(y)-200) for x, y in points]

    def fill(hex_color, *points):
        tool.polygon(xy(points), '#' + hex_color)

    def line(hex_color, *points):
        tool.line(xy(points), '#' + hex_color)

    return fill, line


def gild_cloth(wind):
    p, line = brush(wind)
    # Individual groups of horsehair, separating as the plume turns over.
    p('8c1233', (779,227),(790,214),(800,211),(819,213),(857,229),(828,224),(805,217),(790,221))
    p('e12b2d', (781,222),(790,212),(800,207),(815,208),(845,222),(817,214),(800,211),(787,217))
    p('ff6740', (784,215),(800,207),(814,208),(829,215),(801,210))
    line('ffcc74', (779,225),(785,214),(798,207),(811,208))
    line('fff7c0', (784,215),(792,210),(800,207))
    line('ff893e', (785,219),(798,212),(808,212))
    line('fb4d24', (790,220),(800,215),(811,216),(846,229))
    line('c61b2c', (802,219),(814,222),(833,237))
    line('330f25', (788,224),(795,220),(814,225),(837,243))
    line('ec4237', (823,219),(852,227),(877,228))
    line('a81e36', (847,231),(870,237),(886,245))

    # Height of each fold across the cloth. Bunch the folds at the clasp,
    # then offset their peaks so the deeper pleats lag the top edge.
    x = np.arange(776,989)
    y = np.arange(277,401)
    rails = PchipInterpolator(
        [776,800,825,856,880,911,934,960,988],
        [[286,277,285,299,295,289,295,303,310],
         [286,280,289,301,298,291,298,305,312],
         [286,284,294,304,302,295,300,308,313],
         [286,289,299,309,306,298,302,310,314],
         [287,295,305,313,310,301,304,311,316],
         [288,300,310,316,313,304,307,314,317],
         [289,302,311,319,316,308,311,317,320],
         [290,305,315,324,321,312,315,323,327],
         [291,307,320,329,326,315,319,328,335],
         [292,310,323,333,331,323,325,332,340],
         [293,311,326,336,335,327,331,339,348],
         [294,314,331,341,340,330,337,345,356],
         [295,316,333,343,342,334,341,353,363],
         [296,320,337,347,347,343,349,364,376],
         [297,322,340,352,351,347,357,369,382],
         [298,325,345,355,353,352,360,374,385],
         [299,329,350,357,356,356,367,377,387],
         [300,335,360,362,363,366,372,382,390],
         [301,355,368,377,374,375,381,390,400],
         [302,365,393,381,387,380,386,400,410]],
        axis=1)(x)
    tones = [10,8,7,6,4,2,3,5,6,5,4,2,3,5,5,3,2,4,2,0]
    value = np.stack([np.interp(y, r, tones) for r in rails.T], axis=1)
    value -= np.clip((x-917)/22,0,3) + np.clip((804-x)/10,0,2)
    palette = np.array([list(bytes.fromhex(c)) for c in (
        '220e25','3d102b','58112d','7e1232','a81332','c91b31',
        'e32a30','f64833','ff6538','ff9650','ffd780')])
    silk = Image.fromarray(palette[np.clip(np.rint(value),0,10).astype(int)].astype('uint8'))
    wind.paste(silk,(118,77))
    # Reflected light in the satin on the near crease and under the hem.
    p('470f29',(780,292),(811,338),(834,359),(844,365),(818,354))
    p('280d23',(779,290),(813,349),(818,378),(807,360))
    p('a72137',(780,290),(806,331),(821,345),(803,325))
    p('ee3730',(781,290),(805,318),(832,338),(813,326))
    p('890f2e',(783,306),(802,350),(809,366),(800,343))
    line('ff7640',(793,303),(804,315),(818,326))
    line('f76138',(880,321),(905,313),(918,314))
    line('6b1130',(906,348),(922,352),(944,361))
    line('ac1e37',(939,324),(965,330),(987,337))
    line('d62f33',(908,335),(922,336),(956,366))
    line('fc4f2d',(860,302),(886,298),(909,291),(933,295))
    line('ffe48f',(777,286),(800,277),(814,281),(839,292))
    line('ff9f4f',(838,292),(857,299),(872,297),(909,290),(925,291))

    # Warp the rays and two wings around a rising sun. Shade the metal
    # thread with the same folds as the ground fabric.
    thread = Image.new("L",wind.size)
    pen = ImageDraw.Draw(thread)

    def heraldry(shade, *points):
        pen.polygon([(round(849+u+.38*v)-658,
                      round(328+v+.16*u-.006*u*u)-200) for u,v in points],shade)

    for s in (-1,1):
        for j in range(3):
            u,v = s*(38-6*j), -13+6*j
            heraldry(1,(s*12,-5+4*j),(u,v),(u-6*s,v+5),(s*11,4*j-2))
            heraldry(2,(s*12,-5+4*j),(u,v),(s*14,-4+4*j))
    for j in range(16):
        a = j*pi/8
        u,v = cos(a),sin(a)
        r = 19 if j%4==0 else 13 if j%2 else 16
        heraldry(1,(u*9+v,v*9-u),(u*r,v*r),(u*9-v,v*9+u))
    for radius,t in [(11,2),(10,1),(9,0)]:
        heraldry(t,*[(radius*cos(i*pi/12),radius*sin(i*pi/12)) for i in range(24)])
    heraldry(1,(0,-16),(6,0),(0,16),(-6,0))
    heraldry(2,(0,-16),(-6,0),(0,0))
    heraldry(2,(0,16),(6,0),(0,0))
    heraldry(0,(0,-6),(-2,0),(0,6),(2,0))

    # Double binding, with a chain of lozenges between the two hems.
    for path in [
        [(799,353),(815,379),(826,385),(850,368),(880,379)],
        [(799,360),(814,385),(826,392),(851,375),(883,386)],
        [(781,287),(800,281),(818,287),(845,299),(856,302),(874,300),
         (895,295),(910,293),(933,298),(952,305),(978,311)]]:
        pen.line([(x-658,y-200) for x,y in path],1)
    for u,v in [(807,370),(812,378),(820,385),(826,388),(832,384),(838,380),
                (844,376),(850,372),(857,374),(865,377),(873,380)]:
        pen.polygon([(u-660,v-200),(u-658,v-202),(u-656,v-200),(u-658,v-198)],1)
    # The fold field and the needlework share the same bounding box.
    stitch = np.asarray(thread)[77:201,118:331].astype(int)
    pixels = np.array(wind.crop((118,77,331,201)))
    gold = np.array([list(bytes.fromhex(c)) for c in (
        '8a432e','bf6433','ea8c3d','ffb546','ffdb71','fff6b8')])
    gold_id = np.clip(np.floor(value/1.8) + stitch - 1,0,5).astype(int)
    pixels[1:,:,:3][stitch[:-1]>0] = [106,36,39]
    pixels[stitch>0,:3] = gold[gold_id[stitch>0]]
    wind.paste(Image.fromarray(pixels),(118,77))


def chase_steel(figure):
    p, line = brush(figure)
    # From the contact seams through the blue lake reflection to the sun.
    ink, night, iron, steel, sky, glint = '090c1d','151831','253251','365975','739bac','bbe3d8'
    bronze, gold, edge, hot, white = '763833','c67438','ffb858','ffe595','fffbd7'

    # Crown flutes, jewelled brow and winged cheek guard.
    p(steel,(771,244),(777,231),(785,226),(797,230),(778,244))
    p(night,(778,244),(786,234),(794,231),(799,234),(786,244))
    p(glint,(772,237),(782,227),(791,228),(779,232))
    line(white,(775,228),(782,225),(792,227))
    line(sky,(778,241),(785,234),(791,232))
    line(gold,(781,244),(790,236),(797,233))
    p(bronze,(758,237),(764,245),(763,256))
    line(hot,(757,234),(759,248),(761,255))
    line(white,(763,248),(768,220))
    line(edge,(769,228),(772,241))
    line(hot,(764,243),(768,235),(771,241))
    line('ff9d49',(765,244),(767,240))
    p(white,(766,241),(768,240),(767,243),(765,243))
    p(bronze,(770,248),(786,245),(810,225),(798,241),(786,249),(769,251))
    p(gold,(770,248),(785,244),(809,225),(786,247),(770,250))
    line(white,(771,246),(784,244),(799,232))
    line(hot,(794,241),(806,231))
    line(ink,(768,253),(786,249),(802,241))
    p('ac1d25',(769,254),(786,250),(779,255),(769,257))
    line('ff5b26',(768,255),(776,254),(784,251))
    line('ffffb2',(768,254),(773,254),(781,251))
    p(gold,(763,253),(768,251),(769,274))
    line(white,(762,251),(765,262))
    line(edge,(765,253),(770,271))
    line(sky,(769,259),(780,256),(787,252))
    for j in range(4):
        x,y = 771+j*4,260-j
        line(steel,(x+2,y),(x+3,y+6-j))
        line(ink,(x,y),(x+1,y+7-j))
    p(steel,(775,271),(790,259),(790,264),(779,270))
    line(gold,(774,272),(787,265))
    p(bronze,(789,252),(807,242),(799,255),(788,263))
    p(edge,(789,253),(807,242),(793,254))
    line(gold,(792,258),(802,251))
    line(hot,(790,252),(803,244))
    line(sky,(793,263),(801,256),(805,247))
    p(ink,(784,255),(788,251),(792,254),(789,259))
    p(gold,(785,255),(788,252),(791,254),(789,257))
    line(hot,(786,255),(788,253))

    # Turned collar and tucked lining.
    p('6b1027',(757,276),(766,266),(786,270),(801,258),(815,278),(796,283),(777,285))
    p('db222c',(757,273),(767,265),(786,270),(800,261),(787,274))
    p('390e25',(774,272),(787,276),(803,267),(793,279),(785,281))
    line(edge,(757,272),(765,265),(780,269),(786,270),(797,263))
    line('fb6238',(793,277),(803,271),(807,274))
    line('ab2736',(801,259),(812,273))

    # Fluted pauldron. A raised wing either side of the garnet casts
    # a dark line onto the curved metal.
    p(night,(741,300),(745,286),(755,276),(768,274),(781,286),(778,299),(759,306))
    p(iron,(742,299),(745,285),(755,276),(768,274),(755,285),(747,298))
    p(steel,(742,298),(745,285),(755,276),(768,274),(756,280))
    p(sky,(742,297),(745,285),(755,276),(760,275),(750,284))
    p(glint,(744,289),(746,282),(755,276),(758,276))
    p(steel,(769,275),(778,285),(769,282),(761,289))
    line(sky,(771,278),(777,285))
    line(white,(738,299),(741,285),(753,273),(768,270))
    line(hot,(742,288),(744,283),(752,276))
    line(bronze,(740,303),(759,311),(777,302))
    line(hot,(739,300),(758,307),(778,299))
    line(gold,(750,303),(758,305),(774,299))
    for s in (-1,1):
        for j in range(3):
            x,y = 761+s*(13-j*2),284+j*5
            u,v = 761+s*3,290+j*3
            p(ink,(x,y),(u,v+1),(u,v+5),(x+s,y+3))
            p(edge if s<0 else gold,(x,y),(u,v),(u,v+3),(x-s*2,y+4))
            line(hot if s<0 else edge,(x,y),(u,v))
    p(ink,(756,294),(762,278),(766,295),(760,303))
    p(gold,(757,294),(762,279),(765,294),(760,301))
    p(hot,(757,294),(762,279),(761,293),(760,301))
    line(white,(758,291),(762,280))
    p('8c1025',(759,294),(762,288),(764,294),(761,298))
    line('ff5224',(760,294),(762,290))
    line(white,(760,293),(761,292))
    for x,y in [(744,299),(751,302),(766,302),(773,299)]:
        line(gold,(x-1,y),(x+1,y+1))
        line(hot,(x-1,y),(x,y))

    # Overlaps cast into the arm and skirt. Cool bounce is strongest
    # on the rolled lower edge, below the deepest part of each shadow.
    for j in range(4):
        a,b = 750-j*3,314+7*j
        p(night,(a,b),(a+15,b),(a+11,b+6),(a-1,b+3))
        p(steel,(a-1,b),(a+6,b+3),(a+3,b+6),(a-2,b+4))
        line(sky,(a,b+1),(a+3,b+3))
        line(hot,(a-2,b-2),(a-2,b+4),(a+1,b+5))
        line(iron,(a+3,b+6),(a+10,b+8),(a+15,b+4))
        line(gold,(a+4,b+6),(a+7,b+7))
        line(sky,(a+12,b+5),(a+13,b+5))
        u,v = 769+j,311+j*6
        line(iron,(u,v),(781,v-2))
        line(gold,(u,v+1),(u+4,v))
    line(ink,(743,309),(758,313),(768,310))
    line(edge,(744,308),(749,310))
    line(white,(744,307),(744,312))
    line('a14737',(763,329),(789,325))
    line(edge,(773,328),(784,326))
    for j in range(4):
        a,b = 762-3*j,335+7*j
        p(iron,(a,b+3),(a+9,b+4),(a+20,b),(a+16,b+7),(a+6,b+8))
        line(sky,(a,b+2),(a+3,b+4))
        line(steel,(a+5,b+5),(a+11,b+6),(a+18,b+2))
        line(gold,(a,b+6),(a+6,b+8))
        line(bronze,(a+6,b+8),(a+15,b+9),(a+18,b+6))
    p('94172c',(779,364),(787,344),(783,371))
    line(gold,(775,372),(778,384),(784,365))
    line('460d26',(779,389),(786,359))

    # Knee bosses, tall greaves and segmented sabatons.
    for x,s in [(766,-1),(816,1)]:
        def foot(u,v):
            return x+u+s*.31*v,381+v
        p(iron,foot(-6,13),foot(8,6),foot(4,22),foot(-5,31))
        p(steel,foot(-9,9),foot(-5,13),foot(-6,31))
        p(sky,foot(-9,8),foot(-6,14),foot(-8,26))
        line(bronze,foot(-3,12),foot(-4,30))
        line(gold,foot(-3,12),foot(-4,20))
        line(steel,foot(7,13),foot(4,29))
        line(edge,foot(-10,32),foot(-2,30))
        if s<0:
            line(white,foot(-10,7),foot(-10,22))
            line(hot,foot(-10,23),foot(-10,32))
            p(steel,foot(-7,-8),foot(5,-3),foot(-4,5))
            p(glint,foot(-7,-8),foot(-5,2),foot(-10,-4))
            line(hot,foot(-12,3),foot(-4,8))
            line(edge,foot(-4,8),foot(3,5))
            p(gold,foot(-6,0),foot(-4,-5),foot(0,-1),foot(-4,4))
            line(white,foot(-6,0),foot(-4,-4))
    for x,y in [(733,433),(806,435)]:
        for i in range(3):
            a,b = x+5+i*5,y-7-i*2
            line(ink,(a,b),(a+5,b+5))
            line(steel,(a+1,b),(a+5,b+4))
            line(sky if x==733 else steel,(a,b),(a+3,b-2))
        line(iron,(x+2,y),(x+20,y-2),(x+31,y-2))
        line(gold if x==733 else bronze,(x+4,y-2),(x+13,y-4))

    # Knuckles and a faceted citrine at the hand.
    for i in range(3):
        x,y = 741-2*i,341+4*i
        line(white,(x-1,y+2),(x,y),(x+3,y))
        line(sky,(x+4,y+1),(x+7,y+3))
        line(night,(x+1,y+3),(x+6,y+5))
    line(hot,(720,347),(729,349),(736,354))
    line(gold,(723,351),(730,355))
    line(white,(735,359),(715,380),(703,391))
    line(glint,(732,366),(714,382))
    p(bronze,(730,357),(735,352),(741,357),(736,364))
    p(edge,(731,357),(735,353),(740,357),(736,362))
    p(white,(731,357),(735,353),(736,357))
    p('bb3423',(734,357),(736,355),(738,357),(736,360))


def finish_armor(figure,wind):
    """Keep the original opaque pixel masks, including the cloth sockets."""
    for image,paint in [(wind,gild_cloth),(figure,chase_steel)]:
        shape = image.getchannel('A')
        paint(image)
        image.paste((0,0,0,0),(0,0,*image.size),ImageOps.invert(shape))
