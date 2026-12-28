"""Light the courier and their appointed armour from the terrace."""
from functools import lru_cache
from math import sin, cos
import numpy as np
from PIL import Image
from scipy.ndimage import maximum_filter
import cameo
import goldsmith as g
import jointwork as j
import raiment

YAW=-.27
DOWN=.104
ZOOM=2.23
ANCHOR=(106.,317.)
EYE=np.array([(cos(YAW),sin(YAW)*sin(DOWN),sin(YAW)*cos(DOWN)),
              (-sin(YAW),cos(YAW)*sin(DOWN),cos(YAW)*cos(DOWN)),
              (0.,-cos(DOWN),sin(DOWN))])

def waiting(t,slot):
    turn=sin(t)
    lean=cos(2*t+.2)
    root=np.array([.89*turn,.93,46.2+.22*lean])
    twist=-.564+.063*sin(t-.25)
    neck=root+np.array([-2.81+.63*turn,-.27+.29*lean,26.01+1.23*sin(t-.92)])
    skull=neck+np.array([2.77+.51*lean,.24,15.46+.33*sin(t-.76)])
    rig=j.Skeleton(slot)
    # Back foot on the cobbles, leading foot one step higher.
    swivel=-.262
    rig.plant(1,root+j.rot(swivel)@(.0,5.63,-1.),(-18.8,7.77,.0),.0,.62,.0,.0,.0)
    rig.plant(-1,root+j.rot(swivel)@(.0,-5.63,-1.),(21.3,-4.1,6.51),.0,.197,.0,.0,.0)
    rig.joints[j.LEFT_BOOT,:,:3]=j.rot(.064)
    shift=rig.balance()
    rig.body(root+shift,neck+shift,skull+shift,.426+.158*sin(2*t-.37),2*t,twist,swivel,
             .0,.0,.06,.02,.0,turn)
    rig.pads[-1]=neck+shift+np.array([-9.7,-8.7,1.72])
    rig.pads[1]=neck+shift+np.array([8.15,9.3,-3.51])
    # Lift the head. Look over the right shoulder and let the tip of
    # the hood move a fraction behind.
    yaw=.884+.148*sin(t+.71)
    nod=.030*cos(t-.26)+.015*sin(2*t+.17)
    head=j.rot(yaw,-.053+nod,-.061+.027*sin(t))
    rig.put(j.HOOD,skull+shift,head)
    rig.joints[j.CHEST,:,:3]=rig.joints[j.CHEST,:,:3]@np.diag([1.068,1.166,1.])
    rig.put(j.COIF,skull+shift,head@j.rot(.069*sin(2*t-.34),.097*sin(2*t)))
    rig.knot=skull+shift+head@(-10.2,-.52,-8.63)
    # The right wrist rolls with the weapon. In the portrait the sword
    # leans away, giving the pommel and curled fingers a clear read.
    angle=.733+.063*sin(t-.76)+.016*sin(2*t+.45)+[.0,-.031,.025][slot]
    pitch=-.61+.108*sin(t+.38)+.032*sin(2.*t-.45)
    roll=.051+.453*sin(t-.54)+.095*cos(2*t+.093)
    hand=cameo.compass(angle,pitch,roll)
    wrist=neck+shift+np.array((29.26+.84*sin(t-.43),24.55+1.32*sin(t-.07),-23.56+.91*turn))
    rig.hilt=EYE@hand.T
    rig.put(j.BLADE,wrist,rig.hilt)
    rig.put(j.HAND,wrist,rig.hilt)
    shoulder=rig.pads[1]
    elbow,across=j.bend(shoulder,wrist,(-.52,-.64,-1.73),18.6)
    rig.put(j.SLEEVE,elbow,j.lengthwise(shoulder,elbow,across,18.6))
    rig.put(j.ARM,wrist,j.lengthwise(elbow,wrist,across,18.6))
    rig.put(j.SHOULDER,shoulder,j.rot(-.18,.0,-.17))
    rig.arm(-1,root+shift+(-8.74,-11.6,-.38),0,False,.0,.0)
    for shoulder in (j.SHOULDER,j.LEFT_SHOULDER):rig.joints[shoulder,:,:3]*=1.085
    return rig

@lru_cache(maxsize=7)
def garment(slot):
    model=raiment.model() if slot<0 else raiment.appointment(slot)
    unique,index=np.unique(np.round(np.concatenate(model.triangles),6),axis=0,return_inverse=True)
    g.chase(unique,index)
    return unique[index].reshape(-1,3,10)

def sketch(tri,bones,box):
    w,h=box[2]-box[0],box[3]-box[1]
    places=bones[np.rint(tri[:,0,6]).astype(int)]
    frame=places[:,:,:3].transpose(0,2,1)@EYE
    v=tri[:,:,:3]@frame+(places[:,:,3]@EYE)[:,None,:]
    v*=ZOOM
    v[:,:,:2]+=np.array(ANCHOR)-box[:2]
    x,y,f,weight,d=cameo.barycentric(v,w,h)
    datum=(tri[f]*weight[:,:,None]).sum(axis=1)
    n=(datum[:,None,3:6]@frame[f])[:,0,:]
    n/=np.maximum(1e-8,np.linalg.norm(n,axis=1))[:,None]
    n*=np.where(n[:,2:]<.0,-1.,1.)
    depth=np.full((h,w),-1000.)
    depth[y,x]=d
    return depth,x,y,d,n,datum

LUT=np.frombuffer(g.palette(),dtype=np.uint8).reshape(-1,32,8,4)
def shade(sample,slot,t):
    depth,x,y,d,n,data=sample
    metal=np.rint(data[:,7]).astype(int)
    # Palette steps. Three local lamps and a silver edge.
    rear=np.clip(n@[.69,-.61,-.32],0.,1.)
    face=np.clip(n@[.49,-.43,.76],0.,1.)
    dusk=np.clip(n@[-.46,-.16,.83],0.,1.)
    gather=np.maximum(.0,n@[-.37,.82,.39])
    light=.075+.383*rear+.207*face+.123*dusk+.063*gather
    reflection=n@[.719,-.46,.521]
    light+=np.exp(-((reflection-.87)*32.)**2)*.164
    light+=.185*(1.-n[:,2])**2+data[:,8]
    light-=.042*(data[:,6]!=0)
    blade=data[:,6]==0
    glove=data[:,6]==j.HAND
    light[glove]+=.103
    light[blade]+=.142+np.exp(-((data[blade,0]-37-54.*sin(t-.67))/7.47)**2)*.29
    lit=np.clip(np.floor(light*8.),0,7).astype(int)
    paint=LUT[slot,metal,lit,:3].astype(float)
    paint+=np.array([69.,158.,149.])*rear[:,None]**2
    paint+=np.array([56.,28.,21.])*gather[:,None]**4
    paint+=np.array([64.,21.,41.])*np.maximum(.0,n[:,0]*-1.)[:,None]**4
    up=(np.roll(depth,1,axis=0)[y,x]<d-5.)
    right=(np.roll(depth,-1,axis=1)[y,x]<d-7.)
    left=(np.roll(depth,1,axis=1)[y,x]<d-7.)
    outer=(np.roll(depth,-2,axis=1)[y,x]<-999.)
    paint+=np.array([71.,158.,174.])*(right*.73+up*.58+outer*.36)[:,None]
    paint+=np.array([111.,29.,57.])*left[:,None]
    # Light from the nave catches the shoulder turned toward it and
    # the ripples of cloth. The hood shades the unlit eye socket.
    seen=np.clip((x-103.)*.019,.0,1.)
    upper=np.exp(-((y-53.)/68.)**2)
    brush=np.clip((np.roll(depth,-1,axis=1)[y,x]<d-3.1)*.34+outer*.44+rear*.78+up*.37,.0,1.)
    paint+=np.array([35.,76.,82.])*(seen*brush)[:,None]
    paint+=np.array([18.,27.,21.])*(upper*face)[:,None]
    wall=maximum_filter(depth,size=3)[y,x]-d
    paint*=1.-np.clip((wall-2.31)/(3.91*ZOOM),.0,.701)[:,None]
    out=np.zeros((*depth.shape,4),dtype=np.uint8)
    out[maximum_filter(depth,size=3)>-999]=(9,7,26,255)
    # Snap the reflected hues into five-bit channels before packing.
    # This holds faint gradients steady as the torso breathes.
    swatch=np.rint(np.clip(paint,0,255)*(31./255.))
    out[y,x,:3]=np.uint8(np.rint(swatch*(255./31.)))
    out[y,x,3]=255
    return out


# The upper part of the blade and the pommel can move across both
# shoulder and cuff. Test in camera space before choosing an atlas.
BOX=(0,53,324,349)
COAT=(20,69,199,332)
ARM=(102,131,319,344)


def compose(a,b):
    ad,ax,ay,z,n,m=a
    bd,bx,by,v,u,l=b
    keep=z>bd[ay,ax]
    take=v>=ad[by,bx]
    return (np.maximum(ad,bd),np.r_[ax[keep],bx[take]],np.r_[ay[keep],by[take]],
            np.r_[z[keep],v[take]],np.r_[n[keep],u[take]],np.r_[m[keep],l[take]])


def page(pixels,box):
    image=Image.fromarray(pixels)
    x,y,r,b=box
    a,c,d,e=image.getbbox()
    assert x<a+BOX[0] and y<c+BOX[1] and r>d+BOX[0] and b>e+BOX[1],(image.getbbox(),box)
    return image.crop((x-BOX[0],y-BOX[1],r-BOX[0],b-BOX[1]))


def photo(point):
    return point@EYE[:,:2]*ZOOM+ANCHOR


def sitting(t):
    poses=[waiting(t,i) for i in range(3)]
    robe=garment(-1)
    right=robe[:,0,6]==j.HAND
    common=sketch(robe[~right],poses[0].joints,BOX)
    dressed=[]
    arms=[]
    # Only the outside of this sleeve may cover the hilt. None of the
    # appointments can move the wrist or the silken knot.
    for slot in range(6):
        ornaments=sketch(garment(slot),poses[0].joints,BOX)
        body=compose(common,ornaments)
        dressed.append(page(shade(body,slot,t),COAT))
    marks=[list(np.round(photo(p),2)) for p in (poses[0].knot,poses[0].joints[j.HAND,:,3])]
    for k,pose in enumerate(poses):
        press=np.concatenate([robe[right],cameo.dies()[k]])
        front=sketch(press,pose.joints,BOX)
        glove=shade(front,0,t)
        # Recess whichever part is behind the elbow at this instant.
        glove[maximum_filter(front[0],size=3)<common[0]]=0
        arms.append(page(glove,ARM))
        axis=pose.hilt[:,0]*cameo.LENGTHS[k]
        tip=photo(pose.joints[j.BLADE,:,3]+axis)
        marks.append([*np.round(tip,2),round(float((axis@EYE)[2]*ZOOM),3)])
    return dressed,arms,marks
