import sys,numpy as np
from sdf import *
SK='8b9d78'
def folds(a=.006,s=16,seed=0): return lambda p:-a*(noise(p*V(1,.55,1),s,seed)+.5*np.sin(p[:,1]*55+9*noise(p,7,seed))-.5)
def skinpat(p,c):
    b=fbm(p,18,3); v=np.clip(1-abs(fbm(p,11,8)-.5)*22,0,1); c=c*(1-.28*b[:,None])+np.array([.42,.3,.38])*(.28*b[:,None]); return c*(1-.35*v[:,None])+np.array([.2,.28,.3])*(.35*v[:,None])
def plaid(a,b,s=.055):
    a,b=[np.array([int(x[i:i+2],16)/255 for i in(0,2,4)]) for x in(a,b)]
    def f(p,c):
        u=((p[:,0]+p[:,2]*.6)/s)%1; w=(p[:,1]/s)%1; m=((u<.42)*.5+(w<.42)*.5); c=c*(1-m[:,None])+a*m[:,None]; l=((abs(u-.7)<.05)|(abs(w-.7)<.05))[:,None]; return np.where(l,b,c)
    return f
def denim(p,c): return c*(.85+.3*noise(p*V(1,.25,1),120,2))[:,None]*(1+.35*np.clip(fbm(p,8,4)-.5,0,1))[:,None]
def knit(p,c): return c*(.78+.3*abs(np.sin(p[:,1]*210+1.5*np.sin(np.arctan2(p[:,0],p[:,2])*26))))[:,None]
def hand(w,d,up,side,spread=.018,sc=1.):
    w,d,up=V(*w),V(*d),V(*up); d=d/np.linalg.norm(d); s=np.cross(up,d); s/=np.linalg.norm(s); u=np.cross(d,s); o=[cone(w,w+d*.07*sc,.032*sc,.042*sc)]
    for i in range(4):
        b=w+d*.085*sc+s*(i-1.5)*.022*sc; m=b+d*.05*sc+s*(i-1.5)*.006*sc; o.append(cone(b,m,.0145*sc,.0125*sc)); o.append(cone(m,m+d*.03*sc-u*.022*sc,.0125*sc,.009*sc))
    t=w+d*.03*sc+s*side*.04*sc; o.append(cone(t,t+d*.045*sc+s*side*.03*sc,.016*sc,.011*sc)); return o
def face(S,h,sk,eye='66f5ff',glow=1.6,zombie=True,sc=1.,teeth=True):
    x,y,z=h; q=lambda a,b,c:(x+a*sc,y+b*sc,z+c*sc); r=lambda *a:tuple(i*sc for i in a)
    pr=[ell(q(0,.03,-.01),r(.108,.128,.125)),ell(q(0,-.06,.035),r(.078,.085,.088)),ell(q(0,-.115,.075),r(.044,.032,.038)),cone(q(-.055,.03,.1),q(.055,.03,.1),.024*sc,.024*sc),cone(q(0,.015,.112),q(0,-.035,.138),.014*sc,.021*sc),
        ell(q(.066,-.03,.078),r(.032,.026,.03)),ell(q(-.066,-.03,.078),r(.032,.026,.03)),ell(q(.112,-.01,-.005),r(.016,.036,.026)),ell(q(-.112,-.01,-.005),r(.016,.036,.026)),cone(q(0,-.06,-.03),q(0,-.2,-.07),.062*sc,.07*sc)]
    cut=[ell(q(.044,.0,.125),r(.029,.02,.03)),ell(q(-.044,.0,.125),r(.029,.02,.03))]
    if zombie: cut.append(ell(q(.004,-.085,.12),r(.036,.022,.045),(0,0,6)))
    S.add('skin',pr,sk,k=.03*sc,cut=cut,kc=.012*sc,pat=skinpat if zombie else None,rough=.62)
    S.add('eyes',[ell(q(.044,.001,.099),r(.022,.018,.02)),ell(q(-.044,.001,.099),r(.022,.018,.02))],eye,k=0,glow=glow,rough=.3)
    if zombie and teeth: S.add('teeth',[box(q(.004,-.073,.108),r(.05,.012,.03),rd=.004*sc),box(q(.004,-.099,.1),r(.04,.01,.03),rd=.004*sc)],'d9d3a8',k=0)
def human(sk=SK,top='4d8f96',pants='42587c',shoes='4a3a30',arms='reach',jacket=None,sleeve=True,zombie=True,toppat=None,eye='66f5ff',glow=1.6,hx=0.,wide=1.,bulk=1.):
    S=Sculpt(); H=(hx,1.575,.19) if zombie else (0,1.66,.05)
    hips=.97; ch=(0,1.26,.045) if zombie else (0,1.3,0)
    A={'reach':[((.215,1.40,.05),(.30,1.20,.25),(.25,1.26,.50)),((-.215,1.40,.05),(-.31,1.17,.22),(-.27,1.16,.47))],
       'sign':[((.215,1.40,.05),(.33,1.22,.18),(.30,1.42,.33)),((-.215,1.40,.05),(-.31,1.14,.18),(-.25,1.10,.43))],
       'clip':[((.215,1.40,.05),(.31,1.14,.16),(.20,1.16,.42)),((-.215,1.40,.05),(-.31,1.14,.16),(-.20,1.16,.42))],
       'gun':[((.285,1.50,0),(.40,1.22,.08),(.13,1.20,.38)),((-.285,1.50,0),(-.33,1.24,.27),(.02,1.22,.66))]}[arms]
    legs=[((.10,hips,0),(.125,.52,.06),(.13,.10,-.02)),((-.10,hips,0),(-.135,.53,-.03),(-.15,.10,-.17))] if zombie else [((.11,hips,0),(.17,.53,.07),(.19,.10,.02)),((-.11,hips,0),(-.15,.53,.0),(-.19,.10,-.12))]
    pp=[ell((0,hips,0),(.175*wide,.13,.125))]
    for a,b,c in legs: pp+=[cone(a,b,.098*bulk**.5,.074*bulk**.5),cone(b,c,.078*bulk**.4,.066)]
    S.add('pants',pp,pants,k=.05,disp=folds(.007,15,1),pat=denim,rough=.9)
    sh=[]
    for a,b,c in legs: x,y,z=c; sh+=[cone((x,.085,z-.03),(x*1.05,.055,z+.15),.062,.052),box((x*1.02,.017,z+.055),(.115,.034,.285),rd=.015),cone((x,.17,z-.01),(x,.09,z-.02),.066,.062)]
    S.add('shoes',sh,shoes,k=.03,rough=.6)
    tp=[ell(ch,(.20*wide,.20,.135)),ell((0,1.08,0),(.168*wide,.17,.125)),cone(A[0][0],A[1][0],.085,.085),cone((0,1.42,.05),(0,1.48,.12) if zombie else (0,1.52,.05),.09,.075)]
    hd=[]
    for i,(a,b,c) in enumerate(A):
        e=V(*b); w=V(*c); d=w-e; wr=e+d*(.86 if sleeve else .05); tp+=[cone(a,b if bulk==1 else tuple(V(*a)*.45+e*.55),.078*bulk,.062*bulk*1.12)]; 
        if sleeve: tp+=[cone(b,wr,.064,.052)]
        sc=1.25; hd+=([cone(a,b,.088,.07),ell(tuple((V(*a)+e)/2+V(0,0,.03)),(.088,.11,.09)),ell(tuple(e+d*.3),(.078,.08,.08))] if bulk>1 else [])+[cone(b,c,.045*bulk,.036*bulk)]+hand(c,d+V(0,-.03,0),(0,1,0),1 if i==1 else -1,sc=sc)
    S.add('top',tp,top,k=.05,disp=folds(.008,13,2),pat=toppat,rough=.92)
    S.add('hands',hd,sk,k=.018,pat=skinpat if zombie else None,rough=.6)
    if jacket:
        jp=[ell(ch,(.222*wide,.225,.158)),ell((0,1.06,-.005),(.195*wide,.20,.148)),cone(A[0][0],A[1][0],.1,.1)]
        for a,b,c in A: e=V(*b); w=V(*c); jp+=[cone(a,b,.093,.077),cone(b,e+(w-e)*.78,.079,.066)]
        S.add('jacket',jp,jacket,k=.05,cut=[box((0,1.2,.17),(.15,.7,.24),(0,0,4),.02)],kc=.015,disp=folds(.009,12,6),rough=.88)
    face(S,H,sk,eye,glow,zombie); return S,H,A
def hair(S,H,col,prims,**k): S.add('hair',[ell((H[0],H[1]+.05,H[2]-.03),(.125,.13,.135))]+prims,col,k=.03,cut=[box((H[0],H[1]-.055,H[2]+.11),(.2,.22,.13),rd=.03)],disp=lambda p:-.008*np.sin(p[:,0]*120+8*noise(p,10,3)),rough=.7,**k)
B=((-.55,-.02,-.45),(.55,2.05,.80))
def sign(S,hx,hz,y0,y1,w,h,tilt=-38):
    S.add('pole',[cyl((hx,y0,hz),(hx,y1,hz),.014)],'a5793f',k=0); S.add('board',[box((hx,y1,hz+.03),(w,h,.03),(tilt,0,0),.006)],'f4ecd2',k=0,rough=.95)
def f_a():
    S,H,A=human(top='c9b48a',pants='4a6285',jacket='2f8f93',shoes='7a4a33'); x,y,z=H
    S.add('beanie',[ell((x,y+.085,z-.025),(.126,.105,.137)),tor((x,y+.055,z-.02),.112,.022,(-8,0,0),(1,1.12)),ell((x,y+.205,z-.03),(.035,.033,.035))],'c46f9a',k=.02,pat=knit,cut=[box((x,y-.07,z),(.4,.2,.4))],kc=.01,rough=1)
    S.add('specs',[tor((x+.046,y+.0,z+.128),.033,.006,(90,0,0)),tor((x-.046,y+.0,z+.128),.033,.006,(90,0,0)),cone((x-.014,y,z+.132),(x+.014,y,z+.132),.005,.005)],'2a2320',k=0,rough=.3)
    S.add('strap',[cone((.17,1.47,.03),(-.19,1.0,.13),.016,.016),cone((.17,1.47,-.02),(-.2,1.0,-.12),.016,.016)],'e6dcc0',k=0); S.add('tote',[box((-.25,.84,.0),(.09,.33,.30),(0,0,-6),.03)],'e6dcc0',k=0,disp=folds(.006,14,9)); return S
def f_b():
    S,H,A=human(top='8d5fa8',pants='2f3b52',jacket=None,shoes='c9c2b4',hx=.01,wide=.93); x,y,z=H
    hair(S,H,'6e3b2a',[ell((x,y+.2,z-.07),(.066,.06,.066)),cone((x+.1,y+.02,z-.03),(x+.11,y-.16,z-.03),.035,.016),cone((x-.1,y+.02,z-.03),(x-.11,y-.13,z-.04),.035,.016),ell((x,y-.04,z-.09),(.1,.1,.06))])
    S.add('vest',[ell((.11,1.395,.08),(.15,.125,.108)),ell((-.11,1.395,.08),(.15,.125,.108)),ell((0,1.28,.02),(.225,.21,.165)),ell((0,1.08,0),(.205,.18,.155))],'d8cdb0',k=.05,cut=[box((0,1.2,.17),(.10,.7,.24),rd=.02)],disp=lambda p:-.014*abs(np.sin(p[:,1]*34)),rough=.55)
    S.add('scarf',[tor((0,1.47,.075),.095,.045,(14,0,0),(1.1,1)),cone((.07,1.44,.17),(.1,1.2,.2),.034,.042)],'3f8f7f',k=.03,pat=knit,disp=folds(.006,18,4)); return S
def f_c():
    S,H,A=human(top='b9c4b0',pants='7a6a4a',jacket='5f7fa8',shoes='5b4636'); x,y,z=H
    for g in S.g:
        if g['name']=='jacket': g['pat']=plaid('2f4a6e','dfe3d0')
    S.add('hat',[ell((x,y+.1,z-.02),(.118,.09,.125)),ell((x,y+.065,z-.015),(.205,.022,.21),(-6,0,0))],'7f8a4c',k=.03,cut=[box((x,y-.03,z),(.5,.14,.5))],kc=.01,disp=folds(.004,20,3))
    hair(S,H,'4a3526',[ell((x,y-.03,z-.07),(.115,.11,.07))]); S.add('badges',[cyl((.115,1.37,.13),(.118,1.373,.20),.024),cyl((.14,1.3,.13),(.143,1.303,.20),.02)],'f4ecd2',k=0,rough=.3); return S
def f_d():
    S,H,A=human(top='e2dfd2',pants='5d4a6e',shoes='d0c6b4',sleeve=False,wide=1.05,toppat=lambda p,c:np.where((abs(p[:,1]-1.25)<.05)[:,None]&(p[:,2:3]>0),np.array([.25,.55,.5]),c)); x,y,z=H
    hair(S,H,'3b2b55',[ell((x+.02,y+.12,z+.03),(.11,.07,.1)),cone((x,y+.05,z-.1),(x,y-.1,z-.16),.06,.02)]); return S
def f_a_sign(): 
    S=f_b.__call__(); return S
def signed(k):
    def go():
        global _h; S,H,A=human(top=k[0],pants=k[1],jacket=k[2],shoes='4a3a30',arms='sign'); x,y,z=H
        if k[3]=='beret': S.add('hat',[ell((x-.02,y+.115,z-.02),(.155,.05,.155),(0,0,8)),tor((x,y+.075,z-.02),.112,.016,(0,0,0),(1,1.1))],k[4],k=.03,rough=1); hair(S,H,'2b2422',[])
        else: hair(S,H,k[4],[cone((x+.1,y,z-.03),(x+.1,y-.22,z-.02),.04,.02),cone((x-.1,y,z-.03),(x-.1,y-.22,z-.02),.04,.02),ell((x,y-.1,z-.09),(.105,.15,.05))])
        sign(S,.30,.36,1.05,2.28,.95,.60); return S
    return go
def petition():
    S,H,A=human(top='efe6cf',pants='5b5a48',shoes='3d342c',arms='clip'); x,y,z=H
    S.add('vest',[ell((0,1.28,.02),(.225,.215,.16)),ell((0,1.07,0),(.2,.18,.15))],'5fa04e',k=.05,cut=[box((0,1.2,.17),(.09,.7,.24),rd=.02)],rough=.7)
    hair(S,H,'a5793f',[ell((x+.03,y+.13,z+.02),(.1,.06,.1))]); S.add('board',[box((0,1.27,.55),(.50,.66,.03),(-52,0,0),.008)],'8a5a34',k=0); S.add('paper',[box((0,1.292,.549),(.43,.56,.02),(-52,0,0),.004)],'fffaf0',k=0,rough=1,pat=lambda p,c:np.where((np.sin(p[:,2]*190)>.72)[:,None]&(abs(p[:,0])<.17)[:,None],np.array([.45,.5,.6]),c))
    S.add('clip',[box((0,1.50,.37),(.18,.05,.045),(-52,0,0),.01)],'c4c9ce',k=0,rough=.25); S.add('lanyard',[cone((.07,1.5,.12),(.02,1.2,.185),.01,.01),cone((-.07,1.5,.12),(.02,1.2,.185),.01,.01)],'c46f9a',k=0); return S
def hero_face(S,h,sk):
    # Original heroic head: wide jaw, strong chin, high cheekbones, straight nose, hair combed straight back.
    x,y,z=h; q=lambda a,b,c:(x+a,y+b,z+c); M=lambda f:[f(1),f(-1)]
    pr=[ell(q(0,.035,-.015),(.1,.118,.122)),box(q(0,-.03,.045),(.16,.17,.13),rd=.045),box(q(0,-.088,.03),(.135,.07,.13),rd=.03),box(q(0,-.128,.088),(.084,.05,.066),rd=.016),
        cone(q(-.055,.032,.1),q(.055,.032,.1),.02,.02),cone(q(0,.02,.112),q(0,-.032,.14),.012,.017),cone(q(0,-.07,0),q(0,-.24,-.045),.088,.105)]
    for m in(1,-1): pr+=[cone(q(m*.083,-.02,-.012),q(m*.078,-.088,.004),.018,.021),cone(q(m*.078,-.088,.004),q(m*.03,-.13,.092),.021,.02),cone(q(m*.066,-.022,.088),q(m*.096,-.004,.02),.019,.014),ell(q(m*.108,-.008,-.012),(.014,.034,.025)),cone(q(m*.045,-.2,-.045),q(m*.2,-.265,-.045),.07,.06),ell(q(m*.014,-.034,.13),(.01,.008,.012))]
    cut=[]
    for m in(1,-1): cut+=[ell(q(m*.042,.004,.122),(.026,.014,.022)),ell(q(m*.108,-.05,.07),(.02,.026,.045),(0,0,0))]
    cut.append(ell(q(0,-.077,.128),(.036,.0035,.02)))
    S.add('skin',pr,sk,k=.017,cut=cut,kc=.012,rough=.55)
    S.add('lips',[ell(q(0,-.071,.1115),(.027,.006,.012)),ell(q(0,-.084,.1105),(.023,.007,.012))],'b5705c',k=.002,rough=.5)
    S.add('eyes',[ell(q(m*.042,.003,.098),(.019,.0125,.0145)) for m in(1,-1)],'efe7d8',k=0,rough=.3)
    S.add('pupils',[ell(q(m*.041,.003,.1105),(.0078,.0095,.004)) for m in(1,-1)],'2f4a3a',k=0,rough=.2)
    S.add('brows',[cone(q(.016,.033,.124),q(.046,.056,.116),.0085,.008),cone(q(.046,.056,.116),q(.078,.045,.094),.008,.005),cone(q(-.016,.027,.124),q(-.05,.033,.117),.0085,.008),cone(q(-.05,.033,.117),q(-.078,.024,.094),.008,.005)],'4a2a18',k=.006)
    S.add('hair',[ell(q(0,.055,-.03),(.11,.118,.13)),ell(q(0,.132,-.022),(.088,.055,.108)),ell(q(0,.0,-.1),(.09,.1,.06))],'6b3a1e',k=.03,
      cut=[box(q(0,-.01,.12),(.34,.2,.17),(-14,0,0),rd=.012),box(q(0,-.09,.05),(.3,.2,.16),rd=.02)],kc=.008,disp=lambda p:-.0035*abs(np.sin((p[:,0]-x)*130+1.2*noise(p*V(1,.3,.2),12,3))),rough=.34)
def gus():
    S,H,A=human(sk='d79b73',top='a4a79f',pants='3f5273',shoes='7d5634',arms='gun',sleeve=False,wide=1.28,bulk=1.4,zombie=False,eye='efe7d8',glow=0.); x,y,z=H
    S.g=[i for i in S.g if i['name'] not in('skin','eyes')]; y+=.045; H=(x,y,z); hero_face(S,H,'d79b73')
    top=[i for i in S.g if i['name']=='top'][0]; del top['prims'][4:6]; top['prims']+=[ell((.1,1.40,.075),(.12,.095,.075)),ell((-.1,1.40,.075),(.12,.095,.075)),ell((0,1.42,-.03),(.23,.15,.13))]
    hh=[i for i in S.g if i['name']=='hands'][0]; hh['prims']+=[ell((m*.3,1.475,.0),(.1,.1,.1)) for m in(1,-1)]
    top['disp']=lambda p:np.where((p[:,2]>.03)&(p[:,1]<1.34)&(p[:,1]>1.0),.013*np.exp(-(p[:,0]/.012)**2)+.011*sum(np.exp(-((p[:,1]-v)/.011)**2) for v in(1.07,1.15,1.23))*(abs(p[:,0])<.1),0)+np.where(p[:,2]>.05,.016*np.exp(-((p[:,0]/.013)**2))*(p[:,1]>1.33),0)-.003*noise(p,16,2)
    S.add('vest',[ell((0,1.36,.01),(.288,.22,.19)),ell((0,1.10,0),(.212,.2,.155)),cone((.17,1.52,-.01),(-.17,1.52,-.01),.08,.08)],'ff7410',k=.05,cut=[box((0,1.3,.2),(.19,.8,.3),rd=.03),cone((0,1.5,.05),(0,1.7,.05),.075,.1)],disp=folds(.005,13,3),rough=.6,
      pat=lambda p,c:np.where(((abs(p[:,1]-1.12)<.02)|((abs(abs(p[:,0])-.165)<.017)&(p[:,1]>1.12)))[:,None],np.array([.95,.97,.72]),c))
    S.add('belt',[tor((0,.99,0),.214,.026,(0,0,0),(1.04,.66)),box((.17,.95,.03),(.06,.14,.1),rd=.02)],'5b3d26',k=.01)
    a,b=V(.1,1.24,.26),V(.0,1.25,.98); S.add('gun',[box((.075,1.27,.45),(.085,.13,.34),(0,-5,0),.02),cone((.1,1.2,.3),(.1,1.08,.24),.028,.03),cyl((.06,1.29,.6),(.035,1.29,1.02),.03),box((.05,1.17,.58),(.07,.14,.09),(0,-5,0),.015)],'3b4046',k=.01,rough=.35)
    S.add('tank',[cyl((.075,1.37,.3),(.055,1.37,.6),.038,.02),tor((.036,1.29,1.0),.03,.011,(90,0,0))],'d9d5c4',k=0,rough=.3); return S
def tank():
    S=Sculpt(); sk='86a06f'; pc='5a4a72'
    pp=[ell((0,1.02,0),(.42,.27,.3))]
    L=[((.24,1.0,0),(.36,.56,.1),(.38,.16,0)),((-.24,1.0,0),(-.38,.56,0),(-.44,.16,-.2))]
    for a,b,c in L: pp+=[cone(a,b,.25,.19),cone(b,c,.2,.15)]
    S.add('pants',pp,'4b5a7a',k=.1,disp=folds(.016,8,1),pat=denim)
    sh=[]
    for a,b,c in L: x,y,z=c; sh+=[cone((x,.15,z-.05),(x*1.03,.11,z+.3),.14,.115),box((x,.035,z+.1),(.28,.07,.56),rd=.03),cone((x,.34,z),(x,.15,z),.155,.14)]
    S.add('boots',sh,'33292a',k=.05,rough=.45)
    S.add('chest',[ell((0,1.85,.02),(.62,.46,.42)),ell((.24,1.95,.26),(.3,.22,.2)),ell((-.24,1.95,.26),(.3,.22,.2)),ell((0,1.42,.06),(.42,.32,.33)),ell((.0,2.2,-.12),(.5,.25,.3))],sk,k=.1,pat=skinpat,disp=lambda p:-.012*noise(p,9,2),rough=.55)
    AR=[((.66,2.12,.02),(1.02,1.55,.18),(.98,1.02,.62)),((-.66,2.12,.02),(-1.04,1.72,.3),(-.86,1.9,.84))]
    ap=[]
    for i,(a,b,c) in enumerate(AR):
        A_,B_,C_=map(lambda t:V(*t),(a,b,c)); ap+=[ell(a,(.33,.31,.31)),cone(a,b,.25,.2),ell(tuple((A_+B_)/2+V(0,.02,.09)),(.2,.25,.2)),ell(tuple(B_+(C_-B_)*.35),(.24,.24,.24)),cone(b,c,.21,.15)]+hand(c,C_-B_,(0,1,0) if i==0 else (0,0,1),-1 if i==0 else 1,sc=2.7)
    S.add('arms',ap,sk,k=.09,pat=skinpat,disp=lambda p:-.012*noise(p,9,4),rough=.55)
    S.add('vest',[ell((0,1.84,.0),(.665,.49,.455)),ell((0,1.42,.02),(.48,.34,.39)),ell((0,2.2,-.12),(.54,.28,.34))],'3c5a86',k=.1,cut=[box((0,1.7,.45),(.5,1.5,.6),rd=.1),ell((.74,2.0,.05),(.22,.33,.3)),ell((-.74,2.0,.05),(.22,.33,.3)),ell((0,2.52,.2),(.24,.3,.3))],kc=.03,disp=folds(.014,8,7),pat=denim)
    S.add('patch',[box((.43,1.85,.32),(.2,.2,.06),(0,42,0),.02),cyl((-.42,2.0,.28),(-.46,2.02,.42),.08,.02),cyl((-.38,1.72,.32),(-.42,1.72,.46),.06,.02)],'f0e6c8',k=0); S.add('patch2',[box((.38,1.58,.32),(.16,.16,.05),(0,40,8),.02)],'c46f9a',k=0)
    S.add('belt',[tor((0,1.19,.02),.41,.05,(0,0,0),(1,.8))],'2b2424',k=0,rough=.4); S.add('buckle',[box((0,1.19,.37),(.18,.13,.05),rd=.02)],'c4c9ce',k=0,rough=.2)
    H=(0,2.42,.33); face(S,H,sk,glow=1.8,sc=1.55)
    x,y,z=H; spikes=[]
    for i in range(8):
        for j in(-1,0,1):
            t=i/7; a=V(x+j*.055,y+.13+.1*np.sin(t*3.0),z+.16-t*.42); d=V(j*.34,.95-.25*abs(j),.55-1.35*t); d/=np.linalg.norm(d); spikes.append(cone(a,a+d*(.42+.1*np.sin(i*2.3+j)),.062,.012))
    S.add('hair',spikes,'ff3fae',k=.02,glow=.75,rough=.5)
    S.add('horn',[cone((-.86,1.98,1.0),(-.86,2.02,1.28),.09,.1),cone((-.86,2.02,1.25),(-.86,2.08,1.62),.1,.27)],'ece7da',k=.02,cut=[cone((-.86,2.03,1.38),(-.86,2.1,1.75),.08,.3)],kc=.01,rough=.35); return S
C={'follower_a':(f_a,B,2600,512,.012),'follower_b':(f_b,B,2600,512,.012),'follower_c':(f_c,B,2600,512,.012),'follower_d':(f_d,B,2600,512,.012),
 'sign_a':(signed(('d9cfae','41557a','7d4f8f','beret','37424f')),((-.6,-.02,-.45),(.85,2.62,.85)),2800,512,.013),'sign_b':(signed(('57a39b','6b5a48','b3a27c','long','8a4a2c')),((-.6,-.02,-.45),(.85,2.62,.85)),2800,512,.013),
 'petitioner':(petition,B,2800,512,.012),'gus':(gus,((-.65,-.02,-.45),(.65,1.95,1.15)),7500,1024,.0085),'protester':(tank,((-1.5,-.02,-.8),(1.5,3.35,1.75)),8000,1024,.026)}
if __name__=='__main__':
    import os; os.makedirs('glb',exist_ok=True)
    for n in sys.argv[1:]: f,b,t,x,st=C[n]; bake(f(),*b,t,x,f'glb/{n}.glb',step=st)
