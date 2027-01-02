"""Dot, the courier: body, clothes, hair and paint. python dot.py 48 draws the seven check pictures.
Everything is built in the metres of her reference sheet, where she is 1.63 m tall, and grown by K at the end so that she stands beside Chad as in the line-up."""
import sys; from hero import *
K=1.05
# ---- joints, in sheet metres
def places(j):
    for k,y in (('Hips',.900),('Spine',1.0),('Chest',1.115),('UpperChest',1.225),('Neck',1.350),('Head',1.433)): j[k]=(j[k][0],np.array([0,y,{'Neck':-.014,'Head':.012}.get(k,-.005)])*K)
    a=np.array([.148,1.285,-.020]); b=a+np.array([.215,-.25,-.016])*.80; c=b+np.array([.20,-.245,.055])*.84
    put_joints(j,{k:np.array(q)*K for k,q in {'Shoulder':(.050,1.310,-.015),'UpperArm':a,'LowerArm':b,'Hand':c,'LowerArmTwist':(b+c)/2,'UpperLeg':(.094,.850,.0),'LowerLeg':(.136,.470,.004),'Foot':(.164,.090,-.040),'Toes':(.184,.035,.070)}.items()})
    j['Weapon']=(j['Weapon'][0],np.array([.07,1.095,.285])*K)
PLACES['dot']=places
def shape_(face='smile'):
    v=V0.copy(); t=lambda a,k=1.: target(v,a,k); b=lambda a,k=1.: (target(v,a.replace('@','l'),k),target(v,a.replace('@','r'),k))
    t('macrodetails/caucasian-female-young',.75); t('macrodetails/asian-female-young',.15); t('macrodetails/african-female-young',.10); t('macrodetails/universal-female-young-averagemuscle-averageweight',.8); t('macrodetails/universal-female-young-maxmuscle-averageweight',.2)
    t('head/head-oval',.4); t('head/head-fat-decr',.5); t('chin/chin-width-decr',.6); t('chin/chin-bones-decr',.5); t('chin/chin-height-decr',.25); t('chin/chin-triangle',.5); t('chin/chin-prominent-incr',.15)
    b('cheek/@-cheek-bones-incr',.35); b('cheek/@-cheek-volume-decr',.1)
    b('eyes/@-eye-scale-incr',1.7); b('eyes/@-eye-height2-incr',.45); b('eyes/@-eye-height1-incr',.3); b('eyes/@-eye-bag-decr',1.); t('head/head-age-decr',.5); b('eyes/@-eye-corner1-up',.1); b('eyes/@-eye-corner2-up',.35); b('eyes/@-eye-trans-out',2.0)
    t('nose/nose-scale-horiz-decr',.25); t('nose/nose-point-up',.25); t('nose/nose-hump-decr',.3); t('nose/nose-width2-decr',.2); t('nose/nose-scale-vert-decr',.1)
    t('mouth/mouth-lowerlip-volume-incr',.15); t('mouth/mouth-scale-horiz-incr',.75); t('mouth/mouth-cupidsbow-incr',.2); t('mouth/mouth-scale-vert-decr',.25)
    e='expression/units/caucasian/'
    if face=='smile': t(e+'mouth-corner-puller',.45); t('mouth/mouth-angles-up',.6)
    if face=='calm': t(e+'mouth-compression',.35)
    if face=='shout': t(e+'mouth-corner-puller',.4); t(e+'mouth-parling',.9); t(e+'mouth-open',.55); t(e+'mouth-upward-retraction',.6); t(e+'nose-compression',.4)
    v*=.1; v=curl(v,(26,32,22),(8,14,10))
    v,names,W,B=fit(v,'dot',width=(.82,.86,.84,.86),depth=(.84,.80,.80,.80),limb=(.86,.90,.80,.80),hand=1.38,foot=.90,head=(1.09,1.20,1.17),neck=1.10,lift=.059)
    v=v/K; B={k:q/K for k,q in B.items()}; return v,names,W,B
def dot_arms(p,share,B): # slim, with a soft shoulder, biceps and the swell of the forearm
    up=[(.20,.34,80,80,.010),(.62,.34,6,60,.007),(.55,.40,150,60,.006)]; fore=[(.20,.50,50,70,.007),(.26,.50,-60,70,.006)]
    return arms(p,share,B,up,fore,([0,.35,.7,1.],[.044,.043,.041,.040]),([0,.25,.6,.85,1.1],[.046,.048,.041,.032,.032]),elbow=(.005,.020,.0))
TEAL,TEAL2,TEAL3='43867f','35686a','2a555a'
HAIR,ROOT,TIP='3d281c','1d120d','6b4a33'
CANVAS,CARGO,GLOVE='66604a','434a45','2c2b2d'
at=lambda y,Y,k: np.interp(y,Y,k)
oval=lambda x,z,cx,cz,a,b,p: ((np.abs((x-cx)/a)**p+np.abs((z-cz)/b)**p)**(1/p)-1)*np.minimum(a,b)
# the torso in the shirt: heights, half width, front, back
TY=[.865,.934,.985,1.052,1.11,1.174,1.23,1.28,1.32,1.37]; TW=[.161,.160,.147,.133,.141,.153,.160,.170,.172,.165]; TF=[.120,.126,.124,.120,.118,.116,.100,.078,.060,.045]; TB=[-.113,-.113,-.104,-.097,-.104,-.118,-.126,-.122,-.108,-.086]
def torso(q,grow=0.):
    y=q[:,1]; f,b=at(y,TY,TF),at(y,TY,TB); return oval(q[:,0],q[:,2],0,(f+b)/2,at(y,TY,TW),(f-b)/2,2.35)-grow
def ball(q,c,r): d=(q-np.array(c))/np.array(r); n=np.linalg.norm(d,axis=1); return n*(n-1)/(np.linalg.norm(d/np.array(r),axis=1)+1e-9)
def arm_line(B,s):
    a,b=B[s+'UpperArm'],B[s+'LowerArm']; return a,(b-a)/np.linalg.norm(b-a)
CUFF=.150  # from the shoulder joint to the end of the sleeve
def sleeve(q,a,d,r=(.064,.063,.061,.062)):
    t=(q-a)@d; away=np.linalg.norm((q-a-np.outer(t,d))*[1,1,.97],axis=1); return np.maximum(away-at(t,[-.02,.04,.10,.16],r),np.maximum(t-CUFF,-.035-t))
def turn(q,c,yaw=0.,roll=0.,pitch=0.): return q@about((1,0,0),pitch).T@about((0,0,1),roll).T@about((0,1,0),yaw).T+np.array(c)
def tint(n,h,v=None): c=np.tile(rgb(h),(n,1)); return c if v is None else c*np.asarray(v)[:,None]
def lock(P,name,path,r,rng,flat=.5,up=(0,0,1),n=16,sides=16,light=6,root=.7,end=.05):
    """One tapered lock: dark at the root, lighter to the tip, with shallow grooves."""
    p=curve(path,n); s=np.linspace(0,1,n); rad=r*np.clip(1-s**2.6,end,1)*(root+(1-root)*np.minimum(s*3,1)); q,g=tube(p,rad,sides,flat,up=up); th=np.tile(np.linspace(0,2*np.pi,sides,endpoint=False),n); mid=np.repeat(p,sides,0); q=mid+(q-mid)*(1+.05*np.cos(th*4+.6))[:,None]; t=np.repeat(s,sides)
    k=mix(mix(tint(len(q),ROOT),tint(len(q),HAIR),step(t,0,.35)),tint(len(q),TIP),.45*step(t,.4,1))*(rng.uniform(.85,1.12)*(1+.10*np.cos(th*4+.6)+.08*np.cos(th*7+rng.uniform(0,6))))[:,None]
    q,g=through(q,g,sub=1); k=k[cKDTree(mid+(tube(p,rad,sides,flat,up=up)[0]-mid)).query(q)[1]]; P.add(name,q,g,k,.62,light=strip(curve(path,light),r*1.03*np.r_[root+.15,np.ones(light-3),.8,.08],5,flat*1.1,up) if light else None)
def build():
    v,names,W,B=shape_(); P=Parts(); body=part('body'); arm=W[:,[i for i,k in enumerate(names) if 'Arm' in k or 'Hand' in k]].sum(1); v[:NB]=dot_arms(v[:NB],arm[:NB],B); b=v[:NB]; rng=np.random.default_rng(5); J=lambda n: v[JOINT[n]].mean(0); E=J('l-eye')
    print('eye',E.round(3),'crown',b[:,1].max().round(3)); skin(P,v,names,W,B,body,arm,E); eyes(P,v); shirt(P,v,B,body,arm); trousers(P); shoes(P); gloves(P,v,names,W,B,body,arm); bag(P); hat(P,E); hair(P,v,body,E,rng)
    for p in P.all: # from sheet metres to the game's
        p['v']=p['v']*K; t=tri(p['f']); c=p['v']-p['v'].mean(0)
        if (np.cross(c[t[:,0]],c[t[:,1]])*c[t[:,2]]).sum()<0: p['f']=[a[::-1] for a in p['f']] # the outside faces out
        if p['paint']: p['paint']=(lambda f: lambda q: f(q/K))(p['paint'])
        if p['light']: p['light']=(p['light'][0]*K,*p['light'][1:])
    return P,v*K,names,W,{k:q*K for k,q in B.items()}
def skin(P,v,names,W,B,body,arm,E):
    def mag(*ts):
        o=np.zeros(len(v))
        for t in ts: a=np.linalg.norm(Z[f'targets/{t}.vector'].astype(float),axis=1); i=Z[f'targets/{t}.index']; o[i]=np.maximum(o[i],a/a.max())
        return o
    lips=mag('mouth/mouth-upperlip-volume-incr','mouth/mouth-lowerlip-volume-incr'); ears=mag('ears/l-ear-scale-incr','ears/r-ear-scale-incr'); nose=mag('nose/nose-point-width-incr','nose/nose-volume-incr'); cheek=mag('cheek/l-cheek-volume-incr','cheek/r-cheek-volume-incr'); nails=np.zeros(len(v))
    keep=[a for a in body if v[a][:,1].mean()>1.22 or arm[a].mean()>.5 or .07<v[a][:,1].mean()<.30]; u,f,idx=tidy(v,keep); u,f2=through(u,f,sub=2); m1,_=through(np.stack([lips,ears,nose],1)[idx],f,sub=2); m2,_=through(np.stack([cheek,arm,nails],1)[idx],f,sub=2); n=normals(u,f2); col=tint(len(u),SKINTONE); head=u[:,1]>E[1]-.15
    red=tint(len(u),'ffffff')*[1,.60,.54]; warm=.75*m2[:,0]*head+.55*step(m1[:,2],.25,.9)+.6*step(m1[:,1],.2,.8); col=col*mix(np.ones((len(u),3)),red,np.clip(warm,0,.75)*.7)
    col=mix(col,tint(len(u),'b5665a'),step(m1[:,0],.16,.42)*.75)
    socket=np.exp(-(((np.abs(u[:,0])-E[0])/.026)**2+((u[:,1]-E[1]-.007)/.014)**2))*(u[:,2]>.05); col=col*(1-.30*socket[:,None]*np.array([.7,1,1]))
    under=step(-n[:,1],.1,.9); col=col*(1-.20*under[:,None]*np.array([.7,1,1])); col=col*(1-.08*noise(u,55,1)[:,None]*np.array([.5,1,1])); P.add('skin',u,f2,col,.62)
def eyes(P,v):
    for s,m in (('l',1),('r',-1)):
        e,f=through(*tidy(v,part(f'helper-{s}-eye'))[:2],sub=3); C=(e.max(0)+e.min(0))/2; R=(e[:,0].max()-e[:,0].min())/2; d=e-C; look=np.array([-.04*m,-.01,1.]); look/=np.linalg.norm(look); a=np.degrees(np.arccos(np.clip(d@look/np.linalg.norm(d,axis=1),-1,1))); w=tint(len(e),'f1ece4')
        k=mix(tint(len(e),'8a5a2c'),tint(len(e),'4a2c18'),step(a,18,38)); k=mix(k,tint(len(e),'1f120b'),step(a,38,43)); k=mix(k,w,step(a,44,48)); k=mix(tint(len(e),'0b0b0e'),k,step(a,18,21)); k=k*(1-.45*step(d[:,1],R*.15,R*.75)[:,None]); P.add('eye',e,f,k,.06)
        q,g,_=tidy(v,part(f'helper-{s}-eyelashes-2')); q,g=through(q,g,sub=1); q,g=through(q,g,solid=.0016); P.add('lashes',q,g,'17100d',.6)
    for group,name,c in (('helper-upper-teeth','teeth','f2ead9'),('helper-lower-teeth','lower teeth','e8dfcc')): e,f=through(*tidy(v,part(group))[:2],sub=1); P.add(name,e,f,c,.3)
def shirt_field(B):
    lines=[arm_line(B,s) for s in ('Left','Right')]
    def d(q):
        x=np.abs(q[:,0]); y=q[:,1]; o=torso(q)
        for m in (1,-1): o=melt(o,ball(q,(m*.066,1.172,.058),(.068,.074,.080)),.040)
        o=np.maximum(o,y-(1.378-.40*np.maximum(x-.07,0)))
        for a,w in lines: o=melt(o,sleeve(q,a,w),.022)
        o=np.maximum(o,.926-y); open_=.052*(y-1.238)/.092-x; return np.maximum(o,np.minimum(open_,(q[:,2]+.012)))
    return d
def cloth_shade(q,seed): return (.80+.34*noise(q,9,seed))*(.95+.10*noise(q,70,seed+1))
def shirt(P,v,B,body,arm):
    near_neck=[a for a in body if 1.18<v[a][:,1].mean()<1.40 and arm[a].mean()<.3]; tee=lambda q: np.minimum(1.318+.9*np.maximum(np.abs(q[:,0])-.02,0)-q[:,1]+0*q[:,2],np.minimum(q[:,1]-1.20,q[:,2]))
    t,f=shell(v,near_neck,tee,off=.004,loose=6,thick=.004); d=tee(t); P.add('tee',t,f,tint(len(t),'ddd5c8',cloth_shade(t,3)*(1-.25*near(d,.012,.0015))),.9)
    field=shirt_field(B); t,f=solid(field,(-.34,.90,-.16),(.34,1.40,.17),.005); t=smooth(t,f,3); t,f=through(t,f,sub=1); n=normals(t,f); lines=[arm_line(B,s) for s in ('Left','Right')]; on_arm=lambda q: np.max([np.where((np.abs(q[:,0])>.13)&(q[:,0]*m>0),(q-a)@w,-1.) for (a,w),m in zip(lines,(1,-1))],0)
    x,y=np.abs(t[:,0]),t[:,1]; w=noise(t,7,8)*4; crease=lambda a: (1-np.abs(np.sin(a/2)))**1.3*1.6-.6; s=on_arm(t); trunk=1-step(s,.0,.03)
    t=t+n*(trunk*(.005*near(y,.965,.040)*crease(y*95+w*1.8+x*16)+.0032*near(y,1.06,.05)*crease(y*80+w*2+x*20)*step(x,.05,.12)+.0030*near(np.hypot(x-.165,y-1.215),.055,.045)*crease(np.arctan2(y-1.215,.165-x)*9+w))+.0026*step(s,.0,.04)*crease(s*110+w*1.5)+.004*(noise(t,9,9)-.5)-.0035*near(x,0,.006)*(t[:,2]>0)*trunk)[:,None]
    def paint(q):
        x,y=np.abs(q[:,0]),q[:,1]; s=on_arm(q); arm_=s>.0; fr=q[:,2]>-.01; k=tint(len(q),TEAL,cloth_shade(q,6)); S=lambda d: step(d,-.0012,.0012); yoke=y-np.where(fr,1.292+.10*(x-.05),1.275)
        k=mix(k,tint(len(q),'3f767b',cloth_shade(q,6)),S(yoke)*(s<.028)); line=near(yoke,0,.0014)*(s<.028)+near(s,.028,.0016)*(x>.12)
        pocket=np.maximum(np.abs(q[:,0]+.092)-.040,np.abs(y-1.222)-.030); line=line+near(pocket,0,.0012)*(q[:,2]>.03)*(y<1.252); line=line+near(x,.0075,.0012)*fr*(y<1.24)
        k=k*(1-.5*np.clip(line,0,1))[:,None]; zip_=S(.0042-x)*fr*(y<1.246); k=mix(k,tint(len(q),'a9b0b0',.75+.35*(np.sin(y*2*np.pi/.006)>0)),zip_)
        for (a,w_),m in zip(lines,(1,-1)): # white patch on the sleeve, pointed below
            r=q-a; t_=r@w_; o=r-np.outer(t_,w_); up_=np.array([0,1,0])-w_*w_[1]; up_/=np.linalg.norm(up_); side=np.cross(w_,up_); ang=np.arctan2(o@side,o@up_)*.062; e=np.maximum(np.abs(ang)-.029,np.maximum(.040-t_,t_-(.083-.25*np.abs(ang)))); on_=(q[:,0]*m>.17)&(np.linalg.norm(o,axis=1)>.045)&(o@up_>0)
            k=mix(k,tint(len(q),'17545c'),S(.0022-e)*on_); k=mix(k,tint(len(q),'c6d2d2',.9+.15*noise(q,20,12)),S(-e)*on_)
        return k
    P.add('shirt',t,f,paint(t),.84,paint=paint)
    # waistband, ribbed
    def band(q): return np.maximum(torso(q,.003),np.abs(q[:,1]-.902)-.031)
    t,f=solid(band,(-.20,.86,-.15),(.20,.945,.16),.004); t=smooth(t,f,3); t,f=through(t,f,sub=1); n=normals(t,f); th=np.arctan2(t[:,0],t[:,2]); t=t+n*(.0012*np.sin(th*80))[:,None]; rib=lambda q: mix(tint(len(q),TEAL2,cloth_shade(q,14)*(1+.10*np.sin(np.arctan2(q[:,0],q[:,2])*80))),tint(len(q),'a9b0b0'),step(.0042-np.abs(q[:,0]),-.001,.001)*(q[:,2]>0)); P.add('band',t,f,rib(t),.86,paint=rib)
    # rolled cuffs with a tab
    for s,m in (('Left',1),('Right',-1)):
        a,w=arm_line(B,s); up_=np.array([0,1,0])-w*w[1]; up_/=np.linalg.norm(up_); side=np.cross(w,up_)
        rows=[(CUFF-.044,.0625),(CUFF-.046,.0665),(CUFF-.038,.0690),(CUFF-.018,.0690),(CUFF+.002,.0695),(CUFF+.006,.0665),(CUFF+.004,.0610),(CUFF-.012,.0560)]; S=36; ph=np.linspace(0,2*np.pi,S,endpoint=False); q=np.concatenate([a+w*t_+r*(np.outer(np.cos(ph),up_)+np.outer(np.sin(ph),side)) for t_,r in rows]); g=[[i*S+j,i*S+(j+1)%S,(i+1)*S+(j+1)%S,(i+1)*S+j] for i in range(len(rows)-1) for j in range(S)]; q,g=through(q,g,sub=2)
        nn=normals(q,g); c=a+np.outer((q-a)@w,w)
        if ((q-c)*nn).sum()<0: g=[e[::-1] for e in g]; nn=-nn
        q=q+nn*(.0022*crease(noise(q,14,31)*9+(q-a)@w*60))[:,None]; P.add('cuffs',q,g,tint(len(q),TEAL2,cloth_shade(q,15)),.86)
        q,g=block((.020,.056,.005),.002,1); M=np.stack([side,-w,up_],1); q=q@M.T+a+w*(CUFF-.030)+up_*.0705; P.add('tabs',q,g,tint(len(q),TEAL,.9+.0*q[:,0]),.84); q,g=through(*tube([a+w*(CUFF-.046)+up_*.072,a+w*(CUFF-.046)+up_*.0755],[.0055,.0055],12),bevel=.001); P.add('tabs',q,g,'8fb0b0',.4)
    # collar: stands round the neck, folds over and ends in two points
    N_,R_=49,9; open_=.50; th=np.linspace(-1,1,N_)*(np.pi-open_); V=[]
    for a in th: # a=0 is the back of the neck
        u=abs(a)/(np.pi-open_); sg=np.sign(a) if a else 1.; way=np.array([np.sin(a),0,-np.cos(a)]); frontal=step(u,.40,1.); tip=step(u,.72,1.); base=np.array([0,1.345-.022*frontal,-.014])+way*np.array([.063,1,.060+.010*frontal]); top=base+[0,.064-.028*frontal,-.008*(1-frontal)]+way*.002
        low=top+way*(.022+.006*frontal)*[1,1,1]+[sg*.024*tip,-.052-.030*tip,.014*tip]; c=[base,base*.5+top*.5+way*.002,top,top*.9+low*.1+way*.004+[0,.004,0],top*.72+low*.28+way*.006,top*.45+low*.55+way*.008,top*.2+low*.8+way*.005,low+way*.001,low]; V+=c
    V=np.array(V); g=[[i*R_+j,i*R_+j+1,(i+1)*R_+j+1,(i+1)*R_+j] for i in range(N_-1) for j in range(R_-2)]; V,g,_=tidy(V,g); q,g=through(V,g,sub=2); 
    c=np.cross(q[np.array([a[1] for a in g])]-q[np.array([a[0] for a in g])],q[np.array([a[2] for a in g])]-q[np.array([a[0] for a in g])]); 
    q,g=through(q,g,solid=.005); edge=cKDTree(V[[i*(R_-1)+R_-2 for i in range(N_)]]); d=edge.query(q)[0]; P.add('collar',q,g,tint(len(q),TEAL,cloth_shade(q,16)*(1-.4*near(d,.006,.0014))),.84)
    # name tag on the chest
    z0=front_of(P,'shirt',-.092,1.250); q,g=block((.060,.019,.006),.002,1); P.add('tag',turn(q,(-.092,1.249,z0+.001),yaw=-22,pitch=-18),g,'9a9c94',.5)
def front_of(P,name,x,y,wide=.012):
    t=np.concatenate([p['v'] for p in P.all if p['name']==name]); t=t[(np.abs(t[:,0]-x)<wide)&(np.abs(t[:,1]-y)<wide)]; return np.median(t[t[:,2]>0][:,2]) if (t[:,2]>0).any() else t[:,2].max()
LY=[.15,.183,.236,.277,.354,.43,.476,.55,.644,.72,.80]; LO=[.204,.205,.208,.223,.224,.212,.207,.206,.205,.198,.176]; LI=[.119,.118,.112,.094,.077,.076,.066,.045,.023,.006,.002]; LB=[-.086,-.089,-.098,-.111,-.108,-.083,-.076,-.077,-.090,-.098,-.100]; LF=[.012,.013,.022,.034,.043,.074,.080,.086,.094,.102,.110]
def leg(q,grow=0.):
    y=q[:,1]; o,i,b,f=(at(y,LY,k) for k in (LO,LI,LB,LF)); return oval(np.abs(q[:,0]),q[:,2],(o+i)/2,(f+b)/2,(o-i)/2,(f-b)/2,2.25)-grow
def trousers(P):
    def d(q):
        x,y,z=np.abs(q[:,0]),q[:,1],q[:,2]; w=at(y,[.72,.766,.82,.868,.92],[.190,.183,.173,.164,.156]); seat=np.maximum(((x/w)**2.5+(np.abs(z-.006)/at(y,[.72,.80,.92],[.105,.110,.108]))**2.5)**(1/2.5)*.12-.12,.742-y); cheek=ball(q*[0,1,1]+np.column_stack([x,0*x,0*x]),(.078,.800,-.056),(.080,.082,.066)); return np.maximum(np.maximum(melt(melt(np.maximum(leg(q),y-.79),seat,.035),cheek,.025),y-.915),.226-y)
    t,f=solid(d,(-.26,.21,-.15),(.26,.93,.15),.006); t=smooth(t,f,4); t,f=through(t,f,sub=1); n=normals(t,f); x,y=np.abs(t[:,0]),t[:,1]; w=noise(t*[1,1.6,1],7,21)*4; a=np.arctan2(t[:,2]+.02,x-.145); back=step(-t[:,2],-.03,.04); crease=lambda a: (1-np.abs(np.sin(a/2)))**1.3*1.6-.6
    t=t+n*(.0075*near(y,.290,.050)*crease(y*105+w*2.4+np.sin(a*2)*2.2)+.0065*near(y,.470,.055)*crease(y*92+w*2+x*18)*(.45+.55*back)+.004*near(np.hypot(x,y-.76),.09,.06)*crease(np.arctan2(y-.76,x)*7+w*1.5)+.003*near(y,.38,.05)*crease(y*60+w*2)+.005*(noise(t,8,28)-.5)-.004*near(x,0,.003)*(y>.77))[:,None]
    def paint(q):
        x,y,z=np.abs(q[:,0]),q[:,1],q[:,2]; k=tint(len(q),CARGO,cloth_shade(q,22)); k=mix(k,tint(len(q),'55533c',cloth_shade(q,24)),.45*step(noise(q,6,25),.45,.75)); line=.8*near(z-at(y,LY,np.array(LF)*.5+np.array(LB)*.5),0,.0016)*(x>.13)*(y<.86)+near(np.hypot(x-.170,y-.885)-.062,0,.0014)*(z>.02)*(y>.80)
        fly=np.where(z>0,near(np.abs(q[:,0]-.014),0,.0012)*(y>.80)*(q[:,0]>0),0)+near(x,0,.0015)*(y>.74); line=line+fly+near(np.maximum(np.abs(x-.075)-.034,np.abs(y-.845)-.007),0,.0014)*(z<-.03); knee=near(np.hypot((x-.137)/.055,(y-.475)/.052),1,.03)*(z>.02)*.35; return k*(1-.5*np.clip(line+knee,0,1))[:,None]
    P.add('trousers',t,f,paint(t),.88,paint=paint)
    t,f=solid(lambda q: np.maximum(leg(q,-.001),np.abs(q[:,1]-.212)-.032),(-.25,.17,-.13),(.25,.255,.06),.004); t=smooth(t,f,3); t,f=through(t,f,sub=1); n=normals(t,f); ang=lambda q: np.arctan2(q[:,2]+.038,np.abs(q[:,0])-.163); t=t+n*(.0012*np.sin(ang(t)*34))[:,None]; rib=lambda q: tint(len(q),'363a36',cloth_shade(q,26)*(1+.14*np.sin(ang(q)*34))); P.add('ankle bands',t,f,rib(t),.88,paint=rib)
    for m in (1,-1): # cargo pockets wrap the outside of the thigh
        for size,c,o,h in (((.118,.158,.026),(0,.622,0),.0,CARGO),((.126,.046,.032),(0,.690,0),.002,'3a403b')):
            q,g=block(size,.008,2); ca,sa=q[:,0]/.10,q[:,2]; y=q[:,1]+c[1]; r=at(y,LY,LO)*.5-at(y,LY,LI)*.5; cx=at(y,LY,LO)*.5+at(y,LY,LI)*.5; cz=at(y,LY,LF)*.5+at(y,LY,LB)*.5; rz=at(y,LY,LF)*.5-at(y,LY,LB)*.5; q=np.column_stack([m*(cx+(r+.006+sa)*np.cos(ca)),y,cz-.004+(rz+.006+sa)*np.sin(ca)*1.0]); q=q+normals(q,g)*(.004*(noise(q,26,33)-.5))[:,None]; g=g if m>0 else [a[::-1] for a in g]; k=tint(len(q),h,cloth_shade(q,34)); 
            if o==0: k=k*(1-.45*near(np.abs(ca)-.18,0,.02))[:,None]
            P.add('pockets',q,g,k,.88)
def shoes(P):
    S=40; th=np.linspace(0,2*np.pi,S,endpoint=False)
    for m in (1,-1):
        def slices(rows,grow=0.):
            vv=[]
            for y,z0,z1,w,p in rows: c,r=(z0+z1)/2,(z1-z0)/2+grow; ct,st=np.cos(th),np.sin(th); X=np.sign(ct)*np.abs(ct)**(2/p)*(w+grow); Zz=np.sign(st)*np.abs(st)**(2/p)*r; z=Zz+c; waist=1-.14*near(z,-.010,.045)*(y<.07)+.08*step(z,.05,.11)*(y<.08)-.10*step(-z,.03,.09); vv.append(np.stack([X*waist+m*(.168+.20*(z+.02)),np.full(S,y)+.010*step(z,.12,.17)*(y<.05),z],1))
            g=[[i*S+j,i*S+(j+1)%S,(i+1)*S+(j+1)%S,(i+1)*S+j] for i in range(len(rows)-1) for j in range(S)]+[list(range(S))[::-1],[(len(rows)-1)*S+j for j in range(S)]]; return np.concatenate(vv),[a[::-1] for a in g]
        q,g=slices([(.026,-.094,.160,.044,2.5),(.040,-.097,.163,.046,2.5),(.058,-.096,.157,.045,2.4),(.070,-.094,.138,.043,2.3),(.082,-.093,.106,.040,2.2),(.094,-.093,.072,.038,2.1),(.108,-.095,.042,.0375,2.1),(.119,-.097,.026,.038,2.1),(.123,-.093,.020,.034,2.1),(.116,-.087,.014,.029,2.1),(.100,-.080,.006,.026,2.1)]); q,g=through(q,g,sub=2); n=normals(q,g); q=q+n*(.0022*(noise(q,16,61)-.5)+.0015*near(q[:,2],.095,.02)*np.sin(q[:,2]*220)*(q[:,1]>.05))[:,None]
        def paint(q):
            y,z=q[:,1],q[:,2]; k=tint(len(q),'34555a',cloth_shade(q,62)); toe=z-(.098-.35*(y-.04)); heel=-.050-.25*(y-.05)-z; side=.055+.30*np.maximum(.045-np.abs(z-.045),0)-y; light_=tint(len(q),'3f7875',cloth_shade(q,63)); k=mix(k,light_,np.clip(step(toe,-.001,.001)+step(heel,-.001,.001)+step(side,-.001,.001)*(z<.098),0,1)); return k*(1-.5*np.clip(near(toe,0,.0015)+near(heel,0,.0015)+near(side,0,.0015)*(z<.095)+near(y,.116,.0015),0,1))[:,None]
        P.add('shoes',q,g,paint(q),.72,paint=paint)
        q,g=slices([(.000,-.099,.165,.046,2.6),(.004,-.103,.170,.0495,2.6),(.028,-.103,.172,.0510,2.6),(.036,-.100,.168,.0485,2.6)]); q,g=through(q,g,sub=1); P.add('soles',q,g,tint(len(q),'b9bcb6',(.80+.25*noise(q,20,64))*(1-.35*near(q[:,1],.020,.0015))),.8)
        cx=lambda z: m*(.168+.20*(z+.02)); top=lambda z: np.interp(z,[.0,.016,.034,.066,.104,.138],[.134,.124,.111,.096,.083,.070])
        q,g=tube(curve([[cx(z),y,z] for z,y in ((.090,.082),(.064,.099),(.038,.117),(.020,.134),(.012,.145))],12),[.018,.022,.024,.025,.026,.026,.026,.026,.026,.025,.022,.014],14,.30,up=(0,1,.6)); P.add('tongue',q,g,tint(len(q),'38696a',cloth_shade(q,65)),.8)
        for z in (.030,.048,.066,.084): y=top(z); q,g=tube(curve([[cx(z)-.030,y-.014,z-.010],[cx(z)-.018,y+.004,z-.002],[cx(z),y+.011,z+.002],[cx(z)+.018,y+.004,z-.002],[cx(z)+.030,y-.014,z-.010]],11),.0044,8,.6,up=(0,1,.5)); P.add('laces',q,g,'c4c8c4',.8)
def gloves(P,v,names,W,B,body,arm):
    tips=np.zeros(len(v))
    for k,l in W_.items():
        b_=k.split('.')[0]
        if b_.startswith('finger') and (b_[-1] in '23'): 
            for i,w in l: tips[int(i)]+=w
    tree=cKDTree(v[:NB])
    for m,S in ((1,'Left'),(-1,'Right')):
        A,H=B[S+'LowerArm'],B[S+'Hand']; ax=(H-A)/np.linalg.norm(H-A); mine=[a for a in body if arm[a].mean()>.9 and v[a][:,0].mean()*m>0 and ((v[a]-H)@ax).mean()>-.08]; knuckle=v[JOINT[('l' if m>0 else 'r')+'-finger-3-1']].mean(0); along=lambda q: (q-H)@ax
        n_=normals(v[:NB],body); back=n_[tree.query(H*.5+knuckle*.5+[0,.03,0])[1]]; hole_at=H*.55+knuckle*.45; side=np.cross(ax,back); side/=np.linalg.norm(side)
        def where(q):
            d,i=tree.query(q,k=6); g=1/(d+.002)**2; t=(tips[i]*g).sum(1)/g.sum(1); r=q-hole_at; hole=np.maximum(np.abs(r@ax)-.010,np.abs(r@side)-.019); return np.minimum(np.minimum((.45-t)*.05,along(q)+.040),np.where(r@back>.004,hole,1.))
        t,f=shell(v,mine,where,off=.0030,loose=1,thick=.0030,sub=2,folds=lambda q: .0035*step(-along(q),.004,.014)+.0012*(noise(q,45,51)-.5)); s=along(t); k=tint(len(t),GLOVE,.75+.5*noise(t,24,52)); k=mix(k,tint(len(t),'3a383a',.8+.4*noise(t,24,53)),step(-s,.004,.008)); k=k*(1-.5*near(s,-.006,.002)-.4*near(s,-.032,.0015))[:,None]; kn=np.min([np.linalg.norm(t-v[JOINT[('l' if m>0 else 'r')+f'-finger-{i}-1']].mean(0)-back*.012,axis=1) for i in range(2,6)],0); k=mix(k,tint(len(t),'6b6663'),.7*step(.012-kn,0,.006)); P.add('gloves',t,f,k,.75)
def bag(P):
    cloth=np.concatenate([p['v'] for p in P.all if p['name'] in('shirt','band','trousers')]); A,H=np.array([.118,1.35,0]),np.array([-.175,.93,0]); u=(A-H)/np.linalg.norm(A-H); nrm=np.cross(u,[0,0,1.]); mid=(A+H)/2
    rel=cloth-mid; off=rel@nrm; inside=np.abs(rel@u)<.40; S=120; ph=np.linspace(0,2*np.pi,S,endpoint=False); way=np.stack([np.cos(ph),np.sin(ph)],1)
    hooks=np.array([[-.205,.915,-.050],[-.205,.965,-.185]])-mid
    def ring(o,lift):
        m=inside&(np.abs(off-o)<.006)&(cloth[:,1]>.88); pts=np.column_stack([rel[m]@u,rel[m][:,2]]); pts=np.concatenate([pts,np.column_stack([hooks@u,hooks[:,2]])]); from scipy.spatial import ConvexHull; h=pts[ConvexHull(pts).vertices]; h=np.concatenate([h,h[:1]]); L=np.r_[0,np.cumsum(np.linalg.norm(np.diff(h,axis=0),axis=1))]
        c=h[:-1].mean(0); fine=np.stack([np.interp(np.linspace(0,L[-1],900),L,h[:,k]) for k in (0,1)],1)-c; a=np.arctan2(fine[:,1],fine[:,0])%(2*np.pi); i=np.argsort(a); r=np.interp(ph,a[i],np.linalg.norm(fine,axis=1)[i],period=2*np.pi); own=pts[:-2]-c; oa=np.arctan2(own[:,1],own[:,0])%(2*np.pi); bin_=(oa/(2*np.pi)*S+.5).astype(int)%S; far=np.zeros(S); np.maximum.at(far,bin_,np.linalg.norm(own,axis=1)); ok=far>.6*r; far=np.interp(np.arange(S),np.flatnonzero(ok),far[ok],period=S); high=step((c+way*r[:,None])[:,0],-.02,.06); r=r*(1-high)+(.25*r+.75*far)*high
        for _ in range(3): r=np.convolve(np.r_[r[-3:],r,r[:3]],[.1,.2,.4,.2,.1],'same')[3:-3]
        return c+way*(r+lift)[:,None]
    def strap(wide,lift,thick,keep,name,c,rough=.85):
        rows=[(-wide,lift),(-wide,lift+thick),(-wide*.9,lift+thick*1.15),(0,lift+thick*1.15),(wide*.9,lift+thick*1.15),(wide,lift+thick),(wide,lift)]; flat=np.max([ring(o,0) @np.eye(2) if False else np.zeros((S,2)) for o in (0,)],0) if False else None; q=[]
        rings={o:ring(o,0.) for o in {r[0] for r in rows}}; cen=np.mean([r.mean(0) for r in rings.values()],0)
        for o,l in rows: r=rings[o]; d=r-cen; q.append(mid+np.outer(r[:,0]+d[:,0]/np.linalg.norm(d,axis=1)*l,u)+np.outer(np.full(S,o),nrm)+np.outer(r[:,1]+d[:,1]/np.linalg.norm(d,axis=1)*l,[0,0,1.]))
        q=np.concatenate(q); g=[[a*S+b,a*S+(b+1)%S,(a+1)*S+(b+1)%S,(a+1)*S+b] for a in range(len(rows)-1) for b in range(S)]; g=[a for a in g if keep(q[a].mean(0))]; q,g,_=tidy(q,g); q,g=through(q,g,sub=1); n=normals(q,g)
        if (n*(q-mid-np.outer((q-mid)@nrm,nrm))).sum()<0: g=[a[::-1] for a in g]
        o=np.abs((q-mid)@nrm); P.add(name,q,g,tint(len(q),c,cloth_shade(q,71)*(1-.35*near(o,wide*.78,.0013))),rough)
    strap(.024,.002,.004,lambda c: not(c[0]<-.195 and -.20<c[2]<-.035),'strap',CANVAS); strap(.031,.006,.006,lambda c: (c-mid)@u>.168,'strap','575039')
    s=np.concatenate([p['v'] for p in P.all if p['name']=='strap']); c=mid+u*(.045); z0=s[(np.linalg.norm((s-c)[:,:2],axis=1)<.03)&(s[:,2]>0)][:,2].max(); roll=np.degrees(np.arctan2(u[1],u[0]))-90
    for a,b_,w,h in ((0,.020,.062,.008),(0,-.020,.062,.008),(.027,0,.008,.046),(-.027,0,.008,.046)): q,g=block((w,h,.008),.0025); P.add('buckle',turn(q+[a,b_,0],(c[0],c[1],z0-.001),roll=roll,pitch=-6),g,'9a9c9b',.32)
    # the bag: body, flap, straps of the flap, and the pieces the shoulder strap is sewn to
    at_,yaw=(-.240,.842,-.118),-100; put=lambda q: turn(q,at_,yaw=yaw,roll=0)
    def box(size,c,h,bev=.016,taper=0.,puff=.006,seam=True):
        q,g=block(size,bev,2,taper); q=q+normals(q,g)*(puff*(noise(q,18,72)-.4))[:,None]; e=size[1]/2-np.abs(q[:,1]); k=tint(len(q),h,cloth_shade(q,73)*(1-.40*near(e,.010,.0014)*seam)); P.add('bag',put(q+np.array(c)),g,k,.86)
    box((.196,.225,.080),(0,-.008,0),'77693f',.034,-.05,.002); box((.208,.126,.022),(0,.048,.050),'7d6e45',.010,0,.002); box((.206,.022,.110),(0,.106,-.002),'7d6e45',.010,0,.003,False); box((.206,.10,.012),(0,.060,-.046),'7d6e45',.005,0,.003,False)
    box((.030,.085,.008),(.0,-.010,.064),'574c2a',.002,0,.0); box((.034,.026,.014),(.0,-.022,.067),'8b8f90',.003,0,0,False)
    for x in (-.088,.088): box((.022,.050,.040),(x*1.10,.086,-.004),'665933',.004,0,.0)
def hat(P,E):
    cz,ax,az,top=.000,.099,.114,E[1]+.153; rim=lambda a: E[1]+np.interp(np.abs((a+np.pi)%(2*np.pi)-np.pi),[0,.5,1.1,1.6,2.4,np.pi],[.062,.058,.043,.032,.016,.008]); NA,NV=72,16; V=[]
    def crown(a,t): # a=0 is the front, t runs from the rim to the top
        r=np.cos(t*np.pi/2)**.74 if t<1 else 0.; y=rim(a)+(top-rim(a))*np.sin(t*np.pi/2)**.92; return np.array([ax*r*np.sin(a),y,cz+az*r*np.cos(a)*(1+.05*np.cos(a)*(1-t))-.010*t])
    A=np.linspace(0,2*np.pi,NA,endpoint=False); T=np.linspace(0,1,NV); V=np.array([crown(a,t) for t in T for a in A]); hole=lambda a,y: np.hypot((a-np.pi)/.42,np.maximum(y-(rim(np.pi)+.016),0)/.046)<1
    g=[[i*NA+j,i*NA+(j+1)%NA,(i+1)*NA+(j+1)%NA,(i+1)*NA+j] for i in range(NV-1) for j in range(NA)]; g=[q for q in g if not(hole(A[q[0]%NA] if q[0]%NA else 0,V[q][:,1].mean()) and V[q][:,1].mean()>rim(np.pi)+.014)]
    q,g2,_=tidy(V,g); q,g2=through(q,g2,sub=1)
    def paint(q):
        a=np.arctan2(q[:,0]/ax,(q[:,2]-cz)/az); y=q[:,1]; k=tint(len(q),TEAL,cloth_shade(q,81)*(.96+.05*np.sin(a*3))); seam=near(np.abs(np.sin(a*3)),0,.030)*(np.hypot(q[:,0],q[:,2])>.02)*(np.cos(a*3)*np.cos(a)>-9); edge=near(y-rim(a),.012,.0013); k=k*(1-.42*np.clip(seam+edge,0,1))[:,None]; S=lambda d: step(d,-.001,.001); e=np.maximum(np.abs(q[:,0])-.036,np.abs(y-(E[1]+.104))-.0160); fr=q[:,2]>0; k=mix(k,tint(len(q),'17545c'),S(.0022-e)*fr); return mix(k,tint(len(q),'c6d2d2',.9+.15*noise(q,20,82)),S(-e)*fr)
    q,g2=through(q,g2,solid=.0045); P.add('cap',q,g2,paint(q),.82,paint=paint); q,g=block((.020,.009,.020),.004,2); P.add('cap',q+[0,top+.001,cz-.010],g,TEAL2,.8)
    M,L=33,9; V=[]
    for side in (1,0): # the peak, above and below
        for l in np.linspace(0,1,L):
            for s in np.linspace(-1,1,M): a=s*1.12; root=np.array([ax*np.sin(a),rim(a)+.006,cz+az*1.05*np.cos(a)-.004]); out=np.array([.094*np.sin(s*1.42),0,cz+az*1.05+.080*np.cos(s*1.50)**.75]); q=root*(1-l)+out*l; q[1]=rim(a)*(1-l)+rim(0)*l+.006+.012*np.sin(l*2.2)*(1-s*s)-.022*(s*s)*l-.006*l**2-(0 if side else .007); V.append(q)
    V=np.array(V); n_=M*L; g=[[i*M+j,i*M+j+1,(i+1)*M+j+1,(i+1)*M+j] for i in range(L-1) for j in range(M-1)]; g2=[[x+n_ for x in a[::-1]] for a in g]; rimg=[[(L-1)*M+j,(L-1)*M+j+1,n_+(L-1)*M+j+1,n_+(L-1)*M+j] for j in range(M-1)]+[[i*M,(i+1)*M,n_+(i+1)*M,n_+i*M] for i in range(L-1)]+[[(i+1)*M+M-1,i*M+M-1,n_+i*M+M-1,n_+(i+1)*M+M-1] for i in range(L-1)]
    q,f=through(V,[a[::-1] for a in g+g2+rimg],sub=1); q=np.asarray(q); l=np.hypot(q[:,0]/.094,(q[:,2]-cz-az*1.05+.02)/.100); k=tint(len(q),TEAL,cloth_shade(q,83)); k=k*(1-.35*np.clip(near(l,.90,.012)+near(l,.74,.012),0,1))[:,None]; P.add('cap',q,f,k,.82)
    q,g=tube(curve([np.array([ax*1.0*np.sin(np.pi+d),rim(np.pi)+.009,cz+az*.965*np.cos(np.pi+d)]) for d in np.linspace(-.46,.46,7)],14),.0095,10,.35,up=(0,0,1)); P.add('cap',q,g,TEAL3,.8)
TAIL=[(0,.026,-.098),(0,.036,-.135),(0,.008,-.172),(0,-.060,-.182),(0,-.120,-.172),(0,-.178,-.192)]  # the ponytail, from her eyes
def hair(P,v,body,E,rng):
    b=v[:NB]; hd=[a for a in body if b[a][:,1].mean()>E[1]-.13]; hv,hf,_=tidy(v,hd); hn=normals(hv,hf); tree=cKDTree(hv); ey=E[1]
    def on(p): i=tree.query(p)[1]; return hv[i],hn[i]
    def line(q): z=q[:,2]; return np.interp(z,[-.10,-.070,-.050,-.036,-.027,-.018,.012,.026,.036,.050,.075,.10],[ey-.074,ey-.068,ey-.056,ey-.030,ey+.006,ey+.030,ey+.026,ey-.012,ey-.004,ey+.034,ey+.062,ey+.070])
    edge=lambda q: q[:,1]-line(q)-.003*np.sin(np.arctan2(q[:,0],q[:,2])*40+3*noise(q,30,75))
    pull=lambda q: np.arctan2(q[:,1]-(ey+.026),np.hypot(np.abs(q[:,0]),q[:,2]+.105)) # all strands run to where the tail is tied
    strand=lambda q: streaks(pull(q)*38,np.hypot(q[:,1]-ey-.026,q[:,2]+.1),71)
    t,f=shell(v,hd,edge,off=.005,loose=4,thick=.005,sub=2,folds=lambda q: -.0045*(1-step(edge(q),0,.016))+.0007*strand(q))
    def hair_paint(q): g=strand(q); k=mix(mix(tint(len(q),ROOT),tint(len(q),HAIR),step(g,-1.,.1)),tint(len(q),TIP),.45*step(g,.2,1)); return mix(tint(len(q),'7a5038'),k,step(edge(q),.0005,.009))
    P.add('hair',t,f,hair_paint(t),.55,paint=hair_paint)
    for s in (1,-1): # loose strands in front of the ears, and a few by the nape
        for z,y0,path,r in ((.030,.050,((.006,-.020,.010),(.014,-.060,.012),(.012,-.100,.016),(.020,-.140,.010)),.0115),(.014,.050,((.008,-.020,.004),(.016,-.050,.004),(.022,-.080,.006),(.014,-.110,.012)),.0100),(.046,.050,((.004,-.014,.004),(.009,-.040,.006),(.012,-.064,.004),(.005,-.086,.008)),.0070)):
            a,c=on(np.array([s*.085,ey+y0,z])); pts=[a+c*.002]+[a+c*.006+np.array([s*x,y-.0,z_]) for x,y,z_ in path]; k=1+.12*rng.uniform(-1,1); lock(P,'locks',pts,r*k,rng,.45,up=(s*.9,0,.45))
        a,c=on(np.array([s*.050,ey-.045,-.075])); lock(P,'locks',[a-c*.002,a+c*.004+[0,-.015,0],a+c*.005+[s*.004,-.036,-.004]],.006,rng,.5,up=c,light=5)
    for x0,x1,y1,r in ((-.006,.034,.046,.0115),(.006,.056,.024,.0135),(.022,.073,.002,.0125),(-.016,-.046,.050,.0095),(-.034,-.068,.030,.0100)): # the fringe, swept to both sides from a parting
        pts=[]
        for u in (0,.35,.7,1): x=x0+(x1-x0)*u**.8; a,c=on(np.array([x,ey+.078+(y1-.078)*u**1.4,.13-.5*abs(x)])); pts.append(a+c*(.008-.003*u))
        lock(P,'locks',pts,r,rng,.38,up=(0,.25,1))
    for s in (1,-1): # brows: thick, with a clear arch
        ahead=np.flatnonzero((hv[:,2]>.03)&(hn[:,2]>.05)); flat_=cKDTree(hv[ahead][:,:2])
        def facing(x,y): d,i=flat_.query([x,y],k=5); w=1/(d+1e-4)**2; w/=w.sum(); i=ahead[i]; n=(hn[i]*w[:,None]).sum(0); return np.array([x,y,(hv[i][:,2]*w).sum()]),n/np.linalg.norm(n)
        line_=lambda u: (E[0]-.0190+.043*u,ey+.0185+np.interp(u,[0,.35,.68,.85,1],[0,.0055,.0095,.0075,.0015])); wide=lambda u: np.interp(u,[0,.06,.35,.7,.9,1],[.0016,.0042,.0054,.0042,.0024,.0006]); us=np.linspace(0,1,40); way=[facing(s*line_(u)[0],line_(u)[1]) for u in us]; cs=smooth_line(np.array([c for _,c in way]),12); mid=smooth_line(np.array([a for a,_ in way]),6)+cs*.0018
        q,g=tube(mid,wide(us),20,.40,up=cs); st=streaks(np.repeat(us,20)*26-np.cos(np.tile(np.linspace(0,2*np.pi,20,endpoint=False),40))*2.2*s,np.zeros(len(q)),90); P.add('brows',q,g,mix(tint(len(q),'2a1a11'),tint(len(q),'4a3022'),step(st,-.8,.9)),.65); us=np.linspace(0,1,7); way=[facing(s*line_(u)[0],line_(u)[1]) for u in us]; P.all[-1]['light']=strip(np.array([a+c*.0018 for a,c in way]),np.maximum(wide(us),.0008),7,.42,np.array([c for _,c in way]))
    spine=curve(np.array(TAIL)+[0,ey,0],24); s_=np.linspace(0,1,24); fat=np.interp(s_,[0,.12,.35,.62,.85,1],[.014,.030,.047,.045,.028,.005])
    q,g=tube(spine[:20],fat[:20]*.84*np.r_[np.ones(15),.9,.75,.55,.3,.05],24,.72,up=(0,1,.3)); k=tint(len(q),'2a1a12'); P.add('ponytail',q,g,k,.55)
    side=np.array([1.,0,0]); d=np.gradient(spine,axis=0); d/=np.linalg.norm(d,axis=1,keepdims=True); up=np.cross(side,d)
    for i in range(13): # long locks round it, ending at different heights
        a=i/13*2*np.pi; l=rng.uniform(.70,1.06); pts=[]
        for u in (0,.15,.35,.6,.8,1.): j=min(u*l,1)*23; c=lambda A: np.array([np.interp(j,np.arange(24),A[:,k]) for k in range(3)]); r=np.interp(min(u*l,1),s_,fat); w=a+.9*u*np.sin(i*2.1); pts.append(c(spine)+(side*np.cos(w)*r+c(up)*np.sin(w)*r*.72)*(.78+.45*(u>.9))+[0,-.012*max(u*l-.94,0)*8,0])
        o=side*np.cos(a)+up[10]*np.sin(a)*.8; lock(P,'ponytail',pts,(.021*rng.uniform(.8,1.2)),rng,.42,up=o,n=20,light=7)
    q,g=tube(curve([spine[1]+(side*np.cos(a)+up[1]*np.sin(a)*.9)*.0165 for a in np.linspace(0,2*np.pi,17)],32),.0055,8); P.add('ponytail',q,g,TEAL3,.8,light=())
def brow(v): return v[JOINT['l-eye']].mean(0)+[.005,.024,.030]
def jaw(v): return np.array([0,v[JOINT['l-eye']].mean(0)[1]-.045,.020])
def faces(v): return {k: np.where(W_HEAD[:,None]>.5,shape_(k)[0]*K-v,0.) for k in ('calm','shout')}
def dyed(p,c): return c[:,2]>c[:,0]*1.9  # the teal, without patches and zip
BUDGET={'skin':4200,'teeth':90,'lower teeth':60,'lashes':160,'tee':160,'shirt':2600,'band':420,'cuffs':520,'tabs':120,'collar':620,'tag':44,'trousers':2100,'ankle bands':360,'pockets':420,'shoes':900,'soles':320,'tongue':100,'laces':360,'gloves':1700,'strap':620,'buckle':120,'hair':700,'locks':0,'brows':160}
STRANDS={'hair':(ROOT,HAIR,TIP),'locks':(ROOT,HAIR,TIP),'brows':('1c110b','2c1b12','39241a'),'ponytail':(ROOT,HAIR,TIP)}
REGION={'locks':'head','lashes':'head','tee':'trunk','band':'trunk','strap':'trunk','ankle bands':'body','pockets':'trunk'}
DYE=(['shirt','band','cuffs','tabs','collar'],['trousers','ankle bands','pockets'])
_=np.array([0,1.522,0])
CARRIED={'head':({'cap':1400},{},256),'hair':({'ponytail':500},{'Phys_Ponytail':(['ponytail'],0,*[tuple((np.array(TAIL[i])+[0,1.522,0])*K) for i in (0,2,3,5)])},256),'waist':({'bag':900},{'Phys_Bag':(['bag'],0,(-.215*K,.965*K,-.118*K),(-.240*K,.735*K,-.118*K))},256)}
COLLIDE={'Col_Chest':('UpperChest','Spine',.13),'Col_Head':('Head','Neck',.085)}
SHEET_POSE=(12,1.); STILL=['bag','strap','buckle','pockets','trousers','band']
VIEWS={'body':([(a,(0,.86,0),1.86) for a in (0,35,-90,180)],(500,640)),'arms':([(a,(x,1.08,-.03),.72) for a,x in ((0,.30),(-90,-.30),(90,.30),(180,.30))],(450,620)),'legs':([(a,(0,.46,0),1.0) for a in (0,90,180)],(560,620)),'face':([(a,(0,1.60,0),.46) for a in (0,38,-90,180)],(600,600)),'torso':([(a,(0,1.18,0),.72) for a in (0,35,-90,180)],(620,620))}
if __name__=='__main__': check('dot',int(sys.argv[1]) if len(sys.argv)>1 else 48)
