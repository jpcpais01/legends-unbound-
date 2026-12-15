"""Small cast-bronze instruments. Revolve a foundry profile, then project
each swing from above. An independent, damped striker follows the body."""
import numpy as np
from PIL import Image, ImageDraw

# Height from the bearing, radius. The extra ridges are moulding wires.
PROFILE = [(9,2),(11,6),(12,9),(14,12),(15,12),(16,11),(18,11),
           (19,11.8),(20,11),(23,11),(24,11.8),(25,11.2),
           (30,11.8),(35,13),(39,14.4),(40,15.6),(41,15.3),
           (43,17),(44,18.3),(45,18.3),(46,18),(48,21),
           (50,22.7),(51,22.7),(52,21.5)]
BRONZE = "241929 422535 623539 85452c a75c2e c47c3d e49d4c f5c571 ffe29c fff5ce".split()
VERDIGRIS = "131927 1a2433 183438 23484a 346665 488077 6e9a80 98b890 cddaa2 fff2b6".split()
P = np.array([[list(bytes.fromhex(c)) for c in row] for row in (BRONZE,VERDIGRIS)],dtype=np.uint8)
A = np.arange(320)*np.pi/160
Y = np.linspace(9,52,216)[:,None]
R = np.interp(Y,*zip(*PROFILE))
SLOPE = np.gradient(R[:,0],.2)[:,None]
N = np.sqrt(1+SLOPE**2)
# Dust and patina are anchored to the metal rather than the frame.
WEAR = np.sin(A*13+Y*.24)+np.sin(A*17-Y*.31)+.45*np.cos(A*33+Y*1.41)
S, C = np.sin(A), np.cos(A)
PITCH = np.radians(15)
CP, SP = np.cos(PITCH),np.sin(PITCH)


def cast(angle,small,phase):
    size = .86 if small else 1.
    # The axis runs along the projecting timber. Resolve world-space
    # normals separately so the highlights travel over the curved waist.
    sn,cs = np.sin(angle),np.cos(angle)
    def turn(x,y,z):
        along = .8*x-.6*z
        across = .6*x+.8*z
        u = across*cs+y*sn
        return .8*along+.6*u, y*cs-across*sn, -.6*along+.8*u

    def project(x,y,z):
        x,y,z = turn(x,y,z)
        return 40+size*x, 7+size*(CP*y+SP*z), size*(CP*z-SP*y)

    nx,ny,nz = turn(S/N,-SLOPE/N,C/N)
    x,y,z = project(R*S,Y,R*C)
    # A warm sky reflection and cool strip from the shadowed embrasure.
    key = np.clip(.46*nx-.73*ny+.50*nz,0,1)
    sky = np.exp(-110*(nx-.37)**2)*np.maximum(0,nz)
    strip = np.exp(-85*(nx+.82)**2)
    rim = np.clip(1.-np.abs(nz*CP-ny*SP)*5,0,1)
    value = 1.4+4.9*key+3.1*sky+3.8*strip+1.6*rim+.14*WEAR
    # Pierced trefoils, dedication band and a raised mariner's star.
    band = ((Y>20)&(Y<24))|((Y>40)&(Y<44))
    marks = band & (np.cos(A*24)>.05) & (np.abs((Y%20)-2)<1.12)
    leaves = (Y>35)&(Y<39)&(np.cos(A*12)>.63*(39-Y)-1.)
    medallion = np.abs(np.sin(A*2))*6+np.abs(Y-32)*.65
    crest = (medallion<4.2)&(Y>25)&(Y<39)
    star = (medallion<2.8)&crest
    teal = (band | ((Y>25)&(Y<40)&(WEAR>(.28 if small else 1.65)))) & ~marks
    value = np.where(band,value*.65,value)
    value = np.where(marks|leaves,value+2.6,value)
    teal = np.where(crest,star,teal)
    value = np.where(crest,np.where(star,value*.69,value+2.),value)
    value = np.where((medallion<1.38)&star,8.,value)
    value += np.where((Y>49.4)&(Y<50.6),2.,0)
    # Keep only the nearest sample at each pixel. This exposes the
    # inside of the lip when the casting tips toward the observer.
    px,py = np.rint(x).astype(int),np.rint(y).astype(int)
    index = (py*80+px).ravel()
    depth = np.full(80*80,-np.inf)
    np.maximum.at(depth,index,z.ravel())
    front = depth[index]==z.ravel()
    colors = P[teal.astype(int),np.clip(np.rint(value),0,9).astype(int)]
    pix = np.zeros((80*80,4),dtype=np.uint8)
    pix[index[front],:3] = colors.reshape(-1,3)[front]
    pix[index[front],3] = 255
    shell = Image.fromarray(pix.reshape(80,80,4))
    plate = Image.new("RGBA",(80,80))
    d = ImageDraw.Draw(plate)
    def point(x,y,z):
        u,v,_ = project(x,y,z)
        return round(u),round(v)
    def line(points,widths):
        for w,c in widths:
            d.line(points,'#'+c,w)
    # Recessed mouth, polished striker and freely hinged shank.
    d.polygon([point(21*s,51,21*c) for s,c in zip(S,C)],'#251724')
    side = phase*12
    bulb = point(.6*side,60,.8*side)
    line([point(0,20,0),bulb],[(5,'161324'),(3,'793c26'),(1,'ffd679')])
    for rad,dx,dy,color in [(5,0,0,'191423'),(4,0,0,'7e422d'),(3,1,-1,'d28940'),(1,2,-2,'fff2b0')]:
        u,v = bulb[0]+dx,bulb[1]+dy
        d.ellipse((u-rad,v-rad,u+rad,v+rad),'#'+color)
    # Canons bolted to the headstock.
    for sign in (-1,1):
        line([point(0,0,0),point(sign*5,5,0),point(sign*5,12,0)],
             [(5,'211824'),(3,'965128'),(1,'ffe399')])
    plate.alpha_composite(shell)
    d.ellipse((36,3,44,11),'#a75b2e','#211825')
    d.ellipse((38,5,42,9),'#ffedab')
    # One dark pixel around the outside, without an anti-aliased fringe.
    arr = np.array(plate)
    mask = arr[:,:,3]>0
    edge = np.logical_or.reduce([np.roll(mask,i,j) for i in (-1,1) for j in (0,1)])
    arr[edge & ~mask] = (28,21,36,255)
    return Image.fromarray(arr)


def strike(frame,small):
    # 48 samples per second. The first 16 frames lift the bell clear
    # of the striker. Metal contacts the inner lip at the apex. A short
    # recoil then settles much faster than the massive casting does.
    t = (frame-16)/48
    if t<0:
        u = frame/16
        angle = u*u*(3-2*u)
        hammer = .96*u**5
    else:
        w = 5.85 if small else 4.85
        tail = min(1.,(149-frame)/32)
        angle = (np.cos(w*t)+1.34/w*np.sin(w*t))*np.exp(-1.34*t)*tail
        hammer = .96*np.cos(8.9*t)*np.exp(-2.41*t)*tail
    return cast(angle*.34,small,hammer)


if __name__ == '__main__':
    atlas = Image.new("RGBA",(2048,80*12+4))
    for small in (0,1):
        for frame in range(150):
            atlas.paste(strike(frame,small),((frame%25)*80,(small*6+frame//25)*80))
    atlas.save('art/bells.png')
