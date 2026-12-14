"""Build the articulated regular in millimetres. Output is a standard editable GLB.
Requires Python 3, numpy and scipy. Head geometry derived from portrait.obj (CC0).
"""
from pathlib import Path
import math, struct, json
import numpy as np
from scipy.interpolate import PchipInterpolator
from scipy.spatial.transform import Rotation
from functools import lru_cache

ROOT=Path(__file__).resolve().parents[2]
PI=math.pi
A=np.asarray
parts={}
def select(name):
    global bucket
    bucket=parts.setdefault(name,[])
def unit(v):
    return v / np.maximum(1e-10,np.linalg.norm(v,axis=-1,keepdims=True))
@lru_cache(None)
def rgb(s):
    return np.array([int(s[i:i+2],16) for i in (0,2,4)],float)/255
def paint(col,n):
    return np.broadcast_to(rgb(col) if isinstance(col,str) else col,(n,3)).copy()
def mix(base,color,amount):
    return base+(rgb(color)-base)*np.clip(A(amount),0,1)[...,None]
def add(v,f,c):
    v=A(v,dtype=float).reshape(-1,3)
    f=A(f,dtype=int).reshape(-1,3)
    bucket.append((v,f,paint(c,len(v))))
def shell(v,col,reverse=False,closed=True):
    m,n,_=v.shape
    i,j=np.meshgrid(np.arange(m-1),np.arange(n if closed else n-1),indexing='ij')
    a=i*n+j
    b=i*n+(j+1)%n
    f=np.stack([a,b,a+n,b,b+n,a+n],axis=-1).reshape(-1,3)
    if callable(col): col=col(v).reshape(-1,3)
    add(v,f[:,::-1] if reverse else f,col)
def spline(points,n):
    return PchipInterpolator(np.arange(len(points)),points)(np.linspace(0,len(points)-1,n))
def spow(v,p):
    return np.sign(v)*np.abs(v)**p
def turn(v,rot):
    return v @ Rotation.from_euler('xyz',rot,degrees=True).as_matrix().T
def rings(seq,col,n=24,p=1,fn=None,sub=1):
    # Height, X and Z radii, Z offset, X offset.
    seq=[list(r)+[0]*(5-len(r)) for r in seq]
    if sub>1: seq=spline(seq,(len(seq)-1)*sub+1)
    y,w,d,z,x=A(seq,dtype=float).T[:,:,None]
    t=np.arange(n)*2*PI/n
    v=np.stack([x+w*spow(np.sin(t),p),y+0*t,z+d*spow(np.cos(t),p)],-1)
    if fn: v=fn(v,t)
    shell(v,col)
def ell(pos,r,col,rot=(0,0,0),n=14,m=9,p=1):
    a=np.linspace(-PI/2,PI/2,m)[:,None]
    t=np.arange(n)*2*PI/n
    v=np.stack([np.cos(a)*np.sin(t),np.sin(a)+0*t,np.cos(a)*np.cos(t)],-1)
    shell(turn(spow(v,p)*r,rot)+pos,col)
def cord(path,r,col,n=7,samples=0,axis=(0,0,1),loop=False):
    path=A(path,dtype=float)
    radii=np.broadcast_to(r,(len(path),))
    if samples:
        path=spline(path,samples)
        radii=spline(radii,samples)
    if loop:
        path=np.concatenate([path,path[:1]])
        radii=np.r_[radii,radii[0]]
    tang=unit(np.gradient(path,axis=0))
    if loop: tang[-1]=tang[0]=unit(path[1]-path[-2])
    h=unit(np.cross(tang,axis))
    k=unit(np.cross(h,tang))
    t=np.arange(n)*2*PI/n
    v=path[:,None,:]+radii[:,None,None]*(np.sin(t)[:,None]*h[:,None,:]+np.cos(t)[:,None]*k[:,None,:])
    shell(v,col)
def save(filename='regular.glb',shoulder=.194,neck=.018,targets=None,head_height=.588):
    gltf={'asset':{'version':'2.0','generator':'Ryabina atelier'},'nodes':[],'meshes':[],'scenes':[{'nodes':[]}],'scene':0,
          'materials':[{'name':'Dyed surfaces','pbrMetallicRoughness':{'metallicFactor':0,'roughnessFactor':0.79}}],
          'buffers':[],'bufferViews':[],'accessors':[]}
    data=bytearray()
    def entry(arr,typ,component=5126):
        while len(data)%4: data.append(0)
        raw=arr.tobytes()
        i=len(gltf['accessors'])
        gltf['bufferViews'].append(dict(buffer=0,byteOffset=len(data),byteLength=len(raw)))
        entry=dict(bufferView=i,componentType=component,count=len(arr),type=typ)
        if typ=='VEC3':
            entry['min']=arr.min(0).tolist()
            entry['max']=arr.max(0).tolist()
        if component==5121: entry['normalized']=True
        gltf['accessors'].append(entry)
        data.extend(raw)
        return i
    total=0
    for name,pieces in parts.items():
        v=np.vstack([i[0] for i in pieces])
        c=np.vstack([i[2] for i in pieces])
        offset=np.cumsum([0]+[len(i[0]) for i in pieces])
        f=np.vstack([i[1]+offset[j] for j,i in enumerate(pieces)])
        def normals(points,indices):
            a,b,d=points[indices].transpose(1,0,2)
            norm=np.cross(b-a,d-a)
            good=np.linalg.norm(norm,axis=1)>1.e-7
            summed=np.zeros_like(points)
            norm=unit(norm[good])
            for group in indices[good].T: np.add.at(summed,group,norm)
            normal=unit(summed)
            normal[np.linalg.norm(normal,axis=1)<0.1]=(0,1,0)
            return indices[good],normal
        f,normal=normals(v,f)
        assert np.isfinite(v).all() and len(v)<65535
        # Linear vertex colours for glTF, preserve dark shades using float precision.
        c=np.clip(c,0,1)
        c=np.where(c<.04045,c/12.92,((c+.055)/1.055)**2.4)
        attrs={'POSITION':entry((v/1000).astype('<f4'),'VEC3'),'NORMAL':entry(normal.astype('<f4'),'VEC3'),'COLOR_0':entry(c.astype('<f4'),'VEC3')}
        index=entry(f.reshape(-1).astype('<u2'),'SCALAR',5123)
        idx=len(gltf['nodes'])
        gltf['scenes'][0]['nodes'].append(idx)
        gltf['nodes'].append(dict(mesh=idx,name=name))
        gltf['meshes'].append(dict(name=name,primitives=[dict(attributes=attrs,indices=index,material=0)]))
        if targets and name in targets:
            key,positions=targets[name]
            dest=v.copy()
            dest[-len(positions):]=positions
            _,n=normals(dest,f)
            mesh=gltf['meshes'][-1]
            mesh.update(weights=[0.0],extras={'targetNames':[key]})
            mesh['primitives'][0]['targets']=[{
                'POSITION':entry(((dest-v)/1000).astype('<f4'),'VEC3'),
                'NORMAL':entry((n-normal).astype('<f4'),'VEC3')}]
        total+=len(f)
    # Rest pose for standalone editors. Runtime instancing reads the meshes only.
    indices={n['name']:i for i,n in enumerate(gltf['nodes'])}
    nodes=gltf['nodes']
    def joint(name,parent,pos,rot=(0,0,0),instance=None):
        i=indices[name]
        if instance:
            nodes.append(dict(name=instance,mesh=i))
            i=len(nodes)-1
            indices[instance]=i
        if parent:
            nodes[indices[parent]].setdefault('children',[]).append(i)
        nodes[i].update(translation=list(pos),rotation=Rotation.from_euler('xyz',rot,degrees=True).as_quat().tolist())
    joint('jacket',None,[0,.924,0])
    joint('Portrait','jacket',[0,head_height,neck])
    joint('Eyes','Portrait',[0,.132,0])
    joint('sleeve','jacket',[-shoulder,.498,0],[-8,0,-10])
    joint('sleeve','jacket',[shoulder,.498,0],[-4,0,8],'sleeveB')
    joint('grip','sleeve',[0,-.283,0],[0 if targets else -12,0,0])
    joint('payment','sleeveB',[0,-.283,0],[0 if targets else -14,0,0])
    if targets: joint('card','payment',[-.074,-.378,.017],[-15,0,76])
    else: joint('card','payment',[.043,-.367,.023],[0,0,76])
    if 'bag' in indices: joint('bag',None,[-.294,.835,.163])
    if 'watch' in indices:
        joint('watch','grip',[0,-.256,0],[0,-90,0])
        joint('HourHand','watch',[0,0,.0381],[0,0,146])
        joint('MinuteHand','watch',[0,0,.0386],[0,0,42])
    joint('pants',None,[-.092,.911,0])
    joint('pants',None,[.092,.911,0],instance='pantsB')
    joint('shin','pants',[0,-.431,0])
    joint('shin','pantsB',[0,-.431,0],instance='shinB')
    gltf['scenes'][0]['nodes']=[indices[name] for name in ['jacket','pants','pantsB','bag'] if name in indices]
    while len(data)%4: data.append(0)
    gltf['buffers'].append(dict(byteLength=len(data)))
    meta=json.dumps(gltf,separators=(',',':')).encode()
    meta+=b' '*(-len(meta)%4)
    scene=struct.pack('<4sIIII',b'glTF',2,28+len(meta)+len(data),len(meta),0x4e4f534a)+meta+struct.pack('<II',len(data),0x004e4942)+data
    (ROOT/'art/characters'/filename).write_bytes(scene)
    print(len(parts),'meshes',total,'triangles',len(scene),'bytes')

SKIN='d9a080'
def face():
    select('Portrait')
    v,f=base_face()
    x,y,z=v.T.copy()
    u=np.abs(x)
    front=np.clip((z-42)/35,0,1)
    def g(cx,cy,w,h):
        return front*np.exp(-((u-cx)/w)**2-((y-cy)/h)**2)
    # A softer jaw, a little fullness through the cheek and a slight asymmetric smile.
    v[:,0]*=1+.101*g(44,61,32,49)+.042*g(61,108,22,18)
    v[:,1]+=6.1*g(24,64,13,12)+2*g(36,103,17,17)+.7*np.sign(x)*g(25,65,11,11)+5.5*g(0,20,45,24)
    v[:,2]+=4.8*g(39,94,23,19)+1.9*g(49,62,18,24)-3.5*g(0,96,11,14)-2.5*g(22,65,10,9)-3*g(0,28,21,19)
    v[:,1]+=np.clip((y-158)/90,0,1)*-4
    c=paint(SKIN,len(v))
    c=mix(c,'ae6757',.36*g(58,85,27,41)+.29*np.clip((u-69)/13,0,1))
    c=mix(c,'f8c3a0',.38*g(18,107,39,42)+.45*g(0,167,47,19)+.34*g(0,38,27,14))
    c=mix(c,'bd5252',.41*g(41,104,23,14)+.26*g(5,95,10,7)+.21*g(16,87,9,7))
    c=mix(c,'8c4741',.59*g(8,88,5,3)+.21*g(30,119,19,6)+.31*g(32,138,20,11))
    c=mix(c,'8f4b39',.2*g(25,80,4,8)+.22*g(32,65,4,10)+.25*g(0,52,16,5))
    c=mix(c,'6b3b37',.27*g(30,124,17,4)+.34*g(31,143,17,6)+.26*g(46,132,5,3))
    c=mix(c,'70342c',.48*((y<93)&(y>83)&(z>117)&(u<15))*np.clip((129-z)/8,0,1))
    lip=np.exp(-((y-64.3)/(7.4*np.maximum(0.16,1-(u/26)**2)))**4)*(u<26)*front
    c=mix(c,'a34e49',.92*lip)
    c=mix(c,'73403b',.86*g(0,63,25,1.9)+.59*g(22,63,5,3))
    c=mix(c,'de8773',.66*g(4,58.4,12,2.4))
    c=mix(c,'905847',.64*np.clip((62-y)/48,0,1)*(1-front))
    c=mix(c,'895743',.45*g(10,203,75,23))
    c=mix(c,'965b48',.21*g(25,79,3,7)+.21*g(32,68,2,8)+.22*g(32,120,14,2.4)+.20*g(51,131,8,2))
    add(v,f,c)
    # Warm mouth seam and shallow creases beside the smile.
    cord([(-23,69.2,111),(-17,67,117),(-10,65.1,121.8),(0,64,124.4),(10,65.7,121.8),(17,68,117),(23,70.5,111)],
         [.2,.52,.7,.76,.7,.52,.18],'793d37',6,32)
    for d in [-1,1]:
        ell((d*8,88,129.1),(3.8,1.15,1.05),'9e5648',(0,0,d*16),n=10,m=5)
        # Eyelid fills the orbital socket when blinking.
        ell((d*32,132,103.1),(16.3,7.8,6.65),'bd8266',(0,d*7,0),n=22,m=11)
        cord([(d*18,127.6,109.2),(d*25,124.3,109.1),(d*32,123.4,108.65),(d*41,125,105.5),(d*46,127,103.9)],[.09,.36,.48,.36,.06],'b57a64',6,16)
        cord([(d*12,154,118),(d*21,156,116.3),(d*32,157.5,113.3),(d*40,156,109),(d*49,151,102),(d*54,147,98)],
             [.55,2.25,2.12,1.9,1.14,.12],'786256',9,21)
        ell((d*78.2,90,35.6),(5,5.1,4.7),'c38b50')
        ell((d*79.2,84.8,36.1),(4.1,5.8,4.1),'f8ebcd')
        ell((d*78.2,86.4,40.2),(1,1,.6),'fffbea',n=8,m=5)
    eyes()
    select('Portrait')
    # Fine acetate frame, curved temples with brass fittings.
    for d in [-1,1]:
        t=np.arange(48)*PI/24
        x=35.1+25.52*spow(np.cos(t),.83)+1.67*np.sin(t)
        y=131.6+17.85*spow(np.sin(t),.76)+.059*(x-34)
        z=125.9-.154*(x-34)-.0023*(x-34)**2
        cord(np.stack([d*x,y,z],-1),1.54+.51*np.sin(t),'51302a',n=9,loop=True)
        cord([(d*59,140,121),(d*67,140,118),(d*71,139,92),(d*78,134,48),(d*79,127,28),(d*78,117,18)],
             [1.4,2.35,1.36,1.35,1.8,.4],'51302a',8,20,axis=(0,1,0))
        ell((d*63,140,120.46),(2.8,1.6,1.1),'cc9859',n=10,m=5)
        ell((d*10,127,121.4),(1.6,4.4,4.4),'b98766',(5,0,-12*d),n=9,m=7)
    cord([(-10.8,136,128.8),(-7,138,129.5),(0,139,130),(7,138,129.5),(10.8,136,128.8)],1.26,'9a6a43',8,13)

def hair():
    select('Portrait')
    dark='646263'
    steel='a4a19d'
    light='c4c2bd'
    # Scalp following the temples and occipital bone.
    t=np.arange(60)*PI/30
    phi=np.arccos(np.cos(t))
    low=np.interp(phi,[0,.36,.83,1.15,1.41,1.70,2.13,PI],[190,196,174,128,140,132,78,67])
    a=np.linspace(np.arcsin((low-159)/109),PI/2,15)
    r=1+0.013*np.sin(15*t+3.1*a)
    v=np.stack([89*r*np.cos(a)*np.sin(t),159+109*r*np.sin(a),20+113*r*np.cos(a)*np.cos(t)],-1)
    c=np.broadcast_to(rgb(dark),v.shape)
    c=mix(c,light,.17+.33*np.cos(t*14+4*a)**2+.21*np.sin(a))
    shell(v,lambda v:c)
    def lock(path,rs,base=steel,highlight=light):
        P=spline(path,15)
        R=spline(rs,15)
        normal=unit(P-[0,155,22])
        tangent=unit(np.gradient(P,axis=0))
        cross=unit(np.cross(tangent,normal))
        normal=unit(np.cross(cross,tangent))
        t=np.arange(10)*PI/5
        points=P[:,None]+(R[:,None,None]*(np.sin(t)[:,None]*cross[:,None]+.75*np.cos(t)[:,None]*normal[:,None]))
        shade=(np.cos(t)[None,:]*.26+.26)*(.76+.24*np.sin(np.linspace(0,PI,15))[:,None])
        shell(points,lambda v:mix(rgb(base),highlight,shade))
        for amt,col in [(-.42,highlight),(.26,'c3bfb9')]:
            strand=P+R[:,None]*(cross*amt+.765*normal*math.sqrt(1-amt*amt))
            cord(strand,.08+np.sin(np.linspace(0,PI,len(P)))*.98,col,5,axis=(0,1,0))
    lock([(35,208,108),(-3,206,117),(-45,200,101),(-72,187,68),(-83,163,26),(-74,154,-18),(-43,156,-67)],[2,17,20,19,10,9,2])
    lock([(34,212,105),(-9,224,105),(-47,222,84),(-74,209,46),(-79,182,2),(-51,165,-51),(-9,159,-88)],[3,15,20,16,14,10,2],'8a8886')
    lock([(34,219,94),(-1,246,74),(-42,242,37),(-62,222,7),(-62,196,-34),(-25,173,-74)],[3,14,18,14,12,4])
    lock([(34,213,101),(54,193,96),(76,173,68),(83,149,32),(76,146,-14),(41,147,-72)],[2,13,16,9,10,3])
    lock([(34,215,100),(52,218,87),(73,203,50),(82,182,9),(62,162,-45),(28,153,-87)],[2,12,14,13,10,2],'8b898a')
    for d in [-1,1]:
        lock([(d*63,186,83),(d*73,162,65),(d*74,138,56),(d*74,124,50)],[7,10,5,.15],'929292')
        lock([(d*35,221,90),(d*49,238,55),(d*49,236,-23),(d*33,205,-65),(d*8,169,-87)],[3,14,18,11,3],'8f8e8d')
        lock([(d*72,128,-5),(d*69,119,-31),(d*48,119,-62),(d*28,147,-84)],[1,8,11,3],'868582','c0beba')
        # Side comb behind the ear.
        lock([(d*63,193,78),(d*82,173,53),(d*88,156,20),(d*81,149,-21),(d*49,154,-65),(d*24,158,-87)],[3,12,10,12,11,4],'858382')
    # Coiled bun, with a tucked pin.
    ell((0,155,-96),(60,50,45),'858382',n=24,m=14)
    for i in range(5):
        angle=i*1.25
        ell((29*math.cos(angle),154+23*math.sin(angle),-109),(28,34,32),['888784','979391','9c9794'][i%3],(0,0,i*72+24),n=17,m=11)
    t=np.linspace(0,PI*3.25,45)
    cord(np.stack([np.cos(t)*(59-4*t),155+np.sin(t)*(51-4*t),-118-2.7*t],-1),np.linspace(3,1,45),'a7a5a2',7)
    cord([(-55,170,-106),(-10,160,-107),(57,135,-92)],2,'856047')
    ell((-55,170,-106),(5.4,5.4,5.4),'d6af6b')

WOOL='34505a'
HEM='273e49'
SILK='942f3e'
def coat():
    select('jacket')
    # The same cross-sections drive both the garment and its pattern pieces.
    form=A([(-164,1,1,-9),(-162,220,163,-9),(-157,229,169,-9),(-132,228,167,-8),
            (8,218,156,-4),(104,209,148,-3),(212,187,136,1),(255,185,136,4),
            (298,190,146,11),(365,197,158,19),(405,198,150,15),(476,202,128,5),
            (501,203,123,3),(530,195,114,1),(553,161,107,0),(573,92,91,0),(585,51,57,0),(587,3,3,0)])
    def folds(v,t):
        y=v[:,:,1]
        a=np.sin(7*t+0.006*y)*3+np.cos(13*t-0.007*y)*2
        v[:,:,2]+=a*np.cos(t)*np.clip((220-y)/300,0,1)
        return v
    def dye(v):
        x,y,z=v.transpose(2,0,1)
        shade=.38*np.clip((abs(x)-132)/60,0,1)*np.exp(-((y-310)/220)**2)+.36*np.clip((y-418)/121,0,1)
        shade+=.16*np.exp(-((y-255)/52)**2)+.24*np.exp(-((y+154)/19)**2)
        return mix(rgb(WOOL),'0e202e',shade)
    rings(form,dye,44,.89,folds,2)
    rings([(500,63,61,12),(580,45,43,13),(606,37,35,18),(624,31,30,19),(650,1,1,20)],'b7775e',24)
    def front(x,y):
        w,d,z=(np.interp(y,form[:,0],a) for a in form[:,1:].T)
        return z+d*np.maximum(0,1-np.abs(x/w)**(2/.89))**(.89/2)
    def band(seq,color,rise,rounding,n=7):
        y,l,r=A(seq).T
        x=np.linspace(l,r,n).T
        y=y[:,None]*np.ones_like(x)
        v=np.stack([x,y,front(x,y)+rise+rounding*np.sin(np.linspace(0,PI,n))],-1)
        shell(v,color,closed=False)
        return v
    panel=band([(-157,41,57),(-134,41,57),(8,40,56),(104,40,56),(210,40,56),(255,40,56),(297,39,55),(320,31,46)],HEM,4,0)
    cord(panel[:,0],2.35,'45626a')
    # Two lines of horn buttons and angled pocket welts.
    for d in [-1,1]:
        for y in [27,143,259]:
            x=35*d
            z=front(x,y)
            ell((x,y,z+6),(11.8,11.8,4.7),'192832',n=14,m=6)
            ell((x,y,z+9),(10.1,10.1,3.8),'ab7951',n=14,m=6)
            ell((x,y,z+11.7),(7.3,7.3,1.9),'543937',n=12,m=5)
            cord([(x-2.7,y+1,z+13.8),(x+2.7,y-1,z+13.8)],.97,'d9b786',5)
        for w,color,h in [(14,'1b313c',5),(10,'43616a',8)]:
            band([(y,x*d-w,x*d+w) for x,y in [(171,11),(162,42),(149,78),(136,113),(114,157)]],color,h,3,5)
        # Broad notched lapels. The crease at the notch is a real edge.
        def mirror(rows):
            return [(y,l,r) if d==1 else (y,-r,-l) for y,l,r in rows]
        lapel=band(mirror([(277,9,15),(296,11,26),(332,20,53),(365,32,79),(405,41,109),
                           (439,54,135),(464,64,151),(470,65,123),(476,65,92)]),'48646c',9,8)
        cord(lapel[:,0 if d==1 else -1],2.6,'203c46',7)
        cord(lapel[:,-1 if d==1 else 0],1.7,'536d74',6)
        top=band(mirror([(467,78,94),(478,70,146),(501,69,137),(530,66,117),(553,64,100),(567,65,82)]),'415d65',12,9)
        cord(top[:,-1 if d==1 else 0],2,'577178',6)
    # A small old brass brooch.
    x,y=-89,424
    z=front(x,y)+20
    cord([(x-9,y-12,z),(x+6,y+11,z+4)],1.2,'c4944f',6)
    for dx,dy,angle in [(-6,1,18),(3,-5,-63),(4,7,-24)]:
        ell((x+dx,y+dy,z+dx*.38+2),(3.8,7.5,2.1),'d5ad6a',(0,-21,angle),n=9,m=5)
    # Burgundy scarf, its ends hang down over the closure.
    def spiral(v,t):
        v[:,:,1]+=11*np.cos(t+2.03)+6*np.sin(2*t+v[:,:,1]/38)
        v[:,:,1]-=18*np.maximum(0,np.cos(t))
        return v
    rings([(467,61,76,15),(478,95,118,22),(490,117,131,21),(508,127,131,18),
           (538,130,126,17),(549,123,122,13),(553,121,118,12),(561,129,121,12),
           (583,129,117,11),(609,117,112,7),(628,94,97,5),(635,71,79,6),(627,42,49,11)],'822c3a',36,.96,spiral,2)
    for y,r,d,z,col,w in [(510,130,132,18,'c67566',5),(521,132,131,17,'e6b99b',2),(586,129,117,11,'c66a5a',3)]:
        rings([(y,r,d,z),(y+w,r,d,z)],col,36,.96,spiral)
    ell((-24,501,138),(62,36,26),'882c3e',(-4,-9,17),n=20,m=9)
    def tassel(y):
        return [y,46,16,np.interp(y,[313,365,405,476,529],[174,191,185,158,150]),
                np.interp(y,[313,404,529],[29,7,-41])]
    def waves(v,t):
        v[:,:,1]+=8*np.sin(t)
        v[:,:,2]+=3*np.cos(9*t+v[:,:,1]*.03)
        return v
    rings([tassel(y) for y in [314,323,340,350,365,385,405,433,455,476,501,529]],SILK,28,.58,waves)
    for y,w,c in [(323,5,'cf786b'),(334,2,'e6b99b'),(348,3,'d79677'),(358,9,'712635'),(371,2,'ce7966')]:
        stripe=[]
        for h in [y,y+w]:
            a=tassel(h)
            a[1:3]=[47,17]
            stripe.append(a)
        rings(stripe,c,28,.58,waves)
    for i in range(-7,8):
        x=6*i
        cord([(29+x,319+x*.17,175),(30+x,311+x*.17,174),(31+x,292+3*np.cos(i*3)+x*.17,173)],
             [3.7,3.3,2],['882c3e','933140','9c3848'][i%3],6)

def sleeves():
    select('sleeve')
    def wrinkle(v,t):
        y=v[:,:,1]
        a=np.sin(t*2+y*.09)
        v[:,:,1]+=a*5*np.clip((-y-113)/91,0,1)
        return v
    rings([(-314,8,7),(-297,48,48),(-272,60,62),(-250,63,64),(-243,60,60),(-227,65,68),
           (-201,66,69),(-135,69,75),(-72,73,80),(-27,77,82),(-1,74,79),(19,64,69),
           (33,48,51),(42,28,26),(45,2,2)],WOOL,20,.96,wrinkle,2)
    for d,name in [(-1,'grip'),(1,'payment')]:
        select(name)
        rings([(-254,10,9),(-250,53,54),(-231,53,53),(-202,50,53),(-101,57,62,-4),
               (-76,58,66,-4),(-55,55,59,-3),(-46,59,61,-4),(-31,57,58,-2),
               (-16,63,64,-2),(8,60,61),(27,50,52),(43,38,38),(53,1,1)],WOOL,18,.98,wrinkle,2)
        rings([(-261,27,27),(-257,55,55),(-251,56,56),(-224,54,55),(-221,51,52)],HEM,20)
        rings([(-253,56,57),(-249,57,57)],'4a626b',20)
        for y in [-242,-214]:
            ell((d*55,y,0),(3.8,7,7),'b1875b',n=10,m=6)
        hand(d,SKIN)
    card()

def hand(d,skin,relaxed=False):
    # Wrist and palm. Fingers curl around either the handle or the card.
    rings([(-350,4,8,9,d*10),(-341,15,34,8,d*11),(-318,19,39,7,d*9),(-287,20,35,3,d*6),
           (-260,22,29,0),(-244,24,28,0),(-232,1,1,0)],skin,14,.91,sub=2)
    for f in range(4):
        z=-20+f*18
        depth=[16,6,0,4][f]
        if relaxed:
            path=[(-15,-321,z),(-17,-343+depth,z+1),(-13,-365+depth,z+2),
                  (-3,-381+depth,z+2),(9,-388+depth,z+2),(15,-388+depth,z+1)]
        elif d<0:
            path=[(-14,-321,z),(-19,-342+depth,z+1),(-10,-355+depth,z+4),(9,-357+depth,z+5),(23,-346+depth,z+6),(24,-334+depth,z+7)]
        else:
            # Curve the fingers around the narrow edge of the card.
            bend=[9,2,0,1][f]
            path=[(14,-316,z),(1,-339+bend,z),(-9,-353+bend,z+1),
                  (-5,-365+bend,z+2),(4,-370+bend,z+3),(14-bend,-370+bend,z+4)]
        cord(path,[10,9.3,9,8.35,7.7,6.6],skin,9,10)
        ell(path[-1],(6.7,7,6.8),skin,n=9,m=5)
    if d<0:
        thumb=[(0,-286,19),(11,-305,34),(13,-326,48),(12,-337,48),(5,-344,43)]
    else:
        thumb=[(0,-286,20),(-5,-306,38),(0,-331,46),(12,-344,43),(21,-351,35)]
    cord(thumb,[16,15,12,10,8.6],skin,10,11,axis=(1,0,0))
    ell(thumb[-1],(8.7,9,8.8),skin,n=10,m=6)
    ell(A(thumb[-1])+[0,1,7.2],(5.4,6,1.9),'efb49c',n=8,m=5)

def card():
    select('card')
    ell((0,0,0),(1.2,42.8,27),'266268',p=.12,n=16,m=9)
    for d in [-1,1]:
        ell((1.05*d,-29,0),(.39,2,26),'dfae73',p=.25,n=8,m=6)
    ell((-1.03,-19,8),(.46,6,4.6),'dbbb7d',p=.32,n=8,m=6)
    ell((-1.05,27,-14),(.4,5.5,5.5),'c38765',n=8,m=6)
    ell((-1.12,21,-14),(.4,5.5,5.5),'ddc592',n=8,m=6)

def trousers():
    select('pants')
    pants='2c3542'
    rings([(-492,1,1),(-478,39,47),(-451,64,72),(-424,68,76),(-397,70,78),(-370,68,73),
           (-341,73,76),(-223,82,91),(-159,70,62),(-81,65,58),(5,59,48),(22,1,1)],pants,16,.91)
    select('shin')
    rings([(-365,46,53),(-361,65,74),(-355,67,74),(-328,64,74),(-311,61,71),(-292,61,68,-3),
           (-276,58,65,-4),(-122,71,79,-8),(-69,68,76,-4),(-38,65,73),(-26,68,76),(0,68,75),(14,63,68)],pants,18,.93)
    rings([(-357,67,74),(-352,67,75)],'404957',18,.93)
    # Chestnut ankle boots with a raised heel, welt and five pairs of eyelets.
    def foot(v,t):
        v[:,:,1]+=6*np.clip((v[:,:,2]-134)/37,0,1)
        v[:,:,0]*=1+.09*np.sin((v[:,:,2]-42)/61)
        return v
    rings([(-480,1,1,-29),(-478,51,48,-29),(-452,52,48,-29)],'30282a',16,.45)
    rings([(-478,3,7,60),(-475,58,129,56),(-457,59,132,56),(-451,58,131,56),(-447,34,101,56)],'352a29',22,.68,foot)
    rings([(-457,59,132,56),(-452,59,132,56)],'aa7654',22,.68,foot)
    rings([(-452,57,130,56),(-432,57,128,56),(-418,54,119,50),(-408,53,99,31),
           (-381,50,77,5),(-353,49,61,1),(-317,48,57,-1),(-312,1,1,0)],'6b4032',22,.74,foot,2)
    for i in range(5):
        h=-410+i*9
        z=np.interp(h,[-410,-400,-381,-371],[126,104,82,78])
        for s in [-1,1]:
            ell((s*25,h,z-4),(4.5,5,4.5),'946d4d',n=7,m=5)
        cord([(-25,h,z-3),(0,h+1,z+4),(25,h,z-3)],2.3,'bd9572',6,axis=(0,1,0))

def shopper():
    select('bag')
    cloth='d8bf95'
    edging='355348'
    def denim(v,t):
        x,y,z=v.transpose(2,0,1)
        a=np.clip((y+490)/360,0,1)
        v[:,:,1]+=a*(14*np.sin(3*t-.2)+np.cos(t*7)*4)
        v[:,:,0]+=(3+3*a)*np.cos(t*6+.01*y)
        return v
    rings([(-481,1,1),(-478,59,157),(-455,71,165),(-418,75,177),(-377,73,180),
           (-292,70,181),(-212,59,177),(-176,52,171),(-140,47,165),(-139,44,163),
           (-168,45,158),(-260,57,168),(-455,62,165),(-464,1,1)],cloth,32,.54,denim)
    rings([(-484,1,1),(-482,63,158),(-465,71,167),(-443,76,176),(-410,78,180),(-395,77,182)],edging,32,.54,denim)
    rings([(-160,52,171),(-139,49,167),(-134,45,165),(-138,42,160),(-164,42,157)],'876c4d',32,.54,denim)
    for side in [-1,1]:
        cord([(side*5,0,-36),(side*5,1,0),(side*5,0,36)],7.1,edging,7,axis=(0,1,0))
        for d in [-1,1]:
            path=A([(side*x,y,d*z) for x,y,z in [(5,0,34),(12,-23,54),(35,-97,88),
                    (49,-147,96),(55,-180,98),(65,-242,98),(74,-321,98),(77,-393,98),(73,-417,98)]])
            path=spline(path,19)
            tangent=unit(np.gradient(path,axis=0))
            w=unit(np.cross([1,0,0],tangent))
            h=unit(np.cross(w,tangent))
            t=np.arange(8)*PI/4
            strip=path[:,None]+11.6*spow(np.sin(t)[:,None],.41)*w[:,None]+4.3*spow(np.cos(t)[:,None],.41)*h[:,None]
            shell(strip,edging)
            cord(path+9*w+side*4.3*h,.94,'829382',5,axis=(1,0,0))
            for y,x in [(-188,61),(-215,66)]:
                ell((side*x,y,d*98),(4,5.6,5.6),'b8874e',n=9,m=6)
    # A hand-sewn patch with a small branch. Local -X is the outside.
    ell((-77,-302,0),(4,58,50),'e1cca9',p=.41,n=16,m=9)
    cord([(-81,-335,-19),(-81,-317,-4),(-81,-296,5),(-81,-274,4)],1.9,'49614c',6,axis=(1,0,0))
    for z,y,angle in [(-14,-306,-49),(15,-317,53),(-8,-281,-46),(17,-289,47)]:
        ell((-81,y,z),(2,19,7),'547060',(angle,0,0),n=9,m=5)
    for z,y in [(10,-268),(-4,-265),(3,-277)]:
        ell((-82,y,z),(2.4,6.6,6.6),'a04039',n=10,m=6)

def base_face():
    obj=(ROOT/'art/props/portrait.obj').read_text().splitlines()
    v=np.array([list(map(float,x.split()[1:])) for x in obj if x.startswith('v ')])*1000
    f=[[int(k.split('/')[0])-1 for k in x.split()[1:]] for x in obj if x.startswith('f ')]
    f=np.array([[line[0],line[i],line[i+1]] for line in f for i in range(1,len(line)-1)])
    return v,f

def eyes(iris='676044'):
    # Separate almond-shaped eyes. A local pivot along the lid line allows a blink.
    select('Eyes')
    for d in [-1,1]:
        def eye(x,y,offset=0):
            return np.stack([d*(32+x),y+.08*x,111.67-0.017*x*x-.103*x-.032*y*y+offset],axis=-1)
        x=np.linspace(-13.8,14.4,21)
        w=np.maximum(0,1-((x-.3)/14.15)**2)**.78
        top=w*4.86
        bottom=-w*3.47
        v=eye(x+np.zeros((7,1)),np.linspace(bottom,top,7))
        shell(v,'ecdbc4',d<0,False)
        cord(eye(x,top,.09),.13+.73*w,'583c32',7)
        cord(eye(x,bottom,.01),.1+.38*w,'975f53',6)
        for radius,col,off in [(5.05,'3f3430',.15),(4.3,iris,.27),(2.58,'261e1c',.41)]:
            # Iris is clipped by the lids.
            grid=np.linspace(-radius,radius,15)[:,None]+.56
            xhalf=np.sqrt(np.clip(radius**2-(grid-.56)**2,0,None))
            xx=np.linspace(-1,1,16)*xhalf-.9
            y=np.clip(grid+0*xx,-3.22*(1-((xx-.3)/14.15)**2),4.29*(1-((xx-.3)/14.15)**2))
            shell(eye(xx,y,off),col,d<0,False)
        ell((d*31.1-1.42,1.98,112.32),(.89,.87,.41),'fff5db',n=8,m=6)

if __name__=='__main__':
    face()
    hair()
    coat()
    sleeves()
    trousers()
    shopper()
    save()
