"""The First Horizon. Run from the repository root to rebuild the Strand.

An original opening in D major, one tempo shared by strings, harp and
woodwind. The hand-off between instruments follows the tide. Bell partials
also carry into the much shorter lesson cues. No runtime synthesis.
"""
import numpy as np

from soundtrack import R, encode, fade, filt, loop_mix, peak, rms
from aurelis_score import TAU, add, clock, glass, hall, harp, master, pitch, voice

rng = np.random.default_rng(4137)

# Foundation, cello, viola, second and first violins.
HARMONY = {
    'D': (38,45,54,57,62),
    'C': (37,45,52,57,61),  # A/C#
    'b': (35,47,54,57,62),
    'G': (31,43,50,59,62),
    'F': (30,45,54,57,62),  # D/F#
    'e': (40,47,52,55,62),
    's': (33,45,52,57,62),
    'A': (33,45,52,57,61),
    'L': (38,43,50,59,62),  # G/D
}

# A rising call, a lower woodwind answer, then the strings take the call
# up a fourth. Pairs are pitch and duration in eighth notes, 0 is a rest.
LINE = [
    [(74,3),(78,1),(81,3),(78,1)],[(76,4),(73,2),(69,2)],
    [(71,2),(74,3),(76,1),(78,2)],[(76,2),(74,4),(0,2)],
    [(71,3),(69,1),(66,2),(69,2)],[(67,3),(66,1),(64,2),(62,2)],
    [(64,3),(67,1),(71,2),(74,2)],[(73,4),(0,2),(69,2)],
    [(74,3),(69,1),(66,3),(64,1)],[(67,4),(71,2),(69,2)],
    [(66,2),(69,2),(74,3),(76,1)],[(73,5),(0,1),(69,1),(73,1)],
    [(74,3),(78,1),(81,2),(78,2)],[(79,3),(78,1),(76,2),(74,2)],
    [(76,4),(74,2),(69,2)],[(73,4),(0,2),(74,1),(76,1)],
    [(79,3),(83,1),(86,3),(83,1)],[(81,4),(78,2),(74,2)],
    [(76,2),(79,3),(81,1),(83,2)],[(81,5),(0,1),(76,1),(78,1)],
    [(79,3),(78,1),(76,2),(74,2)],[(78,4),(76,2),(69,2)],
    [(74,5),(0,3)],[(0,4),(69,2),(73,2)],
]


def flute(out, note, at, length, gain):
    t = clock(length)
    # The air jet sharpens slightly into held notes. Breath and vibrato
    # grow together after the attack, then relax before the next note.
    phase = TAU*pitch(note)*t-.87*(1-np.exp(-43*t))
    phase += .29*np.sin(t*rng.uniform(29.,34.))*np.minimum(1.,t*2.7)
    breath = filt(rng.normal(size=len(t)),[1160,5100],'bandpass')
    wave = np.sin(phase)+.19*np.sin(phase*2)+.087*np.sin(phase*3)
    wave += .045*breath*(1.+1.8*np.exp(-16*t))
    wave *= .86+.17*np.sin(np.pi*t/length)+.034*np.sin(phase*.008)
    add(out,fade(wave,.047,.12),at,gain,-.17)


def peal(note, length):
    t = clock(length)
    p = TAU*pitch(note)*t
    bell = sum(np.sin(p*h)*v*np.exp(-(.69+.19*h)*t)
               for h,v in [(.5,.32),(1,.81),(1.004,.34),(2,.63),(2.71,.19),
                           (3,.21),(4.13,.14),(5.4,.076)])
    return fade(bell,.021,.43)


def horizon():
    unit = .32
    changes = 'DCbG FesA DLFC bGsA GFeA GFLA'.replace(' ','')
    assert len(changes)==len(LINE)
    out = np.zeros((round(len(changes)*8*unit*R),2))
    chimes = {0:62,2:69,8:62,12:69,16:67,20:62,22:62}
    for bar, chord in enumerate(changes):
        at = bar*8*unit
        notes = HARMONY[chord]
        swell = [.94,.85,.96,.8,.82,.81,.97,.85,
                 .79,.83,.88,.79,.96,1.,1.02,.92,
                 1.14,1.04,1.12,1.,1.,.86,.74,.72][bar]
        # Broad bows overlap across changes, with a much less insistent
        # bass during the flute response in the middle eight.
        for j,m in enumerate(notes):
            gain = [.21,.14,.123,.093,.092][j]
            voice(out,m,at-.14,3.0,'strings',swell*gain,[.03,.37,-.34,.59,-.57][j])
        if 12<=bar<22:
            voice(out,notes[0],at-.09,2.89,'organ',.123,-.07)
            voice(out,notes[2]+12,at-.22,3.04,'choir',.087,.39)
            voice(out,notes[3],at-.22,3.04,'choir',.077,-.44)
        pattern = ([0,1,2,3,4,3,2,1] if bar%2==0 else [1,2,4,3,2,4,3,2])
        for i,j in enumerate(pattern):
            if (bar<12 or bar>=21) and i in [3,6,7]: continue
            lead = at+i*unit+rng.uniform(-.012,.012)
            voice(out,notes[j]+12,lead,1.76,'harp',(.188 if i%4==0 else .109)*swell,.36)
        if bar in [7,11,15,19]:
            for i,m in enumerate([notes[1],notes[2],notes[3],notes[4],notes[2]+12,notes[3]+12,notes[4]+12]):
                voice(out,m,at+unit*(6.+.26*i),1.83,'harp',.103+.013*i,-.52+.16*i)
        if bar in chimes:
            m = chimes[bar]
            add(out,peal(m,5.9),at,.155,-.49)
            add(out,peal(m,5.9),at+unit*1.5,.053,.51)
        if 12<=bar<21:
            for j in [0,3,6]:
                voice(out,notes[0],at+j*unit,1.3,'drum',.183 if j==0 else .086,.05)
        assert sum(beats for _,beats in LINE[bar])==8
        pos = at
        for note,beats in LINE[bar]:
            length = beats*unit
            if note:
                level = .21 if beats>=2 else .176
                if bar<16 or bar>=20:
                    flute(out,note,pos,length+.089,level)
                if bar<4 or bar>=12:
                    voice(out,note,pos-.087,length+.32,'strings',.18 if bar>=12 else .094,-.32)
                    voice(out,note-12,pos-.069,length+.25,'strings',.143,.34)
                if 16<=bar<20:
                    voice(out,note-12,pos+.016,length+.11,'brass',.158,.23)
                if beats>=3 and (bar<4 or 12<=bar<22):
                    voice(out,note+12,pos+.031,2.22,'glass',.076,.55)
            pos += length
    master('strand',hall(out,.48,2.66))


def tide():
    # A distant swell, overlapping breakers and the much lighter
    # runback across the sand. Foam arrives after the low water impact.
    t = clock(24.)
    def band(lo,hi):
        water = filt(rng.normal(size=len(t)),[lo,hi],'bandpass')
        return water/rms(water)
    out = .48*band(90,710)+.15*band(800,4900)
    for at,v in [(1.4,.84),(6.1,1.),(11.9,.65),(17.2,.91),(22.4,.83)]:
        def swell(delay,rise,fall):
            return np.exp(-((t-at-delay)/np.where(t<at+delay,rise,fall))**2)
        out += v*band(58,285)*swell(0.,1.16,1.98)
        out += .75*v*band(300,1780)*swell(.31,.82,1.93)
        spray = band(1390,7800)*(.74+.17*np.sin(7.7*t)+.09*np.cos(33*t))
        out += v*spray*(.75*swell(.42,.27,1.39)+.32*swell(2.4,.96,1.31))
    out = loop_mix(out,R*2)
    encode('surf',out*.058/rms(out),loop=True)


def seabirds():
    for index,calls in enumerate([[(0.,.77,1.),(.78,.32,.82),(1.2,.31,.92)],
                                  [(0.,.47,.73),(.46,.61,.85),(1.24,.75,.98)]]):
        out = np.zeros(round(R*2.7))
        for at,duration,gain in calls:
            t = clock(duration)
            contour = np.interp(t/duration,[0,.09,.24,.43,.67,.91,1.],
                                [431,620,965,912,830,550,441])
            hz = contour*(1.-index*.13)+17*np.sin(61*t)+26*np.sin(18*t)
            phase = TAU*np.cumsum(hz)/R
            throat = filt(rng.normal(size=len(t)),[950,4800],'bandpass')
            call = np.sin(phase)+.52*np.sin(2*phase)+.37*np.sin(3*phase)+.17*throat
            call *= np.sin(np.pi*t/duration)**1.47*(.86+.14*np.sin(79*t))
            add(out,call,at,gain)
            add(out,call,at+.189,.19*gain)
            add(out,call,at+.42,.075*gain)
        encode('gull'+str(index),out*.42/peak(out))


def lessons():
    # A short open fifth leaves room for changing harmonies in the
    # score. The last discovery opens into the opening theme's major third.
    for final in [False,True]:
        out = np.zeros(round(R*(1.68 if final else .93)))
        for i,m in enumerate([74,81,86,90] if final else [74,81]):
            t = clock(1.11 if final else .66)
            wave = (glass(m,t)+.47*harp(m-12,t))*np.exp(-2.44*t)
            wave = fade(wave,.003,.138)
            add(out,wave,i*.102,1.-.096*i)
            add(out,wave,i*.102+.143,.17)
        if final:
            add(out,peal(62,1.51),.07,.47)
        encode('lesson_end' if final else 'lesson',out*.54/peak(out))


if __name__=='__main__':
    tide()
    seabirds()
    lessons()
    horizon()
