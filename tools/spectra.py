"""Preserve the pigments of the bestiary in the new round engravings.

The material at each index has a physical meaning shared by all
bodies. The flesh of a briar is timber. The shade on Oryn's belly is
blue-black. Ramps 12..23 are held in reserve for edged weapons.
"""
import atelier as a
import oryn

(SOOT, SHADOW, HIDE, HORN, ARMOR, GUM, FLINT, HALF, GROUND, GEM, EYE,
 ENAMEL)=range(12)
(DEEP, WARM, THREAD, SURFACE, SILVER, INLAY, TEETH, GLOW)=range(24,32)

def banks():
    out=bytearray()
    flight=a.palette('11152b 1c2a43 344660 567595 8bb4ca c5dfdf effffa')
    feather=a.palette('17162d 26314e 3d506a 6e8198 a0b8c2 d6e3de f7fbef')
    teal=a.palette('111531 142e40 1c494e 1b7269 2caa98 5ce7c3 c8ffdc')
    gold=a.palette('1a121f 42212b 924632 db7841 f9bb56 ffdf77 fffadd')

    red=a.palette('361223 71212b ac3b1e e06622 ff9b34 ffce78 fff5c3')
    rust=a.palette('301021 56152b 953021 b44117 dd7025 ffab4b ffe297')
    bib=a.palette('492538 84433c b66d4e e2a674 ffdea1 fff5d0 ffffe6')
    sock=a.palette('1b1123 2c192b 482333 64333b 956262 c69f93 ffd6ac')
    night=a.palette('140f22 211639 2b2560 413883 62549f d592e4 ffdcf4')
    lapis=a.palette('101332 112352 20428a 2176c4 46d7fc 89fff9 fffeef')
    petal=a.palette('48182e 893546 bd4c4a f27e49 ffa585 ffd6a4 ffffd9')

    for skin,claw,steel,cloth,earth,glass,eye,dark,warm,rib,tint,glow in [
        (a.FUR,a.BONE,a.STEEL,a.FUR,a.PITCH,a.VIOLET,a.EMBER,a.VOID,
         a.FLESH,a.PLUM,a.ROYAL,a.VIOLET),
        (a.PITCH,a.BONE,a.STEEL,a.LEATHER,a.FUR,a.RUBY,a.EMBER,a.VELVET,
         a.FLESH,a.BRASS,a.STEAM,a.EMBER),
        (a.FEATHER,a.SILVER,a.STEEL,a.SEA,a.INDIGO,a.SEA,a.GLACIER,a.VOID,
         a.ROYAL,a.GLACIER,a.GLACIER,a.GLACIER),
        (a.BARK,a.ASH,a.BARK,a.LEAF,a.MOSS,a.PLUM,a.VIOLET,a.ASH,
         a.VOID,a.MOSS,a.LEAF,a.VIOLET),
        (a.FEATHER,a.BRASS,a.STEEL,a.SEA,a.INDIGO,a.GLACIER,a.EMBER,a.VOID,
         a.ROYAL,a.PLUM,a.GLACIER,a.SEA),
        (a.VELVET,a.BRASS,a.STEEL,a.ROYAL,a.VOID,a.VIOLET,a.GLACIER,a.INDIGO,
         a.FLESH,a.GLACIER,a.PLUM,a.VIOLET),
        (flight,gold,a.STEEL,teal,a.INDIGO,a.GLACIER,a.EMBER,a.PITCH,
         a.LEATHER,a.BRASS,a.SEA,a.GLACIER),
        (oryn.SEA,oryn.MOON,a.STEEL,a.SEA,oryn.DEEP,oryn.CELESTIAL,a.EMBER,
         oryn.DEEP,oryn.IRON,a.BRASS,oryn.CELESTIAL,oryn.CORAL),
        (red,gold,lapis,bib,rust,night,lapis,sock,petal,gold,bib,lapis)
    ]:
        ramps=[[a.INK]*8,a.PITCH,skin,claw,steel,a.FLESH,a.STEEL,cloth,earth,
               glass,eye,a.BONE]+[a.PITCH]*12+[dark,warm,rib,tint,a.SILVER,a.BRASS,a.BONE,glow]
        if skin is flight:
            ramps[SILVER],ramps[INLAY]=feather,gold
        if skin is oryn.SEA:
            ramps[SILVER],ramps[INLAY]=oryn.PEARL,gold
        for ramp in ramps:
            for paint in ramp:out.extend(bytes.fromhex(paint+"ff"))
    from nightpost import colours
    import cantor, guides
    for palette in [*colours(),cantor.colours(),*guides.colours()]:
        assert len(palette)==32
        for ramp in palette:
            for paint in ramp:out.extend(bytes.fromhex(paint+"ff"))
    assert len(out)==16*1024
    window=7*1024+4*96
    stars=oryn.inlay()
    out[window:window+len(stars)]=stars
    return bytes(out)
