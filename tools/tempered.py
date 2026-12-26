"""Layer the original Sound foley into the Spire's short PCM effects.

tempered.npz stores isolated dry, mono strikes and gusts at 48 kHz.
The source stays outside the resource pack. Each accent lines up with
a measured event in the recording rather than its leading silence.
"""
from functools import lru_cache
from pathlib import Path
import numpy as np
from scipy import signal
from music import step

# Peak of air pressure on a pass, leading edge on a collision.
PIN = dict(whistle=.240, deep=.211, chop=.111, rip=.220,
           iron=.098, chip=.040, split=.057, tempered=.067, branch=.273, wood=.233)


@lru_cache(maxsize=1)
def collection():
    with np.load(Path(__file__).with_suffix('.npz')) as file:
        return {key: file[key].astype('f')/32768. for key in PIN}


def texture(t,key,where,speed=1.,low=70.,high=12900.,tail=1.):
    raw=collection()[key]
    # Band-limit on the source side before resampling or reversing.
    hi=min(high,19400./max(1.,abs(speed)))
    band=signal.butter(2,[low,hi],fs=48000,btype='bandpass',output='sos')
    clean=signal.sosfilt(band,raw)
    index=48000.*(PIN[key]+(t-where)*speed)
    y=np.interp(index,np.arange(len(clean)),clean,left=0.,right=0.)
    fade=step(t/.004)*step((t[-1]-t)/.036)
    if tail<1.:fade*=step((where+tail-t)/(.42*tail))
    return y*fade


def add(x,y,gain):
    # Mix by energy, then let the shared room and dynamics stage set
    # the final voice level. Quiet source recordings retain their detail.
    ratio=np.sqrt(np.vdot(x,x)/max(1.e-10,np.vdot(y,y)))
    return x+y*gain*ratio


def gust(t,x,key):
    if key=='first_cut':
        # The edge of the leading cut hisses before the arc peaks.
        x=add(x,texture(t,'whistle',.063,1.31,110.,6492.,.144),.78)
        x=add(x,texture(t,'deep',.046,1.17,93.,763.),.38)
    elif key=='cross_cut':
        # The reversal catches the full face of the steel in the wind.
        x=add(x,texture(t,'deep',.046,-1.15,107.,5568.,.139),1.87)
        x=add(x,texture(t,'whistle',.072,-1.23,990.,6700.,.074),.29)
    elif key=='last_cut':
        x=add(x,texture(t,'deep',.085,.84,91.,4662.),1.56)
        x=add(x,texture(t,'rip',.098,.84,140.,2150.),.29)
    elif key=='reversal':
        x=add(x,texture(t,'whistle',.102,.96,119.,9913.),1.38)
    elif key in ('needle','riposte'):
        x=add(x,texture(t,'whistle',.061,1.62,1258.,11845.),.87)
    elif key in ('curl','unwind'):
        x=add(x,texture(t,'deep',.067,1.54 if key=='curl' else -1.31,407.,7417.),.88)
    elif key in ('cleave','hew'):
        x=add(x,texture(t,'deep',.073,-1.11 if key=='hew' else .763,130.,3143.),1.17)
    elif key in ('plunge','stormturn'):
        x=add(x,texture(t,'whistle',.088,.81,172.,6701.),.46)
        x=add(x,texture(t,'deep',.084,.8,68.,2015.),1.36)
    return x


def strike(t,x,key):
    if key=='leather':
        x=add(x,texture(t,'rip',.006,.927,85.,5716.,.24),1.48)
        x=add(x,texture(t,'chop',.009,1.18,102.,2373.,.13),.44)
    elif key=='timber':
        x=add(x,texture(t,'branch',.001,.83,107.,7013.,.259),1.31)
        x=add(x,texture(t,'wood',.007,.68,72.,3808.,.223),.76)
    elif key=='carapace':
        x=add(x,texture(t,'split',.011,.777,126.,7523.),1.19)
        x=add(x,texture(t,'chip',.033,.94,98.,8124.),.48)
    elif key=='steel':
        x=add(x,texture(t,'iron',.001,.763,106.,6332.,.253),1.21)
        x=add(x,texture(t,'tempered',.008,.74,105.,2368.,.183),.52)
    elif key=='rend':
        x=add(x,texture(t,'rip',.016,.71,62.,5134.,.20),1.08)
        x=add(x,texture(t,'chip',.067,.82,731.,8517.),.29)
    elif key=='buckler':
        x=add(x,texture(t,'split',.01,.92,135.,9170.),.76)
        x=add(x,texture(t,'chip',.083,.98,202.,8197.),.54)
    elif key=='shatter':
        x=add(x,texture(t,'tempered',.005,.805,100.,9017.),.93)
        x=add(x,texture(t,'chip',.115,.79,110.,7213.),.53)
    elif key=='parry':
        x=add(x,texture(t,'iron',.002,1.178,196.,9112.),1.39)
    elif key=='spark':
        x=add(x,texture(t,'chop',.009,1.326,271.,6712.),.751)
    return x
