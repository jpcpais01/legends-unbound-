"""The last herald of the Crossing, a griffin of pale jasper and beaten gold."""
from math import sin, pi
from atelier import line, dot, poly, band, INK, BRASS, GLACIER, palette
SNOW=palette('1d2332 33455c 586c81 8296a0 bac7c3 e7e9d8 fffae9')
JADE=palette('112936 173c48 245760 318080 5cafa3 98dfc0 effbd2')


def feather(pal,a,b,r,curl=0.,trim=False):
    axis=band(a,b)
    p=lambda t,u:axis(t,r*u+sin(t*pi)*curl)
    parts=[p(0,-.17),p(.21,-.7),p(.43,-1),p(.56,-.88),p(.52,-.65),p(.61,-.87),
           p(.82,-.67),p(1,0),p(.78,.61),p(.64,.7),p(.51,.32),p(.55,.89),
           p(.31,.91),p(.09,.55)]
    poly(pal[2],*parts,edge=INK)
    poly(pal[4],*parts[:8],p(.62,-.13),p(.11,-.04))
    poly(pal[5],p(.22,-.58),p(.38,-.82),p(.89,-.34),p(.97,-.07),p(.7,-.12))
    poly(pal[3],p(.11,.04),p(.51,.21),p(.98,.0),p(.62,.44),p(.39,.60))
    line(pal[6],p(.13,-.11),p(.32,-.2),p(.64,-.08),p(.87,-.04))
    line(pal[5],p(.63,.09),p(.83,.27),p(.93,.04))
    line(pal[1],p(.52,.05),p(.76,.39))
    if r>=7:
        line(pal[3],p(.26,.64),p(.49,.74))
        line(pal[4],p(.51,.74),p(.32,.23))
        line(pal[2],p(.70,-.31),p(.74,-.51))
        line(pal[2],p(.38,-.13),p(.53,-.42))
    if trim:
        line(BRASS[1],p(.42,-.79),p(.61,0.),p(.4,.8),w=4)
        line(BRASS[5],p(.42,-.79),p(.61,0.),p(.4,.8),w=2)
        line(BRASS[7],p(.44,-.64),p(.56,-.1))
        dot(BRASS[7],p(.39,-.06),1.2)
        line(GLACIER[5],p(.64,-.44),p(.81,-.04))
    line(INK,*parts,parts[0])
