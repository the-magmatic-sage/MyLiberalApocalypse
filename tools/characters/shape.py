"""Shapes the shared base into one hero and lays it on the game's skeleton."""
import json, sys
import numpy as np
from base import *
sys.path.insert(0,os.path.join(os.path.dirname(os.path.abspath(__file__)),'../sculpt'))
import anatomy
V0,VT,F,FT,G,N=load()
NB=13380
W_=json.load(open(f'{HERE}/src/default_weights.mhw'))['weights']
def centre(v,j): 
    i=sorted({k for q,a in zip(F,G) if a==j for k in q}); return i
JOINT={n[6:]:centre(V0,i) for i,n in enumerate(N) if n.startswith('joint-')}
def part(*names): return [F[i] for i in range(len(F)) if N[G[i]] in names]
def part_uv(*names): return [FT[i] for i in range(len(F)) if N[G[i]] in names]

def game_bone(n):
    s='Left' if n.endswith('.L') else 'Right'; b=n.split('.')[0]
    if b in('root','pelvis','spine05'): return 'Hips'
    if b=='spine04': return 'Spine'
    if b in('spine03','spine02'): return 'Chest'
    if b in('spine01','breast'): return 'UpperChest'
    if b.startswith('neck'): return 'Neck'
    if b in('jaw','special04','oris05','oris07') or b.startswith('tongue'): return 'Jaw' if b!='oris07' else 'Jaw'
    if b in('clavicle','shoulder01'): return s+'Shoulder'
    if b.startswith('upperarm'): return s+'UpperArm'
    if b=='lowerarm01': return s+'LowerArm'
    if b=='lowerarm02': return s+'LowerArmTwist'
    if b.startswith(('wrist','metacarpal','finger')): return s+'Hand'
    if b.startswith('upperleg'): return s+'UpperLeg'
    if b.startswith('lowerleg'): return s+'LowerLeg'
    if b=='foot': return s+'Foot'
    if b.startswith('toe'): return s+'Toes'
    return 'Head'
def rot(a,b):
    a=a/np.linalg.norm(a); b=b/np.linalg.norm(b); c=np.cross(a,b); d=a@b; K=np.array([[0,-c[2],c[1]],[c[2],0,-c[0]],[-c[1],c[0],0]]); return np.eye(3)+K+K@K/(1+d)
def about(axis,deg):
    a=np.array(axis,float); a/=np.linalg.norm(a); t=np.radians(deg); K=np.array([[0,-a[2],a[1]],[a[2],0,-a[0]],[-a[1],a[0],0]]); return np.eye(3)+np.sin(t)*K+(1-np.cos(t))*K@K

def weights():
    """Weights for every vertex, with the helper parts taking those of the nearest body vertex."""
    names=sorted({game_bone(k) for k in W_}); W=np.zeros((len(V0),len(names)))
    for k,l in W_.items():
        for i,w in l: W[int(i),names.index(game_bone(k))]+=w
    from scipy.spatial import cKDTree
    bare=W.sum(1)<1e-6; has=~bare&(np.arange(len(V0))<NB); W[bare]=W[has][cKDTree(V0[has]).query(V0[bare])[1]]
    return names,W/W.sum(1,keepdims=True)

def curl(v,degrees,thumb):
    degrees=[-a for a in degrees]; thumb=[-a for a in thumb]
    """Bends the fingers. degrees: for the three joints of each finger."""
    from scipy.spatial import cKDTree
    out=v.copy()
    for s,m in (('l',1),('r',-1)):
        S='.L' if s=='l' else '.R'; J=lambda a: v[JOINT[f'{s}-{a}']].mean(0)
        across=J('finger-2-1')-J('finger-5-1'); across/=np.linalg.norm(across)
        M={}
        for fi in range(1,6):
            T=np.eye(4)
            for k in range(1,4):
                at=J(f'finger-{fi}-{k}'); d=J(f'finger-{fi}-{k+1}')-at
                ax=across if fi>1 else np.cross(d/np.linalg.norm(d),across); 
                R=np.eye(4); q=about(ax,(degrees[k-1] if fi>1 else thumb[k-1])*m); R[:3,:3]=q; R[:3,3]=at-q@at; T=T@R; M[f'finger{fi}-{k}{S}']=T.copy()
        tot=np.zeros(len(v)); add=np.zeros_like(v)
        for n,T in M.items():
            for i,w in W_[n]: i=int(i); tot[i]+=w; add[i]+=w*(T[:3,:3]@v[i]+T[:3,3])
        out+=add-tot[:,None]*v
    return out

def bones(hero):
    """Where the joints of a hero sit: those of the first sculpts, with what the reference sheet asks for."""
    j=anatomy.joints(hero)
    if hero=='chad':
        for s,m in (('Left',1),('Right',-1)):
            a=np.array([m*.240,1.490,-.018]); b=a+np.array([m*.215,-.25,-.016])*.98; c=b+np.array([m*.20,-.245,.055])*.98
            new={'Shoulder':(m*.075,1.515,-.015),'UpperArm':a,'LowerArm':b,'Hand':c,'LowerArmTwist':(b+c)/2,'UpperLeg':(m*.112,.965,.0),'LowerLeg':(m*.150,.535,.012),'Foot':(m*.168,.10,-.022),'Toes':(m*.186,.04,.11)}
            for k,q in new.items(): j[s+k]=(j[s+k][0],np.array(q,float))
        j['Weapon']=(j['Weapon'][0],j['Weapon'][1]-[0,.035,.045])
    return j
def lobes(t,a,items,base,k=.0022):
    """Muscles round a limb: the highest of several rounded humps, so that a crease stays between them.
    items: (middle along, reach along, middle round in degrees, reach round, height)."""
    hs=[np.zeros_like(t)]
    for t0,tw,a0,aw,h in items:
        d=np.abs((a-a0+180)%360-180)/aw; e=np.abs(t-t0)/tw; hs.append(h*np.sqrt(np.clip(1-np.minimum(d,1)**2.2,0,1))*np.clip(1-np.minimum(e,1)**2,0,1)**.8)
    hs=np.stack(hs); m=hs.max(0); return base+m+k*np.log(np.exp((hs-m)/k).sum(0))-k*np.log(len(hs))*.5
def arms(p,share,B,UP,FORE,up,fore,elbow=(.013,.021,.007)):
    """Gives the arms their muscles. share: how much each point belongs to an arm. UP, FORE: humps. up, fore: radius along the bone.
    Round an arm 0 is the front, 90 the outside, 180 the back and -90 the side of the body."""
    o=p.copy()
    for s,m in (('Left',1),('Right',-1)):
        A,E,H=(np.asarray(B[s+k],float) for k in ('UpperArm','LowerArm','Hand')); on=share*(p[:,0]*m>0)
        def turned(a,b,humps,radii):
            d=b-a; L=np.linalg.norm(d); d=d/L; q=p-a; t=q@d/L; r=q-np.outer(t*L,d); R=np.linalg.norm(r,axis=1)+1e-9; f=np.array([0,0,1.])-d*d[2]; f/=np.linalg.norm(f); out=np.cross(f,d)*1.; out*=np.sign(out[0]*m); ang=np.degrees(np.arctan2(r@out,r@f))
            return t,a+np.outer(t*L,d)+r/R[:,None]*lobes(t,ang,humps,np.interp(t,*radii))[:,None],ang
        t,u,a1=turned(A,E,UP,up); s_,w,a2=turned(E,H,FORE,fore); n1,n2=(E-A)/np.linalg.norm(E-A),(H-E)/np.linalg.norm(H-E); n=n1+n2; n/=np.linalg.norm(n); k=1/(1+np.exp(-((p-E)@n)/.010))
        q=u*(1-k[:,None])+w*k[:,None]; inner=np.clip(-np.sin(np.radians(a1)),0,1); start=.12+.22*inner
        g=on*np.clip((t-start)/.30,0,1)*np.clip((1.06-s_)/.10,0,1); g=g*g*(3-2*g); q=o*(1-g[:,None])+q*g[:,None]
        back=-np.array([0,0,1.])+n*n[2]; back/=np.linalg.norm(back); tip=E+back*(np.interp(1,*up)+.004); d=np.linalg.norm(p-tip,axis=1); q+=np.outer(g*elbow[0]*np.exp(-(d/elbow[1])**2),back)
        fold=np.exp(-(((p-E)@n)/.007)**2)*np.clip((p-E)@-back/.05,0,1); q+=np.outer(g*elbow[2]*fold,back); o=q
    return o
def solid(field,lo,hi,step_=.006):
    """Turns a distance field into a surface."""
    from skimage.measure import marching_cubes
    ax=[np.arange(a,b+step_,step_) for a,b in zip(lo,hi)]; P=np.stack(np.meshgrid(*ax,indexing='ij'),-1); d=field(P.reshape(-1,3)).reshape(P.shape[:3]); v,f,_,_=marching_cubes(d,0,spacing=(step_,)*3); v=v+np.array(lo)
    c=np.cross(v[f[:,1]]-v[f[:,0]],v[f[:,2]]-v[f[:,0]]); w=(v[f].mean(1)-v.mean(0)); f=f if (c*w).sum()>0 else f[:,::-1]; return v,[list(map(int,a)) for a in f]
def melt(a,b,k): h=np.clip(.5+.5*(b-a)/k,0,1); return b*(1-h)+a*h-k*h*(1-h)
def fit(v,hero,width=(1,1,1,1),depth=(1,1,1,1),limb=(1,1,1,1),hand=1.,foot=1.,head=(1,1,1),neck=1.,lift=0.,drop=0.):
    """Moves the mesh to the hero's joints. width, depth: hips, waist, chest, shoulders. limb: how thick the upper arm, forearm, thigh and shin get."""
    B={k:p for k,(_,p) in bones(hero).items()}; J=lambda n: v[JOINT[n]].mean(0); M={}
    def put(name,a,b,A,Bb,thick):
        d,D=b-a,Bb-A; l,L=np.linalg.norm(d),np.linalg.norm(D); u=d/l; S=thick*np.eye(3)+(L/l-thick)*np.outer(u,u); R=rot(d,D)@S; M[name]=(R,A-R@a)
    for s,S in(('l','Left'),('r','Right')):
        put(S+'Shoulder',J(s+'-clavicle'),J(s+'-shoulder'),B[S+'Shoulder'],B[S+'UpperArm']-[0,drop,0],1.)
        put(S+'UpperArm',J(s+'-shoulder'),J(s+'-elbow'),B[S+'UpperArm']-[0,drop,0],B[S+'LowerArm'],limb[0])
        put(S+'LowerArm',J(s+'-elbow'),J(s+'-hand'),B[S+'LowerArm'],B[S+'Hand'],limb[1]); M[S+'LowerArmTwist']=M[S+'LowerArm']
        R=rot(J(s+'-hand')-J(s+'-elbow'),B[S+'Hand']-B[S+'LowerArm'])*hand; M[S+'Hand']=(R,B[S+'Hand']-R@J(s+'-hand'))
        put(S+'UpperLeg',J(s+'-upper-leg'),J(s+'-knee'),B[S+'UpperLeg'],B[S+'LowerLeg'],limb[2])
        put(S+'LowerLeg',J(s+'-knee'),J(s+'-ankle'),B[S+'LowerLeg'],B[S+'Foot'],limb[3])
        R=about((0,1,0),0)*foot; t=B[S+'Foot']-R@J(s+'-ankle'); M[S+'Foot']=M[S+'Toes']=(R,t)
    hips=(J('l-upper-leg')+J('r-upper-leg'))/2; ys=[hips[1],J('spine-3')[1],J('spine-2')[1],(J('l-shoulder')[1]+J('r-shoulder')[1])/2,J('neck')[1],J('head')[1]]
    Ys=[B['LeftUpperLeg'][1],B['Spine'][1]+.03,B['Chest'][1]+.03,B['LeftUpperArm'][1],B['Neck'][1],B['Head'][1]]
    def col(name,i,j,w,d,zfrom,zto):
        k=(Ys[j]-Ys[i])/(ys[j]-ys[i]); R=np.diag([w,k,d]); M[name]=(R,np.array([0,Ys[i]-k*ys[i],zto-d*zfrom]))
    z=J('spine-2')[2]
    for name,i,j,q in(('Hips',0,1,0),('Spine',1,2,1),('Chest',2,3,2),('UpperChest',2,3,3)): col(name,i,j,width[q],depth[q],z,-.058)
    col('Neck',4,5,neck,neck,J('neck')[2],B['Neck'][2]); R=np.diag(head).astype(float); t=B['Head']-R@J('head')+np.array([0,lift,-.012]); M['Head']=M['Jaw']=(R,t)
    names,W=weights(); out=np.zeros_like(v)
    for i,n in enumerate(names):
        R,t=M[n]; out+=W[:,i:i+1]*(v@R.T+t)
    return out,names,W,B
def chad(face='grin'):
    v=V0.copy(); t=lambda a,k=1.: target(v,a,k); b=lambda a,k=1.: (target(v,a.replace('@','l'),k),target(v,a.replace('@','r'),k))
    t('macrodetails/caucasian-male-young'); t('macrodetails/universal-male-young-maxmuscle-averageweight')
    t('torso/torso-vshape-incr',.8); t('torso/torso-muscle-pectoral-incr',.3); t('torso/torso-muscle-dorsi-incr',.6)
    b('armslegs/@-upperarm-muscle-incr',1.); b('armslegs/@-upperarm-shoulder-muscle-incr',.9); b('armslegs/@-lowerarm-muscle-incr',1.); b('armslegs/@-upperleg-muscle-incr',.5)
    t('head/head-square',.35); t('head/head-rectangular',.25); t('chin/chin-width-incr',.9); t('chin/chin-prominent-incr',.1); t('chin/chin-bones-incr',.9); t('chin/chin-height-incr',.25); t('chin/chin-cleft-incr',.4)
    b('cheek/@-cheek-bones-incr',.6); b('cheek/@-cheek-inner-decr',.3); t('neck/neck-scale-horiz-incr',.9); t('neck/neck-scale-depth-incr',.6)
    b('eyes/@-eye-scale-incr',.9); t('eyebrows/eyebrows-trans-forward',.25); b('eyes/@-eye-height2-incr',.12); b('eyes/@-eye-height1-incr',.3); b('eyes/@-eye-height3-incr',.3); t('nose/nose-scale-horiz-incr',.5); t('nose/nose-point-width-incr',.45); t('nose/nose-width3-incr',.5); t('nose/nose-width1-incr',.5); t('nose/nose-width2-incr',.5); t('nose/nose-scale-vert-incr',.35); b('eyes/@-eye-trans-in',.55); b('eyes/@-eye-push1-in',.5); t('eyebrows/eyebrows-trans-down',.6); b('ears/@-ear-scale-incr',.35); t('nose/nose-point-up',.05); t('nose/nose-volume-incr',.3); b('cheek/@-cheek-volume-incr',.4); t('nose/nose-hump-decr',.3); t('mouth/mouth-scale-horiz-incr',.35)
    e='expression/units/caucasian/'
    if face=='grin': t(e+'mouth-corner-puller',1.45); t(e+'mouth-parling',.55); t(e+'mouth-upward-retraction',.45); t(e+'mouth-part-later',.18); t('mouth/mouth-scale-horiz-incr',.45); t('mouth/mouth-lowerlip-volume-decr',.6); t('mouth/mouth-upperlip-volume-decr',.5); t('mouth/mouth-lowerlip-middle-up',.4)
    if face=='calm': t(e+'mouth-corner-puller',.35)
    if face=='shout': t(e+'mouth-corner-puller',.5); t(e+'mouth-parling',1.1); t(e+'mouth-open',.55); t(e+'mouth-upward-retraction',.8); t(e+'nose-compression',.6)
    t(e+'eyebrows-right-down',.15); t(e+'eye-left-slit',.3); t(e+'eye-right-slit',.3)
    v*=.1; v=curl(v,(18,24,18),(2,8,8))
    v,names,W,B=fit(v,'chad',width=(1.10,1.38,1.34,1.22),depth=(1.00,1.06,1.16,1.12),limb=(1.02,1.02,.96,.94),hand=1.43,foot=1.16,head=(1.27,1.24,1.24),neck=1.48,lift=.050)
    v=stand(v,names,W,chest=.014,lower_back=.012,thigh=.003,calf=.006,shoulder=.0); v[:NB]=chad_arms(v[:NB],W[:NB,[i for i,n in enumerate(names) if 'Arm' in n or 'Hand' in n]].sum(1),B); return v,names,W,B
def chad_arms(p,share,B):
    up=[(.18,.36,82,72,.036),(.63,.31,6,48,.037),(.80,.20,66,24,.018),(.50,.36,136,40,.035),(.54,.36,-146,42,.032)]
    fore=[(.14,.50,46,42,.028),(.24,.52,-58,58,.025),(.30,.50,126,36,.022)]
    return arms(p,share,B,up,fore,([0,.35,.7,1.],[.058,.053,.050,.053]),([0,.25,.6,.85,1.1],[.053,.051,.049,.049,.050]))
def stand(v,names,W,chest,lower_back,thigh,calf,shoulder):
    """The bow of a standing body seen from the side, and round shoulders. Distances in metres."""
    o=v.copy(); bell=lambda x,c,w: np.exp(-((x-c)/w)**2); y,z=v[:,1],v[:,2]; of=lambda *k: W[:,[i for i,n in enumerate(names) if any(a in n for a in k)]].sum(1)
    trunk=of('Hips','Spine','Chest'); leg=of('Leg'); front=1/(1+np.exp(-(z+.03)/.02)); back=1-front
    o[:,2]+=trunk*(chest*bell(y,1.36,.11)*front+lower_back*bell(y,1.13,.085)*back-.008*bell(y,.93,.06)*back)
    o[:,2]+=leg*(thigh*bell(y,.68,.17)*front+.002*bell(y,.52,.10)-calf*bell(y,.36,.11)*back)
    for side in (1,-1): # the muscle over the shoulder
        c=np.array([side*.262,1.445,-.045]); d=v-c; far=np.linalg.norm(d,axis=1); out=np.array([side*.9,.15,0]); o+=np.outer(shoulder*np.exp(-(far/.075)**2),out)
    return o
