"""Common clothes on the knight's existing joint pivots."""
from math import cos, sin, tau

import armory


def build(part, turn, shell, thread, oval, quad, triangle, ring, materials):
    iron, silver, _, _, red, _, hide, flax, sage = materials
    sides = (-1, 1)

    # The flax shirt gathers under the belt. Carry the pleats onto the
    # lower panel, which follows the hips independently of the chest.
    def linen(profile):
        rows = []
        for z, w, d, fullness in profile:
            row = []
            for j in range(32):
                a = j*tau/32
                pleat = fullness*(cos(8*a+.07*z)+.4*sin(5*a))
                row.append(((w+pleat)*sin(a),(d+pleat)*cos(a),z))
            rows.append(row)
        shell(flax,rows,1.65)

    part('tunic')
    linen([(43,9,6,.1),(48,10,7,.35),(50,11.3,8.2,.9),(58,10,7.8,.58),
           (66,13,9,.35),(71,13,7.6,.15),(74,6,5,0)])
    # Open neck, whipstitched edge and two leather ties.
    for s in sides:
        path = [(s*6,4.7,73),(s*3.3,8.2,69),(0,9.5,60)]
        thread(hide,path,1,12)
        thread(flax,[(x+.55*s,y+.4,z) for x,y,z in path],.63,16)
        thread(hide,[(s*2.7,9.2,67),(-s*1.6,9.8,63)],.62,12)
    for i in range(2):
        ring(red,73+2*i,9.2-i,7.7-i,1.7,13+i)

    part('hem')
    linen([(-10,14,10,.94),(-8,13.8,10,.93),(-3,12,9,.64),(1,10.6,7.3,.24)])
    turn(hide,[(-2.2,11.6,9),(-1.6,12,9.3),(2,11.7,9.2),(2.6,11,8.9)],.22)
    thread(iron,[(-2.6,9.5,2),(2.6,9.5,2),(2.6,9.5,-2),
                 (-2.6,9.5,-2),(-2.6,9.5,2)],.72,14)
    oval(hide,-9.6,6.6,-4,4.2,5.1,3.8,.27,9)
    oval(hide,-9.6,7,-2.5,4.4,2.4,3.9,.9,9)
    oval(flax,-9.6,10.9,-3,.72,.72,.58,14,6)

    part('sleeve')
    oval(flax,-.9,0,-1.2,6.35,6.15,6.45,1.65)
    part('rolled')
    turn(flax,[(0,4.8,4.8),(7,5.4,5.2),(10,4.6,4.4),(14,3.6,3.6)],1.8)
    for z in (10,12.6):
        ring(flax,z,5.35,5.2,1.75,15 if z==10 else 14)
    turn(hide,[(13,3.58,3.58),(16,3.4,3.4)],2)
    part('forearm')
    oval(hide,0,0,0,3.65,3.67,3.65,2,9)
    turn(hide,[(0,3.4,3.4),(4,3.9,3.7),(12,2.65,2.65),(15.6,2.6,2.6)],2,9)
    ring(hide,12,3.25,3.25,1.6,12)
    part('hand')
    oval(hide,0,0,0,3.68,4.32,3.64,2,10)
    oval(hide,2.78,1,1.5,1.38,1.87,1.65,2,7)

    part('trousers')
    turn(sage,[(0,5.3,5.4),(6,5.85,5.85),(15,4.77,4.56),(20.25,4,4)],-.4)
    part('breeches')
    oval(sage,0,.33,0,4.36,5.12,4.5,-.4,10)
    part('leather')
    turn(sage,[(0,4,4),(5,4.6,4.6),(8,3.9,3.9)],-.4)
    turn(hide,[(5,4.36,4.36),(10,4.29,4.36),(16,3.36,3.46),(21,3.5,3.5)],.3)
    turn(hide,[(5,4.43,4.43),(6,4.93,4.93),(9,4.74,4.74)],.85)
    ring(hide,9,4.9,4.9,.72,12)
    ring(hide,17,3.92,3.92,1,13)
    part('shoe')
    turn(hide,[(-6,3.7,6.86),(-4.3,4,7.5)],11,y=2.74)
    turn(hide,[(-4.33,4,7.4),(-2,3.9,7),(.1,3.56,4.59)],.55,y=2.73)
    turn(hide,[(-3,3.67,4.12),(2,3.38,3.94),(4,3.28,3.44)],.45)

    # Shallow, unequal waves in a plain madder cloak. A double woven
    # border picks out the folds even at world scale. Tag 16 lets the
    # existing drape and water shader move the entire cloth as one.
    part('wool')
    def fold(j, t):
        u = j/10
        bulge = cos(2*tau*u+.5*t)
        hem = (5*u*u+1.4*bulge+sin(11*u))*max(0,(t-.8)*5)
        return (u*(10+10*t)-4*t*t, -8.45-22*t+bulge*(.65+1.6*t)+2.4*u*u,
                -60*t+hem)
    levels = (0,.12,.25,.38,.51,.64,.77,.88,.92,.95,.97,1)
    for j in range(-10,10):
        tone = (3,4,3,2,2,3,4,3,2,3)[int(abs(j+.5))]
        for a,b in zip(levels,levels[1:]):
            shade = tone-(a>=.64)+(a in (.88,.95))-(j in (-10,9))
            quad(red+16,fold(j,a),fold(j+1,a),fold(j+1,b),fold(j,b),10+max(1,shade))

    # A tied band can be shown by itself in the vault or on a drop.
    def headband():
        rows = []
        for z,w,d in [(1.4,6.66,7.3),(2,7.16,7.62),(4.5,6.9,7.32),(4.8,6.5,7)]:
            rows.append([(w*sin(i*tau/18),d*cos(i*tau/18),z+.53*sin(i*tau/18)) for i in range(18)])
        shell(red,rows,1,False)
        oval(red,-5,-5.7,2.4,2,1.9,2,1,8)
        for s in sides:
            thread(red,[(-5,-6,2,1.43),(-7,-8,-2,1.5),(-8+s*3,-9,-9+s*3,0)],bias=13+s)

    part('band')
    headband()
    part('traveler')
    # Adult jaw, cheekbones, ears, brow and a cropped chestnut beard.
    turn(hide,[(-12,3.4,3.5),(-4,4.12,4.2)],1.46)
    turn(hide,[(-7,3.8,4.5),(-4,5.22,5.9),(-1.8,6.12,6.72),
               (2,6.27,6.7),(5,5.85,6),(7,3.2,3.6)],3,16,y=.43)
    turn(hide,[(-9,2,2),(-7.3,4.3,4.5),(-4.52,5.56,5.64)],.3,14,y=1.62)
    for s in sides:
        oval(hide,s*5.96,.68,-1,1.26,1.99,1.4,2.52,8)
        oval(hide,s*2.53,6.6,-1.15,1.05,.72,.65,10,8)
        thread(hide,[(s*.99,7,.07),(s*3.66,5.92,.75),(s*4.85,4.93,.48)],.62,11)
        thread(hide,[(s*5.8,2.1,-.8,1),(s*4.98,3.7,-4.7,1.27),
                     (s*2.15,6.33,-6,1)],bias=12)
    thread(hide,[(0,6.56,.36,.78),(0,7.7,-2.81,1.1),(0,6.77,-3.45,.7)],bias=15)
    thread(hide,[(-2,6.9,-4.7),(0,7.46,-4.7),(2,6.9,-4.7)],.46,11)
    # Back locks taper at the nape. Sweep the fringe across the band.
    oval(hide,0,-3,.24,6.89,8.36,5.82,-.22)
    oval(hide,0,0,5.13,7.12,4.46,7.61,-.3)
    for i in range(-3,4):
        x = i*1.92
        y = .11*x*x
        thread(hide,[(x-1,-5+y,6,1.8),(x,-7.41+y,1,1.86),
                     (x+1,-7+y,-8+i%2,0)],bias=i%3*.38-.92)
        thread(hide,[(x+1,0,8.1-.08*x*x,1.3),(x,4.7,6.85-.1*x*x,1.75),
                     (x-2,7.26-.12*x*x,4-.4*i,0)],bias=i%3*.69-.67)
    headband()

    # Keep the 71-unit reach and the grip pivot of the first combo.
    part('worn')
    sword = armory.Model()
    sword.lathe(hide,[(-11,2.12),(12,2.12)],bias=.5)
    for y in range(-8,10,4):
        sword.lathe(hide,[(y-1,2.24),(y,2.6),(y+1,2.24)],8,.9)
    sword.lathe(iron,[(-15,1.67),(-13,3.75),(-10,3.44),(-9,2.17)])
    sword.ridge(iron,[(-13,10,0,1.55,1.74),(0,11,0,2.16,2.33),(13,10,0,1.55,1.74)])
    sword.ridge(silver,[(0,12,0,3.92,1.67),(0,58,0,2.95,1.2),(0,71,0,0,0)],.62)
    sword.wings(silver,[(3.7,13,.44,.49),(2.85,58,.38,.47),(0,71,0,0)],15)
    for pts,(m,bias) in zip(sword.faces,sword.paint):
        triangle(m,*pts,bias)
