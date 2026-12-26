"""Spatial sounds for an encounter with the Order's outriders."""
import numpy as np
from music import time, env, noise, phase, step, TAU
from resonance import start_bank
from eastwind import close


def buckler():
    r=start_bank(2913)
    t=time(.745)
    # First the cup rings, then the mounting gives, showering glass
    # onto the court at the end of the short ballistic flight.
    y=noise(t,117,1297)*env(t,.0,.0013,.036)
    y+=noise(t,2815,6873)*env(t,.0,.001,.012)*.59
    y+=np.sin(phase(93.+178.*np.exp(-134*t)))*env(t,.0,.001,.064)*1.27
    for freq,width,amp in [(327.,.07,.51),(463.,.081,.48),(682.,.18,.37),
                           (783.,.16,.22),(1502.,.09,.17),(2294.,.056,.08)]:
        n=freq*t+.054*(1.-np.exp(-254.*t))
        y+=amp*np.sin(n*TAU)*env(t,.001,.0016,width)
    ring=noise(t,874,8465)
    for count,lo,hi in [(20,.014,.134),(24,.264,.51)]:
        for i in range(count):
            at=r.uniform(lo,hi)
            f=r.uniform(1032.,4272.)
            tone=.71*np.sin(TAU*f*t)+.47*np.sin(TAU*f*1.614*t)
            tone+=ring*.91*env(t,at,.0008,.009)
            y+=tone*env(t,at,.0006,r.uniform(.004,.029))*.31*(1.-at)
    close("buckler",y,-22.3,.24)


if __name__=="__main__":
    buckler()
