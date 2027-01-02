"""Roxy, the champion: body, gi, wraps, hair and paint. python roxy.py 48 draws the seven check pictures."""
import sys; from hero import *
# Measured on her sheet in metres, with the top of her head at 1.755 and of her hair at 1.84 (Chad: 1.90 and 1.97):
# eyes 1.59, chin 1.47, collar 1.47, shoulder 1.36, elbow 1.09, wrist .88, belt .99 to 1.06, jacket hem .79, knee .49, trouser hem .21.
TONE='8c5540'  # her skin in the check pictures. The game tints it itself: HeroLook.LOOKS
def places(j):
    a=np.array([.168,1.362,-.022]); b=a+[.190,-.222,-.016]; c=b+[.176,-.212,.050]
    for k,y in (('Hips',.925),('Spine',1.020),('Chest',1.140),('UpperChest',1.262),('Neck',1.425),('Head',1.515)): j[k]=(j[k][0],j[k][1]*[1,0,1]+[0,y,0])
    put_joints(j,{'Shoulder':(.062,1.385,-.015),'UpperArm':a,'LowerArm':b,'Hand':c,'LowerArmTwist':(b+c)/2,'UpperLeg':(.094,.905,.0),'LowerLeg':(.138,.495,.004),'Foot':(.168,.092,-.045),'Toes':(.204,.035,.068)})
    j['Weapon']=(j['Weapon'][0],np.array([.075,1.165,.318]))
PLACES['roxy']=places
SHEET_POSE=(13,0)
def roxy(face='stern'):
    v=V0.copy(); t=lambda a,k=1.: target(v,a,k); b=lambda a,k=1.: (target(v,a.replace('@','l'),k),target(v,a.replace('@','r'),k))
    t('macrodetails/african-female-young',.65); t('macrodetails/caucasian-female-young',.35); t('macrodetails/universal-female-young-averagemuscle-averageweight',.4); t('macrodetails/universal-female-young-maxmuscle-averageweight',.6)
    t('torso/torso-vshape-incr',.3); b('armslegs/@-upperarm-shoulder-muscle-incr',.5); b('armslegs/@-upperleg-muscle-incr',.4); b('armslegs/@-lowerleg-muscle-incr',.5)
    t('head/head-oval',.7); t('chin/chin-width-decr',.65); t('chin/chin-triangle',.8); t('chin/chin-bones-decr',.5); b('cheek/@-cheek-volume-decr',.45); t('head/head-fat-decr',.4); t('nose/nose-scale-vert-decr',.35); t('mouth/mouth-trans-up',.15); t('chin/chin-height-decr',.35); t('forehead/forehead-scale-vert-incr',.25); t('nose/nose-scale-horiz-decr',.35); t('neck/neck-scale-horiz-decr',.2); b('cheek/@-cheek-bones-incr',.7);  t('nose/nose-point-up',.1)
    t('mouth/mouth-upperlip-volume-incr',.35); t('mouth/mouth-lowerlip-volume-incr',.35); b('eyes/@-eye-scale-incr',2.5); b('eyes/@-eye-corner2-up',.9); b('eyes/@-eye-height2-incr',.2); b('eyes/@-eye-height1-incr',.1); b('eyes/@-eye-height3-incr',.15); t('eyebrows/eyebrows-trans-down',.3); b('ears/@-ear-scale-decr',.15)
    e='expression/units/african/'
    t(e+'eye-left-slit',.18); t(e+'eye-right-slit',.18); t(e+'eyebrows-left-down',.15); t(e+'eyebrows-right-down',.15)
    if face=='calm': t(e+'mouth-compression',.25); t(e+'eye-left-slit',.15); t(e+'eye-right-slit',.15)
    if face=='shout': t(e+'mouth-open',.75); t(e+'mouth-upward-retraction',.6); t(e+'mouth-parling',.6); t(e+'nose-compression',.5)
    v*=.1; v=curl(v,(18,24,18),(2,8,8))
    v,names,W,B=fit(v,'roxy',width=(1.04,.82,1.02,1.02),depth=(1.02,1.02,1.06,1.04),limb=(1.0,1.0,1.0,1.0),hand=1.22,foot=1.13,head=(1.17,1.11,1.20),neck=1.06,lift=.026)
    for S,m in (('Left',1),('Right',-1)): # feet turned out
        at=B[S+'Foot']; g=W[:,[names.index(S+'Foot'),names.index(S+'Toes')]].sum(1)[:,None]; v=v*(1-g)+((v-at)@about((0,1,0),15*m).T+at)*g
    v=stand(v,names,W,chest=.0,lower_back=.008,thigh=.004,calf=.006,shoulder=.0); v[:NB]=roxy_arms(v[:NB],W[:NB,[i for i,n in enumerate(names) if 'Arm' in n or 'Hand' in n]].sum(1),B); return v,names,W,B
def roxy_arms(p,share,B):
    up=[(.17,.35,82,72,.026),(.60,.30,4,50,.016),(.80,.20,66,26,.008),(.48,.34,138,42,.016),(.54,.34,-146,44,.013)]
    fore=[(.17,.46,46,46,.016),(.24,.48,-58,58,.014),(.30,.46,126,40,.011)]
    return arms(p,share,B,up,fore,([0,.35,.7,1.],[.044,.041,.039,.038]),([0,.25,.6,.85,1.1],[.038,.039,.035,.030,.029]),elbow=(.005,.018,.0))
def wide_ring(points,S,gap):
    """The outline round some points seen from above, as if a belt were pulled tight round them, and the way out of it."""
    th=np.linspace(0,2*np.pi,S,endpoint=False); way=np.stack([np.sin(th),np.cos(th)],1); far=(way@points[:,[0,2]].T).max(1)+gap; far=np.convolve(np.r_[far[-3:],far,far[:3]],np.ones(7)/7,'valid')
    d=(np.roll(far,-1)-np.roll(far,1))/(2*(th[1]-th[0])); return way*far[:,None]+np.stack([way[:,1],-way[:,0]],1)*d[:,None],way
def grid(a,many,sides,closed=False):
    n=sides if closed else sides-1; return [[i*sides+j,i*sides+(j+1)%sides,(i+1)*sides+(j+1)%sides,(i+1)*sides+j] for i in range(many-1) for j in range(n)]
def outward(v,f,middle):
    """Turns the faces so that they look away from the line x, z = middle."""
    t=tri(f); c=np.cross(v[t[:,1]]-v[t[:,0]],v[t[:,2]]-v[t[:,0]]); w=v[t].mean(1)-np.asarray(middle); w[:,1]=0; return f if (c*w).sum()>0 else [a[::-1] for a in f]
CLOTH,SHADE,PINK,PINK2='f3e9d6','cdbfa6','d22f83','9c1c60'
def cloth(q,seed=0,wear=1.):
    k=np.tile(rgb(CLOTH),(len(q),1))*(.84+.26*noise(q,9,seed+5))[:,None]*(.96+.08*noise(q,120,seed+7))[:,None]; return mix(k,np.tile(rgb(SHADE),(len(q),1)),.55*wear*step(noise(q,6,seed+9),.55,.95))
def ribbon_paint(along,across,q):
    """Silk-like cotton in pink, with soft folds that run along it."""
    s=streaks(across*60,along,31); k=mix(np.tile(rgb(PINK2),(len(q),1)),np.tile(rgb(PINK),(len(q),1)),step(s,-1.1,.1)); return mix(k,np.tile(rgb('ea5aa4'),(len(q),1)),.45*step(s,.3,1.))*(.92+.16*noise(q,18,33))[:,None]
def band(path,ways,wides,thick,sides=12,round_=2.6):
    """A flat strip along a path. ways: which way its broad side looks. Returns points, faces, and places along and across."""
    P=np.asarray(path,float); d=np.gradient(P,axis=0); d/=np.linalg.norm(d,axis=1,keepdims=True); N_=np.asarray(ways,float); N_=N_-d*(N_*d).sum(1,keepdims=True); N_/=np.linalg.norm(N_,axis=1,keepdims=True); A=np.cross(d,N_); t=np.linspace(0,2*np.pi,sides,endpoint=False); pw=lambda x: np.sign(x)*np.abs(x)**(2/round_)
    w=np.broadcast_to(wides,len(P)); h=np.broadcast_to(thick,len(P)); v=(P[:,None]+A[:,None]*(pw(np.cos(t))[None]*w[:,None])[...,None]+N_[:,None]*(pw(np.sin(t))[None]*h[:,None])[...,None]).reshape(-1,3); f=grid(None,len(P),sides,True)+[list(range(sides))[::-1],[(len(P)-1)*sides+j for j in range(sides)]]
    t_=tri(f); vol=np.einsum('ij,ij->i',v[t_[:,0]],np.cross(v[t_[:,1]],v[t_[:,2]])).sum(); f=f if vol>0 else [a[::-1] for a in f]
    along=np.repeat(np.r_[0,np.cumsum(np.linalg.norm(np.diff(P,axis=0),axis=1))],sides); return v,f,along,np.tile(np.cos(t),len(P))*np.repeat(w,sides)
def build(pose=None):
    v,names,W,B=roxy(); P=Parts(); body=part('body'); b=v[:NB].copy(); J=lambda n: v[JOINT[n]].mean(0); E=J('l-eye'); ey=E[1]; rng=np.random.default_rng(6)
    bump=np.zeros(NB)
    for z_ in Z.files:
        if 'nipple' in z_ and z_.endswith('.index'): i_=Z[z_]; bump[i_[i_<NB]]=1
    for m in (1,-1): c=b[(bump>0)&(b[:,0]*m>0)].mean(0); bump=np.maximum(bump,1-step(np.linalg.norm(b-c,axis=1),.016,.036))
    v[:NB]=smooth(v[:NB].copy(),body,60,hold=1-np.clip(bump,0,1)); b=v[:NB]; arm=W[:,[i for i,k in enumerate(names) if 'Arm' in k or 'Hand' in k]].sum(1); handw=W[:,[names.index('LeftHand'),names.index('RightHand')]].sum(1)
    print('eye',E.round(3),'top',b[:,1].max().round(3),'chin',b[(np.abs(b[:,0])<.01)&(b[:,2]>E[2]-.05)&(b[:,1]>1.40)][:,1].min().round(3),'feet',b[:,1].min().round(3),b[b[:,1]<.08][:,2].min().round(3),b[b[:,1]<.08][:,2].max().round(3),flush=True)
    def mag(*ts):
        o=np.zeros(len(v))
        for t in ts: m_=np.linalg.norm(Z[f'targets/{t}.vector'].astype(float),axis=1); i=Z[f'targets/{t}.index']; o[i]=np.maximum(o[i],m_/m_.max())
        return o
    lips=mag('mouth/mouth-upperlip-volume-incr','mouth/mouth-lowerlip-volume-incr'); ears=mag('ears/l-ear-scale-incr','ears/r-ear-scale-incr'); nose=mag('nose/nose-point-width-incr','nose/nose-volume-incr'); cheek=mag('cheek/l-cheek-volume-incr','cheek/r-cheek-volume-incr')
    # ---- skin: head, neck, arms, and the legs below the trousers
    def skin_where(q): x=np.abs(q[:,0]); y=q[:,1]; return np.maximum(np.maximum(np.minimum(y-1.15,np.where(q[:,2]>0,1.,y-1.36)),np.minimum(x-.12,y-1.25)),.30-y)
    c=np.array([v[a].mean(0) for a in body]); keep=[a for a,ok in zip(body,skin_where(c)>0) if ok or arm[a].mean()>.6]
    u,f,idx=tidy(v,keep); u,f2=through(u,f,sub=2); m1,_=through(np.stack([lips,ears,nose],1)[idx],f,sub=2); m2,_=through(np.stack([cheek,arm,W[:,names.index('Head')]],1)[idx],f,sub=2); m3,_=through(np.stack([handw]*3,1)[idx],f,sub=2)
    u=roxy_arms(u,m2[:,1],B); n=normals(u,f2); col=np.tile(rgb(SKINTONE),(len(u),1)); all_=lambda h: np.tile(rgb(h),(len(u),1))
    warm=.45*m2[:,0]*(u[:,1]>1.4)+.35*step(m1[:,2],.25,.9)+.5*step(m1[:,1],.2,.8); col=col*mix(np.ones((len(u),3)),np.tile([1.,.70,.64],(len(u),1)),np.clip(warm,0,.75)*.75)
    lip=step(m1[:,0],.16,.42); col=mix(col,all_('c47a68'),lip*.85); rel=u-E*[0,1,1]; x=np.abs(u[:,0])
    socket=np.exp(-(((x-E[0])/.026)**2+((rel[:,1]-.006)/.016)**2))*(u[:,2]>.05); col=col*(1-.14*socket[:,None]*np.array([.7,1,1]))
    under=step(-n[:,1],.1,.9); col=col*(1-.18*under[:,None]*np.array([.7,1,1])); col=col*(1-.08*noise(u,55,1)[:,None]*np.array([.5,1,1]))
    hollow=((smooth(u,f2,40)-u)*n).sum(1); col=col*(1-np.clip(hollow/.0035,-.3,1)[:,None]*.24*np.maximum(m2[:,1:2],.5*(u[:,1]<.3)[:,None])*np.array([.75,1,1.]))
    palm=step(m3[:,0],.5,.9)*step(-n[:,1],.0,.8); col=col*(1+.18*palm[:,None]); col=col*(1+.10*(step(.03-u[:,1],0,.02)*(u[:,1]<.05))[:,None])
    P.add('skin',u,f2,col,.60)
    # ---- eyes, lashes, teeth
    for s,m in (('l',1),('r',-1)):
        e,f=through(*tidy(v,part(f'helper-{s}-eye'))[:2],sub=3); C=(e.max(0)+e.min(0))/2; R=(e[:,0].max()-e[:,0].min())/2; d=e-C; look=np.array([-.04*m,-.02,1.]); look/=np.linalg.norm(look); a=np.degrees(np.arccos(np.clip(d@look/np.linalg.norm(d,axis=1),-1,1))); al=lambda h: np.tile(rgb(h),(len(e),1))
        k=mix(mix(al('7a4a2a'),al('44260f'),step(a,12,30)),al('1a0e08'),step(a,29,33)); k=mix(k,al('efe6dc'),step(a,34,37)); k=mix(al('0b0b0e'),k,step(a,14,17)); k=k*(1-.5*step(d[:,1],R*.10,R*.70)[:,None]); P.add('eye',e,f,k,.06)
        for h in (max((1,2),key=lambda h: tidy(v,part(f'helper-{s}-eyelashes-{h}'))[0][:,1].mean()),):
            e,f=tidy(v,part(f'helper-{s}-eyelashes-{h}'))[:2]; e,f=through(e,f,sub=1,solid=.0006); P.add('lashes',e,f,'17100e',.6)
    for side in ('upper','lower'): e,f=through(*tidy(v,part(f'helper-{side}-teeth'))[:2],sub=1); P.add('teeth' if side=='upper' else 'lower teeth',e,f,'efe6d6',.3)
    # ---- the jacket, above the belt
    front=lambda q: q[:,2]>-.02
    line_=lambda y: np.interp(y,[1.05,1.285,1.38,1.47],[-.112,.0,.058,.066])   # the edge of the left side, which lies on top
    zig=lambda a: np.abs((a%1)-.5)*2
    def hole(q): # the torn sleeve: wide over the shoulder, closer under the arm, with teeth
        x=np.abs(q[:,0]); y=q[:,1]; a=np.arctan2(y-1.30,q[:,2]+.02); w=a*3.1+.35*np.sin(a*5+np.sign(q[:,0])); edge=np.interp(y,[1.18,1.24,1.30,1.36,1.40,1.43],[.172,.164,.168,.186,.212,.222]); return edge+(.5-zig(w))*.026+.006*(noise(q,40,15)-.5)-x
    def jacket(q):
        x=q[:,0]; y=q[:,1]; open_=np.where(front(q),np.maximum(-(y-1.285)*.5,np.abs(x)-np.interp(y,[1.285,1.38,1.47],[0,.058,.066]))-.010,1.); return np.minimum(np.minimum(np.minimum(hole(q),np.where(q[:,2]<.0,np.maximum(np.hypot(x,q[:,2]+.045)-.066,(1.405-y)*3),1.475-y)),y-1.015),open_)
    def jacket_folds(q):
        x=np.abs(q[:,0]); y=q[:,1]; w=noise(q,7,8)*3; a=np.arctan2(y-1.27,.16-x); return .0055*near(y,1.085,.035)*np.sin(np.arctan2(q[:,0],q[:,2])*13+w*2.2)+.0035*near(np.hypot(x-.15,y-1.25),.06,.05)*np.sin(a*8+w)+.006*(noise(q,8,9)-.5)
    torso=[a for a in body if arm[a].mean()<.90 and .90<v[a][:,1].mean()<1.52 and np.abs(v[a][:,0]).mean()<.27]; stiff=smooth(v,torso,6); sn=normals(stiff,torso); stiff=stiff+sn*smooth(np.maximum(((v-stiff)*sn).sum(1),0)[:,None],torso,2)
    def boxy(p): # the jacket bridges the hollow of the waist a little and blouses over the belt
        y=p[:,1]; a,d=np.interp(y,[1.0,1.06,1.10,1.18,1.3],[.126,.132,.140,.155,.168]),np.interp(y,[1.0,1.06,1.10,1.18,1.3],[.104,.112,.119,.130,.138]); z0=.004; r=((np.abs(p[:,0])/a)**2.3+(np.abs(p[:,2]-z0)/d)**2.3)**(1/2.3); k=1+np.maximum(1/np.maximum(r,.3)-1,0)*(1-step(y,1.16,1.32)); return np.column_stack([p[:,0]*k,y,z0+(p[:,2]-z0)*k])
    t,f=shell(stiff,torso,jacket,off=.011,loose=24,folds=jacket_folds,thick=.006,sub=3,form=boxy)
    def jacket_paint(q):
        return cloth(q,1)
    P.add('jacket',t,f,jacket_paint(t),.88,paint=jacket_paint); jt,jf=t,f; jn=normals(t,f); tree=cKDTree(t)
    skin_tree=cKDTree(b); bn=normals(b,body)
    def rest_on(p,gap): # puts points on top of jacket and skin
        p=p.copy()
        for _ in range(3):
            for tr,pts,nn,g in ((tree,jt,jn,gap),(skin_tree,b,bn,gap+.006)):
                d,i=tr.query(p,k=6); w=1/(d+1e-3)**2; w/=w.sum(1,keepdims=True); s=(pts[i]*w[...,None]).sum(1); n=(nn[i]*w[...,None]).sum(1); n/=np.linalg.norm(n,axis=1,keepdims=True)+1e-9; h=((p-s)*n).sum(1); near_=d[:,0]<.05; p+=n*(np.maximum(g-h,0)*near_)[:,None]
        return p
    def front_z(x,y): # the jacket or skin in front at a place
        o=[]
        for a,c_ in zip(x,y):
            d=np.hypot(jt[:,0]-a,jt[:,1]-c_); z1=jt[d<.014][:,2]; d2=np.hypot(b[:,0]-a,b[:,1]-c_); z2=b[(d2<.022)&(b[:,1]<1.45)][:,2]; o.append(max([z.max() for z in (z1,z2) if len(z)] or [.05]))
        return np.array(o)
    for m,low in ((-1,0.),(1,.006)): # lapels: the right one first, the left one over it
        up=[(-.012,1.474,-.088),(.046,1.470,-.076),(.070,1.452,-.036),(.068,1.420,.006)]; dn=[(-.012,1.424,-.104),(.066,1.420,-.094),(.108,1.402,-.045),(.112,1.372,.012)]
        ends=[(.050,1.366),(.0,1.285),(-.055,1.180),(-.108,1.060),(-.130,1.018)],[(.092,1.325),(.046,1.246),(-.008,1.146),(-.058,1.046),(-.072,1.012)]
        if m<0: ends=[a[:2]+e_ for a,e_ in zip(ends,([(-.012,1.262)],[(.020,1.200)]))]; ends[1]=[(.092,1.325),(.050,1.250),(.020,1.200)]
        edges=[]
        for top3,xy in ((up,ends[0]),(dn,ends[1])): xy=np.array(xy); edges.append(curve(top3+[(x_,y_,z_+.006) for (x_,y_),z_ in zip(xy,front_z(xy[:,0]*m,xy[:,1]))],44))
        C=13; w=np.linspace(0,1,C); q=(edges[0][:,None]*(1-w)[None,:,None]+edges[1][:,None]*w[None,:,None]).reshape(-1,3)*[m,1,1]; q=rest_on(q,.007+low); g=grid(None,44,C); hold=np.zeros(len(q)); q=smooth(q,g,3,hold=np.full(len(q),.4)); q=rest_on(q,.006+low); g=outward(q,g,(0,0,-.01))
        across=np.tile(w,44); q1,g1=through(np.c_[across,across,across],g,sub=2); q,g=through(q,g,sub=2); q=q+normals(q,g)*(-.0016*sum(near(q1[:,0],a,.022) for a in (.2,.4,.6,.8)))[:,None]
        k=cloth(q,2+m,.4)*(1-.38*sum(near(q1[:,0],a,.018) for a in (.2,.4,.6,.8)))[:,None]*(1-.25*near(q1[:,0],1,.05))[:,None]; q2,g2=through(q,g,solid=.007); k2=k[cKDTree(q).query(q2)[1]]; P.add('collar',q2,g2,k2,.86)
    # ---- trousers: wide and cropped, open at the hem
    Y=[.205,.34,.48,.60,.70,.79,.88]; at=lambda y,k: np.interp(y,Y,k)
    def trousers(q,grow=0.):
        x=np.abs(q[:,0]); y,z=q[:,1],q[:,2]; cx,hw=at(y,[.172,.163,.141,.128,.115,.106,.098]),at(y,[.084,.086,.092,.100,.106,.106,.104]); cz,hd=at(y,[-.052,-.044,-.024,-.008,.0,.0,.0]),at(y,[.088,.093,.100,.108,.116,.122,.124]); hw,hd=hw+grow,hd+grow
        leg=((np.abs((x-cx)/hw)**2.3+np.abs((z-cz)/hd)**2.3)**(1/2.3)-1)*np.minimum(hw,hd); leg=np.maximum(leg,y-.90)
        w=np.interp(y,[.78,.86,.94,1.04],[.200,.193,.165,.132]); seat=np.maximum(((x/w)**2.5+(np.abs(z+.004)/np.interp(y,[.78,.90,1.04],[.118,.126,.108]))**2.5)**(1/2.5)*.13-.13,.795-y)
        cheek_=(np.sqrt(((x-.078)/.084)**2+((y-.865)/.085)**2+((z+.075)/.066)**2)-1)*.066; d=melt(melt(leg,seat,.040),cheek_,.022); d=d+.026*step(y,.77,.83); return np.maximum(np.maximum(d,y-1.03),.208-y)  # slimmer under the skirt, so that it never shows through
    def inside(q): x=np.abs(q[:,0]); y=q[:,1]; cx,cz=at(y,[.172,.163,.141,.128,.115,.106,.098]),at(y,[-.052,-.044,-.024,-.008,0,0,0]); return np.maximum((np.hypot((x-cx)/.072,(q[:,2]-cz)/.076)-1)*.072,y-.262)
    def crease(a): return (1-np.abs(np.sin(a/2)))**1.3*1.6-.6
    def leg_folds(q):
        x=np.abs(q[:,0]); y=q[:,1]; w=noise(q*[1,1.6,1],7,21)*4; a=np.arctan2(q[:,2]+.02,x-.15); back=step(-q[:,2],-.03,.05)
        return (.007*near(y,.50,.055)*crease(y*80+w*2.0+x*18)*(.45+.55*back)+.006*near(y,.33,.09)*crease(a*3+w*1.6+y*26)+.005*near(np.hypot(x,y-.80),.10,.07)*crease(np.arctan2(y-.80,x)*7+w*1.5)+.005*near(y,.66,.10)*crease(a*3.2+w*1.4+y*14))*step(y,.21,.25)+.005*(noise(q,8,28)-.5)
    t,f=solid(lambda q: np.maximum(trousers(q),-inside(q)),(-.30,.19,-.19),(.30,1.05,.19),.005); t=smooth(t,f,4); hollow_=inside(t)<.004; t=t+normals(t,f)*(leg_folds(t)*(~hollow_))[:,None]
    def leg_paint(q): k=cloth(q,3)*(1-.50*step(q[:,1],.705,.79))[:,None]*(1-.28*near(q[:,1],.236,.0016)-.18*near(q[:,1],.242,.0014))[:,None]; side_=np.abs(q[:,2]-at(q[:,1],[-.052,-.044,-.024,-.008,0,0,0])); k=k*(1-.22*near(side_,0,.0018)*(np.abs(q[:,0])>at(q[:,1],[.2,.2,.18,.17,.16,.15,.14])))[:,None]; return np.where((inside(q)<.003)[:,None],k*.35,k)
    P.add('trousers',t,f,leg_paint(t),.88,paint=leg_paint)
    # ---- belt, its knot and tails
    hips=np.concatenate([jt,t]); near_belt=hips[np.abs(hips[:,1]-1.026)<.03]; S=96; ring,way=wide_ring(near_belt,S,.002); print('belt',ring.max(0).round(3),ring.min(0).round(3))
    rows=[(.990,0.),(.988,.005),(.994,.009),(1.022,.010),(1.026,.0085),(1.030,.010),(1.056,.009),(1.062,.005),(1.060,0.)]
    q=np.concatenate([np.column_stack([ring[:,0]+way[:,0]*o,np.full(S,y)+.004*np.cos(np.arange(S)*2*np.pi/S),ring[:,1]+way[:,1]*o]) for y,o in rows]); g=outward(q,grid(None,len(rows),S,True),(0,0,0)); q,g=through(q,g,sub=2); th=np.arctan2(q[:,0],q[:,2]); P.add('belt',q,g,ribbon_paint(th*.15,q[:,1]*1.,q)*(1-.4*near(q[:,1]-.004*np.cos(th),1.026,.0016))[:,None],.8)
    z0=ring[:,1].max()+.010; knot=lambda path,ways,w_,h,name='knot',n_=12: P.add(name,*(lambda o: (o[0],o[1],ribbon_paint(o[2],o[3],o[0])))(band(curve(path,n_),np.tile(ways,(n_,1)) if np.ndim(ways)==1 else ways,w_,h,16)),.8)
    knot([(-.050,1.044,z0-.004),(-.020,1.036,z0+.014),(.014,1.022,z0+.016),(.044,1.008,z0-.002)],(0,.1,1),[.020,.023,.026,.027,.028,.028,.028,.028,.027,.026,.023,.020],.009)
    knot([(.012,1.064,z0-.002),(.008,1.050,z0+.022),(-.004,1.026,z0+.028),(-.014,1.000,z0+.020),(-.016,.990,z0+.004)],(0,.2,1),.021,.0075)
    for m in (1,-1):
        path=np.array([(.012,1.012,.012),(.036,.965,.040),(.066,.880,.052),(.090,.790,.050),(.108,.712,.044)])*[m,1,1]+[-.004,0,z0-.006]; n_=22; p=curve(path,n_); ways=np.array([[.25*m,.12,1.]]*n_); p=p+np.outer(.005*np.sin(np.linspace(0,7,n_)+m),[0,0,1]); w_=np.interp(np.linspace(0,1,n_),[0,.2,1],[.021,.026,.030])
        q,g,al_,ac=band(p,ways,w_,.0045,14); q,g=through(q,g,sub=1); k_=cKDTree(band(p,ways,w_,.0045,14)[0]).query(q)[1]; al_,ac=al_[k_],ac[k_]; end=al_.max()-al_; P.add('belt tail',q,g,ribbon_paint(al_,ac,q)*(1-.35*near(end,.022,.002)-.25*near(np.abs(ac),.022,.0016))[:,None],.8)
    # ---- the skirt of the jacket: two fronts that overlap, and a back, open at the hips
    sk,sw=wide_ring(near_belt,180,.001)
    for a0,a1,over in ((-84,16,.000),(-8,84,.009),(97,263,.004)):
        C,R=40,16; ang=np.radians(np.linspace(a0,a1,C)); dn=np.linspace(0,1,R); q=[]
        for s_ in dn:
            i=(np.degrees(ang)%360)/2; r=np.column_stack([np.interp(i,np.arange(181),np.r_[sk[:,k],sk[0,k]]) for k in (0,1)]); o=np.column_stack([np.sin(ang),np.cos(ang)]); flare=s_*(.042+.044*np.abs(np.sin(ang))**1.5+.012*(np.cos(ang)<0))+over+.004*(1-s_)-.004
            pleat=(.0075*np.sin(ang*9+over*300+.5*np.sin(ang*5))+.004*np.sin(ang*17))*step(s_,.05,.5); edge_=np.minimum(np.abs(np.degrees(ang)-a0),np.abs(np.degrees(ang)-a1)); flare=flare+.010*s_*(1-step(edge_,0,12)); y=1.000-s_*(.205-.030*np.abs(np.sin(ang))**2+.004*np.sin(ang*4)); q.append(np.column_stack([r[:,0]+o[:,0]*(flare+pleat),y,r[:,1]+o[:,1]*(flare+pleat)]))
        q=np.concatenate(q); g=outward(q,grid(None,R,C),(0,0,0)); s2=np.column_stack([np.repeat(dn,C),np.tile(np.linspace(0,1,C),R),np.zeros(R*C)]); s2,_=through(s2,g,sub=1); q,g=through(q,g,sub=1); k=cloth(q,7)*(1-.30*near(s2[:,0],.93,.012)-.22*near(s2[:,1],.035,.008)-.22*near(s2[:,1],.965,.008)-.22*(1-step(s2[:,0],0,.18)))[:,None]; q2,g2=through(q,g,solid=.005); P.add('skirt '+('right' if a1==16 else 'left' if a0==-8 else 'back'),q2,g2,k[cKDTree(q).query(q2)[1]],.88)
    # ---- wraps round hands and ankles
    def wrapped(t,f,turn,along,seed): # strips of cloth that lie over each other
        s=along/.021+turn/(2*np.pi)+.9*np.sin(turn+seed)*.35; e=s%1; return .0022*(1-e)+.0006*(noise(t,60,seed)-.5),e
    for m,Sd in ((1,'Left'),(-1,'Right')):
        A,Bb=B[Sd+'LowerArm'],B[Sd+'Hand']; ax=(Bb-A)/np.linalg.norm(Bb-A); along=lambda q: (q-Bb)@ax; fs=[a for a in body if arm[a].mean()>.9 and v[a][:,0].mean()*m>0 and -.15<along(v[a]).mean()<.13]
        sd=Sd[0].lower(); T1,T2=J(f'{sd}-finger-1-2'),J(f'{sd}-finger-1-4'); K=np.array([J(f'{sd}-finger-{i}-1') for i in (2,5)]).mean(0); knuckle=along(K[None])[0]; td=(T2-T1)/np.linalg.norm(T2-T1)
        def thumb(q): s=np.clip((q-T1)@td,-.012,.08); return np.linalg.norm(q-T1-np.outer(s,td),axis=1)-.0175
        where=lambda q: np.minimum(np.minimum(along(q)+.095+.004*np.sin(q[:,1]*160),knuckle-.004-along(q)),thumb(q)); side=np.cross(ax,[0,1,0]); side/=np.linalg.norm(side); up_=np.cross(side,ax); turn=lambda q: np.arctan2((q-Bb)@up_,(q-Bb)@side)
        t,f=shell(v,fs,where,off=.004,loose=2,thick=.004,sub=3,folds=lambda q: wrapped(q,None,turn(q),along(q),3)[0])
        e=wrapped(t,None,turn(t),along(t),3)[1]; k=cloth(t,11+m)*(1-.45*near(e,.02,.05)-.45*near(e,.98,.04))[:,None]; P.add('hand wraps',t,f,k,.88)
        FT,TO=B[Sd+'Foot'],B[Sd+'Toes']; legs_=[a for a in body if v[a][:,0].mean()*m>0 and v[a][:,1].mean()<.27]; fore=lambda q: (q[:,2]-FT[2]); heel=lambda q: np.hypot((q[:,1]-.030)/.9,q[:,2]-(FT[2]-.055))-.040
        def ankle(q): return np.minimum(np.minimum(.212-q[:,1],np.interp(q[:,1],[.0,.05,.08],[.062,.075,.30])-fore(q)),heel(q))
        turn2=lambda q: np.arctan2(q[:,0]-FT[0],fore(q)); run=lambda q: np.where(q[:,1]>.085,q[:,1],.085-(fore(q)-.02).clip(0)*.9)
        t,f=shell(v,legs_,ankle,off=.0035,loose=2,thick=.004,sub=3,folds=lambda q: wrapped(q,None,turn2(q),run(q),5)[0]); e=wrapped(t,None,turn2(t),run(t),5)[1]; k=cloth(t,13+m)*(1-.45*near(e,.02,.05)-.45*near(e,.98,.04))[:,None]*(1-.25*step(.03-t[:,1],0,.03))[:,None]; P.add('ankle wraps',t,f,k,.88)
    hair(P,v,b,body,E,ears,J,rng)
    if sys.argv[0].endswith('game.py'): # the sun in the game is stronger than the lamps of the pictures, and would wash white cloth out
        for p in P.all:
            k=.46 if p['name'] in WHITE else .72 if p['name'] in ('hair','bun') else .75 if p['name'] in DYE[1] else 1.
            p['c']=p['c']*k
            if p['paint']: p['paint']=(lambda f_,k_: lambda q: f_(q)*k_)(p['paint'],k)
    else: # the game's shader turns the painted skin into hers, the pictures have to do it here
        P.all[0]['c']=np.clip(P.all[0]['c']*rgb(TONE)/rgb(SKINTONE),0,1)
    return P,v,names,W,B
def brow(v): return v[JOINT['l-eye']].mean(0)+[.002,.024,.03]
def jaw(v): return np.array([0,v[JOINT['l-eye']].mean(0)[1]-.045,.020])
def faces(v): return {k: np.where(W_HEAD[:,None]>.5,roxy(k)[0]-v,0.) for k in ('calm','shout')}
DARK,MID,LIGHT='21130e','4a2e21','75503a'
def hair(P,v,b,body,E,ears,J,rng):
    hd=[a for a in body if b[a][:,1].mean()>E[1]-.16 and np.abs(b[a][:,0]).mean()<.14]; ey=E[1]; hv,hf,_=tidy(v,hd); hn=normals(hv,hf); tree=cKDTree(hv)
    top=hv[:,1].max(); zf=hv[(np.abs(hv[:,0])<.02)&(np.abs(hv[:,1]-ey-.07)<.015)][:,2].max(); zb=hv[(np.abs(hv[:,0])<.02)&(hv[:,1]>ey)][:,2].min(); ear=hv[ears[:NB][np.unique(np.concatenate(hd))]>.3]; ze=ear[:,2].mean(); print('head: front',zf.round(3),'back',zb.round(3),'top',(top-ey).round(3),'ear z',ze.round(3),'ear y',(ear[:,1].min()-ey).round(3),(ear[:,1].max()-ey).round(3),'wide',np.abs(ear[:,0]).max().round(3),flush=True)
    mid=np.array([0,ey+.040,(zf+zb)/2]); pole=np.array([0,.68,-.733]); knot=mid+pole*.110
    s1=np.array([1.,0,0]); s2=np.cross(pole,s1)
    def round_(q): d=q-mid; return np.arctan2(d@s1,d@s2),np.arccos(np.clip(d@pole/np.linalg.norm(d,axis=1),-1,1))
    def line(q): z=q[:,2]; return np.interp(z,[zb+.01,zb+.03,ze-.030,ze-.018,ze-.005,ze+.012,ze+.022,ze+.034,ze+.050,zf-.012],[ey-.088,ey-.082,ey-.050,ey-.010,ey+.030,ey+.022,ey-.010,ey+.016,ey+.040,ey+.072])
    def scalp(q): phi=round_(q)[0]; a=np.abs(np.arctan2(q[:,0],-q[:,2]+ze-.02)); nape=np.interp(a,[0,.3,.7,1.1],[ey-.100,ey-.094,ey-.076,ey-.050]); back=step(ze-.02-q[:,2],0,.02); return q[:,1]-(line(q)*(1-back)+nape*back)-.006*np.abs(np.sin(phi*26+2*noise(q,30,75)))
    strand=lambda q: streaks(round_(q)[0]*34+.5*noise(q,14,71),round_(q)[1]*.10,71); tuft=lambda q: np.abs(np.sin(round_(q)[0]*13+2.5*noise(q,11,76)))**.7-.6
    t,f=shell(v,hd,scalp,off=.006,loose=5,thick=.006,sub=3,folds=lambda q: -.0060*(1-step(scalp(q),0,.030))+.004*step(q[:,1]-ey,.06,.11)+step(scalp(q),0,.03)*(.0016*tuft(q)+.0008*strand(q)))
    def hair_paint(q):
        g=strand(q)+.45*tuft(q); al=lambda h: np.tile(rgb(h),(len(q),1)); k=mix(mix(al(DARK),al(MID),step(g,-.9,.3)),al(LIGHT),.55*step(g,.35,1.1)); return mix(al('4a2c1e'),k,step(scalp(q),.0,.010))
    P.add('hair',t,f,hair_paint(t),.72,paint=hair_paint)
    # the headband, higher in front than behind
    def height(q): return q[:,1]-(ey+.074+.40*(q[:,2]-zf))
    wide=lambda q: np.interp(q[:,2],[zb,zf],[.019,.0255])
    def band_folds(q): a=np.arctan2(q[:,0],q[:,2]-mid[2]); return .0016*np.sin(height(q)*330+3*noise(q,10,41)+a*1.5)+.0010*np.sin(height(q)*190-a*2)
    under=np.concatenate([t,hv]); ha=np.arctan2(under[:,0],under[:,2]-mid[2]); hr=np.hypot(under[:,0],under[:,2]-mid[2]); hh=height(under); S,C=96,9; an=np.linspace(0,2*np.pi,S,endpoint=False); ac=np.linspace(-1,1,C); far=np.zeros((C,S))
    for i,w_ in enumerate(ac):
        for k_,a in enumerate(an): ok=(np.abs(hh-w_*.021)<.009)&(np.abs((ha-a+np.pi)%(2*np.pi)-np.pi)<.09); far[i,k_]=hr[ok].max()
    from scipy.ndimage import gaussian_filter; far=gaussian_filter(far,(1.5,2.),mode=('nearest','wrap'))+.0045-.004*np.abs(ac[:,None])**4
    q=[]
    for i,w_ in enumerate(ac): x_,z_=far[i]*np.sin(an),far[i]*np.cos(an)+mid[2]; w2=np.interp(z_,[zb,zf],[.019,.0255]); q.append(np.column_stack([x_,ey+.074+.40*(z_-zf)+w_*w2,z_]))
    q=np.concatenate(q); g=outward(q,grid(None,C,S,True),(0,0,mid[2])); q,g=through(q,g,sub=2); q=q+normals(q,g)*band_folds(q)[:,None]; t,f=through(q,g,solid=.006); P.add('headband',t,f,ribbon_paint(np.arctan2(t[:,0],t[:,2]-mid[2])*.1,height(t)*1.,t)*(1-.25*near(np.abs(height(t)),.021,.0016))[:,None],.8)
    back=t[(np.abs(t[:,0])<.015)&(t[:,2]<mid[2])]; kn=np.array([0,back[:,1].mean(),back[:,2].min()-.004]); print('knot',kn.round(3)); knot_(P,kn)
    # the bun: a ball of thick curls, tied at its foot
    c=knot+pole*.058; size=np.array([.092,.084,.082]); ball,bf=through(*block((1,1,1),.0,0),sub=5); ball/=np.linalg.norm(ball,axis=1,keepdims=True); lump=noise(ball*.1,34,61)-.5; al=lambda h,n: np.tile(rgb(h),(n,1)); coils=[]
    def ringlet(a,out,r,turns,length,thick,wander=.0,seed=0.,name='bun',sides=8,away=.25):
        """One curl: a coil that lies on the ball and ends free."""
        out=out/np.linalg.norm(out); side=np.cross(out,rng.normal(size=3)); side/=np.linalg.norm(side); up=np.cross(out,side); s=np.linspace(0,1,int(14*turns)+6); th=s*turns*2*np.pi+seed; rad=r*(1-.35*s)*(1+.25*np.sin(th*.5+seed)); p=a+np.outer(rad*np.cos(th),side)+np.outer(rad*np.sin(th),up)+np.outer(s*length,out*away+side*(1-away)); rr=thick*np.clip(np.minimum(s*3+.35,(1-s)*2.0+.10),0,1); coils.append((p,rr))
        q,g=tube(p,rr,sides,.8,up=out); tt=np.repeat(s,sides); aa=np.tile(np.linspace(0,2*np.pi,sides,endpoint=False),len(s)); n_=len(q); k=mix(al(DARK,n_),al(MID,n_),step(np.cos(aa*2+tt*9)+.4*np.sin(aa*3),-.8,.7)); k=mix(k,al(LIGHT,n_),.6*step(np.sin(tt*turns*2*np.pi*1.0+seed)+.5*np.cos(aa),.35,1.2))*rng.uniform(.85,1.2); paint_.append((q,k))
    paint_=[]; many=150; gold=np.pi*(3-5**.5)
    for i in range(many):
        y=1-2*(i+.5)/many; rr=np.sqrt(1-y*y); d=np.array([rr*np.cos(gold*i),y,rr*np.sin(gold*i)])+rng.normal(size=3)*.10; d/=np.linalg.norm(d)
        if d@pole<-.72: continue
        ringlet(c+d*size*rng.uniform(.92,1.04),d,rng.uniform(.013,.024),rng.uniform(.8,1.35),rng.uniform(.012,.030),rng.uniform(.0060,.0088),seed=rng.uniform(0,6))
    for i in range(16): d=rng.normal(size=3); d/=np.linalg.norm(d); d=d if d@pole>-.3 else -d; ringlet(c+d*size*1.03,d,.011,1.4,.030,.0036,seed=rng.uniform(0,6),sides=6,away=.8)
    # all curls melted into one skin, so that the light model in the game stays whole
    cp=np.concatenate([p for p,_ in coils]); cr=np.concatenate([r_ for _,r_ in coils]); ct=cKDTree(cp); pq,pk=np.concatenate([q for q,_ in paint_]),np.concatenate([k for _,k in paint_])
    def curls_(q): d,i=ct.query(q,k=6); near_=(d-cr[i]).min(1); return np.minimum(near_,(np.linalg.norm((q-c)/(size*.94),axis=1)-1)*.085)
    q,g=solid(curls_,c-.135,c+.135,.0030); q=smooth(q,g,1); d,i=cKDTree(pq).query(q); k=mix(pk[i],al(DARK,len(q)),step(d,.003,.010)); P.add('bun',q,g,k,.8)
    a=np.linspace(0,2*np.pi,40); tie=knot-pole*.006+np.outer(np.cos(a)*.066,s1)+np.outer(np.sin(a)*.060,s2); q,g,al_,ac=band(tie,(tie-knot)+pole*.012,.0125,.006,12); P.add('hair tie',q,g,ribbon_paint(al_,ac,q),.8)
    # loose curls: a bunch at her right temple, single ones elsewhere
    def fall(x,y,z,dx,dz,length,wave,thick,turns,name='hair'):
        s=np.linspace(0,1,34); i=tree.query([x,ey+y,z])[1]; st=hv[i]+hn[i]*.012; ph=rng.uniform(0,6); amp=wave*step(s,.08,.45)*(1-.3*s); p=st+np.column_stack([dx*s+amp*np.cos(s*turns*2*np.pi+ph),.012*np.sin(s*np.pi)*(1-s)-length*s,dz*s+amp*np.sin(s*turns*2*np.pi+ph)]); d,i=tree.query(p); h=((p-hv[i])*hn[i]).sum(1); p=p+hn[i]*(np.maximum(.009+thick-h,0)*(d<.04))[:,None]; p=smooth_line(p,2)
        rr=thick*np.clip(np.minimum(s*5+.5,(1-s)*3+.14),0,1); q,g=tube(p,rr,8,.8,up=hn[tree.query(st)[1]]); tt=np.repeat(s,8); aa=np.tile(np.linspace(0,2*np.pi,8,endpoint=False),34); n_=len(q); k=mix(mix(al(DARK,n_),al(MID,n_),step(np.cos(aa*2+tt*7),-.7,.7)),al(LIGHT,n_),.5*step(np.sin(tt*turns*6.28+ph)+.5*np.cos(aa),.3,1.2)); pl=np.linspace(0,33,17).astype(int); P.add(name,q,g,k,.8,light=strip(p[pl],np.maximum(rr[pl],.0008)*1.05,5,.8,hn[tree.query(st)[1]]))
    bunch=[(-.052-.0045*k,.122-.007*k,zf-.046-.006*k,-.050+.002*k+rng.uniform(-.008,.008),.016-.005*k,.085+.014*k+rng.uniform(-.012,.012),.010+.0005*k,rng.uniform(.0050,.0072),1.15+.14*k) for k in range(9)]
    for a in bunch+[(-.072,.020,ze+.036,-.008,.006,.085,.007,.0040,2.2),(.070,.020,ze+.036,.010,.006,.080,.007,.0040,2.2),(.066,.100,zf-.060,.026,.006,.125,.008,.0046,2.3),(.060,-.050,ze-.040,.010,-.006,.045,.006,.0032,1.6),(-.060,-.050,ze-.040,-.010,-.006,.045,.006,.0032,1.6)]: fall(*a)
    # brows: low at the nose, rising to a sharp bend
    ahead=np.flatnonzero((hv[:,2]>mid[2]+.03)&(hn[:,2]>.05)); flat_=cKDTree(hv[ahead][:,:2])
    def facing(x,y): d,i=flat_.query([x,y],k=5); w=1/(d+1e-4)**2; w/=w.sum(); i=ahead[i]; n=(hn[i]*w[:,None]).sum(0); return np.array([x,y,(hv[i][:,2]*w).sum()]),n/np.linalg.norm(n)
    for s in (1,-1):
        shape_=lambda u: (.0130+.0560*u,ey+.0165+np.interp(u,[0,.35,.70,.86,1],[0,.0072,.0128,.0115,.0055])); wide_=lambda u: np.interp(u,[0,.06,.35,.7,.9,1],[.0036,.0048,.0050,.0038,.0022,.0007])
        def line__(n): us=np.linspace(0,1,n); way=[facing(s*shape_(u)[0],shape_(u)[1]) for u in us]; return us,np.array([a for a,_ in way]),np.array([c for _,c in way])
        us,mid_,cs=line__(40); cs=smooth_line(cs,12); mid_=smooth_line(mid_,14)+cs*.0030; q,g=tube(mid_,wide_(us),24,.40,up=cs); turn=np.tile(np.linspace(0,2*np.pi,24,endpoint=False),40); st=streaks(np.repeat(us,24)*26-np.cos(turn)*2.2*s,np.cos(turn)*.02,90); q=q+normals(q,g)*(.0005*st)[:,None]; us,mid_,cs=line__(7)
        P.add('brows',q,g,mix(np.tile(rgb('170e0b'),(len(q),1)),np.tile(rgb('3a241a'),(len(q),1)),step(st,-.6,1.)),.65,light=strip(mid_+cs*.0024,np.maximum(wide_(us),.0012),7,.42,cs))
def knot_(P,kn):
    """The knot behind her head and two ribbon ends."""
    def put(name,path,ways,w_,h,n_=14): q,g,a,c=band(curve(path,n_),np.tile(np.array(ways,float),(n_,1)),w_,h,14); q2,g2=through(q,g,sub=1); k=cKDTree(q).query(q2)[1]; P.add(name,q2,g2,ribbon_paint(a[k],c[k],q2),.8)
    put('headband',[kn+[-.003,.020,.008],kn+[0,.012,-.004],kn+[.001,-.008,-.006],kn+[.002,-.018,.004]],(0,.1,-1),.0140,.0095)
    for m in (1,-1):
        wd=np.interp(np.linspace(0,1,18),[0,.15,.45,.75,.92,1],[.007,.012,.022,.024,.014,.0015]); put('ribbon',[kn+[m*.004,-.006,-.008],kn+[m*.020,-.030,-.030],kn+[m*.034,-.062,-.046 if m>0 else -.040],kn+[m*.040,-.094,-.056 if m>0 else -.044],kn+[m*.050,-.122,-.066 if m>0 else -.046]],(.45*m,.35,-1),wd,.0035,18)
VIEWS={'body':([(a,(0,.92,0),2.0) for a in (0,35,-90,180)],(500,640)),'arms':([(a,(x,1.16,-.03),.78) for a,x in ((0,.28),(-90,-.28),(90,.28),(180,.28))],(450,620)),'legs':([(a,(0,.50,0),1.10) for a in (0,90,180)],(560,620)),'face':([(a,(0,1.62,-.03),.50) for a in (0,38,-90,180)],(600,600))}
BUDGET={"skin":5600,"teeth":90,"lower teeth":60,"lashes":240,"jacket":1700,"collar":900,"trousers":1700,"belt":260,"knot":260,"hand wraps":900,"ankle wraps":800,"hair":900,"headband":420,"brows":160}
WHITE=["jacket","collar","trousers","skirt right","skirt left","skirt back","hand wraps","ankle wraps"]
DYE=(["jacket","collar","trousers","skirt right","skirt left","skirt back"],["belt","knot","belt tail","headband","ribbon","hair tie"])
STRANDS={'hair':('180d0a','38231a','5a3c2b'),'brows':('140c09','2a1812','3a241a')}
FRONT={m:[(m*.070,.995,.125),(m*.085,.900,.150),(m*.095,.800,.160)] for m in (1,-1)}
CARRIED={"head":({"ribbon":220},{'Phys_Headband_L':(['ribbon'],1,(.004,1.569,-.141),(.027,1.525,-.172),(.045,1.447,-.199)),'Phys_Headband_R':(['ribbon'],-1,(-.004,1.569,-.141),(-.027,1.525,-.168),(-.045,1.447,-.179))}),
    "hair":({"bun":2800,"hair tie":160},{'Phys_HairBun':(['bun','hair tie'],0,(0,1.700,-.094),(0,1.790,-.190))},1024),
    "waist":({"belt tail":360},{f'Phys_BeltTail_{"L" if m>0 else "R"}':(['belt tail'],m,(m*.012,1.010,.145),(m*.050,.920,.185),(m*.085,.810,.187),(m*.104,.712,.180)) for m in (1,-1)}),
    "skirt":({"skirt left":420,"skirt right":420,"skirt back":560},{'Phys_GiSkirt_L':(['skirt left'],0,*FRONT[1]),'Phys_GiSkirt_R':(['skirt right'],0,*FRONT[-1]),'Phys_GiSkirt_B':(['skirt back'],0,(0,.995,-.135),(0,.900,-.155),(0,.795,-.175))})}
COLLIDE={"Col_Pelvis":("Hips","Spine",.115),"Col_Thigh_L":("LeftUpperLeg","LeftLowerLeg",.115),"Col_Thigh_R":("RightUpperLeg","RightLowerLeg",.115)}
REGION={"headband":"head","lashes":"head","jacket":"trunk","collar":"trunk","knot":"trunk"}
if __name__=='__main__': check('roxy',int(sys.argv[1]) if len(sys.argv)>1 else 48)
