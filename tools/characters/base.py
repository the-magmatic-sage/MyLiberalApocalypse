"""The shared base: MakeHuman's CC0 mesh hm08 and its CC0 shape targets, as plain arrays. Metres, y up, facing +z."""
import os, numpy as np
HERE=os.environ.get('MAKEHUMAN','/tmp/mh')
def load():
    v=[];vt=[];f=[];ft=[];g=[];names=[];cur=0
    for l in open(f'{HERE}/src/base.obj'):
        if l.startswith('v '): v.append([float(x) for x in l.split()[1:4]])
        elif l.startswith('vt '): vt.append([float(x) for x in l.split()[1:3]])
        elif l.startswith('g '):
            n=l.split()[1]
            if n not in names: names.append(n)
            cur=names.index(n)
        elif l.startswith('f '):
            p=[q.split('/') for q in l.split()[1:]]
            f.append([int(q[0])-1 for q in p]); ft.append([int(q[1])-1 for q in p]); g.append(cur)
    return np.array(v),np.array(vt),f,ft,np.array(g),names
Z=np.load(f'{HERE}/x/makehuman/data/targets.npz',allow_pickle=True)
def target(v,name,amount=1.):
    i=Z[f'targets/{name}.index']; d=Z[f'targets/{name}.vector']
    v[i]+=d*1e-3*amount
