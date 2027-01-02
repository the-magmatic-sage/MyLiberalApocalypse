"""Sculpts characters from signed distance shapes, then bakes a low-poly mesh with colour and normal maps."""
import multiprocessing, os
for k in ('OMP_NUM_THREADS','OPENBLAS_NUM_THREADS'): os.environ.setdefault(k,'1')
import numpy as np
V=lambda *a:np.array(a,np.float32)
def rot(e):
    x,y,z=np.radians(e); cx,sx,cy,sy,cz,sz=np.cos(x),np.sin(x),np.cos(y),np.sin(y),np.cos(z),np.sin(z)
    return (np.array([[cy,0,sy],[0,1,0],[-sy,0,cy]])@np.array([[1,0,0],[0,cx,-sx],[0,sx,cx]])@np.array([[cz,-sz,0],[sz,cz,0],[0,0,1]])).astype(np.float32)
def cone(a,b,r1,r2):
    a,b=V(*a),V(*b); ba=b-a; L=ba@ba
    def f(p):
        h=np.clip((p-a)@ba/L,0,1); return np.linalg.norm(p-a-h[:,None]*ba,axis=1)-(r1+(r2-r1)*h)
    return f
def ell(c,r,e=(0,0,0)):
    c,r=V(*c),V(*r); R=rot(e)
    def f(p):
        q=(p-c)@R; k0=np.linalg.norm(q/r,axis=1); k1=np.linalg.norm(q/(r*r),axis=1)+1e-6; return k0*(k0-1)/k1
    return f
def box(c,s,e=(0,0,0),rd=.01):
    c,h=V(*c),V(*s)/2-rd; R=rot(e)
    def f(p):
        q=np.abs((p-c)@R)-h; return np.linalg.norm(np.maximum(q,0),axis=1)+np.minimum(q.max(1),0)-rd
    return f
def tor(c,R0,r,e=(0,0,0),sq=(1,1)):
    c=V(*c); R=rot(e)
    def f(p):
        q=(p-c)@R; l=np.sqrt((q[:,0]/sq[0])**2+(q[:,2]/sq[1])**2)-R0; return np.sqrt(l*l+q[:,1]**2)-r
    return f
def cyl(a,b,r,rd=.005):
    a,b=V(*a),V(*b); ax=b-a; L=np.linalg.norm(ax); ax=ax/L; m=(a+b)/2
    def f(p):
        q=p-m; y=q@ax; x=np.linalg.norm(q-y[:,None]*ax,axis=1); d0=x-r+rd; d1=np.abs(y)-L/2+rd
        return np.minimum(np.maximum(d0,d1),0)+np.sqrt(np.maximum(d0,0)**2+np.maximum(d1,0)**2)-rd
    return f
def noise(p,s,seed=0):
    q=p*s+seed*17.3; i=np.floor(q).astype(np.int64); f=q-i; f=f*f*(3-2*f); o=0
    for dx in(0,1):
        for dy in(0,1):
            for dz in(0,1):
                n=(i[:,0]+dx)*73856093^(i[:,1]+dy)*19349663^(i[:,2]+dz)*83492791; h=((n*2654435761)&0xffffffff)/4294967295.
                o=o+h*(f[:,0] if dx else 1-f[:,0])*(f[:,1] if dy else 1-f[:,1])*(f[:,2] if dz else 1-f[:,2])
    return o
def fbm(p,s,seed=0): return noise(p,s,seed)*.55+noise(p,s*2.1,seed+1)*.3+noise(p,s*4.3,seed+2)*.15
def smin(a,b,k):
    if k<=0: return np.minimum(a,b)
    h=np.clip(.5+.5*(b-a)/k,0,1); return b+(a-b)*h-k*h*(1-h)
class Sculpt:
    def __init__(s): s.g=[]
    def add(s,name,prims,col,k=.03,cut=(),kc=.02,disp=None,pat=None,rough=.8,glow=0.,metal=0.,soft=False):
        s.g.append(dict(name=name,prims=prims,col=np.array([int(col[i:i+2],16)/255 for i in(0,2,4)]),k=k,cut=cut,kc=kc,disp=disp,pat=pat,rough=rough,glow=glow,soft=soft))
    def fit(s,lo,hi):
        """Notes roughly where each part is, so that points far from it skip it."""
        P=np.stack(np.meshgrid(*[np.arange(lo[i],hi[i],.03,dtype=np.float32) for i in range(3)],indexing='ij'),-1).reshape(-1,3)
        for g in s.g:
            q=P[s.gd(g,P)<.05]; g['box']=(q.min(0)-.03,q.max(0)+.03) if len(q) else None
    def gd(s,g,p):
        if g.get('box') is not None:
            a,b=g['box']; o=np.linalg.norm(np.maximum(np.maximum(a-p,p-b),0),axis=1); near=o==0; d=(o+.03).astype(np.float32)
            if near.any(): d[near]=s.raw(g,p[near])
            return d
        return s.raw(g,p)
    def raw(s,g,p):
        d=g['prims'][0](p)
        for f in g['prims'][1:]: d=smin(d,f(p),g['k'])
        for c in g['cut']: d=-smin(-d,c(p),g['kc'])
        if g['disp']: d=d+g['disp'](p)
        return d
    def all(s,p): return np.stack([s.gd(g,p) for g in s.g])
    def d(s,p): return s.all(p).min(0)
    def nrm(s,p,e=.0025):
        o=[s.d(p+e*V(*k))[:,None]*V(*k) for k in((1,-1,-1),(-1,-1,1),(-1,1,-1),(1,1,1))]; n=sum(o); return n/(np.linalg.norm(n,axis=1,keepdims=True)+1e-9)
JOB=None
def _run(a): return JOB(*a)
def spread(f,*arrays):
    """f over every row, on all processor cores."""
    global JOB; JOB=f; n=max(1,len(arrays[0])//20000)
    if n<3: return f(*arrays)
    with multiprocessing.get_context('fork').Pool() as pool: return np.concatenate(pool.map(_run,list(zip(*[np.array_split(a,n) for a in arrays])),chunksize=1))
def thin(S,p,n):
    """How easily light gets through the sculpt at p: 0 for a chest, near 1 for an ear."""
    return sum(w*np.clip((h+S.d(p-n*h))/h,0,1) for h,w in((.014,.5),(.026,.3),(.045,.2)))
def bake(S,lo,hi,tris,tex,out,step=.013,scale=1.,focus=None,surface=None,clear=None):
    # clear names the skin groups and paints strong light and depth, see detail.py
    # focus stretches the parts that deserve more texels; surface(p,group) gives the third picture, see make_hero.py
    import xatlas,fast_simplification,trimesh
    from skimage.measure import marching_cubes
    from PIL import Image
    from scipy import ndimage
    ax=[np.arange(lo[i],hi[i],step,dtype=np.float32) for i in range(3)]; sh=[len(a) for a in ax]
    P=np.stack(np.meshgrid(*ax,indexing='ij'),-1).reshape(-1,3); S.fit(lo,hi); D=spread(S.d,P).reshape(sh)
    v,f,_,_=marching_cubes(D,0,spacing=(step,)*3); v=v+V(*lo); f=f[:,::-1]
    hv,hf=v,f; v,f=fast_simplification.simplify((v if focus is None else focus(v)).astype(np.float32),f.astype(np.int32),target_count=tris,agg=4)
    if focus:
        w=v.copy()
        for _ in range(200): v=w-(focus(v)-v)   # undo the stretch: the parts in focus keep more triangles
    for _ in range(3): v=v-(S.d(v.astype(np.float32))[:,None]*S.nrm(v.astype(np.float32),.006))*.7   # pull back onto the sculpt
    v=v.astype(np.float32); n=S.nrm(v,.01)
    fn=np.cross(v[f[:,1]]-v[f[:,0]],v[f[:,2]]-v[f[:,0]])
    if (fn*n[f[:,0]]).sum()<0: f=f[:,::-1]
    vm,idx,uv=xatlas.parametrize(v if focus is None else focus(v).astype(np.float32),f.astype(np.uint32)); v,n=v[vm],n[vm]; f=idx.astype(np.int64)
    # rasterise the chart layout so every texel knows its point on the surface
    T=tex; pos=np.zeros((T,T,3),np.float32); nn=np.zeros((T,T,3),np.float32); tt=np.zeros((T,T,3),np.float32); mask=np.zeros((T,T),bool); uvp=uv*(T-1)
    tan=np.zeros_like(v)
    a,b,c=v[f[:,0]],v[f[:,1]],v[f[:,2]]; d1,d2=uv[f[:,1]]-uv[f[:,0]],uv[f[:,2]]-uv[f[:,0]]; det=d1[:,0]*d2[:,1]-d2[:,0]*d1[:,1]; det=np.where(abs(det)<1e-12,1e-12,det)
    tf=((b-a)*d2[:,1:2]-(c-a)*d1[:,1:2])/det[:,None]; tf/=np.linalg.norm(tf,axis=1,keepdims=True)+1e-9
    for i in range(3): np.add.at(tan,f[:,i],tf)
    hand=np.sign(det)
    hd=np.ones((T,T),np.float32)
    for k,t in enumerate(f):
        q=uvp[t]; x0,y0=np.floor(q.min(0)).astype(int); x1,y1=np.ceil(q.max(0)).astype(int); X,Y=np.meshgrid(np.arange(x0,x1+1),np.arange(y0,y1+1)); X=X.ravel();Y=Y.ravel()
        A,B,C=q; de=(B[1]-C[1])*(A[0]-C[0])+(C[0]-B[0])*(A[1]-C[1])
        if abs(de)<1e-9: continue
        w0=((B[1]-C[1])*(X-C[0])+(C[0]-B[0])*(Y-C[1]))/de; w1=((C[1]-A[1])*(X-C[0])+(A[0]-C[0])*(Y-C[1]))/de; w2=1-w0-w1; m=(w0>-.08)&(w1>-.08)&(w2>-.08)
        m&=(X>=0)&(X<T)&(Y>=0)&(Y<T); W=np.stack([w0,w1,w2],1)[m].astype(np.float32); X,Y=X[m],Y[m]
        pos[Y,X]=W@v[t]; nn[Y,X]=W@n[t]; tt[Y,X]=W@tan[t]; mask[Y,X]=True; hd[Y,X]=hand[k]
    p=pos[mask]; N=nn[mask]; N/=np.linalg.norm(N,axis=1,keepdims=True)+1e-9
    for _ in range(4): p=p-N*np.clip(spread(S.d,p),-.03,.03)[:,None]*.8
    gi=spread(lambda q:S.all(q).argmin(0),p); sn=spread(S.nrm,p); m=np.array([g['soft'] for g in S.g])[gi]
    if m.any(): sn[m]=spread(lambda q:S.nrm(q,.01 if clear is None else .0045),p[m])   # soft parts skip the small creases where shapes meet
    ao=np.ones(len(p))
    for h,w in((.02,.9),(.05,.7),(.11,.55),(.2,.35)): ao-=w*np.clip(h-spread(S.d,p+sn*h),0,h)/h*.42
    ao=np.clip(ao,.25,1); col=np.zeros((len(p),3)); em=np.zeros((len(p),3)); ro=np.zeros(len(p))
    for i,g in enumerate(S.g):
        m=gi==i
        if not m.any(): continue
        c=np.repeat(g['col'][None],m.sum(),0); q=p[m]
        if g['pat']: c=g['pat'](q,c)
        if not g['glow']: c=c*((.82+.36*fbm(q,14,i)) if clear is None else (.94+.12*fbm(q,14,i)))[:,None]
        col[m]=c; ro[m]=g['rough']; em[m]=c*g['glow']
    dirt=np.clip((.45-p[:,1])/.45,0,1)*.5*fbm(p,9,5); col=col*(1-dirt[:,None])+np.array([.25,.2,.15])*dirt[:,None]
    if clear is None: col=col*(.35+.65*ao)[:,None]; col=col*(.9+.1*np.clip(sn[:,1],-1,1))[:,None]
    else:
        import detail
        kinds=np.array([g['name'] for g in S.g]); col=col*np.where(kinds[gi]=='skin',.68+.32*ao,.35+.65*ao)[:,None]; col=detail.paint(S,p,sn,col,kinds,gi,np.isin(kinds,clear)[gi])
    TT=tt[mask]; TT=TT-N*(TT*N).sum(1,keepdims=True); TT/=np.linalg.norm(TT,axis=1,keepdims=True)+1e-9; BB=np.cross(N,TT)*hd[mask][:,None]
    tn=np.stack([(sn*TT).sum(1),-(sn*BB).sum(1),np.clip((sn*N).sum(1),.15,1)],1); tn/=np.linalg.norm(tn,axis=1,keepdims=True)
    near=ndimage.distance_transform_edt(~mask,return_distances=False,return_indices=True)
    def im(a,d):
        o=np.zeros((T,T,3)); o[mask]=a; o=o[near[0],near[1]]; return Image.fromarray((np.clip(o,0,1)*255).astype(np.uint8))
    # the texture's v axis runs down in glTF and trimesh flips it on export
    uv2=np.stack([(uvp[:,0]+.5)/T,1-(uvp[:,1]+.5)/T],1)
    mr=np.stack([np.ones(len(p)),ro,np.zeros(len(p))],1)
    mat=trimesh.visual.material.PBRMaterial(baseColorTexture=im(col,0),normalTexture=im(tn*V(1,1,1)*.5+.5,0),metallicRoughnessTexture=im(mr,0).resize((T//4,T//4)),emissiveTexture=im(em,0) if em.any() else None,emissiveFactor=[1,1,1] if em.any() else None,metallicFactor=0.,roughnessFactor=1.)
    me=trimesh.Trimesh(v*scale,f,vertex_normals=n,visual=trimesh.visual.TextureVisuals(uv=uv2,material=mat),process=False); me.export(out)
    if surface: im(surface(S,p,sn,gi,ro),0).save(out+'.png')
    print(out.split('/')[-1],'sculpt',len(hf),'-> game',len(f),'tris',T,'px',flush=True)
