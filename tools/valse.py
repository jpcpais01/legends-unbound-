"""Kitchen Waltz, for Orso. An original three-part tune for the first dance.

One full orbit on the floor takes four bars. Let the last eight repeat
as the letter asks, with the answer moving from the reed to the strings.
"""
from functools import lru_cache

import numpy as np

import music
from music import time, room, reflect, filt, step, hz, noise, stereo, ensemble, FS, TAU

BEAT=.5
BARS=24
FRAMES=round(BEAT*3*BARS*FS)

# F major. The pickup lifts the rising fourth of the Courier's theme out
# of the minor, leaving the high sixth unresolved over the first tonic.
CHANGES=[
    (41,57,60,65,69),(40,55,60,64,70),(38,53,57,62,69),(36,52,55,60,67),
    (34,53,58,62,69),(33,53,57,60,65),(31,53,55,58,62),(36,52,55,58,64),
    (38,53,57,62,65),(45,52,55,61,64),(34,53,58,62,65),(41,53,57,60,65),
    (43,55,58,62,69),(36,52,55,58,62),(41,53,57,60,65),(36,52,55,58,64)
]
# Eighth notes within a measure, with an occasional delayed entrance.
TUNE=[
    [(0,69,2.7),(3,72,1),(4,74,1.9)],
    [(0,76,3.8),(4,72,1),(5,67,1)],
    [(0,69,1.35),(1.5,65,1.35),(3,69,1.15),(4,74,2.7)],
    [(1,72,1.8),(3,67,1),(4,64,2)],
    [(0,65,1.9),(2,67,.83),(3,69,1),(4,70,2)],
    [(0,72,2.86),(3,69,.9),(4,65,1.9)],
    [(0,62,1.8),(2,67,1.85),(4,65,2.1)],
    [(0,64,2.45),(3,60,.85),(4,64,.85),(5,67,.9)],
    [(0,69,1.25),(1.5,74,1.4),(3,76,.88),(4,77,2)],
    [(0,76,2.1),(2,73,3.5)],
    [(0,74,1.95),(2,70,.85),(3,65,.93),(4,62,1.86)],
    [(0,60,1.2),(1.5,65,1.4),(3,69,2.5)],
    [(0,67,1.86),(2,69,.9),(3,70,.96),(4,74,2.86)],
    [(1,72,1.83),(3,67,.9),(4,64,1.95)],
    [(0,65,4.76),(5,69,.7)],
    [(0,67,2.5),(3,64,.91),(4,60,1.9)]
]
FINAL=[
    [(0,69,.86),(1,72,.72),(2,74,1.67),(4,77,2.42)],
    [(1,76,1.4),(2.5,73,3.25)],
    [(0,74,1.8),(2,77,1.6),(4,81,2.3)],
    [(1,79,.87),(2,77,1.25),(3.5,72,1.44),(5,69,.9)],
    [(0,70,1.86),(2,67,.88),(3,69,.87),(4,74,2.82)],
    [(1,72,1.68),(3,67,1.06),(4,64,1.86)],
    [(0,65,5.4)],[(2,60,1.68),(4,64,.95),(5,67,.86)]
]


@lru_cache(maxsize=112)
def pluck(note,touch):
    return music.tine(note,touch,1.97 if touch!='bell' else 2.98)


def reed(note,hold,into):
    # Breathing through a small free reed. A brief draw of air precedes
    # each attack. Let the tongue release before the bellows change direction.
    t=time(hold+.153)
    f=hz(note)
    contrast=step((t-.05)/.21)
    air=noise(t,51,170)
    speed=music.rng.uniform(4.49,5.21)
    pressure=.96+.07*np.sin(TAU*(speed*.24*t+.23))+.04*air
    slope=1.+.00393*contrast*np.sin(TAU*(speed*t+.31*t*t))+.00051*air
    u=music.phase(slope*f*(1.+into*.013*np.exp(-t*45)))
    x=np.zeros_like(t)
    for k,g in enumerate([1.,.317,.33,.173,.162,.083,.061,.041,.016],1):
        depart=np.exp(-k*t*1.36)
        spread=(.44+.0022*f)*TAU*t
        x+=g*(.77*np.sin(k*u)+.23*np.sin(k*(u+spread)))*(.83+.25*depart)
    voice=step(t/.042)*(.84+.19*contrast)*step((hold+.148-t)/.185)
    x=x*voice*pressure+.031*noise(t,1000,4700)*(voice+2.*step(t/.017)*np.exp(-t*48))
    x+=.19*noise(t,265,2800)*np.exp(-t*113)
    return x*step(t/.008)*step((hold+.153-t)/.03)


def valse():
    music.rng=np.random.default_rng(535)
    ensemble.cache_clear()
    pluck.cache_clear()
    human=np.random.default_rng(2219)
    dry=np.zeros((FRAMES,2),'f')
    wet=np.zeros_like(dry)
    def put(at,source,pan,gain,send=.27):
        p=round(at*BEAT*FS)%FRAMES
        if source.ndim==1:source=stereo(source,pan)
        part=(source*gain).astype('f')
        for to,level in ((dry,1.),(wet,send)):
            n=min(len(part),FRAMES-p)
            to[p:p+n]+=part[:n]*level
            if len(part)>n:to[:len(part)-n]+=part[n:]*level
    def bowed(at,note,length,pan,level,attack=.13,fall=.24,tone='bow'):
        duration=BEAT*length
        t=time(duration+fall)
        bed=ensemble(note,tone)
        i=int(human.uniform(0.,len(bed)))
        left=np.roll(bed,i)[:len(t)]
        right=.42*left+.89*np.roll(bed,i+19041)[:len(t)]
        amp=step(t/attack)*step((duration+fall-t)/(fall+.06))
        x=np.stack((left*np.sqrt(1.-pan),right*np.sqrt(1.+pan)),axis=1)
        put(at,x*amp[:,None],0.,level,.4)
    previous=67
    for bar,mel in enumerate(TUNE+FINAL):
        at=bar*3
        bass,*tones=CHANGES[bar if bar<16 else bar-8]
        if bar==23:bass,tones=41,[53,57,60,65]
        end=bar in (7,15,22,23)
        extra=bar>=16
        shape=(.88+.12*np.sin(bar*1.69))*(1.12 if extra else 1.)
        put(at,pluck(bass,'harp'),-.13,.69*shape)
        if bar%2==1 and not end:
            next_bar=bar+1 if bar<16 else bar-7
            put(at+2.436,pluck(CHANGES[next_bar][0]+12,'harp'),-.24,.184*shape)
        bowed(at-.034,bass,2.4,-.17,.102*shape,.17,.24,'wood')
        if not end:
            # A quiet pulse on the offbeats, never a click track.
            for k,offset in enumerate([.974+.01*np.sin(bar),2.006+.017*np.cos(bar)]):
                for i,note in enumerate(tones[:3] if k==0 else tones[1:]):
                    put(at+offset+i*.014,pluck(note,'felt'),.39-i*.16,(.166-.037*k)*shape)
        if bar%2==0:
            put(at+.018,pluck(tones[3]+12,'bell'),.43,.05,.79)
        for k,note in enumerate(tones[:3]):
            if bar<4 and k==1:continue
            bowed(at+.11*k-.27,note,2.88,-.43+.37*k,.047*shape,.38,.48)
        if extra or 4<=bar<8:
            high=tones[-1]+12
            for i,note in enumerate([tones[2],tones[3],high-5 if (high-5)%12 in (0,2,4,5,7,9,10) else high,high,tones[3]]):
                put(at+.47+i*.5,pluck(note,'harp'),-.5+.13*i,.092,.52)
        for j,(u,pitch,length) in enumerate(mel):
            t=at+u*.5+human.uniform(-.015,.021)
            lift=1. if u in [0,4] else .79
            note=pitch-12 if extra else pitch
            x=reed(note,length*.5*BEAT,1. if previous>note else -1.)
            previous=note
            put(t-.056,x,.12,.207*lift if not extra else .127*lift,.58)
            put(t,pluck(pitch,'felt'),-.31,.21*lift,.38)
            if extra or 8<=bar<13:
                bowed(t-.069,pitch,length*.5,-.06,.153*lift if extra else .07,.091,.206)
            if (j==0 and bar in [1,5,9,13,16,19,22]) or (extra and pitch>=77):
                put(t+.019,pluck(pitch+12,'bell'),.29,.072*lift,.64)
    score=dry+reflect(wet,room(2.77,928),True)
    # Filter a circular extension to preserve continuity at the loop.
    pad=FS//2
    score=filt(np.concatenate((score[-pad:],score,score[:pad])),44.,12300.)[pad:-pad]
    music.write('valse',score,-19.7,3.8)


if __name__=='__main__':valse()
