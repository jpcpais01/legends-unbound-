"""Light the exact surviving metal of each floor, using the same survey."""
import json
import numpy as np
from PIL import Image, ImageFilter

from paving import details, COURTS, NESTS, ART, iso, ANCHOR


def gild(marks):
    sheet = Image.new("RGB", (1516, 1344))
    areas = [None]*len(COURTS+NESTS)
    px = py = 2
    extent = 0
    radii = (364, 207, 204, 207, 318, 123, 163, 209, 116, 116, 116)
    for i in sorted(range(len(radii)),key=lambda j:-radii[j]):
        r = radii[i]
        site = (COURTS+NESTS)[i]
        cx, cy = iso(*site[:2])
        x = cx-r
        y = cy-(r+1)//2
        w, h = 2*r, (r+1)//2*2
        if px+w+2 >= sheet.width:
            px = 2
            py += extent+4
            extent = 0
        assert py+h+2 < sheet.height
        tone = np.array(marks.crop((x,y,x+w,y+h)).convert("L"),dtype='f')
        metal = np.clip((tone-85.)/77.,0.,1.)
        if i==0:
            # Beyond the broken compass and the brass clock there are other,
            # still dormant rooms. Never draw their survey lines here.
            dy, dx = np.ogrid[-h//2:h//2,-w//2:w//2]
            mask = (np.hypot(dx+241,(dy-14)*2)<105)|(np.hypot(dx-65,(dy-20)*2)<264)
            metal *= mask
        glow = np.asarray(Image.fromarray(np.uint8(metal*255)).filter(ImageFilter.GaussianBlur(2.4)))/255.
        light = np.minimum(.995, metal*.77+glow*.84)
        dy, dx = np.ogrid[-h//2:h//2,-w//2:w//2]
        ring = np.hypot(dx,2.*dy)/r
        angle = np.arctan2(2*dy,dx)/(np.pi*2)+.5
        encoded = np.stack((light,np.clip(ring,0,1),angle),axis=-1)
        out = np.uint8(np.round(encoded*255.))
        out[light<.001,:]=0
        sheet.paste(Image.fromarray(out),(px,py))
        areas[i]=[px,py,w,h,x-ANCHOR[0],y-ANCHOR[1]]
        extent=max(extent,h)
        px += w+4
    sheet.crop((0,0,sheet.width,py+extent+2)).save(ART/'filigree.png')
    (ART/'filigree.json').write_text(json.dumps(areas,separators=(',',':'))+'\n')


if __name__=="__main__":
    gild(details())
