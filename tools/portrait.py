"""The Night Courier in the gallery, inked at twice the playing scale."""
from pathlib import Path
from math import pi
import json
import hero
from sheets import Sheets


def draw():
    hero.DENSITY=2
    path=Path(__file__).resolve().parents[1]/'art'
    atlas=Sheets(path/'portrait.png',width=3072,pal=hero.pal,strip=32)
    center=hero.xy((0,0))
    for angle in range(16):
        for beat in range(20):
            image,tip,grip,knot,*_=hero.paint(angle*pi/8,'idle',beat/20.)
            atlas.append(hero.im,center,[round(x*2) for x in tip+grip+knot])
    poses=atlas.store()
    (path/'portrait.json').write_text(json.dumps(poses,separators=(',',':')))
    hero.DENSITY=1


if __name__=='__main__':draw()
