"""Canticle of Glass / The Sun Regent. Run from the project root.

Two original scores in D, both built around the same 6/8 cantus. The
cathedral answers the line on glass and strings. In the royal court a
quicker brass choir carries it against a different bass and drum pattern.
All mixing, choral resynthesis and hall reflections happen offline.
"""
from functools import lru_cache
import subprocess as sp

import numpy as np
from scipy import signal
from soundtrack import R, decode, encode, fade, filt, peak, rms

TAU = np.pi*2
rng = np.random.default_rng(3745)


def pitch(note):
    return 440*2**((note-69)/12)


def clock(seconds):
    return np.arange(round(seconds*R))/R


def add(out, wave, start, level=1., pan=0.):
    """Put even pickups and decays across the end of the bar cycle."""
    if out.ndim == 2 and wave.ndim == 1:
        wave = wave[:, None]*np.sqrt([1-pan, 1+pan])
    pos = round(start*R) % len(out)
    n = min(len(wave), len(out)-pos)
    out[pos:pos+n] += wave[:n]*level
    if n < len(wave):
        out[:len(wave)-n] += wave[n:]*level


def hall(dry, mix, decay=2.45):
    # Early returns from the nave, then a soft stereo field. Circular
    # convolution keeps even the longest tails continuous across playback.
    out = dry.copy()
    t = clock(4.)
    for ear in range(2):
        impulse = filt(rng.normal(size=len(t)), [130, 5800], 'bandpass')
        impulse *= np.exp(-t*decay)*np.clip((t-.05)*18, 0., 1.)
        impulse *= .89/np.linalg.norm(impulse)
        for delay, gain in [(.029,.24), (.048,.17), (.079,.13), (.129,.09)]:
            impulse[round(R*delay*(1+.07*ear))] += gain
        source = dry[:,ear]*.83+dry[:,1-ear]*.17
        reflections = signal.fftconvolve(source, impulse)
        out[:,ear] += mix*reflections[:len(out)]
        out[:len(impulse)-1,ear] += mix*reflections[len(out):]
    return out


def master(name, mix):
    # Match the existing orchestra's loudness without narrowing dynamic range.
    result = sp.run(['ffmpeg','-loglevel','info','-f','f32le','-ar',str(R),'-ac','2',
                     '-i','-','-af','ebur128','-f','null','-'],
                    input=mix.astype('<f4').tobytes(),stderr=sp.PIPE,check=True)
    level = float(result.stderr.decode().rsplit('I:',1)[1].split()[0])
    mix *= 10**((-18.9-level)/20)
    mix = .93*np.tanh(mix/.93)
    print(f'{name} {len(mix)/R:.2f}s, peak {peak(mix):.3f}, rms {rms(mix):.3f}',flush=True)
    encode(name, mix, loop=True)


# Extract the sustained D from our own opening choir. A comb separates
# the unison and its moving overtones from the rest of the triad.
def unison():
    voice = decode('choir')[round(.52*R):round(7.7*R)]
    freq = np.fft.rfftfreq(len(voice), 1/R)
    n = np.clip(np.round(freq/pitch(62)), 1, 21)
    mask = np.exp(-.5*((freq-n*pitch(62))/(5+3.1*n))**2)
    result = np.fft.irfft(mask*np.fft.rfft(voice), n=len(voice))
    return result/rms(result)


choir = unison()


def chant(note, t):
    function = t*pitch(note)/pitch(62)
    offset = rng.uniform(.14, max(.15, len(choir)/R-.14-function[-1]))
    # Preserve the natural slow drift and breaths inside each phrase.
    return np.interp((offset+function)*R, np.arange(len(choir)), choir)


def pipe(note, t):
    f = pitch(note)
    p = TAU*f*t
    # Twin ranks of stopped pipes, with a little wind at the toe.
    drift = .16*np.sin(7.8*t)+.18*np.sin(t*2.35)
    return (np.sin(p)+.34*np.sin(2.002*p+drift)+.24*np.sin(3*p)
            +.11*np.sin(4*p)+.045*np.sin(8*p+drift))


def cantus(note, t, brass=False):
    f = pitch(note)
    phase = TAU*f*t-.77*(1-np.exp(-43*t))+.23*np.sin(31*t)*np.minimum(1,t*3.)
    if brass:
        line = np.zeros(len(t))
        for j in range(1, min(15, int(12800/f))):
            volume = np.exp(-((f*j-580)/610)**2)+.18
            line += np.sin(phase*j)*volume*(.68+.46*np.exp(-4.4*t*j))/j**.52
        return line
    # A cor anglais stop and the softer breath of a second pipe.
    reed = sum(np.sin(j*phase)*c for j,c in enumerate([0,1,.33,.41,.13,.12,.064,.03]))
    breath = filt(rng.normal(size=len(t)), [920,4100], 'bandpass')
    return reed+.082*breath+.28*np.sin(phase*1.003)


@lru_cache(maxsize=160)
def strings(note, length):
    t = clock(length)
    f = pitch(note)
    x = np.zeros(len(t))
    # Three independently bowed desks around the written pitch.
    for detune, speed in [(-.004,27.),(.0011,30.),(.0044,32.)]:
        phase = TAU*f*t*(1+detune)+rng.uniform(0,TAU)+.22*np.sin(t*speed+rng.uniform(0,TAU))
        phase += .3*np.sin(t*TAU*.74)
        for j in range(1, min(13, int(12000/f))):
            x += np.sin(phase*j)*j**-1.09
    return x/2.1


def glass(note,t):
    # Struck, slightly inharmonic glass. The higher modes die off first.
    phase = TAU*pitch(note)*t
    return sum(amp*np.sin(phase*ratio)*np.exp(-damp*t)
               for ratio,amp,damp in [(1,.8,1.52),(1.003,.39,1.79),(2.01,.22,2.1),
                                      (2.76,.11,4.2),(4.13,.061,6.8),(5.43,.026,8.9)])


def harp(note,t):
    phase = TAU*pitch(note)*t
    tone = sum(np.sin(phase*j*(1+.000064*j*j))*j**(-1.36)*np.exp(-t*(1.55+.81*j))
               for j in range(1,8))
    return tone+.11*rng.normal(size=len(t))*np.exp(-115*t)


def drum(note, t):
    phase = TAU*pitch(note)*(t+.017*(1-np.exp(-64*t)))
    skin = np.sin(phase)+.54*np.sin(phase*1.52)+.28*np.sin(phase*2.08)
    stick = filt(rng.normal(size=len(t)), 3100, 'lowpass')
    return skin*np.exp(-5.6*t)+stick*np.exp(-41*t)*1.45


def voice(out, note, start, length, part, gain, pan):
    t = clock(length)
    if part=='strings':
        wave = strings(note,length)
        attack,release=.27,.42
    elif part=='choir':
        wave = chant(note,t)
        attack,release=.41,.53
    elif part=='organ':
        wave = pipe(note,t)
        attack,release=.11,.24
    elif part in ['reed','brass']:
        wave = cantus(note,t,part=='brass')
        attack,release=(.04,.15) if part=='brass' else (.075,.14)
    elif part=='harp':
        wave = harp(note,t)
        attack,release=.003,.21
    elif part=='glass':
        wave = glass(note,t)
        attack,release=.005,.38
    elif part=='spiccato':
        wave = strings(note,length)*np.exp(-t*8.4)
        attack,release=.026,.12
    else:
        assert part=='drum'
        wave = drum(note,t)
        attack,release=.003,.25
    wave = fade(wave,min(length*.27,attack),min(length*.36,release))
    add(out,wave,start,gain,pan)


# Voices are given from the foundation pedal upwards.
CHORDS = {
    'd': (38,45,53,57,64),   # D minor add 9
    'B': (34,41,53,57,62),   # B-flat major 7
    'F': (41,48,53,57,64),
    'C': (36,43,52,55,62),
    'g': (31,43,50,58,65),
    'a': (33,45,52,60,64),
    'A': (33,45,52,61,64),
    's': (33,40,52,57,62),
    'G': (31,43,50,59,62),
    'D': (38,45,54,57,62),
    'f': (33,41,48,57,65),   # F/A
    'b': (38,46,53,58,65),   # B-flat/D
}
# The first four notes recall D–A–F–E from the title. Each pair is a MIDI
# pitch and a count of eighth notes. Zeroes leave breathing room.
CANTICLE = [
    [(74,3),(69,2),(65,1)],[(64,2),(65,1),(69,2),(70,1)],
    [(72,4),(69,1),(67,1)],[(62,2),(64,3),(0,1)],
    [(65,2),(67,1),(69,3)],[(74,3),(76,1),(77,2)],
    [(76,2),(74,1),(69,3)],[(73,4),(0,2)],
    [(74,3),(69,2),(65,1)],[(64,2),(65,1),(69,2),(70,1)],
    [(72,3),(76,2),(79,1)],[(77,4),(76,2)],
    [(74,3),(72,2),(70,1)],[(69,2),(65,1),(62,3)],
    [(64,3),(61,2),(57,1)],[(62,5),(0,1)],
    [(0,3),(69,1),(70,1),(72,1)],[(77,3),(76,2),(72,1)],
    [(71,2),(74,1),(79,3)],[(76,4),(0,2)],
    [(77,2),(79,1),(81,2),(77,1)],[(76,3),(74,2),(69,1)],
    [(70,3),(67,2),(65,1)],[(64,2),(69,4)],
    [(74,3),(69,2),(65,1)],[(64,2),(65,1),(69,2),(70,1)],
    [(72,4),(69,1),(67,1)],[(62,2),(64,3),(0,1)],
    [(67,3),(70,2),(74,1)],[(76,3),(73,2),(69,1)],
    [(74,5),(0,1)],[(0,3),(69,1),(72,1),(73,1)]
]


def aurelis():
    harmony = 'dBFCgdsA dBCFgfAd bFGCFdgA dBFCgADA'.replace(' ','')
    beat = .375
    out = np.zeros((round(R*len(harmony)*6*beat),2))
    assert len(harmony)==len(CANTICLE)
    for bar, chord in enumerate(harmony):
        ch = CHORDS[chord]
        start = bar*6*beat
        phrase = [1.,.79,.93,.87,1.,1.09,1.12,.91][bar%8]
        # The organ cedes the foreground to the choir on the second turn.
        voice(out,ch[0],start-.07,2.57,'organ',.198*phrase,-.07)
        for i,m in enumerate(ch[1:]):
            voice(out,m,start-.19,2.79,'strings',phrase*[.108,.112,.085,.064][i],
                  [.28,-.38,.49,-.59][i])
        if bar in range(7,24) or bar in [0,28,29,30]:
            for i,m in enumerate([ch[2]+12,ch[3]]):
                voice(out,m,start-.21,2.92,'choir',.082*phrase,[-.54,.5][i])
        pattern = [0,2,3,4,3,2] if bar%2==0 else [1,3,2,4,2,3]
        for j,index in enumerate(pattern):
            if 8<=bar<16 and j in [1,2,5]: continue
            at = start+j*beat+rng.uniform(-.011,.011)
            voice(out,ch[index]+12,at,2.1,'harp',(.178 if j in [0,3] else .103)*phrase,.29)
        assert sum(d for _,d in CANTICLE[bar])==6
        if bar in [7,15,23]:
            for j,m in enumerate([ch[1],ch[2],ch[3],ch[4],ch[1]+12,ch[4]+12]):
                voice(out,m,start+beat*(4+j*.30),1.9,'harp',.142+j*.021,-.51+.17*j)
        at = start
        for note, duration in CANTICLE[bar]:
            if note:
                level = .195 if duration>=2 else .163
                voice(out,note,at,duration*beat+.093,'reed',level,-.20)
                if 8<=bar<24:
                    voice(out,note-12,at-.07,duration*beat+.21,'strings',.116,.27)
                if duration>=3:
                    voice(out,note+12,at+.013,3.8,'glass',.12,.50)
                    voice(out,note+12,at+beat*1.5,2.8,'glass',.032,-.55)
            at += beat*duration
    master('aurelis',hall(out,.56))


def regent():
    # The same refrain in martial compound time. Low antiphonal replies
    # alternate with a brighter statement from the galleries.
    beat = .22
    harmony = 'dBgAdBsA dBCFgfAd bFGCFdgA'.replace(' ','')
    out = np.zeros((round(R*len(harmony)*6*beat),2))
    for bar, chord in enumerate(harmony):
        ch = CHORDS[chord]
        start = bar*6*beat
        voice(out,ch[0],start-.04,1.51,'organ',.256,0.)
        for i,m in enumerate(ch[1:]):
            voice(out,m,start-.11,1.64,'strings',.109 if i<2 else .08,(-1)**i*.46)
        if bar>=7:
            for i,m in enumerate([ch[2]+12,ch[3]]):
                voice(out,m,start-.15,1.82,'choir',.11,[-.64,.52][i])
        # Ostinato, accented 3+3, changing to 2+2+2 before the cadence.
        for j,index in enumerate([0,1,3,0,2,1] if bar%4!=3 else [1,2,1,3,1,4]):
            at = start+beat*j+rng.uniform(-.008,.008)
            accent = j%(2 if bar%4==3 else 3)==0
            voice(out,ch[index]+12,at,.41,'spiccato',.34 if accent else .187,-.36)
            if accent and (bar<16 or bar>=20 or j==0):
                voice(out,ch[0],at,1.05,'drum',.43 if j==0 else .267,.07)
            if bar%8 in [4,5,6,7] and j in [1,3,4,5]:
                roll = filt(rng.normal(size=len(clock(.163))), [300,7400], 'bandpass')
                add(out,fade(roll*np.exp(-clock(.163)*30),.002,.08),at,.11 if j==3 else .06,-.32)
            if bar%4==3:
                voice(out,50,at+.5*beat,.55,'drum',.12,.42)
        lead = start
        fanfare = [
            CANTICLE[0],CANTICLE[1],[(67,3),(70,1),(72,1),(74,1)],
            [(73,3),(0,3)],[(74,3),(81,2),(77,1)],[(76,2),(77,1),(81,3)],
            [(76,2),(74,1),(69,3)],[(73,4),(0,2)]
        ]
        phrase = CANTICLE[bar] if bar>=8 else fanfare[bar]
        for m,n in phrase:
            if m:
                voice(out,m-12,lead,beat*n+.089,'brass',.21 if n>=2 else .17,.14)
                if bar%8 in [1,4,5,6]:
                    voice(out,m,lead+.017,beat*n+.04,'brass',.105,-.23)
            lead += beat*n
        if bar%4==0:
            voice(out,ch[2]+24,start,2.88,'glass',.182,.51)
        if bar%8==0:
            t = clock(2.6)
            cymbal = filt(rng.normal(size=len(t)),[5400,11200],'bandpass')
            add(out,fade(cymbal*np.exp(-t*2.15),.009,.35),start,.17,-.37)
            add(out,fade(cymbal*np.exp(-t*3.1),.01,.22)[::-1],start-2.6,.105,.27)
    master('regent',hall(out,.46,3.04))


def cloister():
    # Long stone corridors, breath through tracery and a distant bell tower.
    t = clock(27.)
    air = decode('wind')
    n = round(.52*R)
    ramp = np.linspace(0,np.pi/2,n)
    air = np.r_[air[n:-n],air[:n]*np.sin(ramp)+air[-n:]*np.cos(ramp)]
    air = signal.resample(np.tile(air,3),len(t))
    stone = filt(air,[78,910],'bandpass')
    stone *= (.65+.18*np.sin(TAU*3*t/27)+.14*np.sin(TAU*5*t/27))
    draft = filt(rng.normal(size=len(t)),[1260,3500],'bandpass')
    draft *= .55+.22*np.cos(TAU*2*t/27)+.18*np.sin(TAU*5*t/27)
    result = stone*.041/rms(stone)+draft*.011/rms(draft)
    time = clock(7.)
    bell = sum(np.sin(TAU*pitch(50)*time*h)*v*np.exp(-time*(.71+.28*h))
               for h,v in [(.5,.28),(1,.81),(1.003,.39),(2,.72),(2.7,.24),(3,.22)])
    for delay,level in [(3.4,.046),(4.85,.029),(19.,.033)]:
        add(result,fade(bell,.11,.5),delay,level)
    encode('cloister',result,loop=True)

    # One spatial voice, positioned at the nearest unlit Mirror.
    # Uneven intervals let the harmonics play against different bars.
    wind = np.zeros(R*13)
    for at,note,level in [(0,81,.16),(.38,86,.078),(1.31,88,.045),(4.06,74,.11),
                          (6.2,81,.093),(6.67,86,.051),(9.5,76,.1),(10.7,81,.059)]:
        ripple = glass(note,clock(3.1))
        add(wind,fade(ripple,.053,.29),at,level)
    encode('prism',wind,loop=True)


def reflections():
    # Each activation reveals another part of the refrain and the final
    # one resolves its minor third up a semitone into the major mode.
    for i, sequence in enumerate([[74,81,77,76],[74,81,77,76,81,86],[74,81,77,76,81,86,90,93]]):
        out = np.zeros(R*4)
        for j,m in enumerate(sequence):
            t = clock(2.33)
            crystal = fade(glass(m,t),.003,.31)
            add(out,crystal,.124*j,.63-.02*j)
            add(out,crystal,.124*j+.271,.14)
        for m in [50,57,62+(12 if i==2 else 0)]:
            t = clock(3.7)
            add(out,fade(pipe(m,t)*np.exp(-1.3*t),.11,.75),.19,.18)
        out += .023*filt(rng.normal(size=len(out)),[3500,10400],'bandpass')*np.exp(-clock(4.)*12.)
        encode('mirror'+str(i),fade(out,.002,.2)*.75/peak(out))

    # 900 ms to the fan's release. An inverted peal brightens as rays
    # converge, with two distinct cues for players approaching off-screen.
    t = clock(.9)
    swell = np.clip(t/.84,0,1)
    fan = sum(np.sin(TAU*pitch(m)*t+.041*j*np.sin(t*35))*swell**(1.+.55*j)
              for j,m in enumerate([50,57,61,72,81]))
    fan += filt(rng.normal(size=len(t)),[1800,6800],'bandpass')*swell
    for at in [0,.45]:
        add(fan,fade(glass(81,clock(.44)),.004,.088),at,1.35)
    encode('warn_regent',fade(fan,.003,.055)*.84/peak(fan))


if __name__=='__main__':
    cloister()
    reflections()
    aurelis()
    regent()
