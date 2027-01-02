"""What every hero built here shares: skin colour, poses for the pictures, the studio scene and the seven check pictures."""
import sys, time; from shape import *; from kit import *; import studio
SKINTONE='d79b73'  # the colour the game's skin shader expects, and swaps for the hero's own
def sample(v,f,where,n,seed,gap=0.):
    """Evenly scattered points on a surface, with normals."""
    t=tri(f); c=v[t].mean(1); ok=where(c)>0; t=t[ok]; a=np.linalg.norm(np.cross(v[t[:,1]]-v[t[:,0]],v[t[:,2]]-v[t[:,0]]),axis=1); r=np.random.default_rng(seed); k=r.choice(len(t),n*8,p=a/a.sum()); w=r.dirichlet((1,1,1),n*8); p=(v[t[k]]*w[:,:,None]).sum(1); N=normals(v,f); m=(N[t[k]]*w[:,:,None]).sum(1)
    keep=[]; 
    for i in range(len(p)):
        if len(keep)>=n: break
        if gap and keep and np.min(np.linalg.norm(p[keep]-p[i],axis=1))<gap: continue
        keep.append(i)
    return p[keep],m[keep]/np.linalg.norm(m[keep],axis=1,keepdims=True)
def smooth_line(a,times):
    for _ in range(times): a=np.concatenate([a[:1],(a[:-2]+2*a[1:-1]+a[2:])/4,a[-1:]])
    return a
EYES=np.unique(np.concatenate(part('helper-l-eye')))
W_HEAD=weights()[1][:,[i for i,k in enumerate(weights()[0]) if k in('Head','Jaw')]].sum(1)
def thin(v,p):
    """Where light shines through: the ears and a little of the nose."""
    def near_(t,wide): i=Z[f'targets/{t}.index']; return np.exp(-(cKDTree(v[i]).query(p)[0]/wide)**2)
    return np.maximum(np.maximum(near_('ears/l-ear-scale-incr',.004),near_('ears/r-ear-scale-incr',.004))*(np.abs(p[:,0])>.10),.5*near_('nose/nose-point-width-incr',.003))
def pose_arms(parts,B,names,W,v,deg):
    """For pictures only: lowers the arms to the pose of the reference sheet."""
    tree=cKDTree(v[:NB]); 
    for s,m in (('Left',1),('Right',-1)):
        R=about((0,0,1),-deg*m); at=B[s+'UpperArm']-[0,.03,0]; ids=[i for i,k in enumerate(names) if k.startswith(s) and ('Arm' in k or 'Hand' in k)]; w=W[:NB,ids].sum(1)
        for p in parts:
            d,i=tree.query(p['v'],k=4); g=(w[i]/(d+1e-4)).sum(1)/(1/(d+1e-4)).sum(1); p['v']=p['v']*(1-g[:,None])+((p['v']-at)@R.T+at)*g[:,None]
def pose_legs(parts,B,names,W,v,deg):
    tree=cKDTree(v[:NB])
    for s,m in (('Left',1),('Right',-1)):
        R=about((0,0,1),deg*m); at=B[s+'UpperLeg']; w=W[:NB,[i for i,k in enumerate(names) if k.startswith(s) and ('Leg' in k or 'Foot' in k or 'Toes' in k)]].sum(1)
        for p in parts:
            d,i=tree.query(p['v'],k=4); g=(w[i]/(d+1e-4)).sum(1)/(1/(d+1e-4)).sum(1); q=(p['v']-at)@R.T+at; low=step(p['v'][:,1],.28,.10)*g; q2=p['v']+(R@(B[s+'Foot']-at)+at-B[s+'Foot']); p['v']=p['v']*(1-g[:,None])+(q*(1-low[:,None])+q2*low[:,None])*g[:,None]
def scene(P,samples=16):
    studio.reset(); mats={}
    for p in P.all:
        key=(p['rough'],p['name']=='skin')
        if key not in mats: mats[key]=studio.material(str(key),'ffffff',p['rough'],.14 if key[1] else 0,.6 if p['name']=='eye' else 0,attr='paint')
        if p['paint']: q,g=through(p['v'],p['f'],plain=2); p=dict(p,v=q,f=g,c=np.clip(p['paint'](q),0,1))
        o=studio.mesh(p['name'],p['v'],p['f'],mats[key]); a=o.data.color_attributes.new('paint','FLOAT_COLOR','POINT'); a.data.foreach_set('color',np.column_stack([p['c'],np.ones(len(p['c']))]).ravel())
    studio.studio(samples)
# Each view: the angles and where to look, how many metres fit, and the picture size. A hero's own VIEWS change the places.
VIEWS={'body':([(a,(0,.97,0),2.1) for a in (0,35,90,180)],(500,640)),
    'arms':([(a,(x,1.24,-.03),.78) for a,x in ((0,.33),(-90,-.30),(90,.30),(180,.33))],(450,620)),
    'legs':([(a,(0,.55,0),1.15) for a in (0,90,180)],(560,620)),
    'face':([(a,(0,1.77,.02),.46) for a in (0,38,90,180)],(600,600))}
def views(hero): return VIEWS|getattr(hero,'VIEWS',{})
def posed(hero):
    """Builds a hero and puts arms and legs as on the reference sheet: hero.SHEET_POSE is degrees for both. Parts in hero.STILL hang beside an arm and don't follow it."""
    P,v,names,W,B=hero.build(); arms_,legs_=getattr(hero,'SHEET_POSE',(19,2.5)); pose_arms([p for p in P.all if p['name'] not in getattr(hero,'STILL',[])],B,names,W,v,arms_); pose_legs(P.all,B,names,W,v,legs_); return P
def check(name,samples):
    """The seven pictures to hold beside the reference sheets, in tmp/renders/<name>/."""
    T=time.time(); hero=sys.modules['__main__']; studio.reset(); P=posed(hero); print('built',round(time.time()-T),'s',sum(len(p['v']) for p in P.all),'points',flush=True); scene(P,samples); here=studio.OUT/name; here.mkdir(parents=True,exist_ok=True); V=views(hero); body,head=V['body'][0][0][1:],V['face'][0][0][1:]
    for n_,a_ in (('front',0),('side',90),('back',180),('three_quarter',35)): studio.shoot(str(here/f'{n_}.png'),a_,*body,res=(900,1180))
    for n_,a_ in (('head_front',0),('head_34',38),('head_side',90)): studio.shoot(str(here/f'{n_}.png'),a_,*head,res=(1000,1000))
    print(round(time.time()-T),'s')
