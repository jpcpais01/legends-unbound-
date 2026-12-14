"""Render Nightfall once for the Android launcher, boot and health bezel."""
from base64 import b64decode
from functools import lru_cache
from io import BytesIO
import json
from pathlib import Path
import subprocess

from PIL import Image, ImageDraw


@lru_cache(None)
def layers():
    builder = Path(__file__).with_name("nightfall.cjs")
    data = subprocess.check_output(["node", str(builder)])
    return tuple(Image.open(BytesIO(b64decode(png))).convert("RGBA") for png in json.loads(data))


def medallion(size):
    badge = layers()[0].resize((size, size), Image.Resampling.LANCZOS)
    mask = Image.new("L", badge.size)
    ImageDraw.Draw(mask).ellipse((0, 0, size-1, size-1), 255)
    badge.putalpha(mask)
    return badge


def build():
    face, sky, helm, themed = layers()
    sky.convert("RGB").save("art/icon_background.png")
    helm.save("art/icon_foreground.png")
    themed.save("art/icon_monochrome.png")
    splash = medallion(256)
    rim = ImageDraw.Draw(splash)
    for i, c in enumerate(["743c34", "ef9841", "ffed99", "ef9841", "34192b", "100b1f"]):
        rim.ellipse((i, i, 255-i, 255-i), outline="#"+c)
    splash.save("art/icon_splash.png")
    face.resize((576, 576), Image.Resampling.LANCZOS).convert("RGB").save("art/icon.png")


if __name__ == "__main__":
    build()
