"""Red, the intern: body, clothes, hair and paint. python red.py 48 draws the seven check pictures."""
import sys; from hero import *
from scipy.interpolate import PchipInterpolator
def places(j):
    a=np.array([.196,1.425,-.020]); b=a+np.array([.215,-.25,-.016])*.93; c=b+np.array([.20,-.245,.055])*.86
    put_joints(j,{'Shoulder':(.066,1.455,-.015),'UpperArm':a,'LowerArm':b,'Hand':c,'LowerArmTwist':(b+c)/2,'UpperLeg':(.098,.945,.005),'LowerLeg':(.136,.500,.004),'Foot':(.150,.095,-.042),'Toes':(.170,.035,.085)},(0,-.05,-.03))
    for k,y in (('Hips',.985),('Spine',1.09),('Chest',1.215),('UpperChest',1.335),('Neck',1.520),('Head',1.625)): j[k]=(j[k][0],np.array([0,y,j[k][1][2]]))
PLACES['red']=places
SHEET_POSE=(14,3.5)
VIEWS={'body':([(a,(0,.935,0),2.0) for a in (0,35,90,180)],(500,640)),
    'arms':([(a,(x,1.17,-.03),.74) for a,x in ((0,.30),(-90,-.28),(90,.28),(180,.30))],(450,620)),
    'legs':([(a,(0,.52,0),1.1) for a in (0,90,180)],(560,620)),
    'chest':([(a,(0,1.30,0),.62) for a in (0,40,90,180)],(600,640)),
    'face':([(a,(0,1.68,.015),.42) for a in (0,38,90,180)],(600,600))}
def red(face='worried'):
    v=V0.copy(); t=lambda a,k=1.: target(v,a,k); b=lambda a,k=1.: (target(v,a.replace('@','l'),k),target(v,a.replace('@','r'),k))
    t('macrodetails/asian-male-young',.75); t('macrodetails/caucasian-male-young',.25); t('macrodetails/universal-male-young-averagemuscle-averageweight')
    t('torso/torso-vshape-incr',.3); t('head/head-rectangular',.12); t('head/head-fat-decr',.6); b('cheek/@-cheek-inner-decr',.1); t('head/head-invertedtriangular',.25); t('chin/chin-width-incr',.45); t('chin/chin-bones-incr',.8); t('chin/chin-prominent-incr',.25)
    b('cheek/@-cheek-bones-incr',.35); b('cheek/@-cheek-volume-decr',.75); b('eyes/@-eye-scale-incr',1.35); b('eyes/@-eye-trans-out',.5); b('eyes/@-eye-height2-incr',.7); b('eyes/@-eye-height1-incr',.25); b('eyes/@-eye-height3-incr',.3)
    t('nose/nose-scale-vert-incr',.45); t('nose/nose-scale-depth-incr',.55); t('nose/nose-hump-incr',.1); t('nose/nose-width2-decr',.4); t('nose/nose-width3-decr',.5); t('nose/nose-point-width-decr',.4); t('nose/nose-trans-forward',.15); b('ears/@-ear-scale-incr',.55); b('ears/@-ear-wing-incr',.35); t('mouth/mouth-scale-horiz-incr',.25)
    e='expression/units/asian/'
    if face=='worried': t(e+'mouth-parling',1.25); t(e+'mouth-retraction',.35); t(e+'mouth-part-later',.3); t('mouth/mouth-angles-down',.6); t('mouth/mouth-scale-horiz-incr',.5); t('mouth/mouth-lowerlip-volume-decr',.9); t('mouth/mouth-upperlip-volume-decr',.9); t('mouth/mouth-upperlip-height-decr',.5); t('mouth/mouth-lowerlip-height-decr',.5)
    if face=='calm': t(e+'mouth-compression',.35); t(e+'mouth-depression',.15)
    if face=='shout': t(e+'mouth-parling',1.); t(e+'mouth-open',.6); t(e+'mouth-upward-retraction',.7); t(e+'mouth-retraction',.3); t(e+'nose-compression',.5)
    if face!='calm':
        for s in ('left','right'): t(e+f'eyebrows-{s}-inner-up',.8)
    v*=.1; v=curl(v,(36,50,36),(10,22,18))
    v,names,W,B=fit(v,'red',width=(1.00,1.0,1.02,1.0),depth=(1.00,1.0,1.02,1.0),limb=(.95,.95,.95,.95),hand=1.21,foot=1.05,head=(1.20,1.14,1.16),neck=1.08,lift=.022)
    v=stand(v,names,W,chest=.008,lower_back=.012,thigh=.003,calf=.006,shoulder=.0); v[:NB]=red_arms(v[:NB],W[:NB,[i for i,n in enumerate(names) if 'Arm' in n or 'Hand' in n]].sum(1),B); return v,names,W,B
def red_arms(p,share,B):
    up=[(.63,.31,6,48,.010),(.50,.36,136,40,.010)]; fore=[(.16,.50,46,46,.011),(.24,.52,-58,58,.010),(.28,.50,126,40,.008)]
    return arms(p,share,B,up,fore,([0,.35,.7,1.],[.046,.043,.041,.040]),([0,.25,.6,.85,1.1],[.047,.045,.038,.031,.031]),(.007,.016,.002))
def table(ys,*columns):
    """Measures from the sheet by height, with a smooth line through them."""
    cs=[PchipInterpolator(ys,c) for c in columns]; return lambda y: [c(np.clip(y,ys[0],ys[-1])) for c in cs]
TRUNK=table([.96,1.03,1.07,1.12,1.18,1.26,1.34,1.42,1.49,1.55],  # height: half width, middle, half depth
    [.160,.166,.176,.170,.165,.180,.190,.190,.180,.160],[.026,.026,.026,.024,.018,.004,-.008,-.022,-.030,-.030],[.116,.120,.128,.122,.118,.128,.132,.122,.100,.085])
LEGS=table([.08,.15,.20,.30,.40,.50,.60,.70,.80,.90,.97],
    [.150,.151,.148,.146,.143,.136,.126,.114,.103,.098,.098],[.060,.066,.0625,.065,.071,.067,.073,.083,.096,.098,.095],[-.045,-.045,-.042,-.042,-.036,-.004,.012,.020,.022,.018,.018],[.077,.079,.075,.077,.083,.083,.087,.096,.108,.125,.125])
RED_='aa393c'
def oval(x,z,cx,cz,a,b,p): return ((np.abs((x-cx)/a)**p+np.abs((z-cz)/b)**p)**(1/p)-1)*np.minimum(a,b)
def crease(a): return (1-np.abs(np.sin(a/2)))**1.3*1.6-.6
def build(pose=None):
    v,names,W,B=red(); P=Parts(); body=part('body'); b=v[:NB]; rng=np.random.default_rng(6)
    J=lambda n: v[JOINT[n]].mean(0); E=J('l-eye'); arm=W[:,[i for i,k in enumerate(names) if 'Arm' in k or 'Hand' in k]].sum(1)
    def mag(*ts):
        o=np.zeros(len(v))
        for t in ts: m=np.linalg.norm(Z[f'targets/{t}.vector'].astype(float),axis=1); i=Z[f'targets/{t}.index']; o[i]=np.maximum(o[i],m/m.max())
        return o
    lips=mag('mouth/mouth-upperlip-volume-incr','mouth/mouth-lowerlip-volume-incr'); ears=mag('ears/l-ear-scale-incr','ears/r-ear-scale-incr'); nose=mag('nose/nose-point-width-incr','nose/nose-volume-incr'); cheek=mag('cheek/l-cheek-volume-incr','cheek/r-cheek-volume-incr')
    hd=b[W[:NB,names.index('Head')]>.9]; print('eye',E.round(3),'skull',hd[:,1].max().round(3),'nose',hd[:,2].max().round(3),'back',hd[:,2].min().round(3),'ears',np.abs(hd[:,0]).max().round(3),'chin',b[(b[:,2]>E[2]-.03)&(np.abs(b[:,0])<.01)&(b[:,1]>1.45)][:,1].min().round(3),'hand',b[b[:,0]>.4].min(0).round(3))
    A,Bb,C=(np.asarray(B['Left'+k],float) for k in ('UpperArm','LowerArm','Hand')); up_d=Bb-A; up_l=np.linalg.norm(up_d); up_d=up_d/up_l
    flip=lambda q: np.column_stack([np.abs(q[:,0]),q[:,1],q[:,2]])
    along=lambda q: (flip(q)-A)@up_d/up_l
    # ---- skin: head, neck, forearms and hands
    c=np.array([v[a].mean(0) for a in body]); on_arm=np.array([arm[a].mean() for a in body]); keep=[a for a,q,w,s in zip(body,c,on_arm,along(c)) if (w>.6 and s>.72) or (w<=.6 and q[1]>1.44 and abs(q[0])<(.10 if q[1]<1.53 else 1))]
    u,f,idx=tidy(v,keep); u,f2=through(u,f,sub=2); m1,_=through(np.stack([lips,ears,nose],1)[idx],f,sub=2); m2,_=through(np.stack([cheek,arm,W[:,names.index('Head')]],1)[idx],f,sub=2)
    n=normals(u,f2); al=lambda h,k=None: np.tile(rgb(h),(len(u) if k is None else len(k),1)); col=al(SKINTONE); head=u[:,1]>1.52
    warm=.35*m2[:,0]*head+.45*step(m1[:,2],.25,.9)+.6*step(m1[:,1],.2,.8); col=col*mix(np.ones((len(u),3)),np.tile([1.0,.66,.58],(len(u),1)),np.clip(warm,0,.7)*.7)
    col=mix(col,al('bd7454'),step(m1[:,0],.16,.42)*.5); socket=np.exp(-(((np.abs(u[:,0])-E[0])/.024)**2+((u[:,1]-E[1]-.004)/.017)**2))*(u[:,2]>.05); col=col*(1-.26*socket[:,None]*np.array([.6,1,1]))
    col=col*(1-.20*step(-n[:,1],.1,.9)[:,None]*np.array([.7,1,1]))*(1-.08*noise(u,55,1)[:,None]*np.array([.5,1,1]))
    fx=np.abs(u[:,0]); worry=(.5*near(fx-.006-.15*(u[:,1]-E[1]-.02),0,.0011)*near(u[:,1],E[1]+.026,.008)+.35*(near(u[:,1]-(E[1]+.047-.10*fx),0,.0010)+near(u[:,1]-(E[1]+.057-.12*fx),0,.0010))*(1-step(fx,.016,.030)))*(u[:,2]>.06); col=col*(1-.42*worry[:,None]*np.array([.6,1,1]))
    hollow=((smooth(u,f2,40)-u)*n).sum(1); col=col*(1-np.clip(hollow/.0035,-.25,1)[:,None]*.20*m2[:,1:2]*np.array([.75,1,1.]))
    P.add('skin',u,f2,col,.62)
    # ---- eyes and teeth
    for s,m in (('l',1),('r',-1)):
        e,f=through(*tidy(v,part(f'helper-{s}-eye'))[:2],sub=3); C_=(e.max(0)+e.min(0))/2; R=(e[:,0].max()-e[:,0].min())/2; d=e-C_; look=np.array([-.05*m,-.01,1.]); look/=np.linalg.norm(look); a=np.degrees(np.arccos(np.clip(d@look/np.linalg.norm(d,axis=1),-1,1)))
        k=mix(mix(al('7a4a26',e),al('3a2010',e),step(a,12,31)),al('140c08',e),step(a,30,34)); k=mix(k,al('f1ece4',e),step(a,35,38)); k=mix(al('0b0b0e',e),k,step(a,14,17)); P.add('eye',e,f,k*(1-.45*step(d[:,1],R*.15,R*.75)[:,None]),.06)
    bend=lambda e: e-np.outer((e[:,0]/.030)**2*.004,[0,0,1.])
    e,f=through(*tidy(v,part('helper-upper-teeth'))[:2],sub=1); gum=e[:,1].max(); e[:,1]=gum+(e[:,1]-gum)*1.35; P.add('teeth',bend(e+[0,.0,.002]),f,'f2ead9',.3); tl=e[:,1].min()
    e,f=through(*tidy(v,part('helper-lower-teeth'))[:2],sub=1); low_=e[:,1].min(); e[:,1]=low_+(e[:,1]-low_)*(1.25); P.add('lower teeth',bend(e),f,'ece3d2',.25)
    q,g=block((.056,.040,.010),.004); P.add('mouth',q+[0,tl,e[:,2].max()-.030],g,'35120f',.7)
    clothes(P,v,A,Bb,C,up_d,up_l,along,al)
    hair(P,v,b,body,E,ears,J,rng); return P,v,names,W,B
def ring_on(points,S=96,grow=.006):
    """An even line round a waist, a little outside all the points."""
    th=np.linspace(0,2*np.pi,S,endpoint=False); way=np.stack([np.cos(th),np.sin(th)],1); mid=(points.max(0)+points.min(0))/2; far=(way@(points-mid).T).max(1)+grow; d=(np.roll(far,-1)-np.roll(far,1))/(2*(th[1]-th[0])); return mid+way*far[:,None]+np.stack([-way[:,1],way[:,0]],1)*d[:,None],way
def loft(rows,closed=True,caps=False):
    """Skin between lines with the same number of points."""
    S=len(rows[0]); n=len(rows); J=range(S if closed else S-1); g=[[i*S+j,i*S+(j+1)%S,(i+1)*S+(j+1)%S,(i+1)*S+j] for i in range(n-1) for j in J]
    if caps: g+=[list(range(S))[::-1],[(n-1)*S+j for j in range(S)]]
    q=np.concatenate(rows); N=normals(q,g); m=q.mean(0); return q,(g if (N*(q-m)).sum()>0 else [a[::-1] for a in g])
def clothes(P,v,A,Bb,C,up_d,up_l,along,al):
    flip=lambda q: np.column_stack([np.abs(q[:,0]),q[:,1],q[:,2]])
    # ---- shirt: trunk, shoulders and sleeves as one body of cloth
    def shirt(q):
        q=flip(q); x,y,z=q.T; w,cz,d=TRUNK(y); trunk=oval(x,z,0,cz,w,d,2.5); slope=(y-(1.536-.43*np.maximum(x-.070,0)))*.92; trunk=-melt(-trunk,-slope,.022); trunk=np.maximum(trunk,np.minimum(.068-np.hypot(x,z-.008),y-np.interp(z,[-.05,.05],[1.535,1.452])))
        t=(q-A)@up_d/up_l; r=np.linalg.norm(q-A-np.outer(t*up_l,up_d),axis=1); R=np.interp(t,[-.1,.15,.5,.9],[.044,.0555,.0575,.056]); sleeve=np.maximum(np.maximum(r-R,-t*up_l-R),(t-.96)*up_l); ball=np.linalg.norm(q-A-[-.006,-.016,0],axis=1)-.050
        return np.maximum(melt(trunk,np.minimum(sleeve,ball),np.interp(y,[1.36,1.44],[.085,.030])),.975-y)
    t,f=solid(shirt,(-.48,.955,-.20),(.48,1.56,.19),.0085); t=smooth(t,f,3); t,f=through(t,f,sub=1); n=normals(t,f); q=flip(t); x,y,z=q.T; s=along(t); w=noise(q*[1,1.5,1],8,11)*4; slv=step(x,.21,.25)*step(s,.05,.25); tr=1-slv; fr=z>0
    d=slv*(.0062*near(s,.66,.16)*crease(s*34+w*1.6+np.arctan2(z+.02,y-1.3)*1.2)+.0045*near(s,.25,.2)*crease(s*20+w*2))
    d+=tr*(.0065*near(y,1.062,.026)*crease(np.arctan2(z,x)*15+w*1.5)*.7+.0045*near(np.hypot(x-.19,y-1.31),.06,.07)*crease(np.arctan2(y-1.34,.24-x)*8+w)+.0035*near(y,1.16,.07)*crease(y*70+w*2+x*22)*step(x,.05,.12))+.004*(noise(q,9,12)-.5)
    t=t+n*d[:,None]; SHIRT=cKDTree(t); SN=normals(t,f)
    def cloth(q):
        p=flip(q); x,y,z=p.T; fr=z>0; k=al(RED_,q)*(.80+.34*noise(p,9,13))[:,None]*(.96+.08*noise(q,90,14))[:,None]
        back=~fr&(x<.17); k=k*(1-.45*near(y-(1.425-.10*x),0,.0016)*back)[:,None]  # yoke
        s=along(q); seam=near(x-(.198-.10*np.maximum(y-1.40,0)),0,.0017)*(y>1.335); return k*(1-.42*seam*(s<.3))[:,None]
    P.add('shirt',t,f,cloth(t),.86,paint=cloth)
    def over(x,y,back=False,lift=0.): # the cloth in front of or behind a place
        k=(t[:,2]>.0)!=back; i=np.flatnonzero(k&(np.hypot(t[:,0]-x,t[:,1]-y)<.016)); g=np.exp(-((t[i][:,0]-x)**2+(t[i][:,1]-y)**2)/.007**2); z=(t[i][:,2]*g).sum()/g.sum(); n=(SN[i]*g[:,None]).sum(0); n/=np.linalg.norm(n); return np.array([x,y,z])+n*lift,n
    # rolled sleeves
    for m in (1,-1):
        a_=np.cross(up_d,[0,0,1.]); a_/=np.linalg.norm(a_); b_=np.cross(a_,up_d); S=48; th=np.linspace(0,2*np.pi,S,endpoint=False); rows=[]
        for s_,r in ((.70,.050),(.695,.0595),(.705,.0635),(.74,.0650),(.79,.0655),(.835,.0650),(.845,.0630),(.855,.0655),(.90,.0685),(.96,.0690),(1.005,.0675),(1.02,.0630),(1.015,.0560),(.97,.0490),(.90,.0440)):
            tilt=.030*np.cos(th)*np.clip((s_-.6)/.4,0,1); k=r*(1+.030*np.sin(th*3+s_*14)+.022*np.sin(th*5-s_*9)); rows.append(A+np.outer(s_*up_l+tilt*.5,up_d)+k[:,None]*(np.outer(np.cos(th),a_)+np.outer(np.sin(th),b_)))
        q,g=loft(rows); q,g=through(q,g,sub=2); q=q+normals(q,g)*(.0035*(noise(q,26,15)-.5)+.0018*crease(along(q)*40+noise(q,14,16)*9))[:,None]; k=al('ae3d40',q)*(.80+.34*noise(q,12,17))[:,None]; k=k*(1-.4*near(along(q),.846,.008))[:,None]
        if m<0: q=q*[-1,1,1]; g=[a[::-1] for a in g]
        P.add('cuffs',q,g,k,.86)
    # collar: a stand round the neck and a leaf folded over it
    half=lambda pts,n=30: curve(pts,n); tip=over(.066,1.440,lift=.012)[0]
    top=half([(.013,1.486,.088),(.046,1.521,.073),(.074,1.556,.026),(.064,1.583,-.030),(0,1.590,-.062)]); edge=half([tip,(.097,1.494,.066),(.108,1.524,.006),(.088,1.538,-.062),(0,1.543,-.094)]); both=lambda a: np.concatenate([a,(a*[-1,1,1])[::-1][1:]])
    top,edge=both(top),both(edge); inw=np.column_stack([top[:,0]*.90,top[:,1]-.004,(top[:,2]-.012)*.90+.012]); low=np.column_stack([top[:,0]*.86,top[:,1]-.050,(top[:,2]-.012)*.84+.012]); out=edge-top; n_=np.cross(np.gradient(top,axis=0),out); n_/=np.linalg.norm(n_,axis=1,keepdims=True); n_*=np.sign((n_*(top-[0,1.5,0])).sum())
    rows=[low,inw,top+[0,.003,0],top+out*.06+n_*.005,top+out*.35+n_*.006,top+out*.7+n_*.005,edge+n_*.002,edge-n_*.004,top+out*.6-n_*.001,top+out*.1-n_*.004]; q,g=loft(rows,closed=False); S=len(top); ends=[[i*S+e for i in range(1,len(rows))] for e in (0,S-1)]; g+=[ends[0],ends[1][::-1]]; q,g=through(q,g,sub=2)
    et=cKDTree(curve(edge,300)); P.add('collar',q,g,(k:=al('ae3d40',q)*(.85+.26*noise(q,14,18))[:,None])*(1-.35*near(et.query(q)[0],.0065,.0014))[:,None],.85)
    # ---- suspenders
    hang=[over(x,y,lift=.004) for x,y in ((.118,1.055),(.122,1.12),(.128,1.20),(.133,1.28),(.137,1.36),(.138,1.43),(.137,1.45))]; backs=[over(x,y,True,.004) for x,y in ((.094,1.452),(.058,1.407),(.020,1.360))]
    def above(x,z): k=np.hypot(t[:,0]-x,t[:,2]-z)<.012; return np.array([x,t[k][:,1].max()+.004,z])
    def lay(pts,wide,name,colour,thick=.0035,rough=.6,n=40,mirror=True,rise=(0,0)):
        line=curve(pts,n); i=SHIRT.query(line)[1]; N=smooth_line(SN[i],8); N/=np.linalg.norm(N,axis=1,keepdims=True); d=((t[SHIRT.query(line,k=12)[1]]-line[:,None])*N[:,None]).sum(2).max(1); line=line+N*(smooth_line(d+thick*.5+.0015,6)+np.interp(np.linspace(0,1,n),np.linspace(0,1,len(rise)),rise))[:,None]; T=np.gradient(line,axis=0); T/=np.linalg.norm(T,axis=1,keepdims=True); S_=np.cross(T,N); S_/=np.linalg.norm(S_,axis=1,keepdims=True); N=np.cross(S_,T)
        prof=[(-1,-.5),(-1,.3),(-.86,.5),(-.70,.36),(0,.5),(.70,.36),(.86,.5),(1,.3),(1,-.5)]; rows=[np.array([line[j]+S_[j]*wide*a+N[j]*thick*h for a,h in prof]) for j in range(n)]; q,g=loft(rows,caps=True); q,g=through(q,g,sub=1)
        for m in ((1,-1) if mirror else (1,)): P.add(name,q*[m,1,1],g if m>0 else [a[::-1] for a in g],al(colour,q)*(.78+.4*noise(q,30,19))[:,None],rough)
        return line,S_,N
    L,S_,N_=lay([a for a,_ in hang]+[above(.134,.020),above(.129,-.030),above(.126,-.072)]+[a for a,_ in backs],.0175,'straps','50402f',n=70)
    lay([over(0,y,True,.004)[0] for y in (1.36,1.28,1.20,1.12,1.055)],.0165,'straps','50402f',mirror=False)
    def face_(p,n,up=(0,1,0)): n=n/np.linalg.norm(n); a=np.cross(up,n); a/=np.linalg.norm(a); return lambda q: p+q@np.stack([a,np.cross(n,a),n])
    p,n=over(0,1.352,True,.008); q,g=loft([np.array([[x*s_,y*s_,h] for x,y in ((0,.040),(.027,.008),(.022,-.034),(-.022,-.034),(-.027,.008))]) for s_,h in ((.96,-.005),(1,.0),(.94,.004))],caps=True); q,g=through(q,g,bevel=.002,sub=1); P.add('straps',face_(p,n)(q),g,'5a4835',.6)
    steel='a9acad'
    def clip_(p,n,w=.017): # the metal clip that bites the trousers
        at=face_(p,n)
        for dx,dy,sx,sy in ((0,.034,2*w+.006,.006),(0,.004,2*w+.006,.006),(w,.019,.006,.034),(-w,.019,.006,.034)): q,g=block((sx,sy,.006),.002); P.add('metal',at(q+[dx,dy,.004]),g,'6e6a62',.35)
        q,g=block((.022,.034,.010),.003,1,-.1); P.add('metal',at(q+[0,-.014,.005]),g,steel,.3)
    for x in (.118,-.118): clip_(*over(x,1.058,lift=.004)); 
    clip_(*over(0,1.062,True,.004)); i=np.argmin(np.abs(L[:,1]-1.415)+(L[:,2]<0))
    for m in (1,-1): q,g=block((.042,.014,.007),.0025); P.add('metal',face_(L[i]*[m,1,1],N_[i]*[m,1,1])(q+[0,0,.001]),g,steel,.3)
    # ---- tie and badge
    ty=np.array([1.435,1.40,1.35,1.28,1.20,1.13,1.085,1.030]); tw=np.array([.017,.020,.024,.029,.034,.038,.0385,.002]); mid=np.array([over(0,y,lift=.010)[0] for y in np.maximum(ty,1.06)]); mid[:,1]=ty; mid=smooth_line(mid,2); mid[:,1]=ty
    Y=np.r_[np.linspace(1.435,1.088,22),1.080,1.060,1.045,1.031]; zc=np.interp(Y,ty[::-1],mid[::-1,2]); wd=np.interp(Y,ty[::-1],tw[::-1]); prof=[(-1,-.0015),(-.97,.002),(-.5,.0042),(0,.0050),(.5,.0042),(.97,.002),(1,-.0015),(0,-.0015)]
    q,g=loft([np.array([[a*w_,y,z_+h] for a,h in prof]) for y,z_,w_ in zip(Y,zc,wd)],caps=True); q,g=through(q,g,sub=1); tie=lambda q: al('232225',q)*(.80+.4*noise(q*[1,.5,1],30,20))[:,None]*(1+.10*np.sin((q[:,0]+q[:,1])*900))[:,None]; P.add('tie',q,g,tie(q),.72)
    kz=over(0,1.432,lift=.0)[0][2]-.004; q,g=loft([np.array([[np.cos(a)*w_,y,kz+z_+np.sin(a)*d_] for a in np.linspace(0,2*np.pi,14,endpoint=False)]) for y,w_,d_,z_ in ((1.490,.020,.008,-.004),(1.484,.0295,.014,.0),(1.470,.0275,.017,.004),(1.450,.0215,.016,.007),(1.433,.0175,.013,.008),(1.427,.013,.008,.008))],caps=True); q,g=through(q,g,sub=2); P.add('knot',q,g,tie(q),.72)
    lay([(.080,1.515,.055),over(.072,1.45,lift=.004)[0],over(.052,1.385,lift=.004)[0],over(.030,1.32,lift=.006)[0],(.006,1.262,np.interp(1.262,ty[::-1],mid[::-1,2])+.007)],.0062,'lanyard','2f4a8c',.0024,.7,30,rise=(0,0,.002,.012,.016))
    zb=np.interp(1.15,ty[::-1],mid[::-1,2])+.016; z1=zb+.000
    q,g=block((.016,.030,.008),.002); P.add('badge metal',q+[0,1.243,z1],g,steel,.3); q,g=block((.024,.012,.010),.002); P.add('badge metal',q+[0,1.226,z1],g,steel,.3)
    def card(q):
        x,y=q[:,0],q[:,1]-1.163; k=al('e9e6de',q); k=mix(k,al('4f71ad',q),step(y,.0385,.0395)); edge_=np.maximum(np.abs(x)-.0355,np.abs(y)-.0535); pic=(np.abs(x)<.0215)&(y>-.019)&(y<.033); k[pic]=rgb('9b9a92'); who=((x/.0095)**2+((y-.014)/.0115)**2<1)|((x/.018)**2+((y+.019)/.020)**2<1); k[pic&who]=rgb('4a4844')
        for yy,w_ in ((-.029,.024),(-.037,.019),(-.044,.026)): k[(np.abs(y-yy)<.0014)&(np.abs(x+.026-w_)<w_)]=rgb('55534e')
        return mix(k,al('33405e',q),step(edge_,0,.0008))
    q,g=block((.078,.114,.0055),.0025,1); q,g=through(q,g,plain=3); q=q+[0,1.163,z1]; P.add('badge',q,g,card(q),.4,paint=card)
    # ---- trousers
    SEAT=table([.80,.85,.90,.95,1.00,1.04],[.183,.185,.184,.179,.172,.170],[.020,.020,.018,.022,.027,.028],[.102,.120,.131,.131,.126,.125])
    def trousers(q):
        x=np.abs(q[:,0]); y,z=q[:,1],q[:,2]; cx,hw,cz,hd_=LEGS(y); leg=np.maximum(oval(x,z,cx,cz,hw,hd_,2.2),y-.95); w,c_,d=SEAT(y); seat=-melt(-oval(x,z,0,c_,w,d,2.5),y-.812,.045)
        cheek=(np.sqrt(((x-.080)/.082)**2+((y-.888)/.082)**2+((z+.046)/.070)**2)-1)*.070; d=melt(melt(leg,seat,.035),cheek,.022); return np.maximum(np.maximum(d,y-1.022),(.100-.10*np.clip(z+.045,-.08,.08)*-1.)*1.-y)
    def folds(q):
        x=np.abs(q[:,0]); y=q[:,1]; w=noise(q*[1,1.6,1],7,21)*4; cx,_,cz,_=LEGS(y); a=np.arctan2(q[:,2]-cz,x-cx); back=step(-(q[:,2]-cz),-.02,.05); front=1-back
        d=.0042*near(y,.155,.040)*crease(y*105+w*2.2+np.sin(a*2)*2.0)+.0048*near(y,.510,.055)*crease(y*88+w*1.8+x*14)*(.12+.88*back)+.0022*near(np.hypot(x,y-.82),.10,.06)*crease(np.arctan2(y-.82,x)*7+w*1.3)
        press=.0035*near(a*front,np.pi/2,.13)*step(y,.14,.22)*(1-step(y,.80,.95)); return d+press+.0035*(noise(q,8,28)-.5)-.0025*near(x,.0,.009)*(y>.87)
    t2,f2=solid(trousers,(-.27,.06,-.18),(.27,1.045,.20),.0085); t2=smooth(t2,f2,4); t2,f2=through(t2,f2,sub=1); t2=t2+normals(t2,f2)*folds(t2)[:,None]
    def wool(q):
        x=np.abs(q[:,0]); y,z=q[:,1],q[:,2]; cx,hw,cz,_=LEGS(y); k=al('34373b',q)*(.80+.40*noise(q,10,22))[:,None]*(.95+.10*noise(q,140,23))[:,None]; k=k*(1-.35*near(z-cz,0,.0022)*(x>cx))[:,None]
        k=k*(1-.5*near(x-(.118+.55*(.985-y)),0,.0022)*(y>.885)*(z>.03))[:,None]; slot=np.maximum(np.abs(x-.095)-.045,np.abs(y-.950)-.0045); k=k*(1-.55*(near(slot,0,.0014)+.6*near(np.hypot(x-.095,y-.930),.004,.002))*(z<-.03))[:,None]
        fly=near(x-.022,0,.0016)*(y>.885)*(q[:,0]>0)*(z>.03); return k*(1-.4*fly)[:,None]
    P.add('trousers',t2,f2,wool(t2),.86,paint=wool)
    # ---- belt
    band=np.concatenate([a[np.abs(a[:,1]-1.008)<.03][:,[0,2]] for a in (t2,t)]); ring,way=ring_on(band,grow=.003); rows=[np.column_stack([ring[:,0]+way[:,0]*o,np.full(len(ring),y),ring[:,1]+way[:,1]*o]) for y,o in ((.983,-.006),(.9815,.003),(.985,.0055),(1.008,.0065),(1.031,.0055),(1.0345,.003),(1.033,-.006))]; q,g=loft(rows); q,g=through(q,g,sub=2); e=np.minimum(1.034-q[:,1],q[:,1]-.982); P.add('belt',q,g,al('48392c',q)*(.75+.5*noise(q,26,31))[:,None]*(1-.35*near(e,.007,.0014))[:,None],.5)
    front=lambda x: ring[ring[:,1]>0][np.argmin(np.abs(ring[ring[:,1]>0][:,0]-x))][1]; rear=lambda x: ring[ring[:,1]<0][np.argmin(np.abs(ring[ring[:,1]<0][:,0]-x))][1]; z0=front(0)+.006
    for a,b_,w,h in ((0,.0255,.076,.008),(0,-.0255,.076,.008),(.034,0,.008,.056),(-.034,0,.008,.056)): q,g=block((w,h,.009),.003); P.add('buckle',q+[a,1.008+b_,z0+.006],g,'8f8d88',.3)
    q,g=block((.040,.007,.008),.0025); P.add('buckle',q+[.012,1.008,z0+.009],g,'8f8d88',.3)
    for x,z_ in ((.098,front(.098)),(-.098,front(-.098)),(.062,rear(.062)),(-.062,rear(-.062))): q,g=block((.013,.064,.007),.002); turn=np.degrees(np.arctan2(x*.9,abs(z_)))*(1 if z_>0 else -1)+(0 if z_>0 else 180); P.add('loops',q@about((0,1,0),turn).T+[x,1.006,z_+(.009 if z_>0 else -.009)],g,'343431',.8)
    # ---- shoes
    for m in (1,-1):
        S=40; th=np.linspace(0,2*np.pi,S,endpoint=False); fx=.143
        def slices(rows,grow=0.):
            o=[]
            for y,a,c,w,p in rows:
                mid_,r=(a+c)/2,(c-a)/2+grow; ct,st=np.cos(th),np.sin(th); X=np.sign(ct)*np.abs(ct)**(2/p)*(w+grow); Zz=np.sign(st)*np.abs(st)**(2/p)*r; u=Zz/r; waist=1-.15*near(u,-.15,.3)+.07*near(u,.42,.25)-.10*step(u,.6,1); o.append(np.stack([X*waist+fx+.27*(Zz+mid_+.05),np.full(S,y)+.009*step(u,.72,1)*(y<.05),Zz+mid_],1))
            q,g=loft(o,caps=True); return q,g
        back,toe=-.120,.188; q,g=slices([(.022,back+.004,toe-.004,.049,2.3),(.034,back+.002,toe-.004,.050,2.3),(.048,back+.002,toe-.016,.049,2.2),(.062,back+.003,toe-.050,.0465,2.15),(.076,back+.005,toe-.090,.0435,2.1),(.092,back+.008,toe-.122,.041,2.1),(.108,back+.011,toe-.145,.039,2.1),(.118,back+.014,toe-.158,.037,2.1),(.116,back+.024,toe-.168,.030,2.1)]); q,g=through(q,g,sub=2); nn=normals(q,g); z=q[:,2]; y=q[:,1]
        q=q+nn*(.0025*near(z,.085,.020)*np.sin(z*260+y*50))[:,None]; cap=near(z-(.118-.10*(y-.03)),0,.0018); vamp=near(y-(.055+.55*np.maximum(.045-z,0)),0,.0018)*(z>-.03)*(z<.075); k=al('1e1d1d',q)*(.75+.5*noise(q,16,62))[:,None]; k=mix(k,al('4a4744',q),.35*step(z,.10,.17)*step(nn[:,1],.2,.9)); q=q-nn*(.0012*np.clip(cap+vamp,0,1))[:,None]; k=k*(1-.55*np.clip(cap+vamp,0,1))[:,None]
        put=lambda q,g: (q*[m,1,1],g if m>0 else [a[::-1] for a in g]); P.add('shoes',*put(q,g),k,.38)
        q,g=slices([(.000,back,toe-.006,.0505,2.4),(.004,back-.002,toe-.001,.053,2.4),(.019,back-.002,toe,.0535,2.4),(.025,back,toe-.003,.0515,2.4)]); q,g=through(q,g,sub=1); arch=near(q[:,2],-.025,.030)*(q[:,1]<.014); q[:,1]+=.011*arch; P.add('soles',*put(q,g),'2a211b',.7)
        zz=lambda y: toe+np.interp(y,[.062,.076,.092,.108],[-.050,-.090,-.122,-.145]); cx=lambda y: fx+.27*(zz(y)+.05)
        for y in (.073,.083,.093,.103): w=.017; q,g=tube(curve([[cx(y)-w,y-.003,zz(y)-.007],[cx(y)-w*.5,y+.002,zz(y)+.002],[cx(y)+w*.5,y+.002,zz(y)+.002],[cx(y)+w,y-.003,zz(y)-.007]],8),.0028,6); P.add('laces',*put(q,g),'101010',.8)
        for a in (-1,1): y=.103; q,g=tube(curve([[cx(y),y+.002,zz(y)+.003],[cx(y)+a*.016,y+.002,zz(y)+.008],[cx(y)+a*.024,y-.010,zz(y)+.010],[cx(y)+a*.010,y-.006,zz(y)+.009]],8),.0026,6); P.add('laces',*put(q,g),'101010',.8)
    # ---- watch, on his left wrist
    ax=(C-Bb)/np.linalg.norm(C-Bb); at=C-ax*.020; up=np.array([.55,.80,.15]); up-=ax*(up@ax); up/=np.linalg.norm(up); sd=np.cross(ax,up); near_=v[:NB][(np.abs((v[:NB]-at)@ax)<.016)&(v[:NB][:,0]>.2)]-at; th=np.linspace(0,2*np.pi,36,endpoint=False); W2=np.stack([np.cos(th),np.sin(th)],1); pr=np.stack([near_@up,near_@sd],1); far=np.array([(pr@w_).max() for w_ in W2]); ring=lambda o: W2*(far+o)[:,None]
    rows=[at+ax*h+np.outer(ring(o)[:,0],up)+np.outer(ring(o)[:,1],sd) for h,o in ((-.011,-.004),(-.011,.003),(-.009,.0042),(.009,.0042),(.011,.003),(.011,-.004))]; q,g=loft(rows); q,g=through(q,g,sub=1); P.add('watch',q,g,al('2b2522',q),.6); top_=far[0]+.004; F_=np.stack([sd,ax,up])
    for size,h,c_,r_ in (((.034,.036,.010),.002,'8f9294',.3),((.026,.028,.004),.0075,'1c2530',.15)): q,g=block(size,.004); P.add('watch',at+up*(top_+h)+q@F_,g,c_,r_)
def brow(v): return v[JOINT['l-eye']].mean(0)+[.003,.024,.035]
def jaw(v): return np.array([0,v[JOINT['l-eye']].mean(0)[1]-.045,.020])
def faces(v):
    """The other faces he can pull, as moves from the worried one he is built with."""
    return {k: np.where(W_HEAD[:,None]>.5,red(k)[0]-v,0.) for k in ('calm','shout')}
BUDGET={"skin": 5200, "teeth": 90, "lower teeth": 60, "mouth": 24, "shirt": 2600, "cuffs": 760, "collar": 420, "straps": 560, "metal": 300, "knot": 90, "lanyard": 120, "trousers": 1900, "belt": 260, "buckle": 130, "loops": 56, "shoes": 800, "soles": 260, "laces": 260, "watch": 200, "hair": 1300, "brows": 160}
DYE=(["shirt","cuffs","collar"],["trousers"])
REGION={"shirt": "body", "cuffs": "body", "collar": "trunk", "straps": "trunk", "metal": "trunk", "knot": "trunk", "lanyard": "trunk", "loops": "trunk", "shoes": "foot"}
CARRIED={"chest": ({"tie": 220, "badge": 90, "badge metal": 60},{"Phys_Tie":(["tie"],0,(0,1.435,.11),(0,1.31,.135),(0,1.18,.145),(0,1.03,.15)),"Phys_Badge":(["badge","badge metal"],0,(0,1.262,.155),(0,1.225,.155),(0,1.105,.16))})}
# Three columns fill the trunk, so that tie and badge slide over the shirt when he twists.
COLLIDE={"Col_Trunk": ("Hips","UpperChest",.125), "Col_Side_L": ("LeftUpperLeg","LeftShoulder",.118), "Col_Side_R": ("RightUpperLeg","RightShoulder",.118)}
DARK,BASE,LIGHT='0d0c0e','252327','504c50'
STRANDS={'hair':(DARK,BASE,LIGHT),'brows':('0e0c0d','1a1718','262223')}
def hair(P,v,b,body,E,ears,J,rng):
    hd=[a for a in body if b[a][:,1].mean()>1.53 and abs(b[a][:,0].mean())<.16]; ey=E[1]; hv,hf,_=tidy(v,hd); hn=normals(hv,hf)
    ahead=np.flatnonzero((hv[:,2]>.03)&(hn[:,2]>.05)); flat_=cKDTree(hv[ahead][:,:2]); al=lambda h,q: np.tile(rgb(h),(len(q),1))
    def facing(x,y):
        d,i=flat_.query([x,y],k=5); w=1/(d+1e-4)**2; w/=w.sum(); i=ahead[i]; n=(hn[i]*w[:,None]).sum(0); return np.array([x,y,(hv[i][:,2]*w).sum()]),n/np.linalg.norm(n)
    bk,ft=hv[:,2].min(),hv[:,2].max()
    def line(q): # the hairline: forehead, temple, sideburn, over the ear, and down to the nape
        x,z=np.abs(q[:,0]),q[:,2]; side=np.interp(z,[-.075,-.050,-.034,-.026,.004,.014,.024,.036,.052,.066],[ey-.085,ey-.070,ey-.030,ey+.006,ey+.010,ey-.004,ey-.026,ey+.022,ey+.052,ey+.066]); front=ey+.066+.010*near(x,.045,.020)-.006*near(x,0,.02); return np.where(z>.066,front,side)
    def scalp(q):
        a=np.abs(np.arctan2(q[:,0],-q[:,2]-.02)); nape=np.interp(a,[0,.35,.7,1.05,1.3],[ey-.096,ey-.094,ey-.088,ey-.072,ey-.040]); back=step(-q[:,2],.035,.055); return q[:,1]-(line(q)*(1-back)+nape*back)-.004*np.abs(np.sin(q[:,0]*260+2*noise(q,30,75)))*step(-q[:,2],.02,.05)
    def bulk(q): # how thick the hair stands: short at the sides and the nape, long on top
        up=step(q[:,1],ey+.030,ey+.085); back=step(-q[:,2],.0,.07); return .004+.020*up+.010*up*step(q[:,2],.0,.07)+.012*back*step(q[:,1],ey-.10,ey+.10)
    flow=lambda q: (lambda up,a: a*up+(1-up)*(np.arctan2(q[:,0],-q[:,2]-.02)*.8+np.sign(q[:,0])*(q[:,1]-ey)*7*step(np.abs(q[:,0]),.03,.09)))(step(q[:,1],ey+.05,ey+.11),np.arctan2(q[:,0],.09-q[:,2]*.25))
    strand=lambda q: streaks(flow(q)*48+.8*noise(q,16,71),q[:,1]-.6*q[:,2],71)
    t,f=shell(v,[a for a in hd if not (ears[a].mean()>.12 and abs(b[a][:,0].mean())>.094)],scalp,off=.002,loose=10,thick=.005,sub=3,folds=lambda q: bulk(q)*step(scalp(q),-.002,.030)-.0025*(1-step(scalp(q),0,.010))+.0002*strand(q)*step(scalp(q),0,.02))
    def paint(q):
        g=strand(q); k=mix(mix(al(DARK,q),al(BASE,q),step(g,-1.,.1)),al(LIGHT,q),.38*step(g,.2,1.)*step(q[:,1],ey,ey+.08)); return mix(al('6b4a35',q),k,step(scalp(q),.0005,.006))
    P.add('hair',t,f,paint(t),.5,paint=paint)
    tv,tn=t,normals(t,f); oute=np.flatnonzero((tn*(tv-[0,ey+.02,-.01])).sum(1)>0); T_=cKDTree(tv[oute]); mid=np.array([0,ey+.02,-.01])
    def on(p): i=T_.query(p,k=6)[1]; n=tn[oute[i]].mean(0); return tv[oute[i]].mean(0),n/np.linalg.norm(n)
    def lock(path,ups,r,flat=.30,light=6):
        n=len(path); s=np.linspace(0,1,n); sides=16; rad=r*np.interp(s,[0,.15,.45,.75,.92,1],[.10,.66,1.,.80,.40,.04]); q,g=tube(path,rad,sides,flat,up=ups); turn=np.tile(np.linspace(0,2*np.pi,sides,endpoint=False),n); tt=np.repeat(s,sides); gr=np.cos(turn*4+rng.uniform(0,6)); q=np.repeat(path,sides,0)+(q-np.repeat(path,sides,0))*(1+.05*gr)[:,None]
        k=mix(mix(al(DARK,q),al(BASE,q),step(tt,0,.3)),al(LIGHT,q),np.clip(.20+.22*gr,0,1)*step(tt,.12,.45)*(1-.5*step(tt,.7,1)))*rng.uniform(.9,1.15); i=np.linspace(0,n-1,light).round().astype(int); P.add('hair',q,g,k,.45,light=strip(path[i],np.maximum(rad[i],.0006),5,flat*1.1,ups[i]))
    def comb(start,way,l,r,lift,tip,bend=(0,0,0),n=16):
        """A lock that lies on the hair: way is where it is combed to, lift how high it lies, tip how far its end stands off."""
        p,c=on(np.array(start,float)); d=np.array(way,float); pts,ups=[],[]
        for i in range(n):
            s=i/(n-1); p,c=on(p); pts.append(p+c*(lift*np.sin(min(s*2.2,1)*np.pi/2)-.004*(1-min(s*5,1))+tip*max(s-.62,0)**1.5/.235)); ups.append(c); d=d+np.array(bend)*(1/n); e=d-c*(d@c); p=p+e/np.linalg.norm(e)*l/n
        pts=smooth_line(np.array(pts),3); ups=smooth_line(np.array(ups),4); lock(pts,ups/np.linalg.norm(ups,axis=1,keepdims=True),r)
    top=ey+.10
    for y,many,l,r in ((.085,9,.120,.0150),(.112,6,.125,.0165)): # behind, down from the crown
        for i in range(many): u=(i/(many-1)*2-1); comb((u*.085,ey+y+rng.uniform(-.008,.008),-.14+.05*u*u),(u*.45+rng.uniform(-.1,.1),-1,0),l*rng.uniform(.85,1.1),r,.000,rng.choice([.000,.002,.004]),(u*.2,0,0))
    for z,many,wide_,l,r,lift in ((-.055,7,.066,.130,.0165,.004),(-.010,6,.072,.150,.0175,.002),(.030,6,.074,.130,.0180,.002),(.065,6,.064,.135,.0180,.003)): # the top, combed back in rows, each over the one behind
        for i in range(many):
            x=(i/(many-1)*2-1)*wide_+rng.uniform(-.005,.005); side=x/wide_; comb((x,top+.06*(1-side**2*.6),z+rng.uniform(-.006,.006)),(side*.55+rng.uniform(-.12,.12),.25 if z>.05 else 0,-1),l*rng.uniform(.9,1.15),r*rng.uniform(.9,1.1),lift,rng.choice([.001,.004,.009]),(side*.5,-.3,0))
    for x,l,r,bx in ((-.068,.080,.0115,-.45),(-.056,.100,.0125,-.25),(-.043,.118,.0140,-.05),(-.029,.105,.0125,.05),(-.016,.128,.0145,.30),(-.002,.112,.0125,.35),(.012,.130,.0145,.55),(.026,.108,.0125,.60),(.039,.118,.0140,.75),(.053,.095,.0125,.85),(.066,.080,.0115,.95)): # the quiff, up from the forehead and back
        comb((x,ey+.072,.100),(bx*.45,1.0,-.15),l*rng.uniform(.95,1.1),r,.006+.004*(r>.0135),rng.choice([.004,.008,.012]),(bx*.8,-.9,-1.5))
    for s in (1,-1): # ends that stand off at the sides and the crown
        for y,z,l,tip,dy in ((.092,.055,.100,.008,-.12),(.078,.030,.095,.010,-.22),(.100,.000,.095,.012,-.35)): comb((s*.10,ey+y,z),(s*.1,dy,-1),l*rng.uniform(.9,1.1),.0155,.002,tip,(0,-.3,0))
    for x,way,l,tip in ((-.030,(-.5,.2,-1),.055,.015),(.020,(.4,.2,-1),.060,.017),(-.004,(-.1,.3,-1),.055,.013)): comb((x,top+.06,-.045),way,l,.0125,.002,tip)
    for path,r in ((((.030,.084,.108),(.036,.086,.128),(.041,.066,.132),(.040,.036,.122)),.0085),(((.046,.082,.098),(.056,.080,.114),(.063,.062,.114),(.064,.040,.104)),.0075),(((-.048,.084,.096),(-.059,.082,.110),(-.066,.066,.108),(-.066,.048,.098)),.0075)): # loose ends over the forehead
        pts=curve([(x,ey+y,z+ft-.145) for x,y,z in path],14); lock(pts,np.tile([0,.35,.94],(14,1)),r,.5,5)
    # brows, high at the inner end: he worries
    for s in (1,-1):
        shape_=lambda u: (.0140+.0480*u,ey+.0225+np.interp(u,[0,.15,.45,.75,1],[.0060,.0040,.0020,-.0005,-.0085])); wide=lambda u: np.interp(u,[0,.06,.3,.65,.88,1],[.0050,.0068,.0072,.0062,.0036,.0008]); us=np.linspace(0,1,40); way=[facing(s*shape_(u)[0],shape_(u)[1]) for u in us]; cs=smooth_line(np.array([c for _,c in way]),12); mid_=smooth_line(np.array([a for a,_ in way]),6)+cs*.0022
        q,g=tube(mid_,wide(us),24,.38,up=cs); turn=np.tile(np.linspace(0,2*np.pi,24,endpoint=False),40); st=streaks(np.repeat(us,24)*26-np.cos(turn)*2.2*s,np.cos(turn)*.02,90); q=q+normals(q,g)*(.0005*st)[:,None]; i=np.linspace(0,39,7).round().astype(int)
        P.add('brows',q,g,mix(al('0e0c0d',q),al('2a2424',q),step(st,-.5,1.)),.6,light=strip(mid_[i],np.maximum(wide(us[i]),.0010),7,.38,cs[i]))
if __name__=='__main__': check('red',int(sys.argv[1]) if len(sys.argv)>1 else 48)
