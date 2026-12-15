"""Joint-local solids for the orchard and drowned abbey."""
from math import cos, sin, tau

def build(part, turn, gem, thread, triangle, materials):
    iron, silver, gold, sea, red, wine, bark, bone, sage = materials
    sides = (-1, 1)

    def leaves(s, x, y, z):
        for j in range(3):
            thread(sage, [(s*x,y,z,1),(s*(x+6),y+5*j-5,z+4*j-3,3),
                          (s*(x+11-j),y+9*j-9,z+8*j-8,0)], bias=j*.55)

    # Old cider trees twist around a glowing heart. The young one's
    # blossom is the eye itself, the elder's is sunk into its trunk.
    for elder in (False, True):
        part('graft' if elder else 'sapling')
        w = 19 if elder else 11
        turn(bark, [(33,w*.76,w*.6),(48,w*.65,w*.53),(62,w,w*.87),(72,w*.8,w*.67)])
        for i in range(11):
            a = tau*i/11
            x, y = w*sin(a), w*cos(a)*.78
            thread(bone if i%3==0 else bark, [(1.3*x,1.3*y,22+i%4*3,0),
                   (.6*x,.8*y,43,3),(x-y*.3,y+x*.22,61,4),(1.4*x,1.4*y,78+i%3*3,0)],
                   bias=i%3*.56-.56)
        for s in sides:
            for j in sides:
                leaves(s, w, j*6, 65)
            if elder:
                thread(bark,[(s*14,-8,63,7),(s*30,-13,82,5),(s*29,-14,98,3),(s*47,-14,108,0)],bias=.7)
                thread(bone,[(s*29,-14,86,3),(s*48,-10,91,2),(s*53,-7,103,0)])
                leaves(s, 36, -15, 99)
                gem(red,s*44,-13,94,5,6,5,1.3)
        gem(red,0,w*.9,55,8,11,5,1.)
        gem(gold,0,w*.9+4,55,4,8,2,2.4)
        part('heartwood' if elder else 'bud')
        gem(bark,0,1,1,10,14,9,1.)
        for s in sides:
            if elder:
                thread(bone,[(s*2,10,-10,2),(s*8,6,4,3.8),(s*18,1,18,0)])
                thread(sage,[(s*5,10,-3,3),(s*5,11,-11,3),(s*2,10,-22,0)],bias=1)
                gem(iron,s*4,9,1,5,4,3,10)
                gem(gold,s*4,12,1,2.9,1.8,1.6,16)
            else:
                leaves(s,3,-4,9)
        if not elder:
            for i in range(8):
                x,z = sin(i*tau/8), cos(i*tau/8)
                thread(red,[(4*x,6,4*z,3),(11*x,8,11*z,5),(16*x,6,16*z,0)],bias=.65+i%2)
            gem(iron,0,11,0,8,9,5,10)
            gem(gold,0,16,0,3.6,6,2,16)
            gem(red,0,18,0,1,4,1,12)
    part('bough')
    thread(bark, [(0,0,-2,4),(1,1,6,5),(-1,-1,12,3),(0,0,17,4)],bias=1)
    thread(bone, [(2,0,11,2),(7,-2,4,0)])
    part('root')
    gem(bark,0,0,0,6,7,5,1.)
    for j in (-1,0,1):
        thread(bone, [(j*3,0,1,2.5),(j*5,5,-2,2),(j*7,11,-6,0)])

    # A stained-glass membrane with a raised lead rim and peacock spots.
    part('moth')
    for j in range(6):
        gem(gold if j%2 else iron,0,9-5*j,1-j*2,8-.6*j,7-j*.5,6,1.)
    for s in sides:
        thread(gold,[(s*3,9,3,1.3),(s*7,13,16,1.4),(s*19,14,23,0)])
        gem(sea,s*5,13,3,4,4,4,2.6)
        for j in range(3):
            thread(iron,[(s*5,6-4*j,-4,1.6),(s*13,8-6*j,-11,1),(s*10,13-5*j,-19,0)])
    part('pane')
    for rim, eye in [
        ([(0,0,0),(23,9,27),(57,13,40),(68,11,29),(60,8,10),(41,3,2)], (44,10,19)),
        ([(0,0,0),(41,3,2),(51,-4,-15),(38,-7,-24),(35,-10,-44),(24,-9,-24),(11,-6,-17)], (31,0,-12))]:
        for i,p in enumerate(rim):
            q = rim[i-1]
            triangle(wine if i==1 else sea,p,q,eye,12+i%4)
            thread(iron,[p,q],2,10)
            thread(gold,[p,eye],.83,14)
            thread(gold,[(x,y+1.6,z) for x,y,z in (p,q)],1,15)
        x,y,z = eye
        for color,r,b in [(gold,10,14),(iron,8,10),(sea,5,16)]:
            gem(color,x,y,z,r,r*1.1,7-r*.36,b)

    # Hanging petal robes for the singer and a wider foam-edged tide
    # for the abbess. The last rows catch the cast shader's cloth motion.
    for abbess in (False, True):
        part('tides' if abbess else 'cantor')
        cloth, hem, w = (sea,silver,19) if abbess else (wine,gold,12)
        turn(cloth,[(27,w,w),(49,w*.72,w*.62),(66,w,w*.85),(73,w*.64,w*.59)])
        for i in range(16):
            x,y = sin(i*tau/16), cos(i*tau/16)
            thread(cloth+64,[(x*w*.58,y*w*.52,56,4),(x*w,y*w,29,5),
                              (x*w*1.5,y*w*1.4-6,13+i%2*4,7),(x*w*2,y*w*1.8-11,4+i%3*3,0)],
                              bias=i%4*.6-.45)
            if i%2==0:
                thread(hem+64,[(x*w*.85,y*w*.88,47),(x*w*1.31,y*w*1.3,25),
                               (x*(w*1.5+7),y*(w*1.4+7)-6,14)],1,15)
        for s in sides:
            for j in range(3):
                thread(hem,[(s*(w+6),-1,74-j*4),(s*w*.72,w*.69,66-j*4),(0,w*.94,60-j*4)],1.5,15-j)
            thread(gold,[(s*w,0,67,4),(s*(w+8),-5,79,2),(s*(w+6),-10,87,0)])
        gem(gold,0,w,59,5,8,3,1.)
        gem(sea if abbess else red,0,w+3,59,3,6,2,16)
        part('mitre' if abbess else 'blossom')
        turn(hem,[(-11,11,10),(4,9,9),(10,7,6)],1)
        gem(iron,0,8,-2,7,9,6,10)
        for s in sides:
            gem(sea if abbess else red,s*3,13,-1,2,1.5,1.6,16)
            for i in range(4):
                thread(hem if abbess else red,[(s*5,0,4,4),(s*(3+i*4),3-i*2,13,5),
                          (s*(2+i*6),2-i*3,27-i*4,0)],bias=1.6-i*.39)
            thread(gold,[(s*8,9,-9),(s*8,11,1),(0,10,10)],1,15)
            thread(cloth,[(s*6,-4,5,5),(s*11,-11,-6,5),(s*14,-21,-23,4),(s*19,-26,-35,0)],bias=.8)
        gem(cloth,0,10,10,4,6,3,15)
    part('chime')
    thread(bark,[(0,0,-39,1),(0,0,25,2.5)])
    for s in sides:
        thread(gold,[(0,0,20,2),(s*11,0,34,2),(s*8,0,47,2),(0,0,50,1)])
    turn(gold,[(30,8,8),(33,5,5),(40,4,4),(43,1,1),(49,1,1)],1)
    gem(red,0,0,29,3,4,3,16)
    part('pearl')
    gem(sea,0,0,0,7,10,7,2)
    gem(silver,-2,5,3,3,4,2,16)
    for i in range(6):
        x,y = cos(i*tau/6),sin(i*tau/6)
        thread(silver,[(0,0,-9,3),(x*9,y*9,0,1.5),(x*10,y*10,8,0)],bias=1.6)
