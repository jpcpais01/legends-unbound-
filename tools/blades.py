"""The Courier's three originals, in the coordinates of the right fist.

+X follows the tang to the actual point, +Y is the leading edge and +Z
the outside face. All furniture, including wires, is mounted in that frame.
"""
from pathlib import Path
from math import sin, cos, pi, tau
import numpy as np
from goldsmith import (Model, INK, UNDER, KID, BRONZE, GILT, DAMASK, PLATE,
    VELVET, GLASS, GEM, IRON, VIOLET, AZURE, SKY, TIDE, OPAL, WIND, SEA,
    NIGHT, COPPER, MOON, BLUE, sample, ellipse, store)
from edgework import LENGTHS


def tang(m,start,r,metal):
    m.layer=1
    m.lathe([metal,KID,KID,KID,metal],[(start-1,r+.1),(start,r+.47),
        (start+1,r),(1,r*.97),(4,r+.13),(6,r+.51)],n=12)
    # A spiralling strip of sharkskin with gold cord caught under its seam.
    turns=(5.-start)/3.35
    a=np.linspace(0,turns*tau,int(turns*10)+1)
    rows=[]
    for phase in a:
        x=start+phase*3.35/tau
        y,z=cos(phase),sin(phase)
        rows.append([(x+w,y*(r+d),z*(r+d))
            for w,d in ((-1.6,.01),(-1.16,.41),(.68,.46),(1.32,.19),(1.72,.09))])
    for j,k in enumerate([BRONZE,KID,metal,UNDER]):
        m.shell(k,np.array(rows)[:,j:j+2],(.028,.102,-.043,.0)[j],closed=False,smooth=False)
    m.lathe([BRONZE,metal,metal],[(start-.8,r),(start,r+.93),(start+.81,r+.84),(start+1.12,r)],n=10)
    m.lathe([BRONZE,metal,metal],[(3.65,r),(4.36,r+.99),(5.33,r+.96),(6,r+.44)],n=10)


def bezel(m,p,length,width,bottom,top,glass,metal=GILT,side=1,n=4):
    """Raised metal rim, inset shadow and a step-cut table.

    The short sides are in shade. Two cold facets face the generous
    edge of the kite, like the bright angles of the Courier's visor.
    """
    x,y=p
    def rim(s,z):
        return ellipse((x,y,z*side),(s*length,0,0),(0,s*width,0),n)
    base={SKY:IRON,BLUE:SEA,SEA:NIGHT,WIND:TIDE,MOON:SEA,
          NIGHT:INK,VIOLET:NIGHT,OPAL:TIDE,VELVET:INK}[glass]
    m.shell([BRONZE,metal,BRONZE,metal,INK,base],[
        rim(.89,bottom),rim(1,bottom+.15),rim(.97,top-.24),rim(.896,top-.12),
        rim(.814,top+.018),rim(.701,top-.14),rim(.661,top-.13)],smooth=False)
    h=min(1.,.232*width)
    outer=rim(.672,top-.13)
    crown=rim(.493,top+.431*h)
    table=rim(.268,top+.94*h)+np.array([.04*length,-.08*width,0.])
    for i in range(n):
        j=(i+1)%n
        bright=(i+(1 if side<0 else 0))%4
        m.quad(base if bright!=2 else glass,outer[i],outer[j],crown[j],crown[i],
               [-.104,.058,.061,.17][bright])
        m.tri(glass if bright!=0 else base,crown[i],crown[j],table[j],
              [-.14,.043,.028,-.136][bright])
        m.tri(glass,crown[i],table[j],table[i],[.09,-.062,.236,-.171][bright])
    m.fan(glass,table,.0,(x+length*.073,y-width*.054,(top+h*1.13)*side))
    if length>5.:
        # A tiny four-pronged setting needs a readable interval of dark
        # material around it at game size.
        for i in (-1,1):
            m.oval(metal,(x,y+.83*i*width,top*side),(.56,.82,.39),.175,n=5,sides=3)
        m.oval(SKY,(x+.115*length,y-width*.236,(top+.9*h)*side),
               (.225*length,.087*width,.27),.246,n=6,sides=3)


def firestar(m,at,x,t,r,s,metal,glass):
    """A four-point cut in a blade's fuller, with a bright inset."""
    center=at(x,t,s,.49)
    outline=[]
    for j in range(8):
        u=pi*j/4
        wide=.27 if j%2 else 1.
        outline.append(at(x+cos(u)*r*wide,t+sin(u)*.21*r/3.*wide,s,.29))
    for j in range(8):
        m.tri(metal if j%2 else glass,outline[j],outline[(j+1)%8],center,.14 if j%2 else .035)
    m.oval(glass,at(x,t,s,.465),(.27*r,.223*r,.29),.234,n=6,sides=3)


def rib(m,k,points,span,s,shine=.09):
    """A tapered strip of wire laid along the high side of a fitting."""
    p=np.asarray(points)*[1.,1.,s]
    radius=np.linspace(.0,pi,len(p))
    width=span*(.19+.81*np.sin(radius)**.62)
    m.tube(k,p,width,width*.73,n=5,light=shine,caps=False)


def forge(m,stations,sections,coats,spine):
    # Sections are fractions of the way from spine to edge, and relief
    # above the neutral plane. Fullers are cut into both sides. A finite
    # spine connects the flanks, even directly down the edge.
    m.layer=2
    rings=[]
    for x,back,edge,h in stations:
        rings.append([(x,back+(edge-back)*t,h*z) for t,z in sections])
    rows=np.asarray(rings)
    for side in (1,-1):
        wire=rows*[1.,1.,side]
        for j,spec in enumerate(coats):
            k,brightness=spec if isinstance(spec,tuple) else (spec,0.)
            m.shell(k,wire[:,j:j+2],brightness,closed=False,smooth=False)
    for j,k in ((0,spine),(-1,coats[-1])):
        wall=np.stack([rows[:,j],rows[:,j]*[1,1,-1]],axis=1)
        if isinstance(k,tuple):k=k[0]
        if sections[j][1]>0:m.shell(k,wall,closed=False,smooth=False)
    for row in (rows[0],rows[-1]):
        m.fan(spine,np.concatenate([row,row[::-1]*[1,1,-1]]))
    # A fitted inlay. Mount relief on each flank independently; the
    # marks of the maker and owner read differently on opposite sides.
    xs,*profiles=np.array(stations).T
    def at(x,t,side,offset=.13):
        back,edge,thickness=[np.interp(x,xs,values) for values in profiles]
        h=thickness*np.interp(t,*np.array(sections).T)
        return (x,back+(edge-back)*t,(h+offset)*side)
    def engrave(k,pts,w,side,light=.0):
        # A low relief flush with the fuller; a cylindrical wire would
        # disappear across the trench when seen from the reverse face.
        path=[]
        for (u,s),(v,t) in zip(pts,pts[1:]):
            n=max(1,int(abs(v-u)/4))
            path.extend(at(u+(v-u)*a,s+(t-s)*a,side,.121) for a in np.arange(n)/n)
        path.append(at(*pts[-1],side,.121))
        m.tube(k,path,w,.241,n=6,light=light,caps=False)
    return at,engrave


def starcut(m):
    """The winged quillons follow a small kite caught between two stars."""
    tang(m,-14.,1.98,GILT)
    m.lathe([GILT,IRON,GILT,BRONZE],[(-21.,.55),(-18.3,3.8,3.2),
        (-16.,4.22,3.6),(-14.6,3.26),(-13.1,2.4)],8)
    for side in (-1,1):
        bezel(m,(-17.,0),3.3,3.1,2.,3.55,SKY,side=side)
    at,etch=forge(m,[(8,-3.9,4.2,2.),(15,-5.37,5.55,2.06),
        (26,-5.27,5.37,1.9),(59,-3.63,3.84,1.39),
        (68,-2.61,2.79,1.13),(LENGTHS[0],-.033,.033,.02)],
        [(0,.065),(.075,.35),(.202,.83),(.375,1.),(.454,.82),
         (.528,.803),(.638,1.),(.731,.91),(.932,.37),(1,.025)],
        [MOON,AZURE,VIOLET,IRON,SKY,IRON,AZURE,(SKY,.10),MOON],MOON)
    for side in (-1,1):
        etch(GILT,[(11,.27),(20,.31),(26,.24),(33,.322)],.49,side)
        if side>0:
            etch(COPPER,[(14,.48),(22,.172),(32,.48),(22,.812),(14,.48)],.53,side)
            for x,r in ((22,3.54),(30,2.1),(36,1.56)):
                firestar(m,at,x,.48,r,side,GILT,SKY)
        else:
            for x in (21,27,33):
                etch(GILT,[(x-2,.425),(x,.293),(x+3,.545)],.57,side)
            etch(MOON,[(26,.66),(47,.61),(55,.57)],.38,side)
            firestar(m,at,40,.5,2.41,side,AZURE,SKY)
        # Star-gazer's rule. A single blue thread climbs into the
        # bevel at the point, bright over a short counter-bevel.
        etch(IRON,[(35,.385),(46,.434),(59,.43),(67,.504)],.488,side,-.053)
        etch(SKY,[(38,.651),(48,.562),(62,.5)],.346,side,.067)
        for x in [39.,46.,49.]:
            etch(MOON,[(x,.946),(x+1.41,.655)],.32,side,.08)
        etch(IRON,[(42,.079),(45,.15),(48,.113)],.36,side,-.1)
    m.layer=3
    for s in (-1,1):
        wing=[(5.2,.0,0),(4.6,4.7*s,0),(6,8.5*s,-.6),(10.1,10.7*s,-.47),
              (15.8,12.77*s,.0)]
        m.tube(GILT,wing,[2.8,2.17,2.16,1.51,.18],[3.3,2.33,2.04,1.61,.12],n=8)
        m.tube(BRONZE,[(8,3*s,0),(12.,6.5*s,0),(18.44,6.6*s,.0)],
               [3.2,2.64,.15],[2.6,1.56,.14],n=7)
        for side in (-1,1):
            m.tube(GILT,[(8,4*s,side*2.7),(12.3,6*s,side*1.53),(18.,6.8*s,side*.1)],
                   [.89,.66,.11],n=6)
            rib(m,IRON,[(5.5,2.9*s,2.14),(5.67,6.5*s,2.29),(6.51,8.65*s,1.93),
                (10.4,10.43*s,1.49),(13.9,12.25*s,.41)],.67,side,-.09)
            rib(m,GILT,[(4.38,3.1*s,1.66),(4.1,6.35*s,1.82),
                (6.21,9.34*s,1.76),(11.,11.52*s,.91)],.61,side,.2)
            m.oval(AZURE,(6.06,7.61*s,2.05*side),(.75,1.1,.64),.25,n=5,sides=3)
        bezel(m,(9.55,0),7.44,6.36,1.93,4.2,SKY,side=s)
    m.lathe([BRONZE,GILT,IRON],[(4.,3.),(6.7,5.75,4.1),(10.,5.9,3.52),(14.,4.44,2.2)],n=8)


def glassreed(m):
    """A four-fluted needle with a lily cup and one twisted knuckle bow."""
    tang(m,-13.1,1.86,COPPER)
    m.lathe([GILT,TIDE,OPAL,GILT],[(-22.,.19),(-17.7,3.71),
        (-16.27,3.91),(-14.,3.5),(-12.2,2.31)],n=7,smooth=False)
    for side in (-1,1):
        bezel(m,(-16.8,0),3.4,2.38,2.61,3.6,WIND,side=side)
    at,etch=forge(m,[(9,-2.8,2.8,1.97),(18,-4.05,4.05,2.11),
        (26,-3.66,3.62,1.88),(59,-2.19,2.16,1.3),(76,-1.13,1.16,.89),
        (LENGTHS[1],-.035,.035,.01)],
        [(0,.055),(.16,.55),(.39,.67),(.49,1.),(.57,.85),(.69,.66),(.9,.38),(1,.05)],
        [WIND,OPAL,TIDE,(OPAL,.2),SEA,TIDE,(WIND,.29)],OPAL)
    for side in (-1,1):
        etch(GILT,[(13,.145),(21,.167),(30,.278),(40,.3)],.48,side)
        etch(GILT,[(11,.69),(19,.84),(31,.693)],.43,side)
        # Small buds follow the vein of the reed. Leave most of
        # the narrow needle clean to keep a long specular line.
        for x in ((19,24,29) if side==1 else (19,33)):
            m.oval(TIDE,at(x,.465,side,.08),(1.72,.92,.44),-.06,n=7,sides=3)
            m.oval(WIND,at(x,.449,side,.399),(.91,.53,.44),.083,n=6,sides=3)
        etch(SEA,[(31,.431),(47,.37),(63,.44)],.31,side,-.035)
        etch(WIND,[(31,.621),(43,.61),(54,.48)],.31,side,.13)
    m.layer=3
    m.lathe([GILT,TIDE,GILT],[(4.,2.74),(7.81,5.6),(10,4.9),(16,2.79,1.9)],n=11)
    # The outer petal curves around the little finger.
    bow=sample([(6.,2.,.0),(6.1,14.4,6.6),(-7,15.1,4.87),
        (-14.1,9.3,.22),(-13.5,.9,0)],12)
    m.tube(GILT,bow,[1.33+.32*sin(i*pi/12) for i in range(13)],1.26,n=8)
    m.tube(TIDE,bow[2:-1]+(0,.68,.76),.59,n=6)
    for side in (-1,1):
        m.tube(TIDE,bow[1:-1]+(0,.11,1.24*side),.6,.38,n=6,light=-.053)
        m.tube(WIND,bow[4:9]+(0,.04,1.56*side),.298,n=5,light=.087)
    for i in (3,6,9):
        m.oval(GILT,bow[i],(1.09,1.76,1.68),.18,n=7,sides=4)
        m.oval(OPAL,bow[i]+(0,.42,1.6),(.88,.81,.45),.21,n=6,sides=3)
    for s in (-1,1):
        m.tube(GILT,[(5.1,1*s,0),(6.84,6.35*s,-.5*s),(13.,10.4*s,0),(20.,11.72*s,.77*s)],
            [2.4,2.,1.71,.19],[2.82,2.1,1.7,.1],n=8)
        for side in (-1,1):
            path=sample([(4.8,1*s,1.66*side),(7.4,3.4*s,8.1*side),
                         (11.,6.54*s,5.95*side),(15.5,9.61*s,side)],7)
            m.tube(OPAL,path,[1.72,1.79,1.82,1.83,1.55,1.27,.85,.39],.86,n=7)
            m.tube(TIDE,path+np.array((-.43,0,.68*side)),.64,n=5,caps=False)
            m.tube(WIND,path[2:]+np.array((.06,.28*s,.85*side)),.39,n=5,caps=False)
            m.oval(GILT,(7.1,6.34*s,2.01*side),(.93,1.31,.45),.17,n=6,sides=3)
            rib(m,TIDE,[(8.4,6.9*s,1.64),(12.3,9.68*s,1.41),
                (15.8,11.02*s,.91),(19.35,11.5*s,.17)],.64,side,-.04)
        bezel(m,(10.6,0),8.33,4.,2.22,5.24,WIND,side=s)


def stormkeel(m):
    """Hooked spine, vaulted belly and fulgurite set below the ridge."""
    tang(m,-19.7,2.42,COPPER)
    m.lathe([GILT,NIGHT,COPPER,GILT,GILT],[(-27.,1.82,1.53),(-24.4,4.54,3.6),
        (-22.03,5.01,4.22),(-20.9,4.86,3.91),(-19.33,3.21),(-18.9,2.76)],8)
    for s in (-1,1):
        bezel(m,(-22.8,0),3.41,3.53,3.1,4.17,BLUE,side=s)
    at,etch=forge(m,[(8,-5.05,5.6,2.77),(17,-8.,7.21,2.95),(29,-7.67,9.45,3.01),
        (42,-7.49,11.44,2.94),(50,-7.64,12.27,2.71),
        (56,-8.22,12.17,2.43),(63,-7.9,11.,2.12),
        (72,-6.54,7.14,1.68),(79,-5.03,1.77,.88),(LENGTHS[2],-.064,.062,.047)],
        [(0,.61),(.061,.9),(.169,1.),(.315,.89),(.443,.81),(.588,.87),
         (.683,.95),(.764,.77),(.905,.396),(.968,.175),(1,.046)],
        [MOON,SEA,NIGHT,(NIGHT,-.21),SEA,NIGHT,BLUE,(BLUE,.19),(SKY,.14),MOON],SEA)
    # A raised barb cast as part of the back. The two sides converge
    # above the spine, well clear of the lightning channel.
    for s in (-1,1):
        barb=[(47,-6.,2.31*s),(52,-8,2.22*s),(56.4,-12.,1.32*s),
              (61,-7.12,2.12*s),(65,-6.,1.96*s)]
        m.fan(SEA,barb,center=(55.,-7.5,2.61*s))
        m.tube(MOON,barb[:4],[.59,.66,.72,.44],n=6)
        # One face bears the lightning, the other the three long waves
        # of the lost ship's prow.
        if s>0:
            etch(SEA,[(13,.568),(27,.387),(33,.49),(48,.32),
                      (43,.495),(55,.486),(67,.364)],1.74,s,-.135)
            # Lightning tape across the three shoulders. The tip falls
            # below the first fold and reappears beyond the high facet.
            for points in [[(13,.55),(27,.33),(34,.428),(48,.27)],
                           [(39,.543),(55,.417),(64,.468),(73,.303)]]:
                wire=[[at(x,t+.064,s,.22),at(x,t,s,.39),at(x,t-.051,s,.25)]
                      for x,t in points]
                m.shell(BLUE,np.array(wire)[:,:2],.19,closed=False,smooth=False)
                m.shell(SKY,np.array(wire)[:,1:],.08,closed=False,smooth=False)
            m.tri(SKY,at(39,.58,s,.33),at(48,.233,s,.41),at(43,.547,s,.37),.09)
        else:
            for x in (21.,31.,41.):
                etch(BLUE,[(x,.331),(x+7,.47),(x+13,.466),(x+20,.377)],.94,s)
            etch(SKY,[(22,.26),(36,.45),(48,.45),(66,.27)],.45,s)
        etch(COPPER,[(16,.119),(25,.13),(34,.165),(44,.14)],.71,s,.063)
        for x in (29.,36.,43.):
            etch(GILT,[(x,.095),(x-2,.242)],.66,s)
        etch(MOON,[(51,.83),(62,.821),(70,.781),(78,.61)],.45,s,.27)
        # The three holes in a mariner's rule climb to the harpoon.
        # Small bronze staples pick out the broken top of the spine.
        for x,t in ((31,.193),(38,.212),(45,.17)):
            m.oval(NIGHT,at(x,t,s,.14),(1.54,1.27,.41),-.19,n=7,sides=3)
            m.oval(COPPER,at(x,t,s,.47),(.92,.77,.39),.104,n=7,sides=3)
        etch(SEA,[(20,.7),(28,.65),(39,.612),(54,.611),(64,.564)],.55,s,.126)
        etch(AZURE,[(52,.576),(61,.559),(72,.415)],.379,s,.21)
        rib(m,MOON,[(49,-6.8,2.38),(54.6,-7.51,2.63),
                    (56.,-9.43,2.21),(56.4,-11.63,1.71)],.46,s,.04)
        etch(NIGHT,[(57,.126),(62,.172),(69,.212)],.99,s,-.15)
        if s>0:
            etch(BLUE,[(23,.442),(25,.583),(28,.549),(32,.681)],.447,s,.181)
            etch(SKY,[(56,.488),(59,.389),(62,.433),(66,.267)],.524,s,.116)
        else:
            firestar(m,at,53,.42,3.8,s,TIDE,SKY)
    for p,q in zip(barb[:-1],barb[1:]):
        across=np.array((1.,1.,-1.))
        m.quad(SEA,p,q,q*across,p*across)
    m.layer=3
    m.lathe([COPPER,GILT,NIGHT,COPPER],[(3.55,3.1),(5.56,6.,4.83),(7.5,6.69,5.),
        (12.52,6.72,4.14),(16.21,5.8,2.71)],n=10)
    # Two anchor flukes with a true transverse opening, not a painted line.
    for s in (-1,1):
        path=[(6.12,1.,0),(8.03,7.95*s,0),(6.72,11.21*s,-.48*s),
              (2.67,15.12*s,-1.61*s),(-1.4,14.73*s,-1.72*s),(-4.1,11.3*s,-.2*s)]
        m.tube(COPPER,path,[3.2,3.01,2.65,2.36,1.65,.25],
               [4.23,3.57,2.74,2.42,1.84,.2],n=8)
        m.tube(GILT,[(x+dx,y+dy*s,z) for (x,y,z),dx,dy in zip(path,
               [2,2.6,2.09,.84,-1,-.28],[2,1.2,1,1.93,1.04,.0])],
               [1.71,1.31,1.1,.94,.79,.19],n=6)
        m.tube(SEA,[(13,1.1*s,0),(9,9.2*s,.4*s),(3.1,14.56*s,-1.3*s)],
               [4,2.27,.93],[3.84,3.26,1.77],n=7)
        for side in (-1,1):
            # Two peened pins secure the return of the anchor to
            # the hand guard. In profile the holes remain open.
            rise=-1.52*s*side
            rib(m,NIGHT,[(10.,4.7*s,3.31),(9.05,7.56*s,3.67),
                (6.59,11.06*s,3.04+.48*rise),(3.1,14.61*s,2.46+rise),
                (-.56,14.78*s,1.85+rise)],.93,side,-.11)
            rib(m,COPPER,[(11.3,4.2*s,3.28),(9.91,8.35*s,3.63),
                (7.5,11.66*s,2.76+.45*rise),(4.6,14.71*s,2.52+rise)],.63,side,.247)
            m.oval(GILT,(7.47,9.52*s,side*(3.28+.32*rise)),(1.43,1.31,.82),.19,n=7,sides=4)
            m.oval(SEA,(7.47,9.52*s,side*(3.91+.32*rise)),(.91,.82,.39),.18,n=7,sides=4)
            m.oval(SKY,(7.6,9.33*s,side*(4.17+.32*rise)),(.41,.44,.28),.25,n=5,sides=3)
        bezel(m,(10.73,0),10.18,7.71,3.2,5.34,SEA,GILT,side=s)
        bezel(m,(10.02,0),6.12,4.32,4.91,6.36,BLUE,MOON,side=s)
        m.oval(SKY,(9.91,.1,s*7.39),(1.43,.59,.36),.24,n=8,sides=4)


def swords(bone=0):
    models=[]
    for forge_steel in (starcut,glassreed,stormkeel):
        sword=Model()
        sword.bone=bone
        forge_steel(sword)
        models.append(sword)
    return models


if __name__=='__main__':
    store(Path(__file__).resolve().parents[1]/'art'/'steel.folio',swords(),threads=True)
