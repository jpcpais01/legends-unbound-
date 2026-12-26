"""Trim irregular poses into horizontal runs, then shelf-pack losslessly.
A long pointed weapon or wide-draped sleeve never needs a full empty canvas.
"""
from pathlib import Path
import math
from PIL import Image


def indexed(image,path,palette):
    # A paletted PNG would be expanded to RGBA on import. One byte per
    # actual pixel plus a small shared table preserves every color exactly.
    from vestments import dye
    dye(palette)
    Image.frombytes("L",image.size,image.tobytes()).save(path,compress_level=8)


class Sheets:
    def __init__(self, path, width=4032, pal=None, strip=21):
        self.path=Path(path)
        self.w=width
        self.pal=pal
        self.frames=[]
        self.pieces=[]
        self.splits={}
        self.shared=[]
        self.strip=strip

    def append(self,image,anchor,extra):
        """One pose uses one to six regions of a shared texture. Reuse an
        unsplit rect when the empty corners would save less than 15 percent.
        """
        mask=image if image.mode=="P" else image.getchannel('A')
        bounds=mask.getbbox()
        x,y,r,b=bounds
        # The source material must have room to spare around every pose.
        assert min(x,y,image.width-r,image.height-b)>=1,(self.path,len(self.frames),bounds)
        boxes=[]
        for top in range(y,b,self.strip):
            z=mask.crop((x,top,r,min(b,top+self.strip))).getbbox()
            if z:
                l=x+z[0]
                u=x+z[2]
                last=top+z[3]
                if boxes and abs(l-boxes[-1][0])+abs(u-boxes[-1][2])<8:
                    a,t,c,_=boxes[-1]
                    boxes[-1]=(min(l,a),t,max(c,u),last)
                else:
                    boxes.append((l,top+z[1],u,last))
        area=sum((c-a+2)*(d-t+2) for a,t,c,d in boxes)
        if area>(r-x)*(b-y)*.85:
            boxes=[bounds]
        parts=[]
        for rect in boxes:
            x0,y0,x1,y1=rect
            part=[0,0,x1-x0,y1-y0,x0-anchor[0],y0-anchor[1],0]
            piece=image.crop(rect)
            # Successive breaths, blinks and weight shifts can share a row
            # even when the feet or hand move. Compare every byte, preserving
            # the individual offset of each strip from its own foot origin.
            if self.path.name=="hero.png":
                key=piece.size,piece.tobytes()
                twin=self.splits.get(key)
                if twin is not None:
                    self.shared.append((part,twin))
                else:
                    self.splits[key]=part
                    self.pieces.append((piece,part))
            else:
                self.pieces.append((piece,part))
            parts.append(part)
        self.frames.append((extra,parts))

    def store(self):
        def newpage():return Image.new("P" if self.pal else "RGBA",(self.w,4096))

        def write(sheet,page,height):
            im=sheet.crop((0,0,self.w,height))
            path=self.path.with_name(self.path.stem+(str(page) if page else "")+".png")
            channels=1 if self.pal else 4
            print(path.name,im.size,round(height*self.w*channels/1048576,1),"MiB")
            if self.pal:
                indexed(im,path,self.pal)
            else:
                im.save(path,compress_level=7)
        sheet=newpage()
        page=0
        x=y=1
        high=0
        for image,part in sorted(self.pieces,key=lambda p:(-p[0].height,-p[0].width)):
            if x+image.width+1>self.w:
                y+=high+2
                high=0
                x=1
            if y+image.height+1>4096:
                write(sheet,page,y-1)
                page+=1
                x=y=1
                high=0
                sheet=newpage()
            sheet.paste(image,(x,y))
            part[0],part[1],part[6]=x,y,page
            x+=image.width+2
            high=max(high,image.height)
        write(sheet,page,y+high+1)
        for dest,twin in self.shared:
            dest[0],dest[1],dest[6]=twin[0],twin[1],twin[6]
        return [[*extra,[n for p in parts for n in p]] for extra,parts in self.frames]
