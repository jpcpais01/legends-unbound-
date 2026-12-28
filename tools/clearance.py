"""Final blocking of the sword arm, before the rig is bound to the book.

The choreography supplies contact, timing and footwork. Fit small corrections
to the whole phrase at once so the pommel, the two guards, the flukes and the
free hand clear the moving body. There is no view or screen in this solve.
It runs only when making the assets.
"""
import numpy as np
from scipy import sparse
from scipy.sparse.linalg import spsolve
from scipy.spatial.transform import Rotation
import jointwork as j
import motion

# Distances in model units. X is the weapon's axis. Use a short string of
# beads per feature, well inside the bevel, so that a grazing touch is legal.
def envelope(slot):
    x=(-17.,-16.8,-22.7)[slot]
    points=[(x,0,0,(3.94,3.8,4.52)[slot]),(.67*x,0,0,2.24),
            (-7.7,0,0,2.27),(8.7,0,0,(5.,4.7,6.)[slot])]
    wings=[[(5,5,0,2.1),(8,9.7,-.5,2.),(13.9,12.1,0,1.3)],
           [(6.7,6,0,2.1),(12.3,9,0,2.),(18,11,0,1.),
            (9,5,5,1.9),(9,5,-5,1.9)],
           [(8.2,8,0,3.28),(7,11.3,-.48,2.86),(2.8,15.1,-1.61,2.65),
            (-1.6,15.2,-1.72,1.97),(-3.6,12.4,-.48,1.)]]
    for s in (-1,1):
        for a,b,c,d in wings[slot]:points.append((a,b*s,c*s,d))
    if slot==1:
        points.extend([(5,6,3,1.6),(2,9,4,1.8),(-3.5,11,4,1.9),
                       (-9,10,3,1.8),(-12.4,6,1,1.75)])
    # Edge, fuller and spine. The back of the falchion has a high step.
    for i in range(8):
        u=15.+8.*i
        radius=[4.02,3.1,4.72][slot]*(1.-max(.0,(u-32.)/63.))
        points.append((u,0,0,radius))
        if slot==2:
            points.extend([(u,min(9.,3.+i*1.65),0,2.74),(u,-5.7,0,2.71)])
    return np.array(points)


def dot(a,b):
    return np.einsum('ij,ij->i',a,b)[:,None]


def length(a):
    return np.sqrt(np.maximum(1.e-10,dot(a,a)))


def along(a):
    return a/length(a)


class Arm:
    """A fixed elbow can flip or break when a lifted grip changes planes.
    Transport its old pole around the reach, then swivel on that circle."""
    def __init__(self,joints,k):
        self.shoulder=joints[:,k+2,:,3]
        self.hand=joints[:,k+1,:,3]
        self.dir=along(self.hand-self.shoulder)
        self.pole=along(joints[:,k,:,3]-(self.shoulder+self.hand)*.5)

    def bend(self,hand,turn):
        axis=along(hand-self.shoulder)
        pole=self.pole
        tangent=np.cross(self.dir,axis)
        across=np.cross(tangent,pole)
        pole=pole+across+np.cross(tangent,across)/np.maximum(.05,1.+dot(axis,self.dir))
        pole=along(pole-dot(pole,axis)*axis)
        pole=pole*np.cos(turn)+np.cross(axis,pole)*np.sin(turn)
        upper=hand-axis*np.minimum(37.1,length(hand-self.shoulder))
        delta=hand-upper
        elbow=upper+.5*delta+np.sqrt(np.maximum(.001,18.6**2-.25*dot(delta,delta)))*pole
        return elbow


def matrix(clips):
    # First and second differences of the correction, including the wrap
    # of gait cycles, and the handoffs into and out of shared clips.
    rows=[]
    neighbors=[]
    def add(f):
        neighbors.extend(zip(f,f[1:]))
        for a,b in zip(f,f[1:]):rows.append(((a,1.66),(b,-1.66)))
        for a,b,c in zip(f,f[1:],f[2:]):rows.append(((a,3.2),(b,-6.4),(c,3.2)))
    for state,clip in clips.items():
        cyclic=state in ('idle','run','walk','rest') or str(state).startswith(('carry','step'))
        path=clip.copy()
        if cyclic:path+=clip[:2]
        if isinstance(state,tuple):
            n,foot=state
            next_key=motion.STEPS[n]+motion.OFFSET[n]
            path+=clips[motion.MOVES[n]][next_key:next_key+2]
            if foot==2:path=[clips['rest'][-1]]+path
        if str(state).startswith('link'):
            i=int(state[-1])
            path=[clips[i][14*motion.SUB]]+path+[clips[i+1][6*motion.SUB]]
        add(path)
    for chain in [['step1','step2','walk'],['walk']+['carry'+str(n) for n in range(1,7)]+['run']]:
        for f in range(12):
            add([clips[name][round(f*len(clips[name])/12)%len(clips[name])] for name in chain])
    neighbors=np.unique(neighbors,axis=0).T
    a,b,w=zip(*((i,k,v) for i,line in enumerate(rows) for k,v in line))
    n=sum(map(len,clips.values()))
    d=sparse.csr_matrix((w,(a,b)),shape=(len(rows),n))
    return (sparse.eye(n)+d.T@d).tocsr(),neighbors


class Fit:
    def __init__(self,slot):
        self.slot=slot
        self.clips={}
        self.rigs=[]
        self.timing=[]
        for state,n in motion.STATES:
            self.clips[state]=list(range(len(self.rigs),len(self.rigs)+n))
            for i in range(n):
                t=motion.at_time(state,n,i)
                self.timing.append((state,i,t))
                self.rigs.append(motion.solve(state,t))
        joints=np.array([r.joints for r in self.rigs],float)
        self.tangent=joints[:,0,:,:3]
        self.right=Arm(joints,j.SLEEVE)
        self.left=Arm(joints,j.LEFT_SLEEVE)
        # Lead an extension with the elbow out. If the elbow is down
        # behind the hilt, a brisk turn of the edge passes exactly
        # through the forearm between two otherwise clean keyframes.
        for i,(state,_,t) in enumerate(self.timing):
            if not isinstance(state,int):continue
            u=motion.pulse(t,.214,.38,.586)
            axis=self.right.dir[i]
            pole=np.array([.18,1.,.04])
            side=j.unit(pole-axis*np.dot(axis,pole))
            u*=.78
            self.right.pole[i]=j.unit((1.-u)*self.right.pole[i]+u*side)
            if self.rigs[i].support>.0:
                other=self.left.dir[i]
                pole=np.array([.22,-1.,-.26])
                side=j.unit(pole-other*np.dot(other,pole))
                w=u*self.rigs[i].support
                self.left.pole[i]=j.unit((1.-w)*self.left.pole[i]+w*side)
        self.bow=np.array([r.support for r in self.rigs])[:,None]
        self.reach=motion.edgework.LENGTHS[slot]
        self.span=10.4 if slot==2 else 9.64
        self.plant=np.array([(state=='nova' and .345<=t<=.765) for state,i,t in self.timing])[:,None]
        self.nail=np.array([r.point for r in self.rigs])
        self.full=np.array([r.grip for r in self.rigs])
        self.bind=envelope(slot)
        self.m=self.bind.shape[0]
        self.body(joints)
        # Nudges are measured in units of grip travel, local wrist roll,
        # pitch/yaw, free-hand travel and the two elbow swivels.
        self.scale=np.tile([3.,3.,3.,.123,.067,.067,3.7,3.7,3.7,.176,.176],(len(joints),1))
        self.ankle=np.zeros((len(joints),1))+2.6
        for row,(state,i,t) in enumerate(self.timing):
            if isinstance(state,int):
                active=motion.pulse(t,.24,.38,.55)
                self.scale[row,:3]*=1.-.85*active
                self.scale[row,3:6]*=1.-.86*active
                if i==10*motion.SUB:
                    # Hand and point must pass through the authored contact.
                    # Let both elbows and the wrist turn under the strike.
                    self.scale[row,:3]=0.
                    self.scale[row,4:6]=0.
            if state in ['kindle','rest'] or (isinstance(state,tuple) and state[1]==2 and i==0):
                self.scale[row,6:9]=.0
            if state=='nova' and .30<t<.785:self.ankle[row]=-99.
        self.ties={self.clips['link'+str(i)][k]:self.clips[i+side][at*motion.SUB]
                   for i in range(2) for k,side,at in [(0,0,15),(-1,1,5)]}
        for action in motion.EASED:self.ties[self.clips[(action,2)][0]]=self.clips['rest'][0]
        self.ties[self.clips['through'][-1]]=self.clips['run'][4]
        self.ties[self.clips['kindle'][8]]=self.clips['rest'][0]
        self.keys=np.array([self.ties.get(i,i) for i in range(len(joints))])
        self.filter,self.edges=matrix(self.clips)
        left,right=self.edges
        self.rails=(self.centres[left]+self.centres[right])*.5
        self.shoulder=self.right.shoulder[left]
        self.end_shoulder=self.right.shoulder[right]
        self.seat=self.centres[left,6:22]
        self.end_seat=self.centres[right,6:22]

    def body(self,joints):
        points=[]
        radius=[]
        def sample(joint,r,*heights):
            for h in heights:
                points.append(joints[:,joint,:,3]+h*joints[:,joint,:,2])
                radius.append(r)
        sample(j.HOOD,11.83,.64)
        sample(j.HIPS,7.77,.0)
        sample(j.CHEST,8.85,7.,14.,21.,25.)
        for knee in [j.THIGH,j.LEFT_THIGH]:
            sample(knee,5.46,0.,6.,12.,18.,22.)
            sample(knee+1,4.29,1.,8.,15.)
        for shoulder in [j.SHOULDER,j.LEFT_SHOULDER]:sample(shoulder,6.8,.0)
        # A single connected volume under the belt keeps the pommel
        # on the outside as a swing comes back across the thighs.
        points.append(.5*(points[8]+points[16]))
        radius.append(9.8)
        self.centres=np.stack(points,axis=1)
        self.tunic=np.asarray(radius)
        self.tunic[22:24]=3.89
        # Lower and upper arm on each side, then the closed left hand.
        self.padding=np.asarray(radius+[4.,4.45,4.62,4.37,4.6]*2+[4.62])[None,None,:]+self.bind[None,:,3:4]
        self.padding=np.broadcast_to(self.padding,(len(joints),self.m,self.padding.shape[-1])).copy()
        # A braced hand belongs on the grip. Allow contact with its cord.
        self.padding[:,:3,-1]*=np.clip(1.-1.4*self.bow,.0,1.)

    def lift(self,x):
        d=x*self.scale
        hand=self.full+d[:,:3]
        shoulder=self.right.shoulder
        reach=length(hand-shoulder)
        hand=shoulder+along(hand-shoulder)*np.clip(reach,9.,37.1)
        basis=self.tangent@Rotation.from_rotvec(d[:,3:6]).as_matrix()
        edge=basis[:,:,0]
        # Hold a planted point still while the sword sinks and rises.
        edge=np.where(self.plant,along(self.nail-hand),edge)
        side=along(np.cross(basis[:,:,2],edge))
        basis=np.stack([edge,side,np.cross(edge,side)],axis=2)
        shift=hand-self.full-self.span*(edge-self.tangent[:,:,0])
        free=self.left.hand+shift*self.bow+(1.-self.bow)*d[:,6:9]
        r=length(free-self.left.shoulder)
        left=self.left.shoulder
        free=left+along(free-left)*np.clip(r,8.,37.1)
        left_hand=hand-edge*self.span
        free=np.where(self.bow>=.9999,left_hand,free)
        a=self.right.bend(hand,d[:,9:10])
        b=self.left.bend(free,d[:,10:11])
        return hand,basis,a,free,b,reach,r

    def residual(self,x,contacts=None):
        hand,basis,a,free,b,reach,r=self.lift(x)
        n=len(x)
        def arm(grip,elbow,shoulder):
            return [grip+(elbow-grip)*u for u in (.45,.71,1.)]+[
                elbow+(shoulder-elbow)*u for u in (.34,.68)]
        arms=arm(hand,a,self.right.shoulder)+arm(free,b,self.left.shoulder)+[free]
        centers=np.concatenate([self.centres,np.stack(arms,axis=1)],axis=1)
        steel=hand[:,None,:]+self.bind[None,:,:3]@basis.transpose(0,2,1)
        if contacts is None:
            v=steel[:,:,None,:]-centers[:,None,:,:]
            outside=np.einsum('abcd,abcd->abc',v,v)-self.padding**2
            contacts=np.nonzero(outside<.05)
        frames,weapon,part=contacts
        pad=self.padding[contacts]
        separation=length(steel[frames,weapon]-centers[frames,part]).ravel()
        # Keep a corridor for the handle down the outside of the wrist
        # and a legal elbow bend at extension. Keep the point off stone.
        edge=basis[:,:,0]
        turn=dot(edge,hand-a)/18.6
        extent=hand[:,2:]+edge[:,2:]*self.reach
        wrist=np.maximum(.0,turn-.785)+np.minimum(.0,turn+.462)
        bend=free-self.left.shoulder
        lock=np.maximum(.0,reach-37.1)
        stretch=np.maximum(.0,r-37.1)
        over=length(bend)-37.1
        close=length(free-hand)
        torso=length(free-self.centres[:,0])
        limits=np.hstack([.56*lock,.93*stretch,4.62*np.maximum(.0,over),
            1.94*np.maximum(.0,self.ankle-extent),32.*wrist,
            1.2*np.maximum(.0,9.3-close),1.2*np.maximum(.0,15.-torso),
            1.67*np.maximum(.0,12.-r),1.67*np.maximum(.0,11.-reach)])
        fists=np.stack([hand,free],axis=1)
        offsets=fists[:,:,None,:]-self.centres[:,None,:,:]
        gap=np.sqrt(1.e-8+np.einsum('ijkl,ijkl->ijk',offsets,offsets))
        clear=np.maximum(.0,self.tunic+4.38-gap)
        clear[:,0,22]=.0
        clear[:,1,23]=.0
        limits=np.hstack([limits,3.8*clear.reshape(len(hand),-1)])
        weight=np.where(part==0,4.12,3.32)
        penalty=weight*np.maximum(.0,pad-separation)
        # Save positions for the short segment to the next key. The
        # swept pommel can travel inside a leg even if both endpoints
        # are clear. A braced hand can make the same crossing on release.
        markers=np.stack([hand,free,a,b,steel[:,0]],axis=1)
        return limits,penalty,contacts,markers

    def crossings(self,first,last):
        # Each span depends on exactly two poses. Constrain the motion
        # of the elbows at extension and at a change of support.
        middle=.5*(first+last)
        dist=np.linalg.norm(last[:,2:4]-first[:,2:4],axis=2)
        hand=np.linalg.norm(last[:,:2]-first[:,:2],axis=2)
        speed=np.maximum(.0,dist-8.-hand*.43)
        # Follow the spherical sweep of the pommel, using the same
        # two-link arm construction as the live sample between keys.
        palm=middle[:,0]
        aim=along(palm-middle[:,4])
        cap=palm+aim*self.bind[0,0]
        points=np.stack([palm,middle[:,1],cap],axis=1)
        # Preserve a bend in the wrist throughout a turn. A straight
        # reaches its limit just before or after a very swift cut.
        def wrist(u):
            key=first+(last-first)*u
            hand=key[:,0]
            pad=self.shoulder+(self.end_shoulder-self.shoulder)*u
            axis=along(hand-pad)
            half=.5*np.minimum(37.15,length(hand-pad))
            centre=hand-axis*half
            bend=key[:,2]-centre
            pole=along(bend-dot(bend,axis)*axis)
            elbow=centre+pole*np.sqrt(18.6**2-half**2)
            v=dot(along(hand-key[:,4]),hand-elbow)/18.6
            return np.maximum(.0,v-.788)+np.minimum(.0,v+.473)
        offsets=points[:,:,None,:]-self.rails[:,None,:,:]
        radius=self.tunic[None,None,:]+np.array([4.3,4.3,self.bind[0,3]])[None,:,None]
        gap=np.sqrt(1.e-8+np.einsum('ijkl,ijkl->ijk',offsets,offsets))
        clear=np.maximum(.0,radius-gap)
        clear[:,0,22]=.0
        clear[:,1,23]=.0
        span=np.linalg.norm(middle[:,:2]-self.rails[:,22:24],axis=2)
        # Test closest approach along the whole span. The projection
        # of a fast guard slides partway down the forearm on either
        # side of a cut, missing both endpoints and the midpoint.
        def tiller(key,seat):
            arms=key[:,:2]
            delta=key[:,2:4]-arms
            beads=np.concatenate([arms+delta*t for t in (.48,.69,.88,1.)]+[seat],axis=1)
            return key[:,4:5]-beads
        begin=tiller(first,self.seat)
        travel=tiller(last,self.end_seat)-begin
        closest=np.clip(-np.sum(begin*travel,axis=2)/np.maximum(1.e-7,np.sum(travel**2,axis=2)),0.,1.)
        distance=np.linalg.norm(begin+closest[:,:,None]*travel,axis=2)
        sleeve=np.maximum(.0,4.81+self.bind[0,3]-distance[:,:8])
        thigh=np.maximum(.0,self.tunic[None,6:22]+self.bind[0,3]-distance[:,8:])
        return np.hstack([.93*speed,2.1*np.maximum(.0,12.-span),57.*wrist(.5),
                          61.*wrist(.273),61.*wrist(.727),5.24*sleeve,4.4*thigh,
                          4.12*clear.reshape(len(speed),-1)])

    def refine(self,steps=32,show=False):
        n,k=self.scale.shape
        z=np.zeros((n,k))
        alias=sparse.csr_matrix((np.ones(n),(np.arange(n),self.keys)),shape=(n,n))
        inertia=alias.T@self.filter@alias
        smooth=sparse.kron(inertia,sparse.eye(k),format='csr')
        i,j=self.edges
        def value(x):
            f,p,_,points=self.residual(x[self.keys])
            g=self.crossings(points[i],points[j])
            return (x*(inertia@x)).sum()+(f*f).sum()+(g*g).sum()+p@p
        err=value(z)
        damp=.6
        for step in range(steps):
            y=z[self.keys]
            f,p,c,points=self.residual(y)
            first,last=points[i],points[j]
            g=self.crossings(first,last)
            terms=[]
            pairs=[]
            for col in range(k):
                y[:,col]+=.0001
                ff,pp,_,moved=self.residual(y,c)
                y[:,col]-=.0001
                terms.append(np.r_[(ff-f).ravel(),pp-p]*10000.)
                pairs.append(np.array([self.crossings(moved[i],last)-g,self.crossings(first,moved[j])-g])*10000.)
            values=np.array(terms).T
            owners=self.keys[np.r_[np.repeat(np.arange(n),f.shape[1]),c[0]]]
            cols=owners[:,None]*k+np.arange(k)
            jac=sparse.csr_matrix((values.ravel(),cols.ravel(),np.arange(len(values)+1)*k),
                                  shape=(len(owners),n*k))
            ends=np.repeat(self.keys[self.edges.T],g.shape[1],axis=0)
            both=ends[:,:,None]*k+np.arange(k)
            local=np.array(pairs).reshape(k,2,-1).transpose(2,1,0)
            sweep=sparse.csr_matrix((local.ravel(),both.ravel(),np.arange(g.size+1)*2*k),
                                    shape=(g.size,n*k))
            jac=sparse.vstack([jac,sweep],format='csr')
            jac.eliminate_zeros()
            grad=jac.T@np.r_[f.ravel(),p,g.ravel()]+(inertia@z).ravel()
            gram=smooth+jac.T@jac
            delta=spsolve(gram+sparse.eye(n*k)*damp,grad).reshape(z.shape)
            for search in range(11):
                candidate=z-delta*2.**(-search)
                total=value(candidate)
                if total<err:break
            if show:
                print(self.slot,step,len(p),round(total,1),round(float(damp),4),
                      round(float(p.max(initial=0)),1),round(float(f.max()),1))
            if total>err-.005:break
            z=candidate
            err=total
            damp=min(10.,max(.1,damp*(2. if search>=2 else .5)))
        return z[self.keys]

    def bind_pose(self,x):
        pos,spin,right,left,off,_,_=self.lift(x)
        for i,r in enumerate(self.rigs):
            def limb(k,grip,elbow):
                pad=r.joints[k+2,:,3].astype(float)
                if np.linalg.norm(grip-pad)>37.1:
                    pad=grip-j.unit(grip-pad)*37.1
                    r.joints[k+2,:,3]=pad
                axis=j.unit(np.cross(pad-elbow,grip-elbow))
                r.put(k,elbow,j.lengthwise(pad,elbow,axis,18.6))
                r.put(k+1,grip,j.lengthwise(elbow,grip,axis,18.6))
            amount=r.support
            old=r.hilt
            r.hilt=spin[i]
            r.grip=pos[i]
            direction=spin[i,:,0]
            span=self.reach
            if direction[2]<0:span=min(span,-pos[i,2]/direction[2])
            r.point=r.grip+span*direction
            r.left=left[i]
            limb(j.SLEEVE,r.grip,right[i])
            limb(j.LEFT_SLEEVE,r.left,off[i])
            r.put(j.HAND,r.grip,r.hilt)
            r.put(j.BLADE,r.grip,r.hilt)
            axis=r.joints[j.LEFT_HAND,:,:3]
            if amount>.9999:axis=spin[i]
            elif amount>.0001:axis=axis@j.axis_angle(np.eye(3),old.T@spin[i],amount)
            r.put(j.LEFT_HAND,r.left,axis)
        for i,source in self.ties.items():self.rigs[i]=self.rigs[source]
        return self.rigs


def finish(slot):
    motion.WEAPON=slot
    scene=Fit(slot)
    return scene.bind_pose(scene.refine())
