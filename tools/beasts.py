"""Repaint all inhabited sockets, including the back of each creature."""
from atelier import Cabinet
from pack import pack
from grove import grove
from weaver import loom
from furnace import furnace
from aerie import aerie
from regent import regent


def draw():
    c=Cabinet()
    pack(c)
    grove(c)
    loom(c)
    furnace(c)
    aerie(c)
    regent(c)
    c.publish("beasts")


if __name__=="__main__":
    draw()
