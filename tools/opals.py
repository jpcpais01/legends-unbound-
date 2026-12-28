"""Anatomical modelling tools used by the creatures in the Spire."""
import numpy as np
from math import cos,sin,pi,tau
from goldsmith import unit,along,ellipse,sample
from spectra import SHADOW,FLINT,GEM,GLOW,EYE,INLAY,HIDE,TEETH,DEEP
from raiment import cord,stone,plume


def trunk(m,mat,series,n=10,light=.0,smooth=True):
    """Loft sections in the direction of the animal's long axis."""
    grid=[]
    for x,y,z,r,h in series:
        grid.append(ellipse((x,y,z),(0,r,0),(0,0,h),n))
    m.shell(mat,grid,light,caps=True,smooth=smooth)


def crystal(m,root,peak,radius,phase=.0,color=GEM,heart=GLOW,n=5):
    """Two offset prisms, with a bright lip on the long fracture."""
    a,b=np.array(root),np.array(peak)
    x,y=along(a,b)
    x*=radius
    y*=radius*.86
    def rim(h,width):
        return ellipse(a+(b-a)*h,width*x,width*y,n,phase)
    foot=rim(.0,.56)
    belt=rim(.253,.97)
    brim=rim(.728,1.)
    tip=b+x*.147-y*.092
    for i in range(n):
        k=(i+1)%n
        bump=(.019,.15,-.13,-.057,.042,.116)[i]
        m.quad(color,foot[i],foot[k],belt[k],belt[i],bump-.141)
        m.quad(color,belt[i],belt[k],brim[k],brim[i],bump+.032)
        m.tri(heart,tip,brim[i],brim[k],bump+.236)
        if i%2==0:
            s=.058 if i==0 else .094
            m.quad(heart,belt[i],belt[i]*(1.-s)+belt[k]*s,brim[i]*(1.-s)+brim[k]*s,brim[i],.264)
    if radius>4.5:
        corner=brim[1]+x*.032
        m.tri(heart,corner,corner*.77+brim[2]*.23,.54*corner+.46*belt[1],.362)
        cord(m,heart,[belt[1]+y*.053,corner,tip],[.46,.63,.1],.212,n=4)
        m.tri(color,.44*brim[3]+.56*belt[4],brim[3],belt[3],-.161)


def eye(m,center,normal,right,w,h,glow=EYE,pupil=True):
    """Socket, arc of light under the upper lid, then a vertical pupil."""
    p=np.asarray(center)
    d=unit(np.array(normal))
    up=unit(np.cross(right,d))
    across=np.cross(d,up)
    def ring(u,r,z):
        return ellipse(p+d*z,w*across*u,h*up*r,8)
    m.shell([SHADOW,glow,glow],[ring(1.23,1.34,-.67),ring(1.03,1.,.51),
             ring(.83,.81,1.03),ring(.48,.57,1.18)],.226)
    m.fan(glow,ring(.49,.59,1.19),.457,p+d*1.42)
    if pupil:
        m.fan(SHADOW,ring(.113,.91,1.50),-.11,p+d*1.74)
    q=p+d*1.75+across*w*.26+up*h*.16
    m.tri(glow,q+up*.43,q+across*w*.49,q-up*.93,.54)


def tuft(m,tone,base,control,tip,radius,depth,bright=None,shine=.0):
    """A pointed tuft of hair with a curved ridge running to its tip."""
    p,q,r=np.array(base),np.array(control),np.array(tip)
    a=unit(np.cross(np.subtract(r,p),depth))
    if np.linalg.norm(a)<.99:a=along(p,r)[0]
    b=unit(np.cross(a,r-p))
    if np.dot(b,depth)<.0:b=-b
    u=ellipse(p,a*radius*.68,b*radius*.49,5)
    v=ellipse(q,a*radius,b*radius*.61,5)
    m.shell(tone,[u,v],shine)
    m.fan(tone,v,shine+.022,r)
    if bright is not None:
        m.tri(bright,v[1]+b*.28,v[1]*.69+v[2]*.31+b*.29,r,.093+shine)


def flame(m,k,start,end,r,bend=(0.,0.,0.),light=.0):
    a,b=np.array(start),np.array(end)
    pts=sample([a,.54*a+.46*b+bend,b],4)
    m.tube(k,pts,[r*.84,r,r*.79,r*.55,.116],n=6,light=light,caps=False)
