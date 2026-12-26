"""Light caught in the edge of Glassreed and Stormkeel.

These four narrow strips each follow the trajectory of an actual stroke.
From top to bottom, the opening, return, finisher and counterattack.
"""
from pathlib import Path
from math import pi
from PIL import Image
import numpy as np

OUT=Path(__file__).resolve().parents[1]/'art'
W,H=384,96
y,x=np.mgrid[:H,:W].astype('f')
u=x/(W-1.)
v=y/(H-1.)
rng=np.random.default_rng(576172)


def scale(t):return np.clip(t,.0,1.)


def ease(t):
    t=scale(t)
    return t*t*(3.-2.*t)


def colors(hex):
    return np.array([list(bytes.fromhex(c)) for c in hex.split()])


def ink(d,palette):
    return np.stack([np.interp(d,np.linspace(0,1,len(palette)),c) for c in palette.T],-1)


def stroke(c,a,film,tone,power=1.):
    q=scale(film)
    c+=(tone-c)*q[...,None]
    a[:]=np.maximum(a,q*power)


def glass(j):
    p=colors(('10215c 1a558d 0581b6 2cf9d5 c0ffff fffdce 73ffed 80d9ff 517acf 3d447f',
              '12184a 303682 35b2ec 48f6ef bbfcff ffffc6 7af7da 2595be 5747ae 2a2a57',
              '153647 10828e 51e2d4 d4fcff fff9bd fff885 ff927a 9f4ed7 3e55ce 144385',
              '201b4c 524baa 577ffc 69e0ff eaedff ffffff 67edd2 45c699 2777a1 2a385d')[j])
    thrust=j in (0,3)
    # A filament of light passes under the surface. The two sides
    # curve outwards in the hollow left by the tip, then close again.
    mid=.5 if thrust else .376
    wake=1.-u
    fade=np.sqrt(scale(np.sin(u*pi)))
    wave=mid+.051*np.sin(10.3*u+j)*wake
    h=(.139 if thrust else .24)*(.57+.57*u)
    slit=.042*wake**1.18
    film=np.abs(v-wave)
    d=np.abs(film-slit)
    c=ink(scale((v-wave)/h*.45+.534),p)
    a=np.exp(-(d/h)**1.39)*ease(u*2.7)
    a*=.47+.53*ease(3.*u)
    k=.97-.6*ease((.8-u)*1.3)
    stroke(c,a,scale(1.34-np.abs(d-.019)*(29+52*fade)),p[5],k)
    for sign in (-1,1):
        for i in range(5):
            phi=.94*i+2.18*j+.75*sign
            b=mid+sign*((.168+.058*i)*(.54+.46*wake)+.061*np.sin(phi+u*7.6)*wake)
            t=(u-rng.uniform(.016,.29))/rng.uniform(.52,.9)
            span=scale(4*t*(1.-t))
            mark=scale((span*(2.45 if i<2 else 1.15)-np.abs(v-b)*92.)*1.83)
            stroke(c,a,mark,p[[2,6,3,7,5][i]],.89*span)
        # Sunlit beads breaking away from a wave.
        for i in range(19):
            px=rng.uniform(.09,.85)
            pxw=rng.uniform(1.,4.)
            py=mid+sign*(.09+.79*rng.random()**.59)*(.77-.31*px)
            pyw=pxw*rng.uniform(.37,.95)
            d=((u-px)*W/pxw)**2+((v-py)*H/pyw)**2
            bead=scale((1.-d)*3.)*fade
            stroke(c,a,bead,p[5 if i%3 else 3],.95)
    return c,a


def storm(j):
    p=colors(('120f41 38278f 6c57f0 649af3 f6e7ff ffe7cc ff8369 9651a6 3544ab 241357',
              '102552 1c30a2 2b84ea 4ac9ec 93fbff ffffd8 a69afd 6136de 7e18ab 2e124a',
              '3c1a70 6a31c0 707aff bff3ff ffffd4 ffe7b5 ff9766 eb5177 922ba2 32176e',
              '220a5c 532bb7 6366fa b198ef f6f2fd fff7ce ffbd68 ee6f6f b036a4 2d2593')[j])
    wake=1.-u
    mid=.50 if j==2 else .379
    axis=v-mid+.049*np.sin(u*7.67+2*j)*wake
    c=ink(scale(.47+axis*1.31),p)
    a=(.98*np.exp(-(np.abs(axis)/.262)**1.41)+.018)*ease(3.21*u)
    a*=.32+.68*ease(1.39*u)
    # Flyaway bronze flakes point back down the curve. Leave a slit
    # between the three raised ridges of the sharpened falchion.
    for sign in (-1,1):
        d=v-mid-sign*(.187+.19*wake**1.61)
        a*=1.-.88*scale(1.1-np.abs(d)*33.)
        for k in range(15):
            phase=k*9.1-j-3.*sign
            t0=rng.uniform(.064,.61)
            t=(u-t0)/rng.uniform(.075,.489)
            span=scale(t*(1.-t)*4)
            z=.106+.44*rng.random()+.061*np.sin(phase+u*6.3)*wake
            h=v-mid-sign*z*(1.-.49*u)
            flash=scale((span*rng.uniform(1.,3.45)-np.abs(h)*109.)*1.43)
            stroke(c,a,flash,p[(3,6,5,8,2,7)[k%6]],span*.93)
    # Deliberately crooked strokes, tapering into hairline branches.
    for lane in range(4):
        t=np.linspace(.0,1.,19+13*lane)
        broad=.0 if lane==0 else .233*(-1)**lane
        path=mid+(.39*t-.06)*.14+broad*(1.-t)**.71+rng.uniform(-.064,.064,len(t))*(1.-.56*t)
        at=np.interp(u,t,path)
        z=np.abs(v-at)
        width=(2.76 if not lane else 1.33)*ease(3.43*u)*(.75+.25*np.sin(16*u))
        bolt=scale((width-z*82.)*1.71)
        stroke(c,a,np.exp(-(z/.063)**2)*.49*ease(3.8*u),p[3 if lane!=2 else 6])
        stroke(c,a,bolt,p[(5,4,6,3)[lane]],.98)
    return c,a


def build():
    for name,render in [('undertow',glass),('thunderhead',storm)]:
        sheet=Image.new("RGBA",(W,H*4))
        for i in range(4):
            c,a=render(i)
            a*=ease(u*14.)*ease((1.-u)*65.)*scale(v*38)*scale((1.-v)*38)
            a=np.uint8(scale(a)*255)
            rgba=np.dstack((np.uint8(c.clip(0,255)),a))
            rgba[a==0]=0
            sheet.paste(Image.fromarray(rgba),(0,i*H))
        sheet.save(OUT/(name+'.png'),optimize=True)


if __name__=="__main__":build()
