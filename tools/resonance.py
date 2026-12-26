"""Original reactive score, biomes and close-miked Foley for the Shattered Spire.
Generated from the same modal instruments and impulse synthesis as Glassgarden.
Run python3 tools/resonance.py [pulse | air | contact] to rebuild one bank.
"""
import sys
import numpy as np
from scipy import signal
from scipy.io import wavfile

import music
import tempered
from music import (time, hz, step, env, phase, stereo, room, reflect, write, filt,
                   norm, noise, drum, ensemble, FS, OUT, HARMONY, TAU, tine)


def start_bank(seed):
    ensemble.cache_clear()
    music.rng = np.random.default_rng(seed)
    return music.rng


def circle(dest, when, x):
    idx = int(round(when * FS)) % len(dest)
    n = min(len(x), len(dest) - idx)
    dest[idx:idx+n] += x[:n]
    dest[:len(x)-n] += x[n:]


def pulse():
    # The accompaniment shares the exact sample clock and harmony of the
    # exploration theme. Leave the melody to the quieter layer.
    rand = start_bank(721)
    dry = np.zeros((FS*64, 2), dtype='f')
    wet = np.zeros_like(dry)

    def put(at, x, gain, pan=0., send=.27):
        part = stereo(x, pan) * gain
        circle(dry, at/3, part)
        circle(wet, at/3, part*send)

    def bowed(at, n, gain, duration, pan=0., tone='bow'):
        t = time(duration)
        x = ensemble(n, tone)
        voice = np.roll(x, rand.integers(len(x)))[:len(t)]
        attack = .035 if tone == 'bow' else .19
        gate = env(t, 0, attack, duration*.49) * step((duration-t)/(.25*duration))
        put(at, voice*gate, gain, pan, .41)

    # Interrupted six-beat footfalls. Saucer shimmer before each eighth
    # bar, muted violas answering low strokes, with breath between phrases.
    for j, chord in enumerate(HARMONY):
        b = j * 6
        weight = [.89, 1., 1.04, .84][j//8]
        bow = [[0, 1.5, 3., 4.5], [0, 2., 3., 4., 5.], [0, 1., 2., 3., 4.5],
               [0, 1.5, 2., 3.], [0, 1., 1.5, 3., 4., 5.]][j%5]
        for k, onset in enumerate(bow):
            at = b + onset - .045 + rand.uniform(-.019, .019)
            note = chord[1] if onset in (0, 3.) else chord[2+(j+k)%2]
            emphasis = 1 if onset % 3 == 0 else .58
            bowed(at, note, .26*weight*emphasis, .38, -.31)
            bowed(at+.016, note+12, .09*weight*emphasis, .24, .38)
            if onset in (0., 3.):
                bowed(at+.03, chord[0], .19*weight, .52, .11)
        for onset, base, gain, pan in [(0, 54, .58, .01), (3, 83, .4, -.16),
                                       (4.5 if j%2 else 2, 128, .215, .26)]:
            if j%4 == 3 and onset == 3:
                continue
            put(b + onset + rand.uniform(-.015,.01), drum(1.3, base, 1.2),
                gain * weight, pan, .4)
        if j%4 in (1, 3):
            for i, dt in enumerate([4., 4.76, 5., 5.51]):
                put(b+dt, drum(.5, 105+i*17, .75), .14+.025*i, -.32+.18*i)
        if j%4 in (2, 3):
            bowed(b, chord[1], .097, 2.45, .3, 'choir')
            bowed(b+1., chord[3], .058, 2.15, -.4, 'choir')
        if j%8 == 7:
            t = time(3.2)
            roll = noise(t, 290, 1700)*.43 + noise(t, 2600, 8800)*.56
            put(b+1.6, roll*env(t, 0, 1.6, .35)*step((3.2-t)/.33), .105, -.17, .65)
    write('pulse', dry+reflect(wet, room(3.7, 245), True), -21.4, 5)


def chirp(length, f, ratio, roughness=.0):
    t = time(length)
    glide = (ratio-1)*step(t/length)
    tone = phase(f*(1+glide+.006*np.sin(t*TAU*47)+roughness*noise(t,42,110)))
    return (np.sin(tone) + .17*np.sin(2*tone))*env(t, .0, .016, length*.67)*step((length-t)/.042)


def air():
    # Region loops have coprime lengths. A single wind field remains
    # continuous on the bridges as the two nearest courtyards exchange.
    for which, name in enumerate(['wind', 'clock', 'orchid', 'forge', 'belfry', 'summit', 'garden']):
        rand = start_bank(62586 + which)
        seconds = [23, 17, 19, 13, 17, 19, 23][which]
        overlap = 1
        t = time(seconds+overlap)
        mix = np.zeros((len(t), 2), dtype='f')

        def bed(low, high, gain, rate, pan):
            v = .63 + .18*np.sin(t*rate+rand.random()*TAU)
            v += .16*np.sin(t*.61*rate+rand.random()*TAU)
            mix[:] += stereo(noise(t, low, high)*v*gain, pan)

        def transient(at, x, gain, pan):
            circle(mix, at, stereo(x*gain, pan))

        def pipe(f, pan, gain, pitch=.0):
            p = phase(f*(1.+pitch*np.sin(t*.32+rand.random()*TAU)+.0008*np.sin(t*3.71)))
            waves = np.sin(p)+.35*np.sin(p*2.013)+.11*np.sin(p*3.041)
            x = waves*(.45+.35*np.sin(t*.73+rand.random()*TAU)+.088*np.sin(t*1.83))
            mix[:] += stereo(x*gain, pan)

        for pan in (-.81, .81):
            bed(66, 234, .29, .75, pan)
            bed(380, 750, .11, 1.19, pan)
            if name == 'wind':
                bed(1330, 5800, .066, 1.17, pan)
                bed(167, 352, .18, 1.07, pan)
                pipe(220+pan*.43, pan, .069, .004)
            if name in ('orchid','garden'):
                bed(2700, 4700, .071, 2.21, pan)
                bed(710, 1600, .17, 1.3, pan)
            if name == 'forge':
                bed(85, 390, .75, 1.79, pan)
                bed(910, 2500, .21, 2.7, pan)
            if name == 'summit':
                bed(70, 145, .48, .53, pan)
                bed(218, 297, .18, .92, pan)
            if name in ('belfry','clock'):
                pipe(110, pan, .16)
                bed(195, 220, .16, 1.3, pan)
        if name == 'clock':
            for j in range(32):
                u = time(.34)
                x = .8*noise(u, 173, 1300)*env(u, .0, .002, .023)
                x += np.sin(u*TAU*(415 if j%2 else 312))*env(u, .012, .002, .079)
                transient(j*.506+.5, x, .58 if j%2 else .49, .24)
            pipe(293.6, -.36, .12)
        elif name == 'orchid':
            for _ in range(73):
                at = rand.uniform(1, seconds-.3)
                f = rand.uniform(281, 1070)
                transient(at, chirp(.16, f, 1.58), rand.uniform(.1,.77), rand.uniform(-.92,.91))
            pipe(146.84, -.32, .19)
            pipe(440.9, .59, .079)
        elif name == 'garden':
            for at, pitch, pan in [(2.1, 2700, -.62), (4.4, 1960, .69), (10.3, 2410, .33), (17.2, 2720, -.49)]:
                for j, (dt, ratio) in enumerate([(0,.64), (.25,1.3), (.38,.82), (.64,.53)]):
                    transient(at+dt, chirp(.128 if j in (1,2) else .201,pitch*(1+.1*j),ratio,.002),.33,pan)
            for _ in range(117):
                k = rand.uniform(4800,7900)
                transient(rand.uniform(1,seconds-.1),chirp(.122, k, .94,.011),.062,rand.uniform(-.91,.91))
        elif name == 'forge':
            for _ in range(345):
                u = time(.17)
                d = rand.uniform(.003,.019)
                f = rand.uniform(140,1730)
                x = (noise(u,f,7450)+np.sin(TAU*f*u))*env(u,0,.001,d)
                transient(rand.uniform(.08,seconds+.97), x, rand.uniform(.12,1.44), rand.uniform(-.95,.95))
            pipe(73.42,-.19,.47)
        elif name in ('summit', 'belfry'):
            pipe(73.42, 0., .24)
            for at, f, pan in [(1.81, 146.84, .61), (9.5, 220., -.59)]:
                u = time(5.)
                x = 0.
                for k, rate in enumerate([.51, 1., 1.23, 2.005, 2.43, 3.01]):
                    x += np.sin(TAU*f*u*rate) * env(u, .0, .17, 1.11-k*.084)/(1+.48*k)
                transient(at, x*step((5.-u)/.44), .63 if name=='belfry' else .21, pan)
            if name == 'summit':
                pipe(109.8, .39, .31)
                pipe(220., -.61, .25, .007)
                pipe(294.1, .14, .14, .002)

        # Equal-power overlap, with a circular stone return on the splice.
        u = step(time(overlap)/overlap)[:,None]*np.pi*.5
        n = len(u)
        mix[:n] = mix[:n]*np.sin(u) + mix[-n:]*np.cos(u)
        x = mix[:-n]
        wet = .21 if name in ('forge','wind') else .61
        write(name, x+wet*reflect(x, room(3.9, which+55), True), -22., 4)



def contact():
    rand = start_bank(4287)
    stone = room(1.37,571)

    def cut(key, x, db=-21, wet=.29):
        # Short events decode once, at import time. Mono beyond the player
        # makes direction come from the source rather than a recorded pan.
        if x.ndim==1:
            ir = (stone[:,0]+stone[:,1]) * .72
            x = x + wet*signal.oaconvolve(x.astype('f'),ir)[:len(x)]
        else:
            x = x + wet*reflect(x, stone)
        x *= 10**(db*.05)/np.sqrt((x*x).mean())
        x = .79*np.tanh(x/.83)
        end = step(np.arange(len(x),0,-1)/(FS*.053))
        x = x*(end[:,None] if x.ndim == 2 else end)
        y = signal.resample_poly(x, 320, 441, axis=0)
        assert np.isfinite(y).all() and np.abs(y).max()<1.
        wavfile.write(OUT/(key+'.wav'),32000, np.rint(y*32766).astype('<i2'))
        print(f'{key:12s} {(len(x)/FS):4.2f}s  peak {20*np.log10(np.max(np.abs(y))):.2f}')

    def modes(t, at, f, decay, ratios=(1.,1.61,2.52,3.83,6.1), attack=.0014):
        x = np.zeros(len(t))
        for j, r in enumerate(ratios):
            if f*r>13000:continue
            u = np.maximum(0,t-at)
            p = TAU*r*f*(u+.000047*(1-np.exp(-43*u)))+rand.random()
            x += np.sin(p)*env(t,at,attack,decay/(1+j*.31))/(1+j*.43)
        return x

    def scatter(t, n, delay, span, f, sharp, gain):
        x = np.zeros(len(t))
        dry = noise(t, 1250, 7160)
        for k in range(n):
            start = delay+rand.random()*span
            ratio = rand.uniform(.49,1.76)
            tip = .009*sharp*rand.uniform(.55,1.72)
            click = modes(t,start,f*ratio,tip,(1,1.6,2.22))
            click += 1.21*dry*env(t,start,.0006,.91*tip)
            x += click*gain*(.5+.6*rand.random())*(1.-.7*(start-delay)/span)
        return x

    # Lateral cut, rising backhand, then a shoulder-led heavy draw.
    for j,key in enumerate(['first_cut','cross_cut','last_cut']):
        t = time([.432,.472,.654][j])
        center = [.063,.055,.091][j]
        width = [.048,.043,.073][j]
        u = (t-center)/width
        p = phase([332,286,225][j]+[817,921,658][j]*(1.-step(t/(center*1.52))))
        core = np.sin(p+.27*np.sin(p*1.91))*.38 + noise(t,57,295)
        foil = noise(t,288,1341)+.46*noise(t,2471,9041)
        air = (core*np.exp(-(u-.42)**2)+foil*np.exp(-1.61*(u+.14)**2))*step(t/.011)
        air *= [.75,.54,.82][j]
        # Distinct velocity profiles. The thin lateral edge excites a
        # singing overtone. The return cut climbs and loses its air early.
        if j==0:
            air += .299*modes(t,.043,1197,.103,(1.,1.623,2.13,3.98))
            air += .174*np.sin(phase(1630-807*step(t/.167)))*env(t,.016,.046,.048)
        elif j==1:
            air *= step((.166-t)/.11)
            air += .29*modes(t,.038,488,.126,(1.,1.488,2.01,2.75,4.2))
            air += .28*np.sin(phase(275+545*step(t/.133)))*env(t,.003,.027,.063)
        else:
            air += .21*modes(t,.084,647,.14)
        if j==2:
            air += .72*drum(len(t)/FS,79,.16)*step(t/.03)
            air += .53*noise(t,87,472)*np.exp(-.91*(u-1.11)**2)
        pan = (.59 if j==1 else -.56)*np.tanh(1.28*u)
        cut(key,stereo(tempered.gust(t,air,key),pan),[-22.7,-23.,-21.4][j],.149)

    # A short body hit is common to all targets. Bark splinters, the
    # brittle carapace, hammered steel and hide have different resonators.
    for j,key in enumerate(['leather','timber','carapace','steel','rend']):
        t = time(.425 if j<4 else .61)
        impact = drum(len(t)/FS, [107,97,128,96,59][j],.73)
        impact += .73*noise(t,174,2110)*env(t,.001,.0011,.024)
        impact += .48*noise(t,300,4429)*env(t,.021,.003,.022)
        if j == 0:
            impact += .71*noise(t,171,707)*env(t,.062,.007,.066)
            impact += .32*modes(t,.012,387,.048)
        elif j == 1:
            impact += .73*modes(t,.004,261,.084,(1,1.93,2.17,3.13))
            impact += scatter(t,16,.016,.136,744,.66,.42)
        elif j == 2:
            impact += .6*modes(t,.004,810,.086,(1,1.49,2.16,4.48))
            impact += scatter(t,12,.006,.173,1240,.83,.44)
        elif j == 3:
            impact += .82*modes(t,.004,617,.097,(1,1.33,2.06,2.74,4.4,6.1,7.37))
            impact += .54*modes(t,.033,1438,.075,(1,1.193,1.488,2.748))
        else:
            impact += .81*noise(t,88,824)*env(t,.034,.002,.063)
            impact += .48*modes(t,.028,463,.147)
            impact += scatter(t,13,.033,.162,579,.88,.5)
        cut(key,tempered.strike(t,impact,key),-20.34,.21)

    for i in range(5):
        t = time(.259)
        x = .88*modes(t,.0,116+rand.uniform(-15,14),.03,(1,1.43,2.7))
        x += noise(t,120,930)*env(t,.002,.002,.024)
        x += .41*noise(t,96,533)*env(t,.049,.004,.046)
        x += .27*noise(t,760,2543)*env(t,.008,.002,.041)
        x += scatter(t,6,.007,.059,793,.44,.126)
        cut('boot%d'%i,x,-24.6,.19)

    for i, key in enumerate(('parry','shatter','counter','spark')):
        t = time([.731,1.18,.87,.39][i])
        f = [880,493.88,1174.66,738][i]
        x = .61*modes(t,.001,f,.19, (1.,1.5,2.013,3.17,5.56))
        x += .5*modes(t,.031,f*1.512,.089,(1.,1.336,2.116,2.84))
        x += .7*noise(t,340,7800)*env(t,.001,.001,.029)
        x += .71*drum(len(t)/FS,119 if i else 98,.71)
        if i==1:
            x += 2.3*drum(1.18,61,.96)
            x += .72*noise(t,183,3716)*env(t,.057,.003,.122)
            x += scatter(t,41,.027,.49,1200,1.84,.62)
        if i==2:
            x += .57*modes(t,.13,1760,.19,(1.,1.498,2.001))
            x += .74*noise(t,124,740)*env(t, .003,.145,.096)
        cut(key,tempered.strike(t,x,key),[-21.75,-21.5,-23.,-22.9][i],.38)

    for key, length, f in [('fan_draw',.223,639.),('sun_draw',.392,260.)]:
        t = time(length)
        u = t/length
        p = phase(f*(.74+.82*step(u*1.61)))
        x = (.51*np.sin(p)+.21*np.sin(p*2.013)+.8*noise(t,440,3580))*env(u,0,.49,.21)
        x += noise(t,87,431)*env(u,.02,.53,.27)
        cut(key,x,-21.6,.26)

    t = time(1.19)
    x = 1.9*drum(1.19,59,1.21)+1.4*noise(t,173,731)*env(t,0,.004,.162)
    x += .88*modes(t,.003,238,.186)
    x += .78*modes(t,.011,611,.146)
    x += scatter(t,36,.028,.44,432,.81,.65)
    cut('hammer',x,-18.7,.46)
    t = time(.91)
    x = drum(.91,91,.76)+noise(t,140,981)*env(t,0,.051,.17)
    x += .74*noise(t,1460,5470)*env(t,.039,.037,.113)
    x += scatter(t,32,.01,.222,523,1.7,.59)
    cut('roots',x,-20.4,.375)
    t = time(.69)
    x = (.82*noise(t,87,423)+noise(t,1137,4322)*.34)*env(t,.0,.011,.107)
    x += .61*np.sin(phase(356+1032*np.exp(-t*27)))*env(t,.01,.009,.117)
    cut('spit',x,-21.5)

    # Warnings use distinct attacks. Restrict high, narrow resonances to
    # quiet transients so overlapping threats do not become piercing.
    for key, f, length, tint in [('jaw',153,.47,.45),('hex',232,.59,.78),
                                 ('bramble',83,.64,.27),('weaver',317,.69,.78),
                                 ('warden',117,.66,.21),('keeper',226,.73,.77),
                                 ('crown',78,.79,.12),('silk',411,.56,.45),
                                 ('guard',190,.61,.09)]:
        t = time(length)
        u = t/length
        p = phase(f*(.74+.63*np.sin(np.pi*step(u*1.21))+.064*noise(t,13,57)+.048*np.sin(TAU*t*39)))
        voice = np.tanh(np.sin(p)*3.4) + .43*np.sin(2.06*p)+.24*np.sin(3.018*p)
        x = (1.-.73*tint)*(filt(voice,104,632)+.28*filt(voice,827,3113))
        x += .41*noise(t,108,634)+.119*noise(t,1790,6825)
        x *= env(u,.0,.186,.34)
        if key == 'hex':
            x += .34*modes(t,.011,363,.192)
            x += .34*np.sin(phase(400+346*step(u*1.47)))*env(u,0,.32,.27)
        elif key in ('silk','weaver'):
            x *= (.68+.32*np.sin(TAU*t*(31 if key=='silk' else 17)))
            x += .37*chirp(length,351 if key=='weaver' else 632,2.,.021)
            x += .17*modes(t,.108,884,.22)
        elif key == 'bramble':
            x += scatter(t,26,.016,.33,397,1.5,.18)
            x += .51*modes(t,.104,92,.177,(1.,1.8,2.41,3.7))
        elif key == 'keeper':
            x += .49*chirp(length,575,1.98,.013)
            x += .39*np.sin(p*2.17)*env(u,0,.28,.41)
        elif key in ('guard','warden','crown'):
            if key=='guard':x*=.32
            at = (.012 if key=='guard' else .043)
            x += .51*modes(t, at, {'guard':712,'warden':189,'crown':124}[key],.17)
            x += .33*noise(t,432,5210)*env(t,at,.006,.066)
            if key=='warden':
                x += .39*noise(t,1160,4500)*env(t,.163,.025,.089)
                x += .55*modes(t,.153,368,.11)
            elif key=='crown':
                x += .69*modes(t,.018,293.66,.25,(1.,1.234,1.986,2.77))
        cut(key,x,-21.8,.34)

    for j, key in enumerate(('perish','collapse')):
        t = time(.716 if not j else 1.76)
        u = t/t[-1]
        p = phase((267 if not j else 139)*(.49+.82*np.exp(-u*6)+.026*noise(t,12,77)))
        x = (.86*np.tanh(2.1*np.sin(p))+.48*np.sin(p*2.47)+noise(t,93,890))*env(u,.022,.121,.241)
        x += .39*noise(t,420,3674)*env(u,.023,.24,.093)
        x += scatter(t,18+28*j,.105,.17+j*.48,1103,1.9,.26)
        if j:
            x += 1.3*drum(1.76,64,.73)
            x += 1.02*modes(t,.12,147,.33)
        cut(key,x,-22.4,.51)
    for i, key in enumerate(['leaf','clasp','pin','unfold']):
        t = time([.31,.284,.462,.624][i])
        x = .49*noise(t,280,2093)*env(t,0,.001,.024)
        x += .44*noise(t, 2900, 5970)*env(t,.01,.012,.021)
        x += .47*modes(t,.003,[580,305,880,466][i],.044,(1,1.48,2.176))
        if i==1:x += modes(t,.052,213,.047)
        if i==2:x += .22*modes(t,.059,1318,.109)
        if i==3:
            x += .46*noise(t,144,1359)*env(t,.001,.078,.128)
            x += .14*modes(t,.101,698,.142,(1,1.497,2.013))
        cut(key,x,-24.6,.167)


    # Each machine returns to life in its own material. All six are
    # mono point sources so the threshold, tree or chime can be located.
    t = time(1.48)
    x = .46*noise(t,87,720)*env(t,.0,.09,.38)
    for k in range(11):
        at = .016+.037*k+.0028*k*k
        x += .43*modes(t,at,161+rand.uniform(-18,18),.052,(1.,1.43,4.6))
        x += .31*noise(t,935,3100)*env(t,at,.001,.012)
    x += modes(t,.39,221,.44,(1.,2.,3.02,6.1))
    cut('unlock',x,-22.2,.38)

    t = time(1.73)
    x = .16*noise(t,961,3948)*env(t,.0,.11,.21)
    for detune in (.997,1.003):
        x += .49*modes(t,.17,587.33*detune,.42,(1.,2.05,3.98,5.04),.073)
    x += scatter(t,25,.03,.68,1759,2.,.19)
    cut('crystal',x,-26.7,.76)

    t = time(2.07)
    x = .51*noise(t,93,730)*env(t,.0,.17,.34)
    for k in range(7):
        at = .16+k*.13
        chiff = noise(t,377,1880)*env(t,at,.006,.043)
        p = TAU*t*146.83*(1.+rand.uniform(-.0038,.0038))
        x += .17*chiff
        x += (.49*np.sin(p)+.28*np.sin(p*2)+.18*np.sin(p*3))*env(t,at,.058,.37)
        x += .18*modes(t,at,92,.057)
    cut('bellows',x,-22.8,.74)

    t = time(1.81)
    p = phase((236.-158.*step(t/.49))*(1.+.037*noise(t,0.93,64.)))
    x = (.49*np.sin(p)+.56*np.sin(1.496*p)+noise(t,155,573)*.46)*env(t,.0,.09,.31)
    x += .54*modes(t,.42,293.67,.43,(.5,1.,1.246,2.,2.64,4.),.013)
    x += .31*noise(t,2140,6100)*env(t,.46,.003,.138)
    cut('alignment',x,-22.9,.55)

    t = time(2.33)
    rough = noise(t,49,135)
    x = (.61*rough+.46*noise(t,242,721))*env(t,.0,.119,.68)
    x += .43*np.sin(phase(142.-51*step(t/1.2)+10*rough))*env(t,.0,.21,.51)
    x += .28*noise(t,1206,3150)*env(t,.0,.087,.73)
    for at in (.02,.81):
        x += modes(t,at,83,.109,(1.,1.97,3.23,4.15,9.3))
        x += .22*noise(t,515,8173)*env(t,at,.003,.018)
    cut('hinge',x,-22.4,.61)

    t = time(1.83)
    x = .44*noise(t,440,1874)*env(t,.0,.21,.37)
    x += .29*noise(t,1550,3937)*env(t,.041,.14,.41)
    x += .28*scatter(t,35,.01,.77,1931,1.21,.69)
    for at,f,r in [(.15,816,1.644),(.27,1135,1.31),(.49,1772,.72)]:
        u = chirp(.37,f,r,.004)
        n = round(at*FS)
        x[n:n+len(u)] += u*.68
    cut('blossom',x,-25.6,.41)

    # About 95 ms elapse between the plant in a Reversal and the
    # crossing of the blade. Air leads the edge, a wire note follows.
    t=time(.62)
    n=step(t/.109)
    envelope=env(t,.0,.064,.053)
    x=noise(t,109,610)*envelope
    x+=.68*noise(t,711,5900)*env(t,.043,.039,.037)
    x+=.73*np.sin(phase((115.+486.*n-433.*step((t-.108)/.117))*
                     (1.+.096*noise(t,8,212))))*envelope
    x+=.22*modes(t,.092,852.,.132,(1.,1.61,2.38),.007)
    x+=.081*scatter(t,13,.069,.17,1573.,1.42,.97)
    cut('reversal',stereo(tempered.gust(t,x,'reversal'),-.57+1.14*n),-21.8,.29)

    # Glass and metal land differently. A flask gives a second, quieter
    # clink as it falls back on its rim after the short bounce.
    t=time(.41)
    x=np.zeros(len(t))
    for at,g in [(0.,1.),(.147,.41)]:
        x+=g*(.39*noise(t,384,2620)*env(t,at,.0007,.009)+
              modes(t,at,268.,.023,(1.,1.28,1.67,3.8))+
              .37*modes(t,at,1108.,.057,(1.,1.71,2.03,3.41)))
    cut('bottle',x,-25.2,.22)
    t=time(.94)
    x=.48*noise(t,262,1720)*env(t,.0,.002,.058)
    x+=.7*modes(t,.0,326.,.059,(1.,1.61,2.036,3.9))
    x+=.4*modes(t,.018,977.,.152,(1.,1.19,1.5,2.33))
    x+=.24*scatter(t,17,.017,.24,1984.,1.67,.66)
    cut('diadem',x,-23.9,.46)


if __name__ == '__main__':
    OUT.mkdir(exist_ok=True)
    for bank in (pulse, air, contact):
        if len(sys.argv)==1 or bank.__name__ in sys.argv[1:]:
            bank()
