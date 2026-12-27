"""Store the hand-painted atlases as exact eight-bit indices.

No quantization. The generator fails if a drawing uses a 257th RGBA
value. Each source PNG carries its own ink in a text chunk. The shared
ink texture is the only table needed by the running game.
"""
from pathlib import Path
import zlib
import struct
import zstandard
import numpy as np
from PIL import Image, PngImagePlugin

ART=Path(__file__).resolve().parents[1]/'art'
PAGES=('beasts','omens','guides','iona','oryn','zephyr','fletching','lumen','regrowth','canticle','squall','dispatch','visitors','waltz','firebird')
ARCHIVE=('lumen','visitors')
COLORS='StarfallPalette'
CHECK='StarfallDrawingCRC'


def palette(source):
    raw=bytes.fromhex(source.info[COLORS])
    assert len(raw)%4==0 and 4<=len(raw)<=1024
    return np.frombuffer(raw.ljust(1024,b'\0'),dtype=np.uint8).reshape((256,4))


def alpha(key):
    with Image.open(ART/(key+'.png')) as im:
        if im.mode=='RGBA':
            return im.getchannel('A')
        return im.point(palette(im)[:,3].tolist())


def expand(source):
    rgba=palette(source)
    assert source.mode=='L'
    pixels=rgba[np.asarray(source)]
    assert int(source.info[CHECK],16)==zlib.crc32(pixels)
    return pixels


def table():
    inks=np.zeros((len(PAGES),256,4),dtype=np.uint8)
    for i,stem in enumerate(PAGES):
        path=ART/(stem+'.png')
        if not path.exists():continue
        with Image.open(path) as source:
            if source.mode=='L':inks[i]=palette(source)
    return Image.fromarray(inks)


def archive(stem,source):
    """Send long sequences to the same plain L8 reader as the Courier's art."""
    if stem not in ARCHIVE:return
    assert source.mode=='L'
    pixels=source.tobytes()
    target=ART/f'{stem}_ink.folio'
    if target.exists() and decode(target)==(source.size,pixels):return
    blob=zstandard.ZstdCompressor(level=20,write_checksum=True).compress(pixels)
    target.write_bytes(struct.pack('<II',*source.size)+blob)
    assert decode(target)==(source.size,pixels)


def decode(file):
    header=file.read_bytes()
    w,h=struct.unpack_from('<II',header)
    result=zstandard.ZstdDecompressor().decompress(header[8:],max_output_size=w*h)
    assert len(result)==w*h
    return (w,h),result


def publish(sheet,stem):
    assert stem in PAGES and sheet.mode=='RGBA'
    # Flat integer words avoid the working memory cost of sorting long
    # arrays of little tuples. Order is independent of host byte order.
    words=np.frombuffer(sheet.tobytes(),dtype='<u4')
    used,lookup=np.unique(words,return_inverse=True)
    assert len(used)<=256,(stem,len(used))
    raw=used.astype('<u4',copy=False).tobytes()
    assert raw[:4]==bytes(4)
    indices=lookup.reshape(sheet.height,sheet.width).astype(np.uint8)
    data=PngImagePlugin.PngInfo()
    data.add_text(COLORS,raw.hex(),zip=True)
    data.add_text(CHECK,'%08x'%zlib.crc32(words))
    dest=ART/(stem+'.png')
    Image.fromarray(indices).save(dest,pnginfo=data,compress_level=8)
    with Image.open(dest) as source:
        assert expand(source).tobytes()==sheet.tobytes()
        archive(stem,source)
    table().save(ART/'pigment.png',compress_level=8)
    print(stem,len(used),'inks. %.2f MiB resident.'%(indices.nbytes/1048576))


if __name__=='__main__':
    for name in PAGES:
        with Image.open(ART/(name+'.png')) as original:
            if original.mode=='RGBA':publish(original,name)
            else:
                expand(original)
                archive(name,original)
    table().save(ART/'pigment.png',compress_level=8)
