"""Chad, the foreman: body, clothes, hair and paint. python chad.py final 48 draws the seven check pictures."""
import sys; from shape import *; from kit import *; import studio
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
def build(pose=None):
    v,names,W,B=chad(); P=Parts(); body=part('body'); b=v[:NB].copy(); q=smooth(b,body,14); g=np.clip(W[:NB,[i for i,k in enumerate(names) if 'Arm' in k]].sum(1)**2,0,1); v[:NB]+=(b-q)*(.65*g)[:,None]; bump=np.zeros(NB)
    for z_ in Z.files:
        if 'nipple' in z_ and z_.endswith('.index'): i_=Z[z_]; bump[i_[i_<NB]]=1
    v[:NB]=smooth(v[:NB].copy(),body,30,hold=1-np.clip(bump,0,1)); b=v[:NB]; rng=np.random.default_rng(4)
    J=lambda n: v[JOINT[n]].mean(0); E=J('l-eye'); arm=W[:,[i for i,k in enumerate(names) if 'Arm' in k or 'Hand' in k]].sum(1)
    def mag(*ts):
        o=np.zeros(len(v))
        for t in ts: o[Z[f'targets/{t}.index']]=np.maximum(o[Z[f'targets/{t}.index']],np.linalg.norm(Z[f'targets/{t}.vector'].astype(float),axis=1)/np.linalg.norm(Z[f'targets/{t}.vector'].astype(float),axis=1).max())
        return o
    lips=mag('mouth/mouth-upperlip-volume-incr','mouth/mouth-lowerlip-volume-incr'); ears=mag('ears/l-ear-scale-incr','ears/r-ear-scale-incr'); nose=mag('nose/nose-point-width-incr','nose/nose-volume-incr'); cheek=mag('cheek/l-cheek-volume-incr','cheek/r-cheek-volume-incr')
    # ---- skin
    def skin_where(q): return np.maximum(q[:,1]-1.30,np.abs(q[:,0])-.19)
    c=np.array([v[a].mean(0) for a in body]); hand=np.array([W[a][:,[names.index('LeftHand'),names.index('RightHand')]].sum(1).mean() for a in body])
    keep=[a for a,ok,h in zip(body,skin_where(c)>0,hand) if ok and h<.97]
    u,f,idx=tidy(v,keep); u,f2=through(u,f,sub=2); m1,_=through(np.stack([lips,ears,nose],1)[idx],f,sub=2); m2,_=through(np.stack([cheek,arm,W[:,names.index('Head')]],1)[idx],f,sub=2)
    n=normals(u,f2); base=rgb(SKINTONE); col=np.tile(base,(len(u),1)); head=u[:,1]>1.62
    red=np.array([1.0,.62,.56]); warm=.55*m2[:,0]*head+.6*step(m1[:,2],.25,.9)+.7*step(m1[:,1],.2,.8)
    col=col*mix(np.ones((len(u),3)),np.tile(red,(len(u),1)),np.clip(warm,0,.75)*.75)
    lip=step(m1[:,0],.16,.42); col=mix(col,np.tile(rgb('b56b58'),(len(u),1)),lip*.85)
    socket=np.exp(-(((np.abs(u[:,0])-E[0])/.026)**2+((u[:,1]-E[1]-.004)/.018)**2))*(u[:,2]>.05); col=col*(1-.28*socket[:,None]*np.array([.6,1,1]))
    under=step(-n[:,1],.1,.9); col=col*(1-.20*under[:,None]*np.array([.7,1,1])); col=col*(1-.10*noise(u,55,1)[:,None]*np.array([.5,1,1]))
    knuckle=m2[:,1]*step(np.abs(u[:,0]),.44,.48)*(1-step(np.abs(u[:,0]),.50,.55))*step(-n[:,2],.2,.9); col=col*(1-.25*knuckle[:,None]*np.array([.3,1,1]))
    P.add('skin',u,f2,col,.62)
    # ---- eyes
    for s,m in (('l',1),('r',-1)):
        e,f=through(*tidy(v,part(f'helper-{s}-eye'))[:2],sub=3); C=(e.max(0)+e.min(0))/2; R=(e[:,0].max()-e[:,0].min())/2; d=e-C; look=np.array([-.05*m,-.01,1.]); look/=np.linalg.norm(look); a=np.degrees(np.arccos(np.clip(d@look/np.linalg.norm(d,axis=1),-1,1)))
        k=np.tile(rgb('f1ece4'),(len(e),1)); iris=mix(np.tile(rgb('a3b9c8'),(len(e),1)),np.tile(rgb('4a6c86'),(len(e),1)),step(a,12,30)); k=mix(iris,np.tile(rgb('1b2d3d'),(len(e),1)),step(a,29,33)); k=mix(k,np.tile(rgb('f1ece4'),(len(e),1)),step(a,34,37)); k=mix(np.tile(rgb('0b0b0e'),(len(e),1)),k,step(a,14,17)); k=k*(1-.45*step(d[:,1],R*.15,R*.75)[:,None])
        P.add('eye',e,f,k,.06)
    tf=part('helper-upper-teeth'); e,f=through(*tidy(v,tf)[:2],sub=1); print('teeth',e.min(0),e.max(0)); top_=e[:,1].max(); e[:,1]=top_+(e[:,1]-top_)*1.75; bend=lambda e: e-np.outer((e[:,0]/.030)**2*.0045,[0,0,1.]); e=bend(e+[0,.001,.003]); P.add('teeth',e,f,'f2ead9',.3); e,f=through(*tidy(v,part('helper-lower-teeth'))[:2],sub=1); e=bend(e); P.add('lower teeth',e,f,'e8dfcc',.25)
    q,g=block((.070,.050,.012),.004); P.add('mouth',q+[0,1.688,.074],g,'35120f',.7)  # the dark behind his teeth
    # ---- clothes
    edge='4a3b2f'; torso=[a for a in body if arm[a].mean()<.72 and v[a][:,1].mean()>.80 and v[a][:,1].mean()<1.68]; legs=[a for a in body if v[a][:,1].mean()<1.10 and arm[a].mean()<.3]
    front=lambda q: q[:,2]>-.01
    def tank(q):
        x=np.abs(q[:,0]); neck=1.452+6*np.maximum(x-.015,0)**2*np.where(front(q),1,.0)+np.where(front(q),0,.08); return np.minimum(np.minimum(neck-q[:,1],.215-x),q[:,1]-.97)
    def tank_folds(q): return .0011*np.sin(q[:,0]*2*np.pi/.0085)*(q[:,2]>0)+.004*near(q[:,1],1.07,.07)*np.sin(q[:,1]*150+5*noise(q,9,2)+q[:,0]*12)+.003*(noise(q,16,3)-.5)
    t,f=shell(v,torso,tank,off=.007,loose=14,folds=tank_folds,thick=.004); d=tank(t); k=np.tile(rgb('a09b92'),(len(t),1))*(1+.10*np.sin(t[:,0]*2*np.pi/.0085))[:,None]*(.86+.26*noise(t,13,5))[:,None]; k=mix(k,np.tile(rgb('7d7871'),(len(t),1)),near(t[:,1]-(1.452+6*np.maximum(np.abs(t[:,0])-.015,0)**2),-.014,.0022)*front(t)); P.add('tank',t,f,k,.9)
    def arm_hole(q):
        x=np.abs(q[:,0]); y=q[:,1]; return np.where(y>1.33,(.236-.030*near(y,1.42,.07))-x,.30-x)
    def vest(q):
        x=np.abs(q[:,0]); y=q[:,1]; gap=np.where(front(q),x-(.088+.012*step(y,1.15,1.05)),1.); back=9.; neck=np.minimum(np.where(front(q),np.hypot(x,q[:,2]+.035)-.118+np.maximum(0,1.54-y)*3,9.),np.minimum(1.628,1.586+np.where(front(q),9.,.9*(x-.02).clip(0)))-y); return np.minimum(np.minimum(np.minimum(np.minimum(gap,back),neck),arm_hole(q)),np.minimum(y-(1.035-.012*np.cos(q[:,0]*9)),x*1.0+np.where(front(q),0,1)-.02))
    def vest_folds(q):
        w=noise(q,7,8)*3; return .016*step(1.30-q[:,1],0,.16)*step(np.abs(q[:,0]),.06,.16)+.006*near(q[:,1],1.10,.07)*np.sin(q[:,1]*75+w*2+np.abs(q[:,0])*14)+.005*near(np.hypot(np.abs(q[:,0])-.24,q[:,1]-1.33),.09,.06)*np.sin(np.arctan2(q[:,1]-1.33,.24-np.abs(q[:,0]))*7+w)+.006*(noise(q,9,9)-.5)
    t,f=shell(v,torso,vest,off=.020,loose=34,folds=vest_folds,thick=.008,sub=3)
    def hi_vis(t):
        x=np.abs(t[:,0]); y=t[:,1]; d=vest(t); k=np.tile(rgb('ee7422'),(len(t),1))*(.80+.36*noise(t,8,6))[:,None]*(.95+.10*noise(t,60,7))[:,None]
        silver=np.tile(rgb('d3d8d9'),(len(t),1))*(.82+.32*noise(t,20,12))[:,None]; yellow=np.tile(rgb('ecd84a'),(len(t),1)); up=(y>1.262)
        S=lambda d_: step(d_,-.0015,.0015); bar=np.abs(x-.168); fr=front(t).astype(float)
        k=mix(k,yellow,S(.029-bar)*S(y-1.262)*fr); k=mix(k,silver,S(y-1.262)*(fr*S(np.where(y>1.478,.018,.0125)-bar)+(1-fr)*S(.024-bar)))
        for a,h in ((1.262,.024),(1.133,.027)): k=mix(k,yellow*.4,S(h+.0025-np.abs(y-a))); k=mix(k,silver,S(h-np.abs(y-a)))
        k=mix(k,np.tile(rgb('8c3d10'),(len(t),1)),near(y,1.478,.0018)*front(t)); k=mix(np.tile(rgb(edge),(len(t),1)),k,step(d,.0105,.013)); return k
    P.add('vest',t,f,hi_vis(t),.84,paint=hi_vis)
    # a round cord sewn along the edge comes out of the thickness, so the vest reads as cloth and not as paint
    def jeans(q): return np.minimum(1.012-q[:,1],q[:,1]-.205)
    def crease(a): return (1-np.abs(np.sin(a/2)))**1.3*1.6-.6
    def jeans_folds(q):
        x=np.abs(q[:,0]); y=q[:,1]; w=noise(q*[1,1.6,1],7,21)*4; a=np.arctan2(q[:,2],x-.14)
        d=.010*near(y,.265,.05)*crease(y*112+w*2.6+np.sin(a*2)*2.2)+.009*near(y,.57,.09)*crease(y*70+w*2.2+q[:,2]*26)*(.45+.55*(q[:,2]<.06))+.006*near(np.hypot(x,y-.86),.13,.08)*crease(np.arctan2(y-.86,x)*6+w*1.6)+.006*near(y,.74,.09)*crease(y*48+w*1.5+x*16)
        d+=.016*near(y,.30,.10)+.006*near(y,.62,.1); return d-.004*near(np.abs(q[:,0]),.0,.003)*(q[:,2]>0)*(y>.84)
    t,f=shell(v,legs,jeans,off=.021,loose=34,folds=jeans_folds,thick=.007); x=np.abs(t[:,0]); y=t[:,1]; out_=np.abs(np.arctan2(t[:,2]-.0,x-.13)); k=np.tile(rgb('323944'),(len(t),1))*(.78+.42*noise(t,10,22))[:,None]*(.93+.14*noise(t,150,23))[:,None]
    mud=np.clip(1.0*near(y,.55,.075)*step(t[:,2],.05,.10)*step(noise(t,14,25),.35,.7)+0.8*near(y,.25,.05)*step(noise(t,16,26),.35,.7)+.15*step(noise(t,7,27),.6,.9),0,.75); k=mix(k,np.tile(rgb('665d49'),(len(t),1)),mud)
    k=k*(1-.35*near(x-(.155+.03*step(y,.9,.3)),.0,.0025)*(np.abs(t[:,2])<.03))[:,None]
    for m in (1,-1): pocket=np.abs(np.hypot(t[:,0]-m*.19,t[:,1]-1.02)-.085); k=k*(1-.45*near(pocket,0,.0022)*(t[:,2]>.02))[:,None]
    for m in (1,-1): q=np.maximum(np.abs(t[:,0]-m*.085)-.048,np.abs(t[:,1]-.90)-.055); k=k*(1-.45*near(q,0,.002)*(t[:,2]<-.03))[:,None]
    P.add('trousers',t,f,k,.88)
    # ---- belt
    t,f=P.all[-1]['v'],P.all[-1]['f']; band=t[np.abs(t[:,1]-.985)<.036]; S=96; th=np.linspace(0,2*np.pi,S,endpoint=False); way=np.stack([np.cos(th),np.sin(th)],1); far=(way@band[:,[0,2]].T).max(1)+.006
    d1=(np.roll(far,-1)-np.roll(far,1))/(2*(th[1]-th[0])); ring=way*far[:,None]+np.stack([-way[:,1],way[:,0]],1)*d1[:,None]; out2=way
    rows=[(.952,0.),(.951,.007),(.956,.0095),(.985,.0105),(1.014,.0095),(1.019,.007),(1.018,0.)]; q=np.concatenate([np.column_stack([ring[:,0]+out2[:,0]*o,np.full(S,y),ring[:,1]+out2[:,1]*o]) for y,o in rows]); g=[[a*S+b_,(a+1)*S+b_,(a+1)*S+(b_+1)%S,a*S+(b_+1)%S] for a in range(len(rows)-1) for b_ in range(S)]
    t,f=through(q,g,sub=2); hips=lambda q: np.minimum(1.018-q[:,1],q[:,1]-.952); leather='6a4226'
    k=np.tile(rgb(leather),(len(t),1))*(.75+.5*noise(t,26,31))[:,None]; e=hips(t); k=k*(1-.35*near(e,.010,.0016))[:,None]*(1+.35*near(e,.002,.004))[:,None]; P.add('belt',t,f,k,.55)
    fz=lambda x,y: t[(np.abs(t[:,0]-x)<.014)&(np.abs(t[:,1]-y)<.03)][:,2].max()
    steel='9a9c9b'; z0=fz(0,.985)
    for a,b_,w,h in ((0,.034,.078,.011),(0,-.034,.078,.011),(.036,0,.011,.074),(-.036,0,.011,.074)): q,g=block((w,h,.012),.004); P.add('buckle',q+[a,.985+b_,z0+.008],g,steel,.3)
    q,g=block((.046,.009,.010),.003); P.add('buckle',q+[.012,.985,z0+.012],g,steel,.3)
    def put(q,at,turn=0.,tilt=0.): return q@about((0,0,1),tilt).T@about((0,1,0),turn).T+np.array(at)
    def bag(at,turn,size,flap):
        q,g=block(size,.014,2,.10); w=noise(q,30,41); q=q+normals(q,g)*(.003*w)[:,None]; k=np.tile(rgb('7b5030'),(len(q),1))*(.72+.5*noise(q,22,42))[:,None]*(1-.4*near(q[:,1],size[1]*.5-.014,.0016))[:,None]; P.add('pouch',put(q,at,turn),g,k,.62)
        q,g=block((size[0]*1.04,size[1]*.34,size[2]*1.12),.010,1); P.add('pouch',put(q+[0,size[1]*(.40 if flap else -.05),.002],at,turn),g,'5c3a22',.6)
    sx=t[np.abs(t[:,1]-.985)<.03][:,0].max()
    bag((sx-.018,.895,.085),48,(.130,.155,.065),False); bag((-sx+.018,.895,.085),-48,(.125,.150,.060),True)
    for dx,h,cl in ((-.026,.075,'b8322a'),(-.006,.065,'b8322a'),(.022,.085,'d6a42a')): q,g=tube([[dx,.05,0],[dx,.05+h*.6,0],[dx*1.05,.05+h,0]],[.0085,.0095,.006],10); P.add('tool',put(q,(sx-.018,.905,.085),48),g,cl,.45)
    q,g=tube([[.045,.05,-.012],[.045,-.16,-.012]],[.007,.007],10); P.add('tool',put(q,(sx+.002,.895,.070),48),g,'6e7478',.35)
    print('belt side',sx)
    # hammer hanging at his right hip
    H=(-sx-.040,.945,.085); q,g=tube([[0,.02,0],[0,-.10,0],[0,-.14,0],[0,-.27,0],[0,-.285,0]],[.011,.011,.016,.017,.012],12); k=mix(np.tile(rgb('5b2f20'),(len(q),1)),np.tile(rgb('d39a34'),(len(q),1)),(q[:,1]>-.115).astype(float)); P.add('hammer',put(q,H,0,-6),g,k,.5)
    q,g=tube([[.062,.030,0],[.05,.030,0],[.022,.030,0],[0,.032,0],[-.02,.034,0],[-.05,.022,0],[-.066,.004,0]],[.0155,.0165,.011,.014,.011,.008,.003],12,.8); P.add('hammer',put(q,H,-20,-6),g,'8b9093',.28)
    # ---- gloves
    hnd=[a for a in body if W[a][:,[names.index('LeftHand'),names.index('RightHand')]].sum(1).mean()>.02]
    for m,S in ((1,'Left'),(-1,'Right')):
        fs=[a for a in hnd if v[a][:,0].mean()*m>0]; A,Bb=B[S+'LowerArm'],B[S+'Hand']; ax=(Bb-A)/np.linalg.norm(Bb-A); along=lambda q: (q-Bb)@ax
        t,f=shell(v,[a for a in body if arm[a].mean()>.9 and v[a][:,0].mean()*m>0 and along(v[a]).mean()>-.10],lambda q: along(q)+.060,off=.0055,loose=1,thick=.005,sub=2,folds=lambda q: .003*near(along(q),.0,.02)*np.sin(along(q)*330)+.002*(noise(q,40,51)-.5))
        s=along(t); nn=normals(t,f); pt=noise(t,24,52); k=np.tile(rgb('6b4e2c'),(len(t),1))*(.72+.55*pt)[:,None]; back=step(nn[:,1]+.35*nn[:,0]*m,.35,.6); k=mix(k,np.tile(rgb('9c8a63'),(len(t),1))*(.8+.4*pt)[:,None],back*((s>.045)&(s<.115))); cuff=step(-s,.010,.014); k=mix(k,np.tile(rgb('57412a'),(len(t),1))*(.8+.4*pt)[:,None],cuff); k=k*(1-.5*near(s,-.012,.0025)-.5*near(s,-.050,.0022))[:,None]; P.add('gloves',t,f,k,.78)
    # ---- boots: slices from the sole up
    for m in (1,-1):
        fx,fz_=m*.155,.0; big=1.10; rows=[(.030,-.118,.212,.060,2.6),(.045,-.120,.214,.0625,2.6),(.070,-.118,.210,.062,2.5),(.092,-.113,.192,.060,2.4),(.110,-.108,.160,.057,2.3),(.130,-.103,.122,.054,2.2),(.155,-.098,.088,.052,2.1),(.185,-.096,.068,.053,2.1),(.215,-.098,.062,.056,2.1),(.240,-.101,.063,.059,2.1),(.252,-.098,.060,.057,2.1),(.250,-.086,.050,.049,2.1),(.200,-.080,.045,.044,2.1)]
        S=40; th=np.linspace(0,2*np.pi,S,endpoint=False)
        def slices(rows,grow_=0.):
            vv=[]
            for y,z0_,z1,w,p in rows:
                z0_,z1,w=z0_*1.04,z1*(1.08-.055*step(z1,.07,.16)),w*big
                c_,r=(z0_+z1)/2,(z1-z0_)/2+grow_; ct,st=np.cos(th),np.sin(th); X=np.sign(ct)*np.abs(ct)**(2/p)*(w+grow_); Zz=np.sign(st)*np.abs(st)**(2/p)*r; waist=1-.13*near(Zz/r,-.18,.3)*(y<.1)+.06*step(Zz/r,.1,.6)*(y<.1); turn=.10*(Zz+c_)*m; vv.append(np.stack([X*waist+fx+turn,np.full(S,y)+(.010*step(Zz/r,.75,1)*(y<.05)),Zz+c_],1))
            g=[[i*S+j,i*S+(j+1)%S,(i+1)*S+(j+1)%S,(i+1)*S+j] for i in range(len(rows)-1) for j in range(S)]; g+=[list(range(S))[::-1],[(len(rows)-1)*S+j for j in range(S)]]; return np.concatenate(vv),[a[::-1] for a in g]
        q,g=slices(rows); q,g=through(q,g,sub=2); nn=normals(q,g); z=q[:,2]; y=q[:,1]; w=noise(q,14,61)
        q=q+nn*(.0045*near(z,.095,.035)*(y<.16)*np.sin(z*170+y*60)+.005*near(y,.165,.035)*np.sin(y*150+w*4)+.0035*(w-.5))[:,None]
        cap=near(z-(.125-.15*(y-.05)),0,.0022); seam=near(y-(.108+.25*np.maximum(-.02-z,0)),0,.002)*(z<.06); k=np.tile(rgb('7a4d2b'),(len(q),1))*(.70+.55*noise(q,18,62))[:,None]; k=mix(k,np.tile(rgb('9a6b41'),(len(q),1)),.5*step(z,.13,.2)); k=mix(k,np.tile(rgb('5a3820'),(len(q),1)),step(y,.215,.218)); k=k*(1-.5*np.clip(cap+seam+near(y,.214,.002),0,1))[:,None]; k=mix(k,np.tile(rgb('6d5a42'),(len(q),1)),.55*step(.075-y,0,.05)*step(noise(q,22,63),.3,.7)); P.add('boots',q,g,k,.62)
        q,g=slices([(.000,-.122,.212,.063,2.7),(.004,-.126,.218,.0665,2.7),(.030,-.126,.219,.0675,2.7),(.038,-.123,.216,.065,2.7)]); q,g=through(q,g,sub=1); z=q[:,2]; notch=(np.sin(z*2*np.pi/.026)>.25)&(q[:,1]<.018); heel=near(z,-.030,.012)*(q[:,1]<.02); k=np.tile(rgb('3b2a1d'),(len(q),1))*(1-.45*notch)[:,None]; q[:,1]+=.014*heel; P.add('soles',q,g,k,.85)
        # tongue and laces
        yy=np.linspace(.118,.236,7); zz=lambda y: 1.08*np.interp(y,[.110,.130,.155,.185,.215,.240],[.160,.122,.088,.068,.062,.063]); cx=lambda y: fx+.10*zz(y)*m
        q,g=tube(curve([[cx(y),y+.006,zz(y)-.003] for y in (.125,.16,.20,.245,.268)],12),[.018,.020,.022,.024,.025,.026,.026,.027,.027,.027,.026,.022],12,.35,up=(0,.5,1)); P.add('tongue',q,g,'5e3b22',.7)
        for i,y in enumerate(yy[:-1]):
            for a,b_ in ((-1,1),(1,-1)):
                y2=yy[i+1]; w=.021; path=[[cx(y)+a*w,y+.004,zz(y)-.001],[cx((y+y2)/2),(y+y2)/2+.007,zz((y+y2)/2)+.0095],[cx(y2)+b_*w,y2+.004,zz(y2)-.001]]; q,g=tube(curve(path,7),.0030,6); P.add('laces',q,g,'2f241b',.8)
        for a in (-1,1):
            for l in (.030,.042): q,g=tube(curve([[cx(.232),.240,.071],[cx(.232)+a*l*.6,.232,.084],[cx(.232)+a*l,.205,.080],[cx(.232)+a*l*.7,.19,.072]],8),.0028,6); P.add('laces',q,g,'2f241b',.8)
    hair(P,v,b,body,E,ears,J,rng); return P,v,names,W,B
EYES=np.unique(np.concatenate(part('helper-l-eye')))
def brow(v): return v[JOINT['l-eye']].mean(0)+[.005,.022,.04]
def jaw(v): return np.array([0,v[JOINT['l-eye']].mean(0)[1]-.045,.020])
def faces(v):
    """The other faces he can pull, as moves from the grin he is built with."""
    return {k: np.where(W_HEAD[:,None]>.5,chad(k)[0]-v,0.) for k in ('calm','shout')}
W_HEAD=weights()[1][:,[i for i,k in enumerate(weights()[0]) if k in('Head','Jaw')]].sum(1)
def thin(v,p):
    """Where light shines through: the ears and a little of the nose."""
    def near_(t,wide): i=Z[f'targets/{t}.index']; return np.exp(-(cKDTree(v[i]).query(p)[0]/wide)**2)
    return np.maximum(np.maximum(near_('ears/l-ear-scale-incr',.004),near_('ears/r-ear-scale-incr',.004))*(np.abs(p[:,0])>.10),.5*near_('nose/nose-point-width-incr',.003))
def dyed(p,c):
    """The orange of the vest, without its stripes and edge."""
    return (c[:,0]>c[:,2]*4)&(c[:,1]<c[:,0]*.55)
# what swings on his belt: {bone: (parts, side, where it hangs from, its lower end)}
HANGS={'Phys_Hammer':(['hammer'],-1,(-.262,.965,.085),(-.262,.68,.085)),'Phys_ToolPouch_L':(['pouch','tool'],1,(.205,.970,.085),(.205,.82,.085)),'Phys_ToolPouch_R':(['pouch','tool'],-1,(-.205,.970,.085),(-.205,.82,.085))}
GOLD,DARK,LIGHT='b88a4e','74502c','dcb674'
STRANDS={'hair':(DARK,GOLD,LIGHT),'moustache':(DARK,'ab8048','d3a868'),'brows':('5a381a','6e4722','85572b')}
def lock(P,name,path,r,rng,flat=.55,up=(0,0,1),sides=8,n=9,dark=False,groove=False,light=6):
    """One tapered lock of hair along a curve, dark at the root and light at the tip."""
    base,root,tip=('6e4722','4a2c12','8c5c2c') if dark else (GOLD,DARK,LIGHT)
    p=curve(path,n); s=np.linspace(0,1,n); rad=r*np.clip(1.0-s**2.4,0.05,1)*((.35 if groove else .62)+(.65 if groove else .38)*np.minimum(s*3.2,1)); q,g=tube(p,rad,sides,flat,up=up)
    if groove: turn=np.tile(np.linspace(0,2*np.pi,sides,endpoint=False),n); mid=np.repeat(p,sides,0); q=mid+(q-mid)*(1+.15*np.cos(turn*5+.6))[:,None]
    t=np.repeat(s,sides); a=np.tile(np.cos(np.linspace(0,2*np.pi,sides,endpoint=False)*(4 if groove else 3)+(.6 if groove else 0)),n); all_=lambda h: np.tile(rgb(h),(len(q),1))
    k=mix(mix(all_(root),all_(base),step(t,0,.4)),all_(tip),.55*step(t,.35,.95))*rng.uniform(.84,1.14)*(1+.10*a)[:,None]; P.add(name,q,g,k,.5,light=strip(curve(path,light),r*1.03*np.array([.6 if groove else .8]+[1.]*(light-3)+[.72,.06]),5,flat*1.1,up) if light else ())
def hair(P,v,b,body,E,ears,J,rng):
    hd=[a for a in body if b[a][:,1].mean()>1.60]; top=b[:,1].max(); ey=E[1]
    hv,hf,_=tidy(v,hd); hn=normals(hv,hf); tree=cKDTree(hv)
    def on(p): # the skin nearest to p, and which way it faces
        i=tree.query(p)[1]; return hv[i],hn[i]
    ahead=np.flatnonzero((hv[:,2]>.03)&(hn[:,2]>.05)); flat_=cKDTree(hv[ahead][:,:2])
    def facing(x,y): # the skin straight behind a place on the front of the face
        d,i=flat_.query([x,y],k=5); w=1/(d+1e-4)**2; w/=w.sum(); i=ahead[i]; n=(hn[i]*w[:,None]).sum(0); return np.array([x,y,(hv[i][:,2]*w).sum()]),n/np.linalg.norm(n)
    def line(q): # height of the hairline round the head
        z=q[:,2]; return np.where(z>.075,ey+.075-.9*(np.abs(q[:,0])-.03).clip(0)*.2,np.interp(z,[-.13,-.085,-.052,-.040,-.010,.018,.034,.042,.060,.075],[ey-.082,ey-.066,ey-.040,ey+.022,ey+.036,ey+.030,ey-.012,ey+.020,ey+.056,ey+.072]))
    ear=lambda q: np.interp(cKDTree(hv[ears[:NB][np.unique(np.concatenate(hd))]>.12]).query(q)[0],[0,.02],[-1,1])
    def scalp(q): # behind, the hair runs down to a point in the middle of the neck, with a feathered edge
        a=np.abs(np.arctan2(q[:,0],-q[:,2]-.02)); nape=np.interp(a,[0,.25,.7,1.05,1.3],[ey-.118,ey-.108,ey-.082,ey-.066,ey-.040]); back=step(-q[:,2],.045,.060); edge=line(q)*(1-back)+nape*back
        return q[:,1]-edge-.007*np.abs(np.sin(q[:,0]*210+2*noise(q,30,75)))*step(-q[:,2],.02,.05)
    comb=lambda u: np.abs(np.sin(u/2))**.7-.6
    flow=lambda q: -.060*np.arctan2(np.abs(q[:,0]),-q[:,2]-.02)-.35*(q[:,1]-ey)*step(np.abs(q[:,0]),.02,.075)  # combed back at the sides, straight down behind
    t,f=shell(v,hd,scalp,off=.006,loose=4,thick=.006,sub=3,folds=lambda q: -.0062*(1-step(scalp(q),0,.045))*step(-q[:,2],.02,.05)-.0052*(1-step(scalp(q),0,.016))+(.0024-.0012*step(-q[:,2],.05,.09))*step(scalp(q),0,.03)*comb(flow(q)*560+5*noise(q,16,71))+.0015*comb(flow(q)*1100+6*noise(q,22,73))); g=comb(flow(t)*560+5*noise(t,16,71)); g2=comb(flow(t)*1100+6*noise(t,22,73)); al=lambda h: np.tile(rgb(h),(len(t),1)); k=mix(mix(al(DARK),al(GOLD),step(g+.5*g2,-.6,.25)),al(LIGHT),.5*step(g+.4*g2,.25,.6)); k=mix(al('a67a50'),k,step(scalp(t),.001,.012)); P.add('hair',t,f,k,.6)
    # the top: broad ribbons that start at the forehead, rise and sweep back over each other
    def ribbon(a,d1,d2,l,r,lift,end=0.):
        c=on(a)[1]; q1=a+d1*l*.16+c*.004; q2=q1+(d1*.35+d2*.7)*l*.26; q3=q2+d2*l*.30; q4=q3+d2*l*.28
        for q,h in ((q1,lift*.62),(q2,lift),(q3,lift*.95),(q4,lift*.45+end)):
            s_,nn=on(q); k_=(q-s_)@nn; q+=nn*(h-k_)
        lock(P,'hair',[a-c*.004,q1,q2,q3,q4],r,rng,.28,up=c,n=18,sides=20,groove=True)
    for z,many,l,lift in ((-.080,7,.060,.004),(-.045,8,.090,.009),(-.010,9,.100,.012),(.025,10,.105,.015),(.060,10,.110,.018),(.090,10,.115,.025),(.116,10,.115,.030)):
        for i in range(many):
            x=(i/(many-1)*2-1)*np.interp(z,[-.09,0,.05,.112],[.066,.084,.080,.062])+rng.uniform(-.006,.006); ry=np.array([x,2.2,z+rng.uniform(-.008,.008)]); cand=np.argmin(np.hypot(hv[:,0]-ry[0],hv[:,2]-ry[2])-(hv[:,1]>ey+.070)*.5); a=hv[cand]; fr=step(z,.03,.10)
            d1=np.array([.5*x/.08*(1-fr)+.25,.25+.75*fr,-.45+.45*fr]); d2=np.array([.25+x*4.5+rng.uniform(-.45,.45),.05,-1.])*(1-fr)+fr*np.array([(.95 if x>-.050 else -.8)+rng.uniform(-.25,.25),.22,-.60]); d1/=np.linalg.norm(d1); d2/=np.linalg.norm(d2); ribbon(a,d1,d2,l*rng.uniform(.85,1.2),rng.uniform(.0115,.0175),lift*rng.uniform(.8,1.25),rng.choice([0,.004,.012,.020],p=[.3,.3,.2,.2]) if z>-.07 else -.001)
    for x,side,up_,l in ((-.046,-.022,.010,.040),(-.020,-.020,.014,.056),(.046,.022,.010,.036)): # loose ends that fall over the forehead
        a=hv[np.argmin(np.hypot(hv[:,0]-x,hv[:,2]-.104)-(hv[:,1]>ey+.070)*.5)]; lock(P,'hair',[a+[0,.006,-.022],a+np.array([side*.3,up_,.006]),a+np.array([side*.8,up_*.2-l*.25,.014]),a+np.array([side*1.1,-l*.75,.007])],.0135,rng,.40,up=(0,.4,1),n=14,sides=16,groove=True)
    for x,z,dx,dy,dz,r_ in ((-.030,.100,-.012,.052,-.006,.0165),(-.006,.104,.026,.064,-.012,.0185),(.022,.100,.040,.050,-.020,.0170),(.048,.088,.040,.034,-.026,.0150),(-.055,.080,-.030,.034,-.024,.0150),(.010,.060,.030,.050,-.045,.016),(-.030,.040,-.014,.044,-.050,.015),(.050,.030,.030,.036,-.050,.015),(0,-.02,.010,.036,-.055,.014),(-.045,-.04,-.022,.028,-.050,.013),(.045,-.05,.022,.026,-.050,.013)): # the tousled peaks
        a=hv[np.argmin(np.hypot(hv[:,0]-x,hv[:,2]-z)-(hv[:,1]>ey+.070)*.5)]; m=np.array([dx,dy,dz]); c=np.array([dx,0,1. if z>.07 else .2]); lock(P,'hair',[a-[0,.006,0],a+m*[.05,.42,.1]+[0,.004,.008*(z>.07)],a+m*[.45,.82,.45],a+m*[1.15,1.0,1.1]],r_,rng,.42,up=c/np.linalg.norm(c),n=18,sides=20,groove=True)
    for s in (1,-1): # tufts at the temples and the crown
        for z,y,l in ((.055,.088,.030),(.020,.100,.036),(-.020,.104,.034),(-.055,.100,.030)):
            a,c=on(np.array([s*.10,ey+y,z])); lock(P,'hair',[a-c*.004,a+c*.008+[0,.006,-.010],a+c*.014+[0,.004,-l*.7],a+c*.022+[0,.008,-l*1.1]],.0115,rng,.45,up=c,n=12,sides=12,groove=True)
    # brows
    for s in (1,-1):
        for o,w in ((0,.0070),(-.0044,.0058),(.0046,.0054)):
            for i in range(9):
                u=i/8; x=.0125+.040*u; y=ey+.0165+.0105*np.sin(u*2.0)-.009*u**3+o*(1-.5*u); a,c=facing(s*x,y); d=np.array([s*1.,.30-.75*u,0]); d-=c*(d@c); d/=np.linalg.norm(d)
                lock(P,'brows',[a-c*.0008,a+d*.009+c*.0008,a+d*.021-c*.0004],w*(1-.35*u),rng,.30,up=c,sides=6,n=7,dark=True,light=0)
        mid=[]
        for u in np.linspace(0,1,6): x=.010+.052*u; a,c=facing(s*x,ey+.0165+.0105*np.sin(u*2.0)-.009*u**3); mid.append((a+c*(.0022+.0016*u),c))
        P.all[-1]['light']=strip(np.array([a for a,_ in mid]),np.array([.0085,.0108,.0108,.0092,.0066,.0015]),6,.32,np.array([c for _,c in mid]))
    # beard: a solid shape under many short locks
    def spots(t): q=Z[f'targets/mouth/mouth-{t}.index']; m_=np.linalg.norm(Z[f'targets/mouth/mouth-{t}.vector'].astype(float),axis=1); q=v[q[m_>m_.max()*.35]]; return q[q[:,2]>.10]
    lo,hi=spots('lowerlip-volume-incr'),spots('upperlip-volume-incr'); both=np.concatenate([lo,hi]); my=both[:,1].mean(); hw=np.abs(both[:,0]).max(); under=lo[np.abs(lo[:,0])<.012][:,1].min(); over=hi[np.abs(hi[:,0])<.012][:,1].max(); print('mouth',my,hw,under,over)
    def beard_(q):
        x=np.abs(q[:,0]); y=q[:,1]; z=q[:,2]; cheek=np.where(z>.088,np.interp(x,[0,.018,.036,.050,.066,.080],[over+.007,over+.007,over+.004,over+.001,over+.006,over+.016]),np.interp(z,[.0,.022,.040,.050,.066,.088],[ey-.02,ey+.002,ey-.006,over+.038,over+.018,np.nan_to_num(over+.008)])); c_=(under+over)/2+.010*(x/hw).clip(0,1.2)**2; cheek=cheek-.006*(.5+.5*np.sin(np.arctan2(q[:,0],q[:,2]+.02)*58+3*np.sin(y*90)))**2*step(x,.035,.06); gape=np.hypot(x/(hw+.008),(y-c_)/((over-under)/2+.004))-1; low=np.interp(z,[-.02,.02,.08,.14],[my+.005,my-.045,my-.075,my-.12]); return np.minimum(np.minimum(cheek-y,y-low),np.minimum(gape*.012,(z-.012-.12*np.maximum(y-my,0))))
    bu=lambda q: np.arctan2(q[:,0],q[:,2]+.02)*(1+.55*step(my-q[:,1],0,.08))
    def groove(q): u=bu(q)*26+4.5*noise(q*[1,.5,1],34,81); return comb(u*2.6),comb(u*7.3+4*noise(q,40,83))
    def puff(q):
        a,c=groove(q); d=beard_(q); return -.0035*(1-step(d,0,.014))+.007*step(d,.0,.035)+.004*near(q[:,1],under-.030,.028)*step(q[:,2],.03,.11)+.004*near(q[:,1],over+.006,.008)*(np.abs(q[:,0])<.05)*(q[:,2]>.05)+(.0030*a+.0014*c)*step(d,0,.012)
    t,f=shell(v,hd,beard_,off=.003,loose=9,thick=.005,sub=3,folds=puff); a,c=groove(t); w=step(under-t[:,1],.004,.062)*step(t[:,2],.015,.105)*np.exp(-(t[:,0]/.072)**2); edge=beard_(t); t=t+np.outer(w,[0,-.026,.003]); al=lambda h: np.tile(rgb(h),(len(t),1)); k=mix(mix(al(DARK),al('ab8048'),step(a+.5*c,-.65,.2)),al('d3a868'),.6*step(a+.4*c,.2,.6)); k=mix(al('a8774a'),k,step(edge,.000,.008)); P.add('beard',t,f,k,.6)
    n_=normals(t,f); low=np.array([t[(t[:,2]>0)&(np.abs(np.arctan2(t[:,0],t[:,2])-u)<.05)][np.argmin(t[(t[:,2]>0)&(np.abs(np.arctan2(t[:,0],t[:,2])-u)<.05)][:,1])] for u in np.linspace(-.85,.85,19)])
    for i,a in enumerate(low):
        u=np.linspace(-.85,.85,19)[i]; c=np.array([np.sin(u),0,np.cos(u)]); l=.016*(1-.5*abs(u)); lock(P,'beard',[a+[0,.040,0]+c*.002,a+[0,.016,0]+c*.003,a+np.array([-a[0]*.15,-l*.5,0]),a+np.array([-a[0]*.35,-l,-.004])],.0125*(1-.3*abs(u)),rng,.5,up=c,n=12,sides=12,groove=True)
    for s in (1,-1): # the moustache, swept out from under the nose and down past the corners of the mouth
        for row,(up_,r_) in enumerate(((.0085,.0064),(.0050,.0060))):
            for i in range(8):
                x=.002+.0060*i; y=over+up_+.0035-.00085*i; way=[(0,0,-.003),(.011,-.001,.0026),(.022,-.0035-.0003*i,.0020),(.033,-.0095-.0005*i,-.0022)]; path=[]
                for dx,dy,dc in way: a,c=facing(s*(x+dx*(1-.035*i)),y+dy); path.append(a+c*dc)
                path=[q+facing(q[0],q[1])[1]*.0008 for q in path]; lock(P,'moustache',path,r_,rng,.5,up=c,n=12,sides=12,groove=True,light=5)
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
if __name__=='__main__':
    import time; T=time.time(); studio.reset(); P,v,names,W,B=build(); print('built',time.time()-T,sum(len(p['v']) for p in P.all))
    pose_arms(P.all,B,names,W,v,19); pose_legs(P.all,B,names,W,v,2.5); scene(P,int(sys.argv[2]) if len(sys.argv)>2 else 12); what=sys.argv[1] if len(sys.argv)>1 else 'all'
    studio.OUT.mkdir(parents=True,exist_ok=True); here=studio.OUT/'chad'; BODY,HEAD=((0,.97,0),2.1),((0,1.77,.02),.46)
    if what=='final': # the seven pictures to hold beside the reference sheets
        here.mkdir(exist_ok=True)
        for n_,a_ in (('front',0),('side',90),('back',180),('three_quarter',35)): studio.shoot(str(here/f'{n_}.png'),a_,*BODY,res=(900,1180))
        for n_,a_ in (('head_front',0),('head_34',38),('head_side',90)): studio.shoot(str(here/f'{n_}.png'),a_,*HEAD,res=(1000,1000))
    if what in('all','body'): studio.sheet(str(studio.OUT/'body.png'),[(a_,*BODY) for a_ in (0,35,90,180)],res=(500,640))
    if what in('all','face'): studio.sheet(str(studio.OUT/'face.png'),[(a_,*HEAD) for a_ in (0,38,90)],res=(640,640))
    print(time.time()-T)
