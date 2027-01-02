"""Mark, the night shift: body, clothes, hair, headphones and paint. python mark.py 48 draws the seven check pictures."""
import os, sys; from hero import *
from scipy.interpolate import CubicSpline
# Measured on his sheet with hair at 1.88 m: chin 1.545, eyes 1.68, shoulder 1.45, hem of the hoodie .895, crotch .78, knee .50, turn-up .185 to .125.
IN_GAME=os.path.basename(sys.argv[0])=='game.py'
SKIN=SKINTONE if IN_GAME else 'b57c5c'  # in the game the shader makes his skin darker; the check pictures need it painted
def places(j):
    a=np.array([.198,1.396,-.018]); b=a+np.array([.196,-.235,-.016]); c=b+np.array([.182,-.221,.053])
    put_joints(j,{'Shoulder':(.065,1.435,-.015),'UpperArm':a,'LowerArm':b,'Hand':c,'LowerArmTwist':(b+c)/2,'UpperLeg':(.095,.905,.004),'LowerLeg':(.130,.500,.012),'Foot':(.148,.095,-.032),'Toes':(.166,.04,.085)},(.0,.015,.022))
PLACES['mark']=places
def body_(face='smile'):
    v=V0.copy(); t=lambda a,k=1.: target(v,a,k); b=lambda a,k=1.: (target(v,a.replace('@','l'),k),target(v,a.replace('@','r'),k))
    for race,k in (('caucasian',.55),('asian',.15),('african',.30)): t(f'macrodetails/{race}-male-young',k)
    t('macrodetails/universal-male-young-averagemuscle-averageweight',.6); t('macrodetails/universal-male-young-averagemuscle-minweight',.4)
    t('head/head-oval',.6); t('head/head-rectangular',.2); t('head/head-invertedtriangular',.5); t('head/head-fat-decr',.4); t('chin/chin-width-decr',.1); t('chin/chin-bones-decr',.25); t('chin/chin-height-incr',.25); t('chin/chin-prominent-incr',.25)
    b('cheek/@-cheek-bones-incr',.35); b('cheek/@-cheek-volume-decr',.15); b('eyes/@-eye-scale-incr',1.5); b('eyes/@-eye-height2-incr',.9); b('eyes/@-eye-height1-incr',.5); b('eyes/@-eye-height3-incr',.5); b('eyes/@-eye-trans-out',.55)
    t('nose/nose-scale-vert-incr',.2); t('nose/nose-scale-horiz-incr',.15); t('nose/nose-width1-incr',.6); t('nose/nose-point-width-incr',.25); t('nose/nose-volume-incr',.2); t('nose/nose-scale-depth-incr',.25)
    t('mouth/mouth-scale-horiz-incr',.85)
    e='expression/units/caucasian/'
    if face=='smile': t(e+'mouth-corner-puller',.6)
    if face=='calm': t(e+'mouth-corner-puller',.1); t(e+'mouth-compression',.3)
    if face=='shout': t(e+'mouth-parling',.9); t(e+'mouth-open',.75); t(e+'mouth-upward-retraction',.5); t(e+'nose-compression',.3)
    for s in ('left','right'): t(e+f'eyebrows-{s}-inner-up',.35); t(e+f'eye-{s}-slit',.15 if face!='shout' else .1)
    v*=.1; v=curl(v,(26,32,22),(4,12,12))
    v,names,W,B=fit(v,'mark',width=(.96,1.0,1.02,.95),depth=(.95,.98,1.,.95),limb=(.9,.95,.9,.9),hand=1.27,foot=1.05,head=HEAD,neck=1.06,lift=LIFT)
    return v,names,W,B
HEAD,LIFT=(1.11,1.12,1.13),.010
TORSO=[.885,.90,.945,.958,.985,1.03,1.10,1.20,1.30,1.38,1.44,1.49]
def oval(x,z,a,b,p): return ((np.abs(x/a)**p+np.abs(z/b)**p)**(1/p)-1)*np.minimum(a,b)
def limb(p,a,b,radii):
    """A tapered arm of cloth from a to b. radii: {share of the way: thickness}."""
    d=b-a; L=np.linalg.norm(d); t=np.clip((p-a)@d/L/L,0,1); return np.linalg.norm(p-a-np.outer(t,d),axis=1)-np.interp(t,list(radii),list(radii.values()))
def hoodie_field(B):
    S,E,H=B['LeftUpperArm'],B['LeftLowerArm'],B['LeftHand']; cuff=H+(H-E)*.035
    def field(q):
        p=q*[1,1,1]; p[:,0]=np.abs(q[:,0]); x,y,z=p.T; at=lambda k: np.interp(y,TORSO,k)
        hw=at([.186,.190,.192,.204,.214,.211,.203,.200,.202,.196,.16,.11]); hd=at([.134,.138,.140,.152,.160,.157,.148,.144,.140,.126,.105,.085]); cz=at([.014,.015,.016,.018,.021,.021,.019,.014,.006,-.002,-.010,-.018])
        trunk=np.maximum(np.maximum(oval(x,z-cz,hw,hd,2.5),.893-y),y-1.485)
        yoke=limb(p,np.array([.03,1.445,-.022]),S+[-.008,.000,0],{0:.060,.6:.056,1:.060})
        upper=limb(p,S,E,{0:.062,.25:.064,.7:.065,1:.068}); fore=np.maximum(limb(p,E,cuff,{0:.068,.35:.068,.70:.066,.77:.058,.81:.043,.84:.0405,1:.0395}),(p-cuff)@((H-E)/np.linalg.norm(H-E)))
        hole=np.maximum(oval(x,z-.004,.074,.098,2.)*1.,np.interp(z,[-.08,.0,.09],[1.475,1.44,1.415])-y); return np.maximum(melt(melt(trunk,yoke,.05),melt(upper,fore,.012),.030),-hole)
    return field,S,E,H,cuff
def loft(rows,n,close=True):
    """A surface through closed rows of points: rows[i][j], smooth along i. Returns points and faces."""
    k=len(rows[0]); u=np.linspace(0,1,len(rows)); q=CubicSpline(u,np.asarray(rows,float),bc_type='periodic' if close else 'natural')(np.linspace(0,1,n,endpoint=not close)); m=n if close else n-1
    return q.reshape(-1,3),[[i*k+j,i*k+(j+1)%k,((i+1)%n)*k+(j+1)%k,((i+1)%n)*k+j] for i in range(m) for j in range(k)]
def round_(points,n=36):
    """A smooth closed line through the corners of a cross-section."""
    p=np.array(points,float); p=np.concatenate([p,p[:1]]); s=np.r_[0,np.cumsum(np.sqrt(np.linalg.norm(np.diff(p,axis=0),axis=1)+1e-9))]; return CubicSpline(s/s[-1],p,bc_type='periodic')(np.linspace(0,1,n,endpoint=False))
def outward(v,f):
    """Turns the faces so that they look out of a closed shape."""
    t=tri(f); return f if np.einsum('ij,ij->i',v[t[:,0]],np.cross(v[t[:,1]],v[t[:,2]])).sum()>0 else [a[::-1] for a in f]
def lathe(profile,at,sides=40):
    """A round thing with its axis along x. profile: (x, radius)."""
    th=np.linspace(0,2*np.pi,sides,endpoint=False); v=np.concatenate([np.column_stack([np.full(sides,x),r*np.cos(th),r*np.sin(th)]) for x,r in profile]); f=[[i*sides+j,i*sides+(j+1)%sides,(i+1)*sides+(j+1)%sides,(i+1)*sides+j] for i in range(len(profile)-1) for j in range(sides)]+[list(range(sides))[::-1],[(len(profile)-1)*sides+j for j in range(sides)]]
    f=outward(v,f); return v+at,f
def slab(path,width,thick,out,p=4.,sides=20):
    """A flat band along a path. width: across it, in z. thick: along `out`."""
    th=np.linspace(0,2*np.pi,sides,endpoint=False); c,s=np.sign(np.cos(th))*np.abs(np.cos(th))**(2/p),np.sign(np.sin(th))*np.abs(np.sin(th))**(2/p); n=len(path); w,t=np.broadcast_to(width,n),np.broadcast_to(thick,n)
    v=np.concatenate([path[i]+np.outer(c*w[i],[0,0,1.])+np.outer(s*t[i],out[i]) for i in range(n)]); f=[[i*sides+j,i*sides+(j+1)%sides,(i+1)*sides+(j+1)%sides,(i+1)*sides+j] for i in range(n-1) for j in range(sides)]+[list(range(sides))[::-1],[(n-1)*sides+j for j in range(sides)]]
    m=tri(f); mid=np.repeat(path,sides,0); good=(np.cross(v[m[:,1]]-v[m[:,0]],v[m[:,2]]-v[m[:,0]])*(v[m].mean(1)-mid[m].mean(1))).sum()>0; return v,f if good else [a[::-1] for a in f]
PURPLE,DEEP,DENIM,HEM,SHOE=('663f8c','3f2459','343f50','4a5563','5f3a86') if IN_GAME else ('7d5192','4a2c5e','444a55','5a6068','714888')  # the game's warm light turns purple pink and blue grey
def cloth(q,colour,seed,rough=.30): return np.tile(rgb(colour),(len(q),1))*(1-rough/2+rough*noise(q,9,seed))[:,None]*(.95+.10*noise(q,110,seed+1))[:,None]
def crease(a): return (1-np.abs(np.sin(a/2)))**1.3*1.6-.6
def build(pose=None):
    v,names,W,B=body_(); P=Parts(); body=part('body'); b=v[:NB]; rng=np.random.default_rng(7); J=lambda n: v[JOINT[n]].mean(0); E=J('l-eye'); arm=W[:,[i for i,k in enumerate(names) if 'Arm' in k or 'Hand' in k]].sum(1)
    def mag(*ts):
        o=np.zeros(len(v))
        for t in ts: l=np.linalg.norm(Z[f'targets/{t}.vector'].astype(float),axis=1); i=Z[f'targets/{t}.index']; o[i]=np.maximum(o[i],l/l.max())
        return o
    lips=mag('mouth/mouth-upperlip-volume-incr','mouth/mouth-lowerlip-volume-incr'); ears=mag('ears/l-ear-scale-incr','ears/r-ear-scale-incr'); nose=mag('nose/nose-point-width-incr','nose/nose-volume-incr'); cheek=mag('cheek/l-cheek-volume-incr','cheek/r-cheek-volume-incr')
    hand=W[:,[names.index('LeftHand'),names.index('RightHand')]].sum(1); headw=W[:,names.index('Head')]
    skin(P,v,body,E,lips,ears,nose,cheek,hand,arm,B); eyes(P,v); mouth(P,v)
    surface=hoodie(P,v,body,arm,B); hood(P,surface); trousers(P); shoes(P); hair(P,v,b,body,E,ears,rng); phones(P,v,E,ears)
    face=v[:NB][headw[:NB]>.9]; front=face[face[:,2]>.05]; print('eye',E.round(3),'chin',front[:,1].min().round(3),'top',face[:,1].max().round(3),'half width',np.abs(face[np.abs(face[:,1]-E[1]+.02)<.01][:,0]).max().round(3),'nose',face[:,2].max().round(3),'hand end',v[:NB][hand[:NB]>.9][:,1].min().round(3))
    return P,v,names,W,B
def skin(P,v,body,E,lips,ears,nose,cheek,hand,arm,B):
    c=np.array([v[a].mean(0) for a in body]); far=np.array([arm[a].mean() for a in body]); wrist=np.array([max(((q-B[s+'Hand'])@((B[s+'Hand']-B[s+'LowerArm'])/np.linalg.norm(B[s+'Hand']-B[s+'LowerArm']))) for s in (('Left',) if q[0]>0 else ('Right',))) for q in c])
    keep=[a for a,q,f_,w in zip(body,c,far,wrist) if (f_>.9 and w>-.06) or (q[1]>1.41 and abs(q[0])<.105 and f_<.5)]
    u,f,idx=tidy(v,keep); u,f2=through(u,f,sub=2); m,_=through(np.stack([lips,ears,nose],1)[idx],f,sub=2); m2,_=through(np.stack([cheek,hand,hand],1)[idx],f,sub=2); n=normals(u,f2); col=np.tile(rgb(SKIN),(len(u),1)); head=u[:,1]>1.53
    red=np.tile(np.array([1.0,.66,.58]),(len(u),1)); warm=.45*m2[:,0]*head+.5*step(m[:,2],.25,.9)+.6*step(m[:,1],.2,.8); col=col*mix(np.ones_like(u),red,np.clip(warm,0,.75)*.7)
    lip=step(m[:,0],.16,.42); col=mix(col,np.tile(rgb(SKIN)*[.90,.72,.76],(len(u),1)),lip*.85)
    x,y,z=np.abs(u[:,0]),u[:,1],u[:,2]; socket=np.exp(-(((x-E[0])/.027)**2+((y-E[1]-.006)/.019)**2))*(z>.05); col=col*(1-.34*socket[:,None]*np.array([.7,1,1]))
    lid=near(y-(E[1]+.0105-.10*np.maximum(x-E[0],0)),0,.0016)*(np.abs(x-E[0])<.020)*(z>.05); col=col*(1-.40*lid)[:,None]; ball=v[np.unique(np.concatenate(part('helper-l-eye','helper-r-eye')))]; d=cKDTree(ball[ball[:,2]>E[2]]).query(u)[0]; col=col*(1-.72*near(d,.0,.0028)*step(y-E[1],-.001,.004)-.25*near(d,0,.002)*step(E[1]-y,0,.004))[:,None]
    my=u[lip>.5][:,1].mean(); stubble=step(z,.0,.05)*step(my+.030-np.maximum(.045-x,0)*.5-y,0,.02)*step(y,1.525,1.56)*(1-lip)+.6*near(y,my+.014,.006)*near(x,0,.024)*(z>.08)*(1-lip); col=col*(1-.20*np.clip(stubble,0,1)*(.6+.8*noise(u,330,5)))[:,None]*[1,1,1]
    col=col*(1-.20*step(-n[:,1],.1,.9)[:,None]*np.array([.7,1,1])); col=col*(1-.08*noise(u,55,1)[:,None]*np.array([.5,1,1]))
    knuckle=m2[:,1]*step(-n[:,2]+.4*np.abs(n[:,0]),.2,.9)*near(noise(u,60,3),.7,.25); col=col*(1-.14*knuckle)[:,None]; P.add('skin',u,f2,col,.62)
def eyes(P,v):
    for s,m in (('l',1),('r',-1)):
        e,f=through(*tidy(v,part(f'helper-{s}-eye'))[:2],sub=3); C=(e.max(0)+e.min(0))/2; R=(e[:,0].max()-e[:,0].min())/2; d=e-C; look=np.array([-.05*m,-.01,1.]); look/=np.linalg.norm(look); a=np.degrees(np.arccos(np.clip(d@look/np.linalg.norm(d,axis=1),-1,1))); al=lambda h: np.tile(rgb(h),(len(e),1))
        k=mix(mix(al('7d4c2a'),al('4a2815'),step(a,12,30)),al('1d0f08'),step(a,29,33)); k=mix(k,al('efe8dd'),step(a,34,37)); k=mix(al('0b0b0e'),k,step(a,14,17)); k=k*(1-.5*step(d[:,1],R*.10,R*.7))[:,None]; P.add('eye',e,f,k,.06)
def mouth(P,v):
    e,f=through(*tidy(v,part('helper-upper-teeth'))[:2],sub=1); e=e-[0,0,.005]; P.add('teeth',e,f,'f2ead9',.3); at=(e.max(0)+e.min(0))/2; low,f=through(*tidy(v,part('helper-lower-teeth'))[:2],sub=1); P.add('lower teeth',low,f,'e8dfcc',.25)
    q,g=block((.050,.034,.010),.004); P.add('mouth',q+[0,at[1]-.006,e[:,2].max()-.034],g,'35120f',.7)
# ---- clothes
def hoodie(P,v,body,arm,B):
    field,S,E,H,cuff=hoodie_field(B); t,f=solid(field,(-.66,.87,-.20),(.66,1.53,.22),.007); t=smooth(t,f,3); t,f=through(t,f,sub=1)
    fd,ud=(H-E)/np.linalg.norm(H-E),(E-S)/np.linalg.norm(E-S)
    def where(q):
        p=q*[1,1,1]; p[:,0]=np.abs(p[:,0]); return p,(p-E)@fd/np.linalg.norm(H-E),(p-S)@ud/np.linalg.norm(E-S),step(np.linalg.norm(p-S,axis=1)-np.maximum(0,(.20-p[:,0]))*9,.03,.10)*(p[:,0]>.19)
    def pocket(q): # above 0 on the front pouch
        x,y=np.abs(q[:,0]),q[:,1]; side=np.interp(y,[.96,1.02,1.035,1.125],[.166,.166,.160,.112]); return np.where(q[:,2]>.02,np.minimum(np.minimum(side-x,1.122-y),y-.962),-1.)
    def seam(q): p,_,s,_=where(q); return p[:,0]-(.196+.055*step(p[:,1],1.30,1.44)*1.-.02*near(p[:,1],1.30,.05))
    def ribs(q):
        p,s,_,on=where(q); band=step(.952-q[:,1],-.002,.003)*(p[:,0]<.25)*(q[:,1]<1.0)*(1-on*(q[:,1]>.96)); sleeve=step(s,.845,.86)*(p[:,0]>.26); return band,sleeve
    def folds(q):
        p,s,a,on=where(q); x,y,z=p.T; w=noise(q*[1,1.3,1],8,31)*3; band,sleeve=ribs(q); body_=1-on
        around=np.arctan2(z-.02,(p-E)@np.cross([0,0,1.],fd)); inner=.45+.55*step(z,-.03,.03)
        d=.0075*on*near(s,.03,.20)*crease(s*26+w*1.6+np.sin(around*2)*1.5)*inner+.0065*on*near(s,.70,.16)*crease(s*34+w*1.8+np.sin(around+1)*2.)*(.4+.9*noise(q,9,34))+.004*on*near(a,.35,.25)*crease(a*16+w*1.5+np.sin(around*2)*1.5)
        d+=body_*(.0065*near(y,1.005,.050)*crease(y*88+w*2.2+np.sin(x*14)*2.)+.004*near(np.hypot(x-.20,y-1.27),.07,.055)*crease(np.arctan2(y-1.27,.205-x)*6+w)+.003*near(y,1.14,.06)*step(x,.06,.20)*crease(y*52+w*2+x*25))
        d=d*(1-band)*(1-sleeve)+.004*(noise(q,8,33)-.5); pk=pocket(q); d=np.where(pk>-.01,d*(.35+.65*(1-step(pk,-.01,.01)))+.0085*step(pk,-.002,.004),d)
        rib=np.where(band>.5,np.sin(np.arctan2(q[:,0],q[:,2]-.015)*88),np.sin(around*26)); return d+.0012*rib*np.maximum(band,sleeve)-.0025*near(seam(q),0,.004)*(y>1.22)*(x<.27)
    t=smooth(t+normals(t,f)*folds(t)[:,None],f,2)
    def paint(q):
        band,sleeve=ribs(q); p,s,a,on=where(q); k=cloth(q,PURPLE,35); rib=np.where(band>.5,np.sin(np.arctan2(q[:,0],q[:,2]-.015)*88),np.sin(np.arctan2(p[:,2]-.02,(p-E)@np.cross([0,0,1.],fd))*26)); r=np.maximum(band,sleeve)
        k=k*(1-r*(.20-.13*rib))[:,None]; pk=pocket(q); d=np.hypot(0,pk)
        lines=.55*near(pk,0,.0016)*(pk>-.5)+.25*near(pk,.007,.0010)+.45*near(seam(q),0,.0016)*(q[:,1]>1.22)*(p[:,0]<.27)+.5*near(q[:,1],.953,.0020)*(p[:,0]<.25)*(1-on)+.5*near(s,.850,.006)*(p[:,0]>.26); return k*(1-np.clip(lines,0,.7))[:,None]
    P.add('hoodie',t,f,paint(t),.86,paint=paint)
    # the white shirt in the V of the hood
    chest=[a for a in body if arm[a].mean()<.3 and 1.30<v[a][:,1].mean()<1.56]; neck=lambda q: 1.462+.9*np.abs(q[:,0])**1.6; ts,g=shell(v,chest,lambda q: np.minimum(np.minimum(neck(q)-q[:,1],q[:,1]-1.38),.075-np.abs(q[:,0]))-(q[:,2]<0)*1.,inside=lambda q: (q[:,1]>1.34)&(np.abs(q[:,0])<.14),off=.004,loose=4,thick=.004)
    P.add('shirt',ts,g,mix(np.tile(rgb('d9d5cc'),(len(ts),1)),np.tile(rgb('a9a49c'),(len(ts),1)),near(neck(ts)-ts[:,1],.012,.0018)),.88); return t,f
def hood(P,surface):
    """A padded ring round the neck, and behind it the hood that hangs down and swings."""
    t,f=surface; nt=normals(t,f); out=oval(t[:,0],t[:,2]-.004,.084,.108,2.)>0; tree=cKDTree(t[out]); nt,lie=nt[out],t[out]  # not the wall of the neck hole
    def rest_on(p,gap): # lifts points that would sink into the hoodie
        d,i=tree.query(p,k=6); w=1/(d+1e-4)**2; w/=w.sum(1,keepdims=True); n=(nt[i]*w[:,:,None]).sum(1); h=((p[:,None]-lie[i])*n[:,None]).sum(2); h=(h*w).sum(1); return p+n*np.clip(gap-h,0,.012)[:,None]
    half=[[(0,1.430,.096),(0,1.444,.106),(0,1.447,.114),(0,1.440,.124),(0,1.430,.130),(0,1.418,.126),(0,1.420,.112)],
        [(.030,1.450,.084),(.034,1.470,.096),(.040,1.476,.103),(.054,1.466,.112),(.062,1.448,.118),(.058,1.432,.116),(.044,1.432,.102)],
        [(.058,1.474,.064),(.066,1.498,.074),(.078,1.511,.080),(.097,1.506,.086),(.112,1.486,.090),(.108,1.464,.090),(.085,1.456,.080)],
        [(.078,1.495,-.005),(.097,1.542,-.008),(.117,1.562,-.012),(.146,1.552,-.014),(.172,1.518,-.014),(.170,1.482,-.014),(.130,1.462,-.012)],
        [(.064,1.505,-.072),(.080,1.560,-.092),(.097,1.584,-.106),(.122,1.574,-.128),(.140,1.530,-.140),(.126,1.490,-.134),(.090,1.470,-.110)],
        [(0,1.505,-.096),(0,1.566,-.118),(0,1.590,-.134),(0,1.580,-.160),(0,1.535,-.170),(0,1.490,-.155),(0,1.470,-.125)]]
    half=[[(x*np.interp(abs(x),[.06,.17],[1.,.90]),y-np.interp(z,[-.10,.05],[.012,.0]),z) for x,y,z in row] for row in half]
    ring=half+[[(-x,y,z) for x,y,z in r] for r in half[-2:0:-1]]; ring.append(ring[0]); rows=[round_(r) for r in ring]; q,g=loft(rows,113,False); q=q[:-36]; g=[[a%len(q) for a in f_] for f_ in g]; g=outward(q-[0,1.5,0],g); q,g=through(q,g,sub=1)
    def folds(p,seed): w=noise(p,9,seed)*3; a=np.arctan2(p[:,0],p[:,2]+.02); return .0045*np.sin(p[:,1]*62+np.cos(a)*5+w*1.6)*step(np.abs(a),.5,1.)*(1-.9*step(np.abs(a),1.9,2.5))+.004*(noise(p,12,seed+1)-.5)
    q=smooth(rest_on(q+normals(q,g)*folds(q,61)[:,None],.003),g,5)
    def paint(p):
        a=np.arctan2(p[:,0],p[:,2]+.02); k=cloth(p,PURPLE,35); inside=step(np.interp(np.abs(a),[0,.8,1.6,2.4,3.14],[.0,.074,.100,.112,.122])-np.hypot(p[:,0],p[:,2]+.01),0,.010)*(np.abs(a)>.5); k=mix(k,cloth(p,DEEP,37),.75*inside); return k
    P.add('hood',q,g,paint(q),.88,paint=paint)
    back=[[(.118,1.515,-.040),(.128,1.522,-.042),(.136,1.515,-.044),(.130,1.505,-.044),(.120,1.505,-.042)],
        [(.100,1.535,-.110),(.128,1.545,-.120),(.150,1.515,-.140),(.145,1.465,-.150),(.100,1.470,-.120)],
        [(.055,1.535,-.130),(.080,1.560,-.158),(.100,1.525,-.190),(.085,1.420,-.175),(.055,1.430,-.135)],
        [(0,1.535,-.135),(0,1.566,-.168),(0,1.525,-.204),(0,1.395,-.182),(0,1.405,-.140)]]
    back=[[(x*.93,y-.010,z) for x,y,z in row] for row in back]; back=back+[[(-x,y,z) for x,y,z in r] for r in back[-2::-1]]; rows=[round_(r,30) for r in back]; q,g=loft(rows,64,False); g+= [list(range(30)),[63*30+j for j in range(30)][::-1]]; g=outward(q-[0,1.49,-.13],g); q,g=through(q,g,sub=1)
    def drape(p): w=noise(p,7,65)*3; return .0045*(1-step(p[:,1],1.49,1.53))*np.sin(np.hypot(p[:,0]*.9,p[:,1]-1.63)*85+w*1.6)*step(np.hypot(p[:,0]*.9,p[:,1]-1.63),.05,.10)+.004*(noise(p,11,66)-.5)-.003*near(p[:,0],0,.003)
    q=smooth(rest_on(q+normals(q,g)*drape(q)[:,None],.003),g,3); paint2=lambda p: cloth(p,PURPLE,35)*(1-.45*near(p[:,0],0,.0016))[:,None]; P.add('hood back',q,g,paint2(q),.88,paint=paint2)
    # cords and their metal rings
    on=np.concatenate([P.all[-2]['v'],t]); on=on[on[:,2]>.05]; flat=cKDTree(on[:,:2])
    def front(x,y): i=flat.query([x,y],k=12)[1]; return np.array([x,y,on[i][:,2].max()])
    for m in (1,-1):
        top=front(m*.064,1.474); way=[top+[0,.004,-.004],top+[0,-.002,.008]]+[front(m*x,y)+[0,0,.007] for x,y in ((.064,1.435),(.0635,1.40),(.063,1.37),(.0625,1.34),(.062,1.31))]; way=smooth_line(curve(way,18),14); q,g=tube(way,.0046,10); P.add('cords',q,g,'cfc6d2',.8)
        q,g=tube([way[-1]+[0,.006,0],way[-1]+[0,.004,0],way[-1]+[0,-.030,.001],way[-1]+[0,-.032,.001]],[.0048,.0058,.0054,.003],10); P.add('cords',q,g,'e9e6ea',.5)
        th=np.linspace(0,2*np.pi,15); q,g=tube([top+[np.cos(a)*.0088,np.sin(a)*.0088,.003] for a in th],.0026,8); P.add('rings',q,g,'b9bcc2',.35); HANGS[f'Phys_Drawstring_{"L" if m>0 else "R"}']=(['cords'],m,top,(way[0]+way[-1])/2,way[-1]-[0,.03,0])
def trousers(P):
    Y=[.120,.20,.30,.40,.50,.60,.70,.80,.93]; at=lambda y,k: np.interp(y,Y,k)
    def field(q):
        x=np.abs(q[:,0]); y,z=q[:,1],q[:,2]; cx,hw=at(y,[.150,.150,.145,.139,.134,.126,.117,.105,.098]),at(y,[.060,.069,.073,.071,.070,.078,.086,.092,.092]); cz,hd=at(y,[-.046,-.047,-.044,-.030,.004,.022,.030,.026,.020]),at(y,[.070,.076,.077,.076,.080,.090,.099,.108,.116])
        leg=np.maximum(oval(x-cx,z-cz,hw,hd,2.25),y-.90); w=np.interp(y,[.77,.84,.95],[.200,.198,.186]); seat=np.maximum(oval(x,z-.018,w,np.interp(y,[.77,.86,.95],[.118,.128,.124]),2.5),.800-y)
        cheek=(np.sqrt(((x-.080)/.085)**2+((y-.845)/.085)**2+((z+.055)/.070)**2)-1)*.070; return np.maximum(np.maximum(melt(melt(leg,seat,.040),cheek,.025),y-.935),.122-y)
    def folds(q):
        x=np.abs(q[:,0]); y=q[:,1]; w=noise(q*[1,1.6,1],7,21)*4; a=np.arctan2(q[:,2]+.01,x-.14); back=step(-q[:,2],-.03,.04); patchy=.3+1.1*noise(q*[1,.7,1],9,29)
        return patchy*(.0075*near(y,.225,.045)*crease(y*120+w*2.6+np.sin(a*2)*2.4)+.0075*near(y,.50,.055)*crease(y*92+w*2.+x*18)*(.4+.6*back)+.005*near(np.hypot(x,y-.80),.10,.06)*crease(np.arctan2(y-.80,x)*7+w*1.5)+.003*near(y,.66,.08)*crease(y*46+w*1.5+x*16))+.005*(noise(q,8,28)-.5)-.004*near(x,0,.003)*(y>.80)
    t,f=solid(field,(-.30,.10,-.17),(.30,.95,.19)); t=smooth(t,f,4); t,f=through(t,f,sub=1); t=smooth(t+normals(t,f)*folds(t)[:,None],f,2)
    def paint(q):
        x,y,z=np.abs(q[:,0]),q[:,1],q[:,2]; k=cloth(q,DENIM,22,.42); k=mix(k,np.tile(rgb('66727f'),(len(q),1)),.30*step(z,.03,.10)*near(y,.62,.13)*noise(q,13,24)+.18*near(y,.48,.06)*step(z,.02,.07))
        side=near(x-at(y,[.215,.222,.216,.206,.204,.205,.204,.200,.192])+.012,0,.0020)*(np.abs(z-at(y,[-.046,-.047,-.044,-.030,.004,.022,.030,.026,.020]))<.03)*(y<.80); front_=near(np.abs(np.hypot(x-.185,y-.93)-.085),0,.002)*(z>.03)
        box=np.maximum(np.abs(x-.082)-.048+.10*np.maximum(.835-y,0),np.abs(y-.845)-.050); behind=(near(box,0,.002)+.5*near(box,-.008,.0012))*(z<-.02); fly=(near(x,0,.0018)+.5*near(np.where(q[:,0]>0,x-.026,1),0,.0015))*(z>.04)*(y>.815); loops=near(x,.10,.007)*(y>.885)*.25
        return k*(1-np.clip(.45*side+.5*front_+.5*behind+.5*fly+loops,0,.6))[:,None]
    P.add('trousers',t,f,paint(t),.88,paint=paint)
    S=56; th=np.linspace(0,2*np.pi,S,endpoint=False)
    for m in (1,-1): # the turned-up hems
        rows=[(.160,-.006),(.127,-.003),(.122,.003),(.124,.009),(.140,.0115),(.165,.0120),(.180,.0105),(.186,.006),(.183,-.002),(.172,-.008)]; vv=[]
        for y,o in rows: c,s=np.cos(th),np.sin(th); vv.append(np.column_stack([m*(.150)+np.sign(c)*np.abs(c)**.9*(.0655+o),y+.0035*np.sin(th*2+m)+.002*np.sin(th*5),-.046+np.sign(s)*np.abs(s)**.9*(.075+o)]))
        q=np.concatenate(vv); n=len(rows); g=[[i*S+j,i*S+(j+1)%S,((i+1)%n)*S+(j+1)%S,((i+1)%n)*S+j] for i in range(n) for j in range(S)]; c=np.tile(np.column_stack([m*.150+.068*np.cos(th),np.full(S,.155),-.046+.078*np.sin(th)]),(n,1)); a=tri(g); g=g if (np.cross(q[a[:,1]]-q[a[:,0]],q[a[:,2]]-q[a[:,0]])*(q[a].mean(1)-c[a].mean(1))).sum()>0 else [r[::-1] for r in g]
        q,g=through(q,g,sub=1); q=q+normals(q,g)*(.004*(noise(q,22,71)-.5))[:,None]; k=cloth(q,HEM,72,.35)*(1-.4*near(q[:,1],.176,.0016)-.3*near(q[:,1],.131,.0014))[:,None]; P.add('turn-ups',q,g,k,.88)
def shoes(P):
    S=48; th=np.linspace(0,2*np.pi,S,endpoint=False)
    for m in (1,-1):
        fx=m*.150
        def slices(rows,grow=0.):
            vv=[]
            for y,a,b_,w,p in rows:
                c_,r=(a+b_)/2,(b_-a)/2+grow; ct,st=np.cos(th),np.sin(th); X=np.sign(ct)*np.abs(ct)**(2/p)*(w+grow); Zz=np.sign(st)*np.abs(st)**(2/p)*r; waist=1-.10*near(Zz/r,-.15,.3)*(y<.08)+.08*step(Zz/r,.1,.6)*(y<.08); turn=.28*(Zz+c_)*m; vv.append(np.column_stack([X*waist+fx+turn,np.full(S,y)+.008*step(Zz/r,.75,1)*(y<.05),Zz+c_]))
            g=[[i*S+j,i*S+(j+1)%S,(i+1)*S+(j+1)%S,(i+1)*S+j] for i in range(len(rows)-1) for j in range(S)]+[list(range(S))[::-1],[(len(rows)-1)*S+j for j in range(S)]]; q=np.concatenate(vv); return q,outward(q-[fx,.05,.03],g)
        rows=[(.028,-.113,.196,.058,2.5),(.045,-.115,.197,.060,2.5),(.062,-.113,.186,.058,2.4),(.078,-.110,.158,.055,2.3),(.094,-.106,.120,.052,2.2),(.112,-.103,.076,.050,2.1),(.130,-.102,.046,.050,2.1),(.140,-.100,.036,.049,2.1),(.138,-.088,.024,.040,2.1)]
        q,g=slices(rows); q,g=through(q,g,sub=2); q=q+normals(q,g)*(.0028*near(q[:,2],.085,.03)*np.sin(q[:,2]*190+q[:,1]*60)+.003*(noise(q,16,81)-.5))[:,None]
        def paint(p,fx=fx,m=m): # purple canvas with a white rubber toe
            z,y=p[:,2],p[:,1]; edge=z-(.136+.05*np.maximum(y-.04,0)+.9*(p[:,0]-fx-.28*z*m)**2*9); k=cloth(p,SHOE,82,.35); k=k*(1-.5*near(z+.055+.25*y,0,.0018)-.45*near(y-(.100-.25*np.maximum(z-.02,0)),0,.0018)*(z<.05))[:,None]; return mix(k,np.tile(rgb('d8d5cf'),(len(p),1))*(.86+.2*noise(p,14,83))[:,None],step(edge,-.0012,.0012))*(1-.5*near(edge,0,.0016))[:,None]
        P.add('shoes',q,g,paint(q),.8,paint=paint)
        q,g=slices([(.000,-.117,.196,.060,2.6),(.004,-.121,.202,.0635,2.6),(.032,-.121,.203,.0645,2.6),(.039,-.118,.200,.062,2.6)]); q,g=through(q,g,sub=1); k=np.tile(rgb('d4d0c8'),(len(q),1))*(.80+.28*noise(q,16,84))[:,None]; k=mix(k,np.tile(rgb('6f6878'),(len(q),1)),.8*near(q[:,1]-.008*step(q[:,2],.14,.2),.0235,.0016)); k=k*(1-.45*(q[:,1]<.003))[:,None]; P.add('soles',q,g,k,.7)
        zz=lambda y: np.interp(y,[.062,.078,.094,.112,.130,.140],[.186,.158,.120,.076,.046,.036]); cx=lambda y: fx+.28*zz(y)*m
        q,g=tube(curve([[cx(y),y+.005,zz(y)-.004] for y in (.086,.100,.118,.140)]+[[cx(.15),.158,.034]],12),[.018,.022,.024,.025,.026,.026,.026,.026,.026,.026,.025,.020],14,.34,up=(0,.6,1)); P.add('tongue',q,g,SHOE,.8)
        ys=np.linspace(.090,.136,6)
        for i,y in enumerate(ys):
            for a,c in (((-1,1),(1,-1)) if i<5 else ()):
                y2=ys[i+1]; w=.024; way=[[cx(y)+a*w,y+.002,zz(y)-.004],[cx((y+y2)/2),(y+y2)/2+.011,zz((y+y2)/2)+.007],[cx(y2)+c*w,y2+.002,zz(y2)-.004]]; q,g=tube(curve(way,7),.0036,6); P.add('laces',q,g,'dcd8d4',.8)
# ---- head
DARK,BROWN,LIGHT=('120b08','281a13','4c3527') if IN_GAME else ('170e0a','35231a','6b4a35')
STRANDS={'hair':(DARK,BROWN,LIGHT),'brows':('120b08','1e1410','30211a')}
def lock(P,path,r,rng,flat=.62,up=(0,0,1),n=20,sides=16,light=7):
    """One curl: fat in the middle, pointed at the tip, with a few grooves."""
    p=curve(path,n); s=np.linspace(0,1,n); rad=r*np.clip(1-s**3.,.05,1)*(.55+.45*np.minimum(s*3.5,1)); q,g=tube(p,rad,sides,flat,up=up); turn=np.tile(np.linspace(0,2*np.pi,sides,endpoint=False),n); q=np.repeat(p,sides,0)+(q-np.repeat(p,sides,0))*(1+.06*np.cos(turn*4+.6))[:,None]; t=np.repeat(s,sides); al=lambda h: np.tile(rgb(h),(len(q),1))
    k=mix(mix(al(DARK),al(BROWN),step(t,0,.45)),al(LIGHT),.65*step(t,.30,.75)*step(np.cos(turn*4+.6),-.4,.9))*rng.uniform(.85,1.15); u=np.linspace(0,1,light); P.add('hair',q,g,k,.55,light=strip(curve(path,light),r*1.03*np.clip(1-u**3.,.07,1)*(.6+.4*np.minimum(u*3,1)),5,flat*1.1,up))
BAND=-.003  # how far forward the headband sits
def hair(P,v,b,body,E,ears,rng):
    ey=E[1]; hd=[a for a in body if b[a][:,1].mean()>ey-.12 and abs(b[a][:,0].mean())<.13]; hv,hf,_=tidy(v,hd); hn=normals(hv,hf); tree=cKDTree(hv); top=hv[:,1].max()
    def line(q): # height of the hairline round the head
        z=q[:,2]; a=np.abs(np.arctan2(q[:,0],-q[:,2]-.02)); front=np.where(z>.075,ey+.064,np.interp(z,[-.13,-.06,-.03,.0,.022,.036,.046,.060,.075],[ey-.05,ey-.050,ey-.030,ey-.012,ey-.012,ey+.002,ey+.030,ey+.052,ey+.064])); nape=np.interp(a,[0,.5,.85,1.1,1.3],[ey-.084,ey-.084,ey-.082,ey-.074,ey-.040]); back=step(-z,.035,.055); return front*(1-back)+nape*back
    scalp=lambda q: q[:,1]-line(q)-.0025*np.abs(np.sin(q[:,0]*260+2*noise(q,30,75)))*step(-q[:,2],.02,.05)
    crown=lambda q: q[:,1]-np.interp(q[:,2],[-.12,-.05,.02,.07,.11],[ey+.040,ey+.062,ey+.066,ey+.064,ey+.064])  # above it the long curls grow
    lift=lambda q: step(q[:,1],ey+.080,ey+.125)*(.019*step(q[:,2],.005,.035)+.007*step(-q[:,2],.03,.06))  # the hair stands higher than the headband in front
    strand=lambda q: streaks(np.arctan2(q[:,0],-q[:,2]-.02)*26+.35*q[:,2]*100,q[:,1]*.8,71)
    t,f=shell(v,hd,scalp,off=.0025,loose=3,thick=.003,sub=3,folds=lambda q: -.0022*(1-step(scalp(q),0,.03))+.0005*strand(q)+.024*step(crown(q),-.004,.020)+lift(q))
    def paint(q): g=strand(q); al=lambda h: np.tile(rgb(h),(len(q),1)); k=mix(al(DARK),al(BROWN),.35+.4*step(g,-.8,.9)); return mix(al(SKIN)*.50,k,step(scalp(q),.000,np.where(q[:,2]>.05,.006,.022)))
    P.add('hair',t,f,paint(t),.75,paint=paint)
    def on(p): i=tree.query(p)[1]; return hv[i],hn[i]
    def twist(a,n,flow,l,r,h,hook): # a curl that rises, runs along `flow`, and bends round at its end
        flow=flow-n*(flow@n); flow/=np.linalg.norm(flow); side=np.cross(n,flow)*hook; lock(P,[a+n*.006,a+n*h+flow*l*.16-side*l*.10,a+n*h*1.18+flow*l*.48-side*l*.13,a+n*h*1.05+flow*l*.84+side*l*.04,a+n*(h*.95+.002)+flow*l*1.02+side*l*.34,a+n*(h+.005)+flow*l*.84+side*l*.62],r,rng,up=n)
    for ring,(high,many,l,r,h) in enumerate(((.074,18,.036,.0130,.020),(.090,18,.042,.0150,.026),(.105,16,.044,.0160,.030),(.118,13,.046,.0165,.033),(.130,10,.046,.0165,.034),(.140,5,.042,.0165,.035))):
        for i in range(many):
            a=(i+.5*(ring%2)+rng.uniform(-.25,.25))/many*2*np.pi; d=np.array([np.sin(a),0,np.cos(a)]); ok=hv[:,1]>ey+.05; c=np.array([0,0,-.005]); q=hv-c; cost=np.where(ok,np.abs(hv[:,1]-ey-min(high,top-ey-.002))*2-(q@d)/np.maximum(np.linalg.norm(q[:,[0,2]],axis=1),.02)*.06,9); k=np.argmin(cost); n=hn[k]; flow=d*[1,0,1]+[0,-.35,.35]+rng.uniform(-.45,.45,3); gap=hv[k][2]-BAND; side_=abs(hv[k][0])>.035
            if side_ and abs(gap)<.020: continue  # the headband lies here
            if side_ and abs(gap)<.055: flow=flow*[1,1,.4]+[0,0,np.sign(gap)*.9]
            twist(hv[k],n,flow,l*rng.uniform(.85,1.2),r*rng.uniform(.85,1.12),h*rng.uniform(.8,1.2)+lift(hv[k:k+1])[0],rng.choice([-1,1]))
    for x,drop,l,m in ((-.062,.020,.040,-1),(-.040,.030,.046,1),(-.016,.022,.044,-1),(.006,.036,.050,1),(.028,.030,.046,-1),(.050,.026,.044,1),(.068,.014,.040,1)): # over the forehead
        k=np.argmin(np.hypot(hv[:,0]-x,hv[:,1]-ey-.082)+(hv[:,2]<.03)); a,n=hv[k],hn[k]; lock(P,[a+n*.002,a+n*.022+[0,.004,0],a+n*.030+[m*.004,-drop*.5,0],a+n*.021+[m*.010,-drop-.006,0],a+n*.019+[m*.021,-drop-.004,0],a+n*.024+[m*.024,-drop+.009,0]],.0115,rng,up=n)
    for a_,up_,lean in ((.25,.118,1),(-.35,.120,-1),(.75,.108,1),(-.85,.106,-1),(-.05,.128,1),(2.2,.112,1),(-2.3,.112,-1),(2.9,.120,-1),(1.25,.100,1),(-1.3,.098,-1)): # larger hooks that break the outline
        d=np.array([np.sin(a_),0,np.cos(a_)]); k=np.argmin(np.linalg.norm(hv-np.array([0,ey+up_,.0])-d*.085,axis=1)); a=hv[k]+[0,lift(hv[k:k+1])[0],0]; o=d*.45+[0,1,0]; o/=np.linalg.norm(o); side=np.cross([0,1.,0],d)*lean*.8+d*.6; side/=np.linalg.norm(side)
        lock(P,[a+o*.010-side*.020,a+o*.032-side*.012,a+o*.047+side*.002,a+o*.050+side*.018,a+o*.042+side*.028],.0165,rng,up=np.cross(side,o))
    # brows
    ahead=np.flatnonzero((hv[:,2]>.03)&(hn[:,2]>.05)); flat_=cKDTree(hv[ahead][:,:2])
    def facing(x,y): d,i=flat_.query([x,y],k=5); w=1/(d+1e-4)**2; w/=w.sum(); i=ahead[i]; n=(hn[i]*w[:,None]).sum(0); return np.array([x,y,(hv[i][:,2]*w).sum()]),n/np.linalg.norm(n)
    for s in (1,-1):
        shape_=lambda u: (.0145+.0560*u,ey+.0270+np.interp(u,[0,.3,.6,.85,1],[.0005,.0025,.0020,-.0025,-.0075])); wide=lambda u: np.interp(u,[0,.06,.35,.7,.9,1],[.0062,.0080,.0078,.0066,.0044,.0010]); us=np.linspace(0,1,40); way=[facing(s*shape_(u)[0],shape_(u)[1]) for u in us]; cs=smooth_line(np.array([c for _,c in way]),12); mid=smooth_line(np.array([a for a,_ in way]),6)+cs*.0024
        q,g=tube(mid,wide(us),28,.38,up=cs); turn=np.tile(np.linspace(0,2*np.pi,28,endpoint=False),40); st=streaks(np.repeat(us,28)*26-np.cos(turn)*2.2*s,np.cos(turn)*.02,90); q=q+normals(q,g)*(.0006*st)[:,None]; al=lambda h: np.tile(rgb(h),(len(q),1)); us=np.linspace(0,1,7); way=[facing(s*shape_(u)[0],shape_(u)[1]) for u in us]
        P.add('brows',q,g,mix(al('140c09'),al('2c1d16'),step(st,-.8,.9)),.7,light=strip(np.array([a+c*.0026 for a,c in way]),np.maximum(wide(us),.0012),7,.40,np.array([c for _,c in way])))
def phones(P,v,E,ears):
    left=v[:NB][(ears[:NB]>.3)&(v[:NB,0]>0)]; c=left.mean(0); c=np.array([0,E[1]-.014,c[2]+.004]); print('ear',left.mean(0).round(3),left[:,0].max().round(3)); white,grey='dedcd8','a9a9ab'
    for m in (1,-1):
        place=lambda q: (q@about((0,0,1),-5*m).T)+c+[m*.083,0,0]
        q,g=lathe([(m*x,r) for x,r in ((-.006,.034),(-.007,.046),(.000,.0525),(.012,.0545),(.020,.052),(.021,.040))],[0,0,0]); q,g=through(q,g,sub=1); a=np.arctan2(q[:,1],q[:,2]); q=q*[1,1.04,.98]; P.add('pads',place(q),g,np.tile(rgb('2c2b30'),(len(q),1))*(1-.25*near(np.sin(a*9),1,.12))[:,None],.7)
        q,g=lathe([(m*x,r) for x,r in ((.016,.040),(.0165,.049),(.019,.0515),(.032,.0495),(.034,.046),(.036,.0455),(.044,.0425),(.048,.0385),(.0482,.0355),(.0462,.0335),(.0468,.031),(.0472,.020),(.0474,.008))],[0,0,0],48); q,g=through(q,g,sub=2); r=np.hypot(q[:,1],q[:,2]); k=np.tile(rgb(white),(len(q),1)); k=mix(k,np.tile(rgb('c3c3c6'),(len(q),1)),(r<.033)*(q[:,0]*m>.04)); k=k*(1-.45*near(r,.0345,.0012)*(q[:,0]*m>.04)-.4*near(q[:,0]*m,.0345,.0011))[:,None]; P.add('phones',place(q*[1,1.04,.98]),g,k,.38)
    arch=np.array([(.1165,E[1]+.030),(.1185,E[1]+.060),(.1150,E[1]+.095),(.0960,E[1]+.137),(.0620,E[1]+.166),(.0,E[1]+.180)]); arch=np.concatenate([arch,arch[-2::-1]*[-1,1]]); way=curve(np.column_stack([arch,np.full(len(arch),c[2])]),81); d=np.gradient(way,axis=0); out=np.column_stack([-d[:,1],d[:,0],d[:,2]*0]); out/=np.linalg.norm(out,axis=1,keepdims=True); out*=np.sign((out*(way-[0,E[1]+.03,c[2]])).sum(1))[:,None]
    low=way[:,1]<E[1]+.088
    for side in (1,-1): i=np.flatnonzero(low&(way[:,0]*side>0)); i=i if side>0 else i[::-1]; q,g=slab(way[i],.0125,.0045,out[i]); P.add('phones',q,g,white,.38); j=i[-5:]; q,g=slab(way[j],.0100,.0064,out[j]); P.add('phones',q,g,grey,.3)
    i=np.flatnonzero(way[:,1]>E[1]+.082); w=np.full(len(i),.0185); w[[0,-1]]=.0165; q,g=slab(way[i],w,.0070,out[i]); k=np.tile(rgb(white),(len(q),1)); s=np.repeat(np.minimum(np.arange(len(i)),len(i)-1-np.arange(len(i))),20); k=k*(1-.35*(s==7))[:,None]; P.add('phones',q,g,k,.4)
    q,g=slab(way[i[8:-8]]-out[i[8:-8]]*.007,.0155,.005,out[i[8:-8]]); P.add('pads',q,g,'34333a',.8)
def brow(v): return v[JOINT['l-eye']].mean(0)+[.005,.024,.04]
def jaw(v): return np.array([0,v[JOINT['l-eye']].mean(0)[1]-.045,.020])
def faces(v): return {k: np.where(W_HEAD[:,None]>.5,body_(k)[0]-v,0.) for k in ('calm','shout')}
BUDGET={"skin": 3500, "teeth": 90, "lower teeth": 60, "mouth": 24, "shirt": 110, "hoodie": 3100, "trousers": 1900, "turn-ups": 420, "shoes": 900, "soles": 360, "tongue": 90, "laces": 480, "hair": 700, "brows": 160}
DYE=(["hoodie","hood","hood back"],["trousers","turn-ups"])
REGION={"shirt": "trunk", "turn-ups": "foot", "shoes": "foot"}
HANGS={"Phys_Hood": (["hood back"],0,(0,1.545,-.130),(0,1.47,-.175),(0,1.385,-.165))}
CARRIED={"head": ({"phones": 1300, "pads": 400},{}), "chest": ({"hood": 1150, "hood back": 700, "cords": 260, "rings": 120},HANGS)}
COLLIDE={"Col_Chest": ("Spine","UpperChest",.08), "Col_Neck": ("UpperChest","Head",.03)}
SHEET_POSE=(11,3.2)
VIEWS={'body':([(a,(0,.93,0),2.0) for a in (0,35,90,180)],(500,640)),'face':([(a,(0,1.68,.01),.46) for a in (0,38,90,180)],(600,600)),'hands':([(a,(x,1.05,0),.5) for a,x in ((0,.40),(90,.40),(180,.40),(-90,.4))],(450,450)),'legs':([(a,(0,.45,0),.98) for a in (0,90,180)],(560,620))}
if __name__=='__main__': check('mark',int(sys.argv[1]) if len(sys.argv)>1 else 48)
