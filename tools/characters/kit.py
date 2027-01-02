"""Clothes, hair and hard parts built over a hero's body. Every part is (points, faces, colour per point, roughness)."""
import bpy, bmesh, numpy as np
from scipy.spatial import cKDTree
from scipy.sparse import coo_matrix, diags
import studio
def rgb(h): h=h.lstrip('#'); c=np.array([int(h[i:i+2],16)/255 for i in (0,2,4)]); return np.where(c<=.04045,c/12.92,((c+.055)/1.055)**2.4)
def through(v,f,**mods):
    """Runs points and faces through Blender modifiers. sub, solid (thickness), bevel."""
    me=bpy.data.meshes.new('t'); me.from_pydata(np.asarray(v).tolist(),[],[list(map(int,a)) for a in f]); me.update(); o=bpy.data.objects.new('t',me); bpy.context.collection.objects.link(o)
    for k,a in mods.items():
        if k=='sub': m=o.modifiers.new(k,'SUBSURF'); m.levels=m.render_levels=a
        if k=='plain': m=o.modifiers.new(k,'SUBSURF'); m.subdivision_type='SIMPLE'; m.levels=a
        if k=='solid': m=o.modifiers.new(k,'SOLIDIFY'); m.thickness=a; m.offset=-1; m.use_even_offset=False
        if k=='bevel': m=o.modifiers.new(k,'BEVEL'); m.width=a; m.segments=2; m.limit_method='ANGLE'
    bpy.context.view_layer.update(); e=o.evaluated_get(bpy.context.evaluated_depsgraph_get()); q=e.to_mesh()
    V=np.empty(len(q.vertices)*3); q.vertices.foreach_get('co',V); P=[list(p.vertices) for p in q.polygons]; e.to_mesh_clear(); bpy.data.objects.remove(o,do_unlink=True)
    return V.reshape(-1,3),P
def tidy(v,f):
    f=[list(a) for a in f]; u=np.unique(np.concatenate(f)); m=np.full(len(v),-1); m[u]=np.arange(len(u)); return v[u],[[int(m[i]) for i in a] for a in f],u
def tri(f): return np.array([[a[0],a[i],a[i+1]] for a in f for i in range(1,len(a)-1)])
def normals(v,f):
    t=tri(f) if not isinstance(f,np.ndarray) else f; c=np.cross(v[t[:,1]]-v[t[:,0]],v[t[:,2]]-v[t[:,0]]); n=np.zeros_like(v)
    for k in range(3): np.add.at(n,t[:,k],c)
    return n/(np.linalg.norm(n,axis=1,keepdims=True)+1e-12)
def smooth(v,f,times,hold=None):
    t=tri(f) if not isinstance(f,np.ndarray) else f; e=np.concatenate([t[:,[0,1]],t[:,[1,2]],t[:,[2,0]]]); e=np.concatenate([e,e[:,::-1]]); A=coo_matrix((np.ones(len(e)),(e[:,0],e[:,1])),(len(v),)*2).tocsr(); A.data[:]=1; A=diags(1/np.maximum(A.sum(1).A1 if hasattr(A.sum(1),'A1') else np.asarray(A.sum(1)).ravel(),1))@A
    o=v.copy()
    for _ in range(times):
        q=A@o; o=q if hold is None else q*(1-hold[:,None])+v*hold[:,None]
    return o
def clip(v,f,field):
    """Keeps the part of a mesh where field(points) is above 0, with a clean edge."""
    t=tri(f); d=field(v); v=list(v); new={}; out=[]
    def cut(a,b):
        k=(min(a,b),max(a,b))
        if k not in new: s=d[a]/(d[a]-d[b]); new[k]=len(v); v.append(v[a]*(1-s)+v[b]*s)
        return new[k]
    for a in t:
        i=d[a]>0; n=i.sum()
        if n==3: out.append(list(a))
        elif n==1: k=int(np.argmax(i)); a=np.roll(a,-k); out.append([a[0],cut(a[0],a[1]),cut(a[0],a[2])])
        elif n==2: k=int(np.argmin(i)); a=np.roll(a,-k); p,q=cut(a[1],a[0]),cut(a[2],a[0]); out+=[[p,a[1],a[2]],[p,a[2],q]]
    V,T,_=tidy(np.array(v),out); return V,np.array(T)
def noise(p,scale,seed=0):
    p=p*scale+seed*17.13; i=np.floor(p).astype(int); w=p-i; w=w*w*(3-2*w); o=0
    def h(a): a=a[:,0]*374761393+a[:,1]*668265263+a[:,2]*2147483647+seed*1274126177; a=(a^(a>>13))*1274126177; return ((a^(a>>16))&0xffff)/65535.
    for x in (0,1):
        for y in (0,1):
            for z in (0,1): o=o+h(i+[x,y,z])*abs(1-x-w[:,0])*abs(1-y-w[:,1])*abs(1-z-w[:,2])
    return o
def ridge(a,sharp=2.): return 1-np.abs(np.sin(a))**(1/sharp)*1.0
def near(d,at,wide): return np.exp(-((d-at)/wide)**2)
def step(x,a,b): t=np.clip((x-a)/(b-a),0,1); return t*t*(3-2*t)
def mix(a,b,t): t=np.asarray(t); return a*(1-t[...,None])+b*t[...,None]
class Parts:
    def __init__(s): s.all=[]
    def add(s,name,v,f,colour,rough=.75,light=None,paint=None):
        """light: a ready made light version for the game, or () for none. paint: the colour at any place, for sharp edges."""
        v=np.asarray(v,float); c=colour if isinstance(colour,np.ndarray) and colour.ndim==2 else np.tile(rgb(colour) if isinstance(colour,str) else colour,(len(v),1)); s.all.append(dict(name=name,v=v,f=[list(map(int,a)) for a in f],c=np.clip(c,0,1),rough=rough,light=light,paint=paint))
def shell(body,faces,where,inside=None,off=.008,loose=8,folds=None,thick=.006,sub=2,hold=None,final=0):
    """A piece of clothing: the part of the body where the field is above 0, smoothed, pushed out, folded and given thickness."""
    c=np.array([body[a].mean(0) for a in faces]); keep=[a for a,ok in zip(faces,inside(c) if inside else where(c)>-.05) if ok]
    v,f,_=tidy(body,keep); v,f=through(v,f,sub=sub); raw=v; v2=smooth(v,f,loose)
    n=normals(v2,f); tree=cKDTree(v); near_=tree.query(v2+n*.0)[1]; lag=((v[near_]-v2)*n).sum(1); v2=v2+n*(np.maximum(smooth(np.maximum(lag,0)[:,None],f,6)[:,0],0)+off)[:,None]
    v2,f=clip(v2,f,where); v2=smooth(v2,f,2); n=normals(v2,f)
    if folds is not None: v2=v2+n*folds(v2)[:,None]
    v2,f=through(v2,f,solid=thick); return v2,f
def tube(path,radius,sides=10,flat=1.,up=(0,0,1),caps=True,twist=0.):
    """A tapered tube along points: hair locks, laces, handles. flat below 1 squashes it along `up`."""
    P=np.asarray(path,float); r=np.broadcast_to(radius,len(P)); d=np.gradient(P,axis=0); d/=np.linalg.norm(d,axis=1,keepdims=True)+1e-9; U=np.broadcast_to(np.asarray(up,float),P.shape); a=np.cross(d,U); a/=np.linalg.norm(a,axis=1,keepdims=True)+1e-9; b=np.cross(a,d)
    t=np.linspace(0,2*np.pi,sides,endpoint=False); v=(P[:,None]+r[:,None,None]*(a[:,None]*np.cos(t)[None,:,None]+b[:,None]*np.sin(t)[None,:,None]*flat)).reshape(-1,3)
    f=[[i*sides+j,i*sides+(j+1)%sides,(i+1)*sides+(j+1)%sides,(i+1)*sides+j] for i in range(len(P)-1) for j in range(sides)]
    if caps: f+=[list(range(sides))[::-1],[(len(P)-1)*sides+j for j in range(sides)]]
    f=[a[::-1] for a in f]
    return v,f
def curve(pts,n=14):
    """A smooth line through points."""
    from scipy.interpolate import CubicSpline
    p=np.asarray(pts,float); s=np.r_[0,np.cumsum(np.linalg.norm(np.diff(p,axis=0),axis=1))]; return CubicSpline(s/s[-1],p)(np.linspace(0,1,n))
def block(size,bevel=.006,sub=1,taper=0.):
    x,y,z=np.array(size)/2; v=np.array([[a*x,b*y,c*z] for a in(-1,1) for b in(-1,1) for c in(-1,1)],float); v[:,0]*=1+taper*v[:,1]/y; f=[[0,1,3,2],[4,6,7,5],[0,4,5,1],[2,3,7,6],[0,2,6,4],[1,5,7,3]]; return through(v,f,bevel=bevel,sub=sub)

def strip(path,radius,sides,flat,up):
    """A light tube with its own flat picture place: across is round the lock, up is along it. Returns points, faces, places."""
    n=len(path); v,_=tube(path,radius,sides,flat,up=up,caps=False); v=v.reshape(n,sides,3); v=np.concatenate([v,v[:,:1]],1).reshape(-1,3); w=sides+1
    f=[[(i+1)*w+j,(i+1)*w+j+1,i*w+j+1,i*w+j] for i in range(n-1) for j in range(sides)]; return v,f,np.array([[j/sides,i/(n-1)] for i in range(n) for j in range(w)])
