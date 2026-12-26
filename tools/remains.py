"""Close Foley for the instant each guardian hits the flags.

A material tail after the weapon and body. These are one-shot spatial
voices. Nothing needs to be filtered or resampled on the game thread.
"""
import numpy as np
from music import time, env, noise, phase, TAU
from resonance import start_bank
from eastwind import close

KEYS=("shards","cinders","sprout","fritillary","vent","pinion","knell","wings","shaft")


def make(index):
    rng=start_bank(11241+713*index)
    length=[.74,.81,1.43,1.37,1.31,1.53,2.1,.68,.92][index]
    t=time(length)
    granules=noise(t,463,4620)
    bass=noise(t,68,237)

    def pluck(begin,f,decay,modes):
        x=np.zeros(len(t))
        for ratio,amp in modes:
            advance=begin+rng.uniform(.0002,.004)
            mood=f*ratio
            w=np.sin(TAU*mood*t)+.18*np.sin(TAU*(mood+2.35)*t)
            silk=env(t,advance,.0021,decay/(1.+ratio*.071))
            x+=w*silk*amp
        return x

    def land(begin,f,grain):
        p=phase(f*(1.+1.2*np.exp(-np.maximum(t-begin,0.)*71.)))
        x=(bass*.53+np.sin(p))*env(t,begin,.005,.066)
        x+=noise(t,219,938)*env(t,begin+.002,.0017,.027)*grain
        x+=granules*env(t,begin+.026,.0019,.034)*grain*.22
        return x

    def sheds(rate,last,c):
        x=np.zeros(len(t))
        for j in range(rate):
            begin=rng.uniform(.003,last)
            x+=granules*env(t,begin,.00097,rng.uniform(.004,.016))*rng.uniform(.23,.94)
        return x*c

    def air(start,rate):
        pulse=phase(rate*(.81+.47*np.exp(-np.maximum(t-start,.0)*6.7)))
        x=noise(t,142,763)*.82+granules*.28
        return x*env(t,start,.062,.28)*(.12+(.5+.5*np.cos(pulse))**2)

    glass=((1.,.51),(1.54,.21),(2.47,.091),(2.931,.059))
    iron=((1.,.63),(1.093,.27),(1.546,.46),(2.347,.21),(3.39,.13),
          (5.715,.15),(7.13,.14),(8.716,.072),(10.16,.031))
    if index==0:
        # Crystal points strike in a cluster and skip on the stone.
        x=land(.0,108.,.45)*.57+sheds(13,.217,.14)
        for k in range(10):
            f=rng.uniform(1305,2667)
            s=.017+k*k*.00535
            x+=pluck(s,f,rng.uniform(.047,.145),glass)*.862
    elif index==1:
        x=land(.0,147.,.19)*.61+sheds(31,.44,.17)
        x+=noise(t,304,1621)*env(t,.033,.081,.23)*.45
        x+=noise(t,2200,7145)*env(t,.032,.217,.111)*.22
        x+=np.sin(phase(51.+176.*np.exp(-t*10.)))*env(t,.031,.023,.103)*.74
    elif index==2:
        # An audible bend, then pressure leaving the new shoots.
        x=land(.0,63.,.43)*.64+sheds(40,.377,.106)
        for n in range(7):
            x+=pluck(.021*n,193+31*n,.039,iron)*(.44-.03*n)
        x+=granules*env(t,.25,.07,.17)*.058
        for n in range(3):
            s=.206+n*.147+rng.uniform(.02,.067)
            x+=pluck(s,1184+586*n,.237,glass)*.612
    elif index in (3,7):
        x=air(.0,14.1 if index==3 else 29.66)*.5+sheds(21,.443,.078)
        x+=air(.113,13.43)*.21
        for n in range(4):
            s=.07+.072*n+rng.uniform(.0,.025)
            x+=pluck(s,1870+336*n,.183-.013*n,glass)*.27
        f=(792. if index==3 else 1323.)+t*774.+np.sin(5.42*t)*427.+19.*np.cos(t*167.)
        x+=np.sin(phase(f))*env(t,.012,.073,.21)*.177
    elif index in (4,8):
        f=139. if index==4 else 318.
        x=land(.0,63. if index==4 else 124.,.61)*.71
        for s,weight,power in [(0.,1.,1.),(.062,.764,.57),(.198,.52,1.3),(.32,.33,.89)]:
            x+=pluck(s,f*power,.193,iron)*weight*1.32
            x+=granules*env(t,s,.002,.013)*weight*.63
        if index==4:
            jet=noise(t,1818,4513)+noise(t,271,1207)
            x+=jet*(env(t,.146,.11,.29)+.6*env(t,.289,.027,.29))*.31
        else:
            x+=sheds(14,.217,.157)
            x+=pluck(.116,2016.,.079,glass)*.41
    elif index==5:
        x=air(.0,6.37)+air(.06,3.54)*.6+land(.02,61.,.17)*.63
        x+=noise(t,3844,7603)*env(t,.039,.127,.21)*.15
        h=phase(1603.+296.*np.sin(np.minimum(5.,10.*t)))
        x+=np.sin(h)*env(t,.144,.073,.22)*.119
        x+=sheds(43,.369,.09)
    else:
        x=land(.0,48.,.96)+.67*land(.061,61.,.39)+sheds(27,.21,.23)
        x+=pluck(.0,137.,.331,iron)
        x+=pluck(.021,358.,.215,iron)*.58
        x+=pluck(.213,73.43,.767,((1.,1.),(2.,.74),(2.39,.15),(3.,.29),(4.1,.148)))
        x+=noise(t,37,249)*env(t,.195,.211,.416)*.46
    close(KEYS[index],x,-24.4 if index in (4,6) else -25.8,.47)


if __name__=="__main__":
    for i in range(len(KEYS)):
        make(i)
