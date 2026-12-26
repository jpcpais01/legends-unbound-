"""One-shot acoustics for the three blessings at 32 kHz mono."""
import numpy as np

from eastwind import close
from music import time, env, noise, phase, TAU
from resonance import start_bank


def scorch():
    rng=start_bank(6167)
    t=time(1.02)
    # A thin hot edge above the doppler-shifted movement of the air.
    edge=np.sin(phase(1573-1027*t+74*np.sin(19*t)))*env(t,.0,.035,.126)*.12
    jet=env(t,.02,.027,.154)*(noise(t,281,915)*.67+noise(t,2200,5537)*.127)
    jet+=np.sin(phase(213-132*np.minimum(1,t*3)))*env(t,.0,.05,.118)*.312
    for _ in range(26):
        glint=rng.uniform(.058,.54)
        jet+=noise(t,3998,7419)*env(t,glint,.0017,.008)*rng.uniform(.06,.19)
    close("scorch",edge+jet,-27.1)


def migrate():
    rng=start_bank(7963)
    t=time(1.17)
    lift=(noise(t,1043,4363)*.51+noise(t,332,1364)*.7)*env(t,.0,.055,.137)
    lift*=.62+.37*np.sin(t*35.)
    # Reed-like call, with a bright catch and a short answering trill.
    for f,span,s in [(1648.,564.,.04),(2375.,-431.,.177),(2143.,391.,.213)]:
        flutter=np.sin(141.*t)*18.+np.cos(t*78.)*41.
        w=phase(f+span*np.sin((t-s)*13.)+flutter)
        wave=np.sin(w)+.235*np.sin(w*2.013)
        lift+=wave*env(t,s,.012,.04)*.35
    for j in range(5):
        h=rng.uniform(1334.,4174.)
        lift+=env(t,.15*j,.0019,.118)*np.sin(t*h*TAU)*.129
    close("migrate",lift,-30.,.55)


def dew():
    start_bank(7919)
    t=time(.725)
    coin=np.sin(phase(466.+294*np.minimum(t*4.,1.)+6*np.sin(127*t)))*env(t,.0,.008,.075)
    for f,gain in [(1759.,.22),(2638.,.14),(3495.,.077)]:
        coin+=gain*env(t,.024,.002,.147)*np.sin(t*TAU*f)
    close("dew",coin+noise(t,404,802)*env(t,.0,.04,.039)*.43,-29.4,.51)


def fall():
    rng=start_bank(1789)
    t=time(.64)
    h=np.minimum(t/.33,1.)
    whine=np.sin(phase(2135.-1820.*h+12.*np.sin(t*53.)))
    air=noise(t,490.,1174.)*.73+noise(t,2337.,6910.)*.29
    close("infall",(whine*.34+air)*np.sin(np.pi*h**1.49)**1.25,-28.3)
    t=time(1.23)
    bass=np.sin(phase(64.+204.*np.exp(-t*48.)))*env(t,.0,.004,.167)
    flint=env(t,.0,.0013,.062)*noise(t,325.,1563.)
    flint+=noise(t,3711.,6678.)*env(t,.0,.017,.081)*.39
    for _ in range(19):
        at=rng.uniform(.017,.385)
        flint+=env(t,at,.002,rng.uniform(.02,.07))*np.sin(t*TAU*rng.uniform(1337.,4815.))*.114
    x=bass+.69*flint+noise(t,118.,287.)*env(t,.017,.031,.173)*.63
    close("starstone",x,-23.4,.52)


if __name__=="__main__":
    scorch()
    migrate()
    dew()
    fall()
