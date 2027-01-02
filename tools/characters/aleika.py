"""Aleika, the sous chef: body, clothes, hair, hat and paint. python aleika.py 48 draws the seven check pictures.
Measured on her sheet at 2.86 mm to the pixel: eyes 1.643, chin 1.51, shoulder 1.435, waistband 1.03, coat hem .87, apron hem .55, trouser hem .15."""
import sys; from hero import *
WHITE,BLUE,BLACK='c6c2ba','23529a','2b2a2d'
LEFT={'Shoulder':(.065,1.385,-.015),'UpperArm':(.166,1.392,-.025),'LowerArm':(.360,1.166,-.037),'Hand':(.536,.952,.013),'LowerArmTwist':(.448,1.059,-.012),
    'UpperLeg':(.098,.900,.0),'LowerLeg':(.128,.490,.0),'Foot':(.150,.098,-.040),'Toes':(.178,.04,.085)}
PLACES['aleika']=lambda j: put_joints(j,LEFT,(0,-.040,-.035))
def woman(face='smile'):
    v=V0.copy(); t=lambda a,k=1.: target(v,a,k); b=lambda a,k=1.: (target(v,a.replace('@','l'),k),target(v,a.replace('@','r'),k))
    t('macrodetails/caucasian-female-young'); t('macrodetails/universal-female-young-averagemuscle-averageweight',.6); t('macrodetails/universal-female-young-maxmuscle-averageweight',.4)
    t('breast/female-young-averagemuscle-averageweight-averagecup-maxfirmness',.8)
    t('head/head-oval',.35); t('chin/chin-width-decr',.4); t('chin/chin-bones-incr',.25); b('cheek/@-cheek-bones-incr',.5)
    b('eyes/@-eye-scale-incr',1.1); b('eyes/@-eye-corner2-up',.35); b('eyes/@-eye-height2-incr',.25); b('eyes/@-eye-trans-in',.10)
    t('nose/nose-hump-incr',.25); t('nose/nose-scale-vert-incr',.15); t('nose/nose-width2-decr',.4); t('nose/nose-width1-decr',.3); t('nose/nose-width3-decr',.5); t('nose/nose-scale-horiz-decr',.3); b('cheek/@-cheek-volume-decr',.35); t('nose/nose-point-up',.15)
    t('mouth/mouth-lowerlip-volume-incr',.2); t('mouth/mouth-upperlip-volume-incr',.1); t('mouth/mouth-scale-horiz-decr',.15); t('eyebrows/eyebrows-trans-down',.3)
    e='expression/units/caucasian/'
    if face=='smile': t(e+'mouth-corner-puller',.50)
    if face=='shout': t(e+'mouth-parling',.9); t(e+'mouth-open',.50); t(e+'mouth-upward-retraction',.5); t(e+'nose-compression',.5)
    v*=.1; v=curl(v,(14,20,14),(2,8,8))
    v,names,W,B=fit(v,'aleika',width=(1.06,1.10,1.06,1.02),depth=(.94,1.04,1.08,1.06),limb=(1.12,1.10,1.0,1.0),hand=1.20,foot=1.05,head=(1.13,1.25,1.16),neck=1.05,lift=.041)
    v=stand(v,names,W,chest=.004,lower_back=.014,thigh=.004,calf=.006,shoulder=.0); return v,names,W,B
def loft(rings,sub=0,closed=True,caps=False):
    """Skin over rings of points, facing out."""
    S=len(rings[0]); q=np.concatenate(rings); g=[[a*S+b,(a+1)*S+b,(a+1)*S+(b+1)%S,a*S+(b+1)%S] for a in range(len(rings)-1) for b in range(S if closed else S-1)]
    if caps: g+=[list(range(S))[::-1],[(len(rings)-1)*S+b for b in range(S)]]
    return through(q,g,sub=sub) if sub else (q,g)
def both(a,b,k=.022):
    """Where two solids overlap, with a round edge between them."""
    return -melt(-a,-b,k)
def outward(q,g,centre):
    """Turns the faces so that they look away from the centre (a point, or a line of points per face)."""
    t=tri(g); c=np.cross(q[t[:,1]]-q[t[:,0]],q[t[:,2]]-q[t[:,0]]); return g if (c*(q[t].mean(1)-centre)).sum()>0 else [a[::-1] for a in g]
def plain(h,q): return np.tile(rgb(h),(len(q),1))
def cloth(h,q,seed,deep=.16): return plain(h,q)*(1-deep/2+deep*noise(q,9,seed))[:,None]*(.97+.06*noise(q,90,seed+1))[:,None]
# ---- where her clothes hang: front, back and side of the body with the coat on, by height
def at(y,*rows): a=np.array(rows,float); return np.interp(y,a[:,0],a[:,1])
side_=lambda y: at(y,(.87,.212),(.95,.194),(1.03,.172),(1.10,.166),(1.24,.170),(1.34,.168))
front_=lambda y: at(y,(.50,.172),(.87,.158),(1.03,.146),(1.10,.146),(1.24,.170),(1.34,.150))
back_=lambda y: at(y,(.87,-.150),(.95,-.143),(1.00,-.130),(1.03,-.122),(1.10,-.108),(1.24,-.124),(1.34,-.125))
def waist(y,u,more=0.,p=2.3):
    """A point of the outline at height y; u is the angle, 0 in front and pi/2 on her left."""
    y=np.asarray(y,float)*np.ones_like(u); f,b_=front_(y),back_(y); z0=(f+b_)/2; s,c=np.sin(u),np.cos(u); return np.stack([np.sign(s)*np.abs(s)**(2/p)*(side_(y)+more),y,z0+np.sign(c)*np.abs(c)**(2/p)*((f-b_)/2+more)],-1)
def build(pose=None):
    v,names,W,B=woman(); P=Parts(); body=part('body'); J=lambda n: v[JOINT[n]].mean(0); E=J('l-eye'); arm=W[:,[i for i,k in enumerate(names) if 'Arm' in k or 'Hand' in k]].sum(1); hb=v[:NB][W[:NB,names.index('Head')]>.9]
    b=v[:NB]; print('eyes',E.round(3),'chin',b[(np.abs(b[:,0])<.01)&(b[:,2]>.06)&(b[:,1]>1.44)][:,1].min().round(3),'top',b[:,1].max().round(3),'head wide',np.ptp(hb[:,0]).round(3),'z',hb[:,2].min().round(3),hb[:,2].max().round(3))
    for y in (1.3,1.24,1.1,1.0,.9): q=b[(np.abs(b[:,1]-y)<.012)&(arm[:NB]<.3)]; print(y,'side',np.abs(q[:,0]).max().round(3),'z',q[:,2].min().round(3),q[:,2].max().round(3))
    def mag(*ts):
        o=np.zeros(len(v))
        for t in ts: l=np.linalg.norm(Z[f'targets/{t}.vector'].astype(float),axis=1); i=Z[f'targets/{t}.index']; o[i]=np.maximum(o[i],l/l.max())
        return o
    lips=mag('mouth/mouth-upperlip-volume-incr','mouth/mouth-lowerlip-volume-incr'); ears=mag('ears/l-ear-scale-incr','ears/r-ear-scale-incr'); nose=mag('nose/nose-point-width-incr','nose/nose-volume-incr'); cheek=mag('cheek/l-cheek-volume-incr','cheek/r-cheek-volume-incr')
    fore={m:(B[S+'LowerArm'],(B[S+'Hand']-B[S+'LowerArm'])/np.linalg.norm(B[S+'Hand']-B[S+'LowerArm'])) for m,S in ((1,'Left'),(-1,'Right'))}
    def down_arm(q): # metres past the elbow
        return np.where(np.abs(q[:,0])>.255,np.where(q[:,0]>0,(q-fore[1][0])@fore[1][1],(q-fore[-1][0])@fore[-1][1]),-1.)
    # ---- skin: head and neck, forearms, ankles and heels
    c=np.array([v[a].mean(0) for a in body]); low=np.maximum(down_arm(c)-.04,np.maximum(np.minimum(c[:,1]-np.where(c[:,2]<-.02,1.44,1.365),.092-np.abs(c[:,0])),np.minimum(np.minimum(.21-c[:,1],c[:,1]-.045),.025-c[:,2]))); keep=[a for a,ok in zip(body,low>0) if ok]
    u,f,idx=tidy(v,keep); u,f2=through(u,f,sub=2); m1,_=through(np.stack([lips,ears,nose],1)[idx],f,sub=2); m2,_=through(np.stack([cheek,arm,W[:,names.index('Head')]],1)[idx],f,sub=2); foot=step(.125-u[:,1],0,.04); u[:,0]-=foot*.26*(u[:,0]-np.sign(u[:,0])*(.152+.30*(u[:,2]+.04))); n=normals(u,f2); head=u[:,1]>1.47  # narrow feet fit inside the clogs
    col=plain(SKINTONE,u); red=np.array([1.0,.60,.54]); warm=.38*m2[:,0]*head+.45*step(m1[:,2],.25,.9)+.5*step(m1[:,1],.2,.8); col=col*mix(np.ones((len(u),3)),np.tile(red,(len(u),1)),np.clip(warm,0,.7)*.7)
    lip=step(m1[:,0],.16,.42)*head; col=mix(col,plain('b0605a',u),lip*.75)
    socket=np.exp(-(((np.abs(u[:,0])-E[0])/.027)**2+((u[:,1]-E[1]-.006)/.015)**2))*(u[:,2]>.05); col=col*(1-.30*socket[:,None]*np.array([.7,1,1]))
    col=col*(1-.20*step(-n[:,1],.1,.9)[:,None]*np.array([.7,1,1])); col=col*(1-.06*noise(u,40,1)[:,None]*np.array([.5,1,1]))
    hollow=((smooth(u,f2,40)-u)*n).sum(1); col=col*(1-np.clip(hollow/.0035,-.25,1)[:,None]*.20*m2[:,1:2]*np.array([.75,1,1.])); P.add('skin',u,f2,col,.60)
    # ---- eyes, lashes, teeth
    for s,m in (('l',1),('r',-1)):
        e,f=through(*tidy(v,part(f'helper-{s}-eye'))[:2],sub=3); C=(e.max(0)+e.min(0))/2; R=(e[:,0].max()-e[:,0].min())/2; d=e-C; look=np.array([-.04*m,-.01,1.]); look/=np.linalg.norm(look); a=np.degrees(np.arccos(np.clip(d@look/np.linalg.norm(d,axis=1),-1,1)))
        k=mix(plain('8a5a30',e),plain('4e2e18',e),step(a,13,30)); k=mix(k,plain('22130b',e),step(a,29,33)); k=mix(k,plain('f1ece4',e),step(a,34,37)); k=mix(plain('0b0b0e',e),k,step(a,14,17)); k=k*(1-.45*step(d[:,1],R*.15,R*.75)[:,None]); P.add('eye',e,f,k,.06)
        for i in (2,): q,g=through(*tidy(v,part(f'helper-{s}-eyelashes-{i}'))[:2],sub=1); P.add('lashes',q,g,'17100d',.7)
    for n_,g_ in (('teeth','helper-upper-teeth'),('lower teeth','helper-lower-teeth')): e,f=through(*tidy(v,part(g_))[:2],sub=1); P.add(n_,e,f,'f0e8da',.3)
    # ---- coat: body and sleeves in one piece
    wide=[a for a in body if v[a][:,1].mean()>.82 and W[a][:,names.index('Head')].mean()<.5 and down_arm(v[a].mean(0)[None])[0]<.11]; stiff=smooth(v,wide,6)
    def coat(q): x=np.abs(q[:,0]); return np.minimum(np.minimum(.055-down_arm(q),q[:,1]-.873),np.minimum((np.hypot(x/.078,(q[:,2]+.022)/.080)-1)*.08+np.maximum(0,1.425-q[:,1])*3,np.where((x<.10)&(q[:,2]>0),1.412+.55*x-q[:,1],1.)))
    def hang(p): # the cloth spans the body: never inside the outline, and loose over the hips
        x,y,z=p.T; u=np.arctan2(x/side_(y),(z-(front_(y)+back_(y))/2)/((front_(y)-back_(y))/2)); w=waist(y,u); r=np.hypot(x,z-(front_(y)+back_(y))/2); R=np.hypot(w[:,0],w[:,2]-(front_(y)+back_(y))/2); k=np.maximum(R-r,0)*(1-step(y,1.26,1.36))*(1-step(np.abs(x),.20,.235)); d=np.stack([x,0*x,z-(front_(y)+back_(y))/2],1)/(r[:,None]+1e-6); return p+d*k[:,None]
    def crease(a): return (1-np.abs(np.sin(a/2)))**1.3*1.6-.6
    def coat_folds(q):
        x=np.abs(q[:,0]); y=q[:,1]; w=noise(q,8,8)*4; s=down_arm(q); d=.005*near(y,1.09,.045)*crease(y*105+w*1.5+x*12)*(x<.24)+.004*near(np.hypot(x-.155,y-1.30),.07,.05)*crease(np.arctan2(y-1.30,x-.155)*6+w)
        return d+.0065*near(s,-.035,.060)*(x>.25)*crease(s*125+w*1.6+q[:,2]*25)+.005*(noise(q,8,9)-.5)+.0025*step(.112+.02*(y-1.1)-x,-.0015,.0015)*(q[:,2]>.05)*(y<1.445)
    t,f=shell(stiff,wide,coat,off=.012,loose=16,folds=coat_folds,thick=.006,form=hang)
    def coat_paint(q):
        x=np.abs(q[:,0]); y=q[:,1]; k=cloth(WHITE,q,5,.14); line=near(x-(.112+.02*(y-1.1)),0,.0016)*(y<1.412)+near(y,1.412,.0016)*(x<.118); line=line*(q[:,2]>.05)+.5*near(y,.884,.0014)+.55*near(x-(.168+.10*np.maximum(y-1.33,0)),0,.0016)*(y>1.28)
        return k*(1-.72*np.clip(line,0,1))[:,None]
    P.add('coat',t,f,coat_paint(t),.84,paint=coat_paint); tc=t; skin_coat=cKDTree(t)
    # ---- rolled cuffs
    for m in (1,-1):
        a,d=fore[m]; up=np.array([0,0,1.])-d*d[2]; up/=np.linalg.norm(up); out=np.cross(d,up); S=48; th=np.linspace(0,2*np.pi,S,endpoint=False); rows=[(.030,.050),(.028,.060),(.036,.066),(.060,.0665),(.090,.0665),(.108,.065),(.114,.060),(.110,.053),(.085,.049)]; rings=[]
        for s,r in rows: rr=r*.97+.0022*np.sin(th*2+s*40)+.0018*np.sin(th*5+s*90); rings.append(a+d*(s+.006*np.sin(th+m))[:,None]+rr[:,None]*(np.cos(th)[:,None]*up*1.0+np.sin(th)[:,None]*out))
        q,g=loft(rings,2); g=outward(q,g,a+np.outer((q[tri(g)].mean(1)-a)@d,d)) ; s=(q-a)@d; w=noise(q,14,31); q=q+normals(q,g)*(.0035*near(s,.070,.028)*np.sin(s*150+w*9+q[:,2]*30))[:,None]; k=cloth(WHITE,q,33,.12)*(1-.35*near(s,.101,.0015))[:,None]; P.add('cuffs',q,g,k,.84)
    # ---- standing collar, open in front
    th=np.linspace(.20,2*np.pi-.20,61); rings=[]
    for h,o in ((0,0),(.5,.001),(1,.003)): y=1.452+.012*np.cos(th)*-1+h*(.050-.006*np.cos(th)); rings.append(np.stack([np.sin(th)*(.066+.004*(1-h)+o)*(1+.0*h),y,-.022+np.cos(th)*(.072+.012*(1-h)*(np.cos(th)>0))],1)+np.stack([np.sign(np.sin(th))*.012*h*near(np.cos(th),1,.12),0*th,0*th],1))
    q,g=loft(rings,2,closed=False); g=outward(q,g,np.array([0,1.47,-.02])); q,g=through(q,g,solid=.005); P.add('collar',q,g,cloth(WHITE,q,35,.1),.84)
    # ---- buttons
    for y in (1.385,1.292,1.196,1.098):
        for m in (1,-1):
            x=m*(.066+.045*(y-1.098)); i=np.argmin(np.hypot(tc[:,0]-x,tc[:,1]-y)-(tc[:,2]>.03)*1.); z=tc[(np.hypot(tc[:,0]-x,tc[:,1]-y)<.008),2].max(); nn=np.array([m*.12,0,1.]); q,g=block((.018,.018,.009),.004,2); q[:,:2]*=(1/np.maximum(1,np.linalg.norm(q[:,:2],axis=1)/.0088))[:,None]; P.add('buttons',q@rot(np.array([0,0,1.]),nn).T+[x,y,z]+nn*.003,g,'96928c',.35)
    # ---- trousers
    Y=[.145,.20,.27,.39,.477,.56,.66,.76,.84,.90]; T=lambda y,k: np.interp(y,Y,k)
    def trousers(q):
        x=np.abs(q[:,0]); y,z=q[:,1],q[:,2]; cx,hw=T(y,[.150,.149,.146,.141,.136,.130,.122,.113,.106,.100]),T(y,[.064,.063,.065,.069,.072,.077,.083,.089,.092,.092]); cz,hd=T(y,[-.047,-.047,-.047,-.038,-.015,-.006,-.004,-.006,-.006,-.006]),T(y,[.076,.073,.072,.076,.073,.078,.088,.098,.108,.112])
        p=2.25; leg=np.maximum(((np.abs((x-cx)/hw)**p+np.abs((z-cz)/hd)**p)**(1/p)-1)*np.minimum(hw,hd),y-.92); w=np.interp(y,[.80,.87,.95,1.03],[.192,.192,.180,.160]); seat=np.maximum(((x/w)**2.5+(np.abs(z+.006)/np.interp(y,[.80,.90,1.03],[.112,.120,.108]))**2.5)**(1/2.5)*.13-.13,.795-y)
        cheek_=(np.sqrt(((x-.078)/.080)**2+((y-.865)/.090)**2+((z+.062)/.064)**2)-1)*.066; 
        zm=(front_(y)+back_(y))/2; R=waist(y,np.arctan2(q[:,0]/side_(y),(z-zm)/((front_(y)-back_(y))/2)),-.006); inside=np.hypot(q[:,0],z-zm)-np.hypot(R[:,0],R[:,2]-zm)-3*np.maximum(.868-y,0)  # above the hem they stay under the coat
        return np.maximum(np.maximum(np.maximum(melt(melt(leg,seat,.040),cheek_,.022),inside),y-.985),.148-y)
    def trouser_folds(q):
        x=np.abs(q[:,0]); y=q[:,1]; w=noise(q*[1,1.6,1],7,21)*4; a=np.arctan2(q[:,2]+.02,x-.14); back=step(-q[:,2],-.01,.06)
        return .006*near(y,.20,.04)*crease(y*115+w*2.4+np.sin(a*2)*2.2)+.006*near(y,.505,.055)*crease(y*95+w*2+x*18)*(.3+.7*back)+.005*near(np.hypot(x,y-.80),.10,.07)*crease(np.arctan2(y-.80,x)*7+w*1.5)+.005*(noise(q,8,28)-.5)
    t,f=solid(trousers,(-.25,.13,-.16),(.25,1.0,.15),.005); t=smooth(t,f,4); t,f=through(t,f,sub=1); t=t+normals(t,f)*trouser_folds(t)[:,None]; x=np.abs(t[:,0]); y=t[:,1]; k=cloth(BLACK,t,22,.30)
    k=k*(1-.40*near(y,.166,.0018))[:,None]*(1+.45*near(np.arctan2(t[:,2]-T(y,[-.047,-.047,-.047,-.038,-.015,-.006,-.004,-.006,-.006,-.006]),x-.13),0,.03)*(y<.9))[:,None]; P.add('trousers',t,f,k,.86)
    # ---- apron: two turns of band round the waist, a sheet in front, and a bow
    th=np.linspace(0,2*np.pi,96,endpoint=False); rings=[waist(y+.003*np.sin(th*3),th,o) for y,o in ((.998,.004),(.996,.014),(1.004,.018),(1.026,.019),(1.032,.0155),(1.038,.019),(1.058,.018),(1.066,.014),(1.064,.004))]
    q,g=loft(rings,2); g=outward(q,g,np.array([0,1.03,.02])); w=noise(q,12,41); q=q+normals(q,g)*(.0022*np.sin(q[:,1]*330+w*6+q[:,0]*14))[:,None]; P.add('band',q,g,cloth(BLUE,q,42,.3)*(1-.35*near(q[:,1],1.032+.003*np.sin(np.arctan2(q[:,0],q[:,2])*3),.0022))[:,None],.85)
    U,V_=np.linspace(-1,1,61),np.linspace(0,1,46); rings=[]
    for r in V_:
        y=1.035-.480*r-.008*r*np.cos(U*np.pi/2); more=.017+.010*r; A=at(y,(.55,.220),(.70,.200),(.87,.180),(1.03,.160)); edge_=np.arcsin(np.minimum(A/(side_(y)+more),1)**1.25); u=U*edge_; p=waist(y,u,more,2.5); p[:,2]+=-.055*r*np.abs(U)**4+.0085*r*np.cos(U*12+1.2*np.sin(r*3))+.005*r*np.cos(U*21+2)+.004*(noise(np.stack([U*3,0*U+r*2.2,0*U],1),1,43)-.5); rings.append(p)
    q,g=loft(rings,1,closed=False); g=outward(q,g,np.array([0,.8,-.05])); uv_=np.stack([np.repeat(U,1)],0); q0=q.copy(); q,g=through(q,g,solid=.005)
    def apron_paint(p): edge=np.minimum(p[:,1]-.560,1.); fold=crease(p[:,0]*55+5*noise(p*[1,.25,1],7,44)); return cloth(BLUE,p,45,.34)*(1+.16*fold*step(1.03-p[:,1],0,.3))[:,None]*(1-.35*near(edge,.014,.0015))[:,None]
    P.add('apron',q,g,apron_paint(q),.85,paint=apron_paint)
    zf=front_(1.02)+.030
    def ribbon(path,wide,name,colour=BLUE,thick=.16,up=(0,0,1),seed=0): p=curve(path,18); r=np.interp(np.linspace(0,1,18),np.linspace(0,1,len(wide)),wide); q,g=tube(p,r,16,thick,up=up); q=q+normals(q,g)*(.0006*np.sin(q[:,0]*260+q[:,1]*90))[:,None]; P.add(name,q,g,cloth(colour,q,60+seed,.3),.85)
    q,g=block((.040,.036,.026),.010,2); P.add('bow',q+[0,1.015,zf],g,cloth(BLUE,q,46,.3),.85)
    for m in (1,-1): ribbon([(m*.010,1.016,zf-.002),(m*.032,1.000,zf+.014),(m*.056,.958,zf+.016),(m*.058,.935,zf+.008),(m*.040,.955,zf-.002),(m*.012,1.008,zf-.006)],(.010,.014,.016,.016,.014,.008),'bow',seed=m); ribbon([(m*.006,1.008,zf-.002),(m*.020,.965,zf+.008),(m*.033,.900,zf+.006),(m*(.046 if m>0 else .050),.842,zf+.006)],(.009,.014,.017,.0185),'bow',seed=m+3)
    # ---- neckerchief
    path=curve([(0,1.400,.108),(.046,1.432,.090),(.088,1.462,.035),(.088,1.478,-.030),(.050,1.488,-.080),(0,1.490,-.094),(-.050,1.488,-.080),(-.088,1.478,-.030),(-.088,1.462,.035),(-.046,1.432,.090),(0,1.400,.108)],60); s=np.linspace(0,1,60); outw=path-np.array([0,1.45,-.01]); outw[:,1]=0; outw/=np.linalg.norm(outw,axis=1,keepdims=True); up_=outw*.75+[0,.66,0]
    q,g=tube(path,.027-.013*np.abs(2*s-1)**6,28,.42,up=up_); w=np.arctan2(q[:,0],q[:,2]); tn=np.tile(np.linspace(0,2*np.pi,28,endpoint=False),60); q=q+normals(q,g)*(.0022*np.sin(np.cos(tn)*9+3*noise(q,9,51)))[:,None]; P.add('scarf',q,g,cloth(BLUE,q,52,.3)*(1+.12*np.sin(np.cos(tn)*9+3*noise(q,9,51)))[:,None],.85)
    q,g=block((.040,.046,.030),.012,2,-.12); q=q+normals(q,g)*(.0015*np.sin(q[:,0]*420))[:,None]; kn=np.array([0,1.404,.118]); P.add('scarf',q+kn,g,cloth(BLUE,q,53,.3),.85)
    for m in (1,-1):
        zc=lambda x,y: tc[np.hypot(np.abs(tc[:,0])-x,tc[:,1]-y)<.010,2].max()+.012
        ribbon([(m*.008,1.396,kn[2]),(m*.030,1.372,max(zc(.03,1.372),.125)),(m*.056,1.342,zc(.056,1.342)+.004),(m*.083,1.300,zc(.083,1.300)+.002)],(.012,.021,.027,.022,.003),'tails',thick=.20,up=(m*.25,.1,1),seed=m+6)
    clogs(P); hair(P,v,body,E,ears,J); hat(P); return P,v,names,W,B
def clogs(P):
    """Rubber clogs: closed toe, open heel, a strap over the instep."""
    for m in (1,-1):
        fx,turn=m*.152,.30
        bend=lambda q: np.stack([(q[:,0]*m+fx)+turn*(q[:,2]+.04)*m,q[:,1],q[:,2]],1)
        plan=lambda x,z,o: (((np.abs(x-.004*step(z,0,.1))/(np.interp(z,[-.13,-.07,0,.07,.13,.18],[.044,.046,.047,.055,.056,.050])+o))**2.6+(np.abs(z-.022)/(.153+o))**2.6)**(1/2.6)-1)*.05
        top=lambda z: np.interp(z,[-.14,-.08,-.045,-.01,.03,.07,.12,.17,.19],[.082,.078,.078,.106,.124,.118,.092,.074,.066])
        def upper(q): x,y,z=q.T; o=-.10*np.maximum(y-.05,0); d=both(plan(x,z,o),y-top(z)+5*x**2); return np.maximum(d,.012-y)
        def cavity(q): x,y,z=q.T; w=plan(x,z,-.0085-.10*np.maximum(y-.05,0)); return np.maximum(np.where(z<.004,w,both(w,y-top(z)+5*x**2+.009)),.034-y)
        q,g=solid(lambda q: np.maximum(upper(q),-cavity(q)),(-.08,.005,-.145),(.08,.145,.195),.0045); q=smooth(q,g,3); holes=sum(near(np.hypot(q[:,2]-z,q[:,1]-.052),0,.0065) for z in (.075,.100,.125))*(np.abs(q[:,0])>.035); k=cloth('343437',q,71,.35)*(1-.75*np.clip(holes,0,1))[:,None]*(1+.25*step(q[:,1],.06,.12))[:,None]; q=bend(q); P.add('clogs',q,[a[::-1] for a in g] if m<0 else g,k,.50)
        sole=lambda q: np.maximum(np.maximum(plan(q[:,0],q[:,2],.005),q[:,1]-.030-.006*step(np.abs(q[:,2]-.02),.08,.16)),-q[:,1]+.014*near(q[:,2],-.012,.016)+.008*step(q[:,2],.14,.18)); q,g=solid(sole,(-.08,-.006,-.145),(.08,.05,.195),.0045); q=smooth(q,g,2); P.add('soles',bend(q),[a[::-1] for a in g] if m<0 else g,cloth('29292b',q,72,.25),.75)
        way=[(-.0505,.070,-.035),(-.0505,.092,-.010),(-.037,.114,.012),(0,.126,.022),(.037,.114,.012),(.0505,.092,-.010),(.0505,.070,-.035)]; p=curve(way,24); up=p-np.array([0,.06,0]); up[:,2]*=.2; q,g=tube(p,.0125,12,.30,up=up/np.linalg.norm(up,axis=1,keepdims=True)); P.add('clogs',bend(q),[a[::-1] for a in g] if m<0 else g,cloth('3b3b3e',q,73,.3),.5)
        for a in (1,-1): q,g=block((.010,.018,.018),.004,2); P.add('clogs',bend(q+[a*.0515,.070,-.035]),[a_[::-1] for a_ in g] if m<0 else g,'4a4a4e',.4)
DARK,BROWN,LIGHT='20150f','3b2a20','66493a'
def mass(y,u,more=0.):
    """Her hair behind the head: u is the angle from the back, positive on her left."""
    R=((1.74,.062,-.070,-.02),(1.67,.079,-.099,-.030),(1.60,.106,-.130,-.040),(1.52,.134,-.162,-.056),(1.45,.140,-.170,-.075),(1.37,.118,-.160,-.090)); a=np.array(R)[::-1]; y=np.asarray(y,float); X,Zb,Zs=[np.interp(y,a[:,0],a[:,i]) for i in (1,2,3)]; return np.stack([np.sin(u)*(X+more),y*np.ones_like(u),Zs+np.cos(u)*(Zb-Zs-more)],-1)
def ends(u): return 1.358+.118*(np.abs(u)/1.75)**1.6
def hair(P,v,body,E,ears,J):
    rng=np.random.default_rng(12); hd=[a for a in body if v[a][:,1].mean()>1.44]; ey=E[1]
    strand=lambda q: streaks(np.arctan2(q[:,0],-q[:,2])*36+4*noise(q,9,70),q[:,1]-.5*q[:,2],71)
    def paint(q): g=strand(q); k=mix(mix(plain(DARK,q),plain(BROWN,q),step(g,-.9,.2)),plain(LIGHT,q),.55*step(g,.25,1.)); return k*(.75+.35*noise(q,18,72))[:,None]
    def line(q): z=q[:,2]; return np.interp(z,[-.12,-.06,-.03,-.012,.012,.030,.046,.060,.085,.12],[ey-.10,ey-.085,ey-.06,ey+.024,ey+.032,ey+.010,ey+.008,ey+.040,ey+.072,ey+.085])
    t,f=shell(v,hd,lambda q: q[:,1]-line(q),off=.004,loose=4,thick=.005,sub=3,folds=lambda q: -.004*(1-step(q[:,1]-line(q),0,.018))+.0008*strand(q)); P.add('hair',t,f,paint(t),.55,paint=paint)
    # the body of the hair, then waves of locks over it
    us=np.linspace(-1.62,1.62,61); rings=[]
    for r in np.linspace(0,1,30): y=1.715*(1-r)+(ends(us)+.045)*r; rings.append(mass(y,us+.03*np.sin(r*9+us*3),-.014+.004*np.sin(us*15+5*np.sin(r*7))))
    q,g=loft(rings,1,closed=False); g=outward(q,g,np.array([0,1.55,-.03])); q,g=through(q,g,solid=.014); P.add('mass',q,g,paint(q)*.8,.6)
    def wave(u0,top,end,r,out,flip,amp,more=.004):
        n=26; s=np.linspace(0,1,n); y=top+(end-top)*s; ph=u0*2.2+rng.uniform(-.7,.7); curl_=rng.choice([-1,1,1])*rng.uniform(.5,1.1); u=u0*(1+.06*s)+amp*np.sin(s*rng.uniform(9.5,11.5)+ph)*step(s,.05,.45); p=mass(y,u,more*step(s,0,.25)+.010*np.cos(s*10+ph)*step(s,.2,.6)+out*step(s,.78,1)**2); p[:,0]+=flip*step(s,.80,1)**2; p[:,1]+=abs(flip)*.55*step(s,.88,1)**2; p[:,0]+=curl_*.030*step(s,.72,1)**2*np.cos(u0)
        up=p-np.stack([0*s,y,-.02+0*s],1); up/=np.linalg.norm(up,axis=1,keepdims=True); rad=r*np.interp(s,[0,.08,.6,.85,.96,1],[.7,1,1,.84,.50,.12]); q,g=tube(p,rad,18,.36,up=up); tn=np.tile(np.linspace(0,2*np.pi,18,endpoint=False),n); st=.45*np.sin(tn*4+ph)+.4*np.sin(tn*9+ph*2)+.25*np.sin(tn*15+ph*3); tt=np.repeat(s,18); k=mix(mix(plain(DARK,q),plain(BROWN,q),step(st+.5*tt,-.6,.5)),plain(LIGHT,q),.5*step(st,.1,.8)*step(tt,.1,.5))*rng.uniform(.85,1.15)
        i=np.array([0,5,10,15,19,22,24,25]); P.add('locks',q,g,k,.62,light=strip(p[i],np.maximum(rad[i]*1.05,.001),5,.40,up[i]))
    for row,many,top,more,r in ((0,13,1.735,.001,.027),(1,12,1.735,.007,.0235),(2,8,1.73,.011,.0165)):
        for i in range(many): u=(i+.5*(row%2))/(many-1)*3.06-1.53+rng.uniform(-.06,.06); u=np.clip(u,-1.56,1.56); wave(u,top,ends(np.array(u))+rng.uniform(-.006,.040)+.035*row*rng.uniform(.3,1),r*rng.uniform(.9,1.15),.006,np.sign(u)*rng.uniform(.0,.012)*(abs(u)>.5),.125,more)
    for m in (1,-1): # wisps in front of the ears and curls at the sides
        for path,r in (([(m*.080,1.690,.060),(m*.090,1.660,.046),(m*.096,1.630,.034),(m*.108,1.598,.022),(m*.122,1.588,.014)],.0065),([(m*.080,1.700,.030),(m*.092,1.670,.000),(m*.106,1.630,-.030),(m*.116,1.585,-.040),(m*.134,1.560,-.030),(m*.146,1.566,-.022)],.0085)):
            p=curve(path,20); up=np.tile([m*.9,.1,.4],(20,1)); s=np.linspace(0,1,20); rad=r*np.interp(s,[0,.2,.6,1],[.7,1,.8,.08]); q,g=tube(p,rad,12,.5,up=up); i=np.linspace(0,19,6).astype(int); P.add('locks',q,g,paint(q),.5,light=strip(p[i],np.maximum(rad[i],.001),5,.5,up[i]))
    # brows, close to the skin
    hv,hf=through(*tidy(v,hd)[:2],sub=2); hn=normals(hv,hf); ahead=np.flatnonzero((hv[:,2]>.03)&(hn[:,2]>.05)); flat_=cKDTree(hv[ahead][:,:2])
    def facing(x,y): d,i=flat_.query([x,y],k=5); w=1/(d+1e-4)**2; w/=w.sum(); i=ahead[i]; n=(hn[i]*w[:,None]).sum(0); return np.array([x,y,(hv[i][:,2]*w).sum()]),n/np.linalg.norm(n)
    for s in (1,-1):
        spot=lambda u: (.0150+.0430*u,ey+.0185+np.interp(u,[0,.35,.68,.85,1],[.0025,.0065,.0105,.0090,.0050])); wide=lambda u: np.interp(u,[0,.06,.35,.7,.9,1],[.0046,.0060,.0062,.0048,.0028,.0008]); us=np.linspace(0,1,40); way=[facing(s*spot(u)[0],spot(u)[1]) for u in us]; cs=smooth_line(np.array([c for _,c in way]),12); mid=smooth_line(np.array([a for a,_ in way]),6)+cs*.0030
        q,g=tube(mid,wide(us),28,.34,up=cs); turn=np.tile(np.linspace(0,2*np.pi,28,endpoint=False),40); u=np.repeat(us,28); st=streaks(u*26-np.cos(turn)*2.2*s,np.cos(turn)*.02,90); P.add('brows',q+normals(q,g)*(.0005*st)[:,None],g,mix(plain('1c110c',q),plain('3a251a',q),step(st,-.5,1.)),.65)
        us=np.linspace(0,1,7); way=[facing(s*spot(u)[0],spot(u)[1]) for u in us]; P.all[-1]['light']=strip(np.array([a+c*.0030 for a,c in way]),np.maximum(wide(us),.0012),7,.36,np.array([c for _,c in way]))
TILT=-13.5; HAT=np.array([0,1.688,.006])
def hat(P):
    """A chef's hat: a tall band, lower at the back, and a soft pleated top that hangs over it."""
    R=about((1,0,0),TILT); S=96; th=np.linspace(0,2*np.pi,S,endpoint=False); ring=lambda y,o: np.stack([np.sin(th)*(.1030+o),np.full(S,y),np.cos(th)*(.124+o)],1); put=lambda q: q@R.T+HAT
    q,g=loft([ring(y,o) for y,o in ((.030,-.006),(-.016,-.006),(-.019,-.002),(-.016,.001),(.020,.002),(.062,.003),(.068,.000),(.066,-.006))],2); g=outward(q,g,np.array([0,.02,0])); k=cloth(WHITE,q,81,.08)*(1-.25*near(q[:,1],-.008,.0014))[:,None]; P.add('hat',put(q),g,k,.84)
    n=46; rows=[]
    for i,a in enumerate(np.linspace(-.5*np.pi*.80,np.pi/2*.998,n)):
        c,s=np.cos(a),np.sin(a); low=1-step(s,-.8,.75); pleat=np.abs(np.sin(th*5.5+.8*np.sin(th*2+1)))**.6; lump=noise(np.stack([np.sin(th)*c*1.5,np.full(S,s*1.3),np.cos(th)*c*1.5],1)+3.3,1.35,83)-.5; r=1+.20*lump-.24*(1-pleat)*low-.09*(1-np.abs(np.sin(th*2.5+2+.6*s)))**3*(1-step(s,.3,.95)); rows.append(np.stack([np.sin(th)*c**.80*.155*r,.110+s*.079*(1+.22*lump)+.012*np.cos(th)*c,-.012+np.cos(th)*c**.80*.158*r],1))
    first=rows[0]; neck=[np.stack([np.sin(th)*.098,np.full(S,.045),np.cos(th)*.120],1),np.stack([np.sin(th)*.103,np.full(S,.060),np.cos(th)*.123],1)]
    q,g=loft(neck+rows,1,caps=True); g=outward(q,g,np.array([0,.11,0])); q=smooth(q,g,2); k=cloth(WHITE,q,84,.10); hollow=((smooth(q,g,24)-q)*normals(q,g)).sum(1); k=k*(1-.35*np.clip(hollow/.006,-.15,1))[:,None]; P.add('hat',put(q),g,k,.86)
def brow(v): return v[JOINT['l-eye']].mean(0)+[.003,.020,.035]
def jaw(v): return np.array([0,v[JOINT['l-eye']].mean(0)[1]-.042,.018])
def faces(v): return {k: np.where(W_HEAD[:,None]>.5,woman(k)[0]-v,0.) for k in ('calm','shout')}
BUDGET={'skin':4200,'lashes':160,'teeth':80,'lower teeth':60,'coat':2600,'cuffs':600,'collar':220,'buttons':320,'trousers':1500,'band':420,'clogs':1100,'soles':300,'hair':700,'brows':160}
REGION={'coat':'body','cuffs':'body','collar':'trunk','buttons':'trunk','band':'trunk','clogs':'foot','lashes':'mouth'}
DYE=(['coat','cuffs','collar','hat'],['band','apron','bow','scarf','tails'])  # the locker's main and second colour
STRANDS={'hair':(DARK,BROWN,LIGHT),'brows':('1c110c','281912','3a251a')}
CHEST=('scarf','tails')
CARRIED={'head':({'hat':1700},{}),
    'hair':({'mass':700,'locks':100},{f'Phys_Hair_{n}':(['mass','locks'],0,(x,1.64,z),(x,1.53,z),(x,1.41,z)) for n,x,z in (('L',.110,-.070),('C',0,-.145),('R',-.110,-.070))}),
    'chest':({'scarf':700,'tails':260},{f'Phys_Neckerchief_{n}':(['tails'],m,(m*.045,1.396,.140),(m*.045,1.350,.140),(m*.045,1.300,.140)) for n,m in (('L',1),('R',-1))}),
    'skirt':({'apron':900,'bow':640},{f'Phys_Apron_{n}':(['apron','bow'],0,(x,1.015,z),(x,.86,z),(x,.70,z),(x,.555,z)) for n,x,z in (('L',.105,.158),('C',0,.172),('R',-.105,.158))})}
COLLIDE={'Thigh_L':('LeftUpperLeg','LeftLowerLeg',.105),'Thigh_R':('RightUpperLeg','RightLowerLeg',.105),'Pelvis':('LeftUpperLeg','RightUpperLeg',.095),'Chest':('Chest','Neck',.090)}
SHEET_POSE=(9.5,2)
VIEWS={'body':([(a,(0,.95,0),2.0) for a in (0,35,90,180)],(500,640)),'face':([(a,(0,1.64,.0),.60) for a in (0,38,90,180)],(600,600)),'legs':([(a,(0,.50,0),1.1) for a in (0,90,180)],(560,620)),'arms':([(a,(x,1.15,-.03),.78) for a,x in ((0,.30),(-90,-.28),(90,.28),(180,.30))],(450,620))}
if __name__=='__main__': check('aleika',int(sys.argv[1]) if len(sys.argv)>1 else 48)
