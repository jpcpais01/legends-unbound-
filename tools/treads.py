"""Dry land contact sounds. An old plank gives under the heel,
two soft rustles bookend a step onto compressed grass.
"""
import numpy as np
from music import time, env, noise, TAU
from resonance import start_bank
from eastwind import close


def feet():
    r=start_bank(412106)
    t=time(.344)
    for k in range(4):
        # A low board resonance with a shorter bridge tap and the
        # pressure travelling down the board a few centimetres.
        hz=r.uniform(74.,94.)
        wave=TAU*t*hz
        x=np.zeros(len(t))
        for j,(f,tone,decay) in enumerate([(1.,.79,.069),(1.71,.56,.054),
                (2.31,.62,.042),(4.1,.33,.041),(6.3,.14,.026)]):
            y=wave*f+r.random()
            x+=tone*np.sin(y)*env(t,.001+.001*j,.0029,decay)
            x+=.24*tone*np.sin(y*.97)*env(t,.048,.0053,decay*.79)
        x+=noise(t,219,873)*env(t,.002,.0017,.015)*.85
        x+=noise(t,1689,3921)*env(t,.004,.003,.029)*.24
        x+=noise(t,117,675)*env(t,.036,.008,.031)*.29
        close("board%d"%k,x,-26.4,.15)

        x=noise(t,91,407)*env(t,.0,.004,.036)
        x+=noise(t,381,817)*env(t,.017,.007,.052)*.59
        x+=noise(t,819,3822)*env(t,.0,.012,.049)*.36
        x+=noise(t,679,2034)*env(t,.073,.023,.042)*.21
        dry=noise(t,1814,6095)
        for j in range(21):
            x+=dry*env(t,r.uniform(.008,.123),.0014,r.uniform(.003,.012))*r.uniform(.031,.096)
        close("moss%d"%k,x,-26.6,.088)


if __name__=="__main__":
    feet()
