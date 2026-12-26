"""Lead, antique gold and five cuts of glass for the Hollow King's mantle.

Local +X runs from the hinge to the point. Reflections, fluting and chips
are painted for each bank of the fan. Broken leaves use the same cuts.
"""
from math import cos, sin, tau, pi
from atelier import (
    off, line, dot, arc, poly, trunk, diamond, roundel, palette, VIOLET,
    SILVER, BRASS, RUBY, INDIGO, CHALK, INK
)
from regent import AURUM, OBSIDIAN, HEART, PORT


MULBERRY=palette('241336 431437 802050 ad1c58 e13a67 fd7284 ffc68b')
ROSE=palette('260f2e 681132 951634 cd2944 ff5447 ff9876 ffffce')
LAVENDER=palette('180f27 2b1646 4c216a 853175 bb4584 ff789a ffc5b2')
METAL=palette('31182b 5a2635 853a2c b85b33 f59744 ffb663 fffad3')


def blade(f):
    i=f.slot%5
    k=-1 if f.slot>=5 else 1
    glass=(ROSE,HEART,MULBERRY,LAVENDER,PORT)[i]
    # The distal end is swept back. The two middle shapes carry
    # a fork like the high windows at either side of the gate.
    def p(x,y=0):
        return x,k*(y+6.6*sin(pi*x/132.)+x*.013*(i-2))
    edge=[p(3,6),p(4,-9),p(32,-13),p(70,-17),p(89,-13),
          p(97,-8),p(132),p(111,7),p(89,9),p(66,15),p(36,15)]
    poly(OBSIDIAN[1],*edge,edge=INK)
    for side in (-1,1):
        col=METAL[6 if side*k<0 else 4]
        points=[p(11,side*3),p(38,side*13),p(66,side*13),p(91,side*8),p(128)]
        line(AURUM[2],*points,w=4)
        line(col,*points,w=2)
        line(METAL[7],*points[-2:])
    # Two tall bays, two shades per facet and a dark leading strip.
    for s in (-1,1):
        lit=1 if s*k==-1 else 0
        q=lambda x,y:p(x,s*y)
        poly(glass[2+lit],q(16,0),q(41,11),q(68,11),q(90,6),q(118,0),edge=INK)
        poly(glass[5-i//3],q(30,1),q(49,10),q(67,10),q(58,3),q(88,1))
        poly(glass[6],q(59,1),q(68,9),q(79,6),q(90,1))
        poly(glass[4+lit],q(70,1),q(80,6),q(99,4),q(115,0))
        poly(glass[6],q(77,2),q(89,6),q(112,1))
        line(glass[7],q(87,2),q(95,4),q(114,1))
        line(OBSIDIAN[2],q(47,1),q(60,9),q(76,1))
        line(METAL[5],q(48,1),q(60,8),q(75,1))
        line(OBSIDIAN[1],q(66,1),q(79,7),q(96,1))
        line(METAL[6],q(68,1),q(79,6),q(93,1))
        if i in (0,2):
            poly(AURUM[2],q(41,12),q(62,16),q(97,14),q(77,10),edge=INK)
            line(METAL[6],q(44,12),q(62,14),q(93,14))
            line(METAL[7],q(67,14),q(73,14))
        line(glass[7],q(44+k,5),q(51+k,9),q(56+k,9))
        dot(CHALK,q(83+k,8))
    # Golden keel and the point through which the light breaks.
    line(METAL[2],p(28),p(69),p(130),w=3)
    line(METAL[6],p(27),p(70),p(128),w=2)
    line(CHALK,p(75),p(111),p(131))
    # Crimped leaves holding the pane in the dark wing rib.
    for s in (-1,1):
        q=lambda x,y:p(x,s*y)
        poly(OBSIDIAN[2],q(2,1),q(15,9),q(43,15),q(68,12),
             q(48,9),q(37,6),q(54,0),edge=INK)
        poly(AURUM[3],q(7,3),q(34,11),q(58,13),q(46,8),q(29,2))
        poly(OBSIDIAN[4],q(12,2),q(27,8),q(44,10),q(32,6),q(36,2))
        line(AURUM[6],q(14,7),q(33,12),q(55,12))
        line(METAL[7],q(31-2*k,12),q(38-2*k,13))
        line(METAL[5],q(17,2),q(37,6),q(51,1))
        dot(CHALK,q(46+2*k,11))
    roundel(AURUM,glass,p(29),8,8)
    diamond(AURUM,p(58),4,5)
    line(CHALK,p(57,-3),p(57,1))
    # A broken tip on the two lowest leaves. Stagger the lights so
    # they travel across the wing instead of firing in identical rows.
    x=91+2*i+6*k
    line(CHALK,p(x-7,-3),p(x+5,-1))
    dot(CHALK,p(x,0),1.25)
    if i<2:
        dot(METAL[7],p(122),1.)
        line(ROSE[6],p(123,-2),p(133),p(123,2))


def beam(f):
    k=-1 if f.slot==1 else 1
    def p(x,y=0):
        return (x,k*y)
    # A forked brace with a line of small lancet windows. One side
    # is lit by the braziers, the other by the sky off the causeway.
    trunk(OBSIDIAN,(*p(0),11),(*p(45,-2),16),(*p(76),12),(*p(95),9),hard=True)
    for side in [-1,1]:
        ridge=[p(0,side*9),p(47,-2+side*15),p(78,side*11),p(95,side*7)]
        line(BRASS[3],*ridge,w=4)
        line(AURUM[6 if side*k<0 else 5],*ridge,w=2)
    for j in range(5):
        x=j*14+18
        y=-1+2*cos(j*1.36)
        v=8.-1.4*abs(j-2)
        diamond(METAL,p(x,y),6,v+3)
        diamond(HEART if j%2 else LAVENDER,p(x,y),4.3,v+.5)
        line(CHALK,p(x-2,y-2*k),p(x-1,y-4*k))
        for side in [-1,1]:
            q=p(x,y+(10.+2.*sin(j*.8))*side)
            dot(OBSIDIAN[1],q,2)
            dot(AURUM[5],q,1.)
    for j in range(4):
        x=68-j*13
        q=p(x-2,-12)
        tip=p(x+12,-35+j*3)
        poly(OBSIDIAN[2],q,p(x+7,-13),tip,p(x-8,-13),edge=INK)
        line(METAL[5],p(x-6,-15),tip,p(x+6,-16))
        line(METAL[7],p(x-5,-16),tip)
        line(HEART[5],p(x,-14),p(x+9,-29+j*3))
    roundel(AURUM,OBSIDIAN,p(95),11,11)


def rosette(f):
    k=1 if f.slot==0 else -1
    def p(r,i):
        t=tau*i/8+pi/8
        return cos(t)*r,sin(t)*r
    dot(INK,(0,0),25)
    dot(AURUM[4],(0,0),23)
    dot(OBSIDIAN[1],(0,0),21)
    for j in range(8):
        poly(AURUM[2],p(18,j-.6),p(29,j),p(18,j+.6),p(15,j),edge=INK)
        line(METAL[6],p(18,j-.5),p(27,j),p(18,j+.6))
        poly(HEART[3],p(9,j),p(15,j-.4),p(20,j),p(15,j+.4),edge=INK)
        line(HEART[6],p(10,j),p(16,j-.2),p(19,j))
        dot(CHALK,p(16,j))
    dot(INK,(0,0),12)
    arc(BRASS[5],(0,0),11,11,0.,tau,2)
    arc(METAL[7],(0,0),11,11,3.8,5.3)
    diamond(AURUM,(0,0),9,15)
    diamond(HEART,(0,0),6,11)
    line(CHALK,(-k*3,-1),(-k,-6),(k,-3))
    dot(CHALK,(-k*3,-2),1)


def glass(f):
    # A single projectile can be caught and returned to the throne.
    glass=ROSE if f.slot%2==0 else INDIGO
    metal=METAL if f.slot%2==0 else SILVER
    for side in [-1,1]:
        def p(x,y=0):return -x,side*y
        poly(metal[1],p(0),p(44,10),p(69,5),p(81,1),edge=INK)
        poly(glass[4 if side==1 else 5],p(5),p(42,8),p(59,3),p(66,0))
        poly(glass[6],p(8),p(32,5),p(47,3),p(50))
        line(glass[7],p(4),p(30,3),p(49,1))
        line(metal[6],p(2),p(45,9),p(61,6))
        line(metal[5],p(23,1),p(40,8),p(57,0))
        line(metal[7],p(55,4),p(83,14),p(74,5))
        line(glass[5],p(59,4),p(81,13))
    line(CHALK,(1,0),(-71,0))
    roundel(metal,glass,(-52,0),6,6)
    dot(CHALK,(-49,-2),1.2)


def inlay(f):
    # The smaller inside row bends with the hinge. Blue cathedral
    # enamel separates the polished gold from the scarlet glass.
    k=-1 if f.slot>=3 else 1
    i=f.slot%3
    cobalt=palette('100b22 16122e 211738 3b2356 5a3666 775294 c9a7f3')
    glass=(LAVENDER,HEART,MULBERRY)[i]
    def p(x,y=0):
        return x,k*(y+3.1*sin(pi*x/76.))
    rim=[p(0,-6),p(14,-16),p(34,-17),p(46,-12),p(57,-6),p(78),
         p(60,4),p(38,14),p(13,15),p(1,8)]
    poly(cobalt[2],*rim,edge=INK)
    for s in (-1,1):
        q=lambda x,y=0:p(x,s*y)
        ridge=[q(0,5),q(14,14),q(33,14),q(55,6),q(74)]
        poly(cobalt[5 if s*k<0 else 3],*ridge,q(49,4),q(34,9),q(19,12))
        line(METAL[4 if s*k>0 else 6],*ridge)
        line(cobalt[1],q(16,12),q(33,12),q(54,4))
        line(cobalt[6],q(17,11),q(26,11))
        line(METAL[6],q(33,13),q(47,8))
        line(METAL[7],q(46,8),q(50,7))
        line(OBSIDIAN[2],q(21),q(35,9),q(52,0),w=3)
        line(AURUM[5],q(21),q(35,9),q(52,0))
        poly(glass[3 if s>0 else 5],q(24),q(35,7),q(48,0))
        line(glass[6],q(30),q(35,6),q(42,1))
        dot(METAL[5],q(31,13),1.2)
        dot(CHALK,q(31,13))
    line(INK,p(22),p(58),p(78),w=3)
    line(METAL[5],p(22),p(58),p(77))
    line(METAL[7],p(47),p(57))
    diamond(METAL,p(14),4,7)
    diamond(glass,p(34),5,7)
    dot(CHALK,p(35,-2),1.1)



def tracery(c):
    c.slot('plume',blade,10)
    c.slot('strut',beam,2)
    c.slot('rose',rosette,2)
    c.slot('pane',glass,2)
    c.slot('covert',inlay,6)
