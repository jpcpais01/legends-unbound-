"""Draw the sun lion at one pixel per Android adaptive icon dp."""

from math import atan2, hypot, sin
from random import Random

from PIL import Image, ImageDraw


def sky():
    image = Image.new("RGB", (108, 108))
    rng = Random(23)
    for y in range(108):
        for x in range(108):
            r = hypot(x - 57, y - 51)
            a = atan2(y - 51, x - 57)
            light = max(0, 1 - r / 58) ** 2
            rays = max(0, sin(17 * a) + 0.46 * sin(47 * a))
            v = int(13 * (light * (1 + rays * 0.31) + rng.random() * 0.045)) / 13
            image.putpixel((x, y), (6 + int(v * 8), 13 + int(v * 142), 32 + int(v * 142)))
    d = ImageDraw.Draw(image)
    for r, c in [(32, "186279"), (30, "3095a1")]:
        d.arc((54 - r, 54 - r, 54 + r, 54 + r), 215, 435, fill="#" + c)
    for _ in range(91):
        x, y = rng.randrange(13, 96), rng.randrange(13, 96)
        c = rng.choice(["#19647b", "#226077", "#ff9143", "#ffda80"])
        d.line((x, y, x + rng.choice([0, 0, 1]), y - 1), c)
    for x, y in [(31, 31), (80, 38), (77, 77), (21, 59), (58, 17)]:
        d.line((x - 2, y, x + 2, y), "#6eeff1")
        d.line((x, y - 3, x, y + 3), "#6eeff1")
        d.point((x, y), "#ffffff")
    return image


def lion():
    image = Image.new("RGBA", (108, 108))
    d = ImageDraw.Draw(image)
    # From the cool silhouettes through copper, amber and ivory.
    palette = ["060c1c", "112136", "29334a", "622637", "ab3920", "eb6019", "ff9c27", "ffce50", "fff1a4", "fffff2"]

    def polygon(i, *coords):
        d.polygon(coords, fill="#" + (palette[i] if isinstance(i, int) else i))

    # Outer silhouette. Leave slivers of sky between the locks of the mane.
    polygon(
        0,
        (70, 34),
        (74, 40),
        (73, 46),
        (85, 51),
        (84, 57),
        (81, 60),
        (81, 64),
        (78, 66),
        (75, 72),
        (64, 72),
        (60, 68),
        (61, 77),
        (54, 73),
        (52, 82),
        (45, 90),
        (43, 78),
        (35, 83),
        (30, 85),
        (34, 74),
        (34, 69),
        (21, 73),
        (27, 64),
        (29, 59),
        (17, 60),
        (26, 51),
        (27, 48),
        (16, 48),
        (29, 35),
        (38, 32),
        (32, 26),
        (47, 26),
        (56, 19),
        (69, 19),
        (64, 26),
        (72, 25),
        (68, 31),
    )
    # Long curling locks, a lit ridge over a red core and a blue-black underside.
    polygon(
        3,
        (50, 36),
        (36, 35),
        (29, 39),
        (20, 47),
        (32, 45),
        (21, 58),
        (33, 55),
        (30, 65),
        (24, 71),
        (36, 66),
        (34, 80),
        (46, 71),
        (48, 80),
        (55, 66),
        (47, 53),
    )
    polygon(
        5,
        (48, 34),
        (34, 35),
        (25, 41),
        (20, 46),
        (33, 43),
        (38, 42),
        (30, 46),
        (26, 53),
        (22, 57),
        (35, 52),
        (40, 48),
        (33, 59),
        (31, 64),
        (25, 70),
        (37, 64),
        (45, 55),
    )
    polygon(7, (45, 33), (32, 36), (25, 41), (20, 46), (33, 40), (42, 39))
    polygon(8, (41, 33), (31, 37), (23, 43), (33, 38))
    polygon(7, (41, 43), (30, 49), (23, 56), (35, 50))
    polygon(7, (41, 50), (33, 59), (32, 63), (27, 68), (36, 62))
    polygon(
        1, (45, 48), (41, 59), (35, 69), (40, 66), (36, 76), (45, 71), (51, 61), (48, 75), (47, 83), (54, 70), (54, 62)
    )
    polygon(4, (47, 52), (42, 63), (36, 73), (33, 82), (43, 75), (48, 68))
    polygon(6, (46, 56), (42, 66), (34, 80), (43, 72))
    polygon(7, (42, 66), (37, 72), (34, 80), (38, 75))
    polygon(5, (54, 57), (49, 69), (49, 76), (46, 86), (52, 78), (54, 71))
    polygon(7, (51, 71), (49, 79), (46, 86), (51, 79))
    # Shorter locks break up the long ridges along the neck.
    polygon(3, (32, 47), (37, 42), (45, 38), (41, 46), (34, 52), (28, 58), (33, 48))
    polygon(6, (32, 47), (38, 42), (44, 40), (39, 47), (30, 55), (34, 48))
    polygon(7, (37, 43), (43, 40), (36, 49), (32, 51))
    polygon(4, (36, 56), (40, 49), (49, 44), (46, 56), (38, 65), (41, 56), (32, 62))
    polygon(6, (36, 56), (45, 48), (41, 55), (34, 60))
    polygon(7, (43, 53), (46, 48), (45, 55), (41, 60))
    polygon(6, (43, 65), (47, 57), (51, 54), (49, 66), (42, 76))
    polygon(8, (44, 65), (48, 57), (45, 66), (42, 70))
    polygon(3, (54, 62), (60, 67), (65, 77), (58, 74), (56, 81), (52, 73))
    polygon(5, (54, 63), (59, 68), (63, 75), (56, 71), (56, 77), (54, 71))
    polygon(7, (55, 66), (60, 71), (57, 70))
    # Crown and ear.
    polygon(4, (40, 33), (35, 27), (47, 28), (55, 22), (67, 20), (62, 29), (70, 26), (66, 35), (55, 41))
    polygon(6, (37, 28), (48, 28), (55, 23), (67, 20), (58, 30), (70, 26), (63, 34), (48, 36))
    polygon(7, (46, 29), (56, 22), (67, 20), (57, 26), (53, 31), (64, 28), (57, 34))
    polygon(8, (49, 27), (56, 22), (66, 20), (59, 23))
    polygon(8, (61, 30), (70, 26), (65, 32))
    polygon(0, (39, 31), (49, 31), (56, 38), (51, 49), (44, 45), (40, 40))
    polygon(7, (41, 33), (49, 33), (54, 39), (48, 44), (43, 40))
    polygon(8, (41, 33), (49, 33), (53, 38), (47, 35))
    polygon(3, (43, 36), (48, 37), (52, 42), (48, 44), (44, 41))
    polygon(0, (45, 37), (51, 40), (49, 44), (46, 42))
    # Gold planes around the temple, muzzle and chin.
    polygon(
        4,
        (52, 36),
        (64, 30),
        (69, 34),
        (72, 41),
        (71, 46),
        (83, 52),
        (80, 60),
        (79, 64),
        (76, 66),
        (74, 70),
        (65, 70),
        (58, 65),
        (59, 74),
        (52, 68),
        (49, 57),
        (44, 61),
        (46, 53),
        (39, 56),
        (46, 46),
    )
    polygon(
        6,
        (52, 36),
        (64, 31),
        (70, 37),
        (71, 46),
        (82, 52),
        (77, 61),
        (65, 62),
        (59, 57),
        (55, 59),
        (57, 70),
        (50, 62),
        (50, 55),
        (46, 57),
        (48, 50),
        (42, 53),
        (49, 45),
    )
    polygon(
        7,
        (54, 36),
        (64, 31),
        (70, 37),
        (71, 46),
        (82, 52),
        (75, 56),
        (67, 54),
        (63, 56),
        (56, 52),
        (51, 55),
        (55, 47),
        (49, 48),
    )
    polygon(8, (59, 34), (64, 31), (69, 35), (72, 41), (68, 39), (67, 36))
    polygon(9, (69, 37), (72, 40), (72, 44), (70, 43))
    polygon(4, (54, 38), (59, 41), (67, 42), (63, 38), (60, 37), (66, 37), (61, 34), (54, 36))
    polygon(
        0, (51, 41), (59, 43), (70, 42), (68, 48), (63, 51), (65, 55), (58, 52), (55, 55), (57, 49), (50, 50), (54, 46)
    )
    polygon(1, (51, 54), (54, 61), (59, 64), (62, 68), (57, 65), (58, 71), (52, 64))
    polygon(0, (60, 56), (67, 57), (75, 62), (79, 62), (76, 67), (68, 67), (62, 63))
    polygon(7, (64, 65), (70, 67), (76, 66), (74, 70), (67, 69))
    polygon(9, (68, 67), (76, 66), (74, 69), (70, 69))
    polygon(8, (70, 46), (82, 51), (76, 56), (67, 54))
    polygon(9, (70, 46), (82, 51), (79, 52), (72, 49))
    polygon(8, (67, 53), (74, 53), (80, 58), (79, 63), (76, 64), (70, 61), (64, 61), (60, 57))
    polygon(9, (70, 55), (76, 56), (79, 60), (77, 63), (71, 59), (66, 59))
    polygon(0, (74, 52), (83, 51), (83, 56), (79, 60), (76, 58), (77, 55))
    polygon(2, (76, 52), (82, 52), (81, 54), (78, 54))
    polygon(0, (77, 57), (78, 62), (76, 63))
    for x, y in [(69, 55), (73, 56), (67, 57), (71, 58)]:
        d.point((x, y), "#ac4c27")
    # Muzzle and pale whiskers.
    polygon(7, (58, 54), (65, 56), (70, 60), (64, 59), (59, 57), (56, 57))
    polygon(8, (70, 60), (64, 60), (59, 61), (65, 58))
    polygon(9, (64, 59), (70, 57), (67, 59))
    polygon(8, (70, 62), (64, 62), (61, 63), (67, 61))
    polygon(7, (65, 67), (68, 69), (72, 70), (67, 71), (63, 69))
    polygon(9, (77, 61), (80, 61), (78, 65), (74, 63))
    # Eye and the rim of the brow.
    polygon("007899", (53, 43), (69, 43), (66, 47), (62, 48), (59, 46))
    polygon("11ebff", (56, 44), (69, 42), (66, 46), (62, 47))
    polygon(9, (60, 44), (68, 43), (65, 45), (62, 45))
    polygon(1, (64, 43), (65, 43), (65, 45), (64, 46))
    polygon(9, (63, 44), (64, 44), (64, 45))
    polygon(5, (55, 36), (61, 35), (64, 37), (59, 37), (64, 40), (58, 39))
    polygon(0, (51, 40), (63, 42), (68, 42), (61, 44), (58, 43))
    polygon(8, (49, 38), (57, 39), (68, 42), (60, 42), (55, 41))
    polygon(9, (49, 38), (56, 40), (60, 41), (55, 40))
    # A few broken rim highlights seen against the darker sky.
    for x, y in [
        (34, 37),
        (32, 38),
        (29, 50),
        (56, 25),
        (36, 62),
        (46, 56),
        (50, 66),
        (54, 62),
        (53, 44),
        (58, 50),
        (50, 30),
    ]:
        d.line((x, y, x + 1, y - 1), "#fff5b4")
    return image


def build():
    bg, fg = sky(), lion()
    # Use the warm highlights as a stencil. Cut out the shadows to keep
    # the eye, ear and mane readable when Android applies a single tint.
    mono = Image.new("RGBA", fg.size, "white")
    mono.putalpha(fg.getchannel("R").point(lambda v: 255 if v > 120 else 0))
    # Adaptive layers include 18 dp of overscan on every side. Legacy launchers
    # and Godot use a square, opaque composite without the overscan.
    bg.resize((432, 432), Image.Resampling.NEAREST).save("art/icon_background.png")
    for key, layer in [("foreground", fg), ("monochrome", mono)]:
        sheet = Image.new("RGBA", (432, 432))
        sheet.paste(layer.resize((396, 396), Image.Resampling.NEAREST), (18, 18))
        sheet.save(f"art/icon_{key}.png")
    bg.paste(fg, mask=fg.getchannel("A"))
    bg.crop((15, 15, 93, 93)).resize((468, 468), Image.Resampling.NEAREST).save("art/icon.png")


if __name__ == "__main__":
    build()
