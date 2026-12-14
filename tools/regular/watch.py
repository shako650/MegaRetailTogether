"""Generate the regular with a watch. All coordinates in mm, actor faces +Z."""
import math
import numpy as np
from model import (PI, A, select, parts, save, unit, mix, rgb, paint, base_face,
                   ell, cord, shell, rings, add, spow, spline, ROOT, card)

SKIN='c28763'
CANVAS='324559'
SEAM='202d38'

def head_with_neck():
    """Weld the 46 original neck vertices to the adjacent hm08 shoulders."""
    v,f=base_face()
    obj=(ROOT/'tools/regular/neck.obj').read_text().splitlines()
    extra=A([line.split()[1:] for line in obj if line.startswith('v ')],float)
    seam=A([line.split()[2:] for line in obj if line.startswith('# seam ')],int)-1
    assert len(seam)==46 and np.allclose(v[seam[:,1]],extra[seam[:,0]],atol=.006)
    index=np.full(len(extra),-1)
    index[seam[:,0]]=seam[:,1]
    add_mask=index<0
    index[add_mask]=len(v)+np.arange(add_mask.sum())
    quads=[index[A(line.split()[1:],int)-1] for line in obj if line.startswith('f ')]
    sf=A([[q[0],q[i],q[i+1]] for q in quads for i in range(1,len(q)-1)])
    v=np.vstack([v,extra[add_mask]])
    f=np.vstack([f,sf])
    # Ease the neck out towards the trapezius but keep the covered clavicles
    # inside the jacket. The jawline and ears retain their sculpted outline.
    x,y,z=v.T.copy()
    neck=np.clip((81-y)/50,0,1)*np.clip((72-z)/34,0,1)
    hidden=np.clip((-y-8)/49,0,1)
    v[:,0]*=1+neck*.164-hidden*.205
    v[:,2]+=neck*(3.3+.059*z)
    v[:,2]-=hidden*(.26*z+3)
    v[:,1]-=np.clip((abs(x)-53)/61,0,1)*hidden*27
    # Smooth across the old cut. Keep the recessed edge under the collar.
    edges=np.unique(np.vstack([f[:,[0,1]],f[:,[1,2]],f[:,[2,0]]]),axis=0)
    row,col=edges.T
    degree=np.maximum(1,np.bincount(row,minlength=len(v)))
    amt=neck*np.clip((y+64)/31,0,1)
    for _ in range(3):
        avg=np.zeros_like(v)
        np.add.at(avg,row,v[col])
        v+=(avg/degree[:,None]-v)*amt[:,None]*.43
    return v,f

def face():
    select('Portrait')
    v,f=head_with_neck()
    x,y,z=v.T.copy()
    u=np.abs(x)
    front=np.clip((z-35)/37,0,1)
    def g(cx,cy,w,h):
        return front*np.exp(-((u-cx)/w)**2-((y-cy)/h)**2)
    # A wider lower jaw and heavier brow, slight asymmetry to the bridge.
    v[:,0]*=1+.132*g(40,48,44,32)+.096*g(17,29,25,16)+.085*g(10,94,12,16)+.046*g(56,112,25,24)
    v[:,0]+=1.26*g(0,104,10,19)
    v[:,1]+=6.7*g(3,27,27,19)-2.5*g(30,38,12,17)+3.2*g(24,62,11,8)+.59*np.sign(x)*g(25,60,8,7)
    v[:,2]+=-1.6*g(0,32,28,17)+3.6*g(37,94,25,24)+2.8*g(15,152,29,9)+2.1*g(4,96,10,15)-1.5*g(29,78,11,23)
    v[:,1]-=5*np.clip((y-176)/70,0,1)
    c=paint(SKIN,len(v))
    c=mix(c,'e1a379',.44*g(20,174,42,19)+.45*g(0,108,14,26)+.27*g(39,112,29,24)+.26*g(15,40,28,13))
    c=mix(c,'984d38',.32*g(46,102,24,16)+.24*g(0,93,13,10)+.27*(u>72))
    c=mix(c,'542f29',.28*g(35,137,19,9)+.36*g(33,123,14,4)+.43*g(47,131,5,4)+.26*g(31,118,17,4))
    c=mix(c,'65392e',.25*g(25,77,5,14)+.29*g(0,54,18,5)+.39*g(9,88,7,3))
    # Beard shadow follows the mandible, fading under the cheekbones.
    hairline=np.interp(u,[0,16,24,35,48,58,66,74],[51,50,59,68,81,91,112,146])
    lower=np.clip((hairline-y+7)/16,0,1)
    moustache=np.clip((81-y)/7,0,1)*np.clip((28-u)/6,0,1)*np.clip((y-68)/5,0,1)
    beard=np.maximum(lower,moustache)*np.clip((z-23)/38,0,1)
    shade=.57+.023*np.sin(1.7*x+1.6*y)*np.sin(.79*y)
    c=mix(c,'403535',beard*shade)
    c=mix(c,'58372d',.29*g(0,77,20,5)+.25*g(39,118,15,2)+.18*g(24,76,3,7)+.21*g(48,130,6,2)+.035*g(20,165,25,2)+.034*g(16,177,36,2))
    # A softer shadow under the jaw, a warm reflected light over the neck.
    neck=np.clip((76-y)/51,0,1)*(1-front)
    c=mix(c,'874e39',neck*(.18+.28*np.clip((z+35)/67,0,1)))
    c=mix(c,'673b30',neck*np.clip((5-y)/39,0,1)*.86)
    c=mix(c,'d79773',.22*neck*np.exp(-((u-34-.31*y)/10)**2))
    lip=np.exp(-((y-64)/(7*np.maximum(.18,1-(u/26)**2)))**4)*(u<26)*front
    c=mix(c,'915343',lip*.89)
    c=mix(c,'4d2924',g(0,63,26,1.9)+.48*g(22,63,6,3))
    c=mix(c,'be7461',.58*g(3,59,13,2.1))
    # Leave space for the hair cap, without changing the forehead.
    crown=np.clip((y-189)/25,0,1)
    v[:,2]-=np.clip((z-76)/15,0,1)*crown*3
    v[:,0]*=1-.054*crown
    # Close and soften the corners of the lips.
    v[:,1]+=.45*np.tanh(63.3-y)*g(0,63,29,2.4)
    v[:,2]-=1.1*g(1,63,21,6)
    c=mix(c,'90503b',.37*g(0,93,15,7))
    c=mix(c,'733c2c',.66*((y<93)&(y>83)&(z>117)&(u<15))*np.clip((129-z)/8,0,1))
    add(v,f,c)
    ell((0,64,108),(26,6,9),'643d34',n=24,m=8)
    cord([(-25,66.4,111),(-19,65,116),(-10,63.7,121.7),(0,63,125),(10,64,121.7),(19,66,116),(25,67.1,111)],
         [.3,.68,.78,1.17,.84,.69,.22],'874837',7,32)
    for d in (-1,1):
        ell((d*8+1,87,130.3),(3.8,1,1.05),'754636',(0,0,d*16),n=10,m=5)
        ell((d*32,132,103.1),(16.4,8,6.65),'ab6e52',(0,d*7,0),n=22,m=11)
        cord([(d*17,128,110),(d*24,124,109),(d*32,123,108.9),(d*41,125,105),(d*46,127,103)],[.18,.44,.53,.42,.12],'a46950',6,14)
        # A low, shallow bow. Taper the ends into the brow ridge.
        r=.67*d
        brow=spline([(d*11,151+r,119.7),(d*18,152+r,120.1),(d*31,155+r,116),(d*42,154.6,110.3),
                 (d*50,152,104),(d*56,148,97)],26)
        width=spline([.6,3.35,3.1,2.8,1.72,.1],26)
        for k in [-.8,-.4,0,.4,.8]:
            path=brow+np.stack([width*k*d,width*k,np.sqrt(1-k*k)*width*.65],1)
            cord(path,.05+width*.29,'503a30' if k>.4 else '3b2b26',6)
    gaze(False)

def gaze(down):
    select('LookDown' if down else 'Eyes')
    for d in [-1,1]:
        def eye(x,y,offset=0):
            return np.stack([d*(32+x),y+.041*x,111.74-.017*x*x-.103*x-.032*y*y+offset],axis=-1)
        x=np.linspace(-13.7,14,24)
        w=np.maximum(0,1-((x-.3)/14.15)**2)**.78
        top=w*4.85
        bottom=-w*3.47
        shell(eye(x+np.zeros((7,1)),np.linspace(bottom,top,7)),'deceb6',d<0,False)
        cord(eye(x,top,.26),.12+1.04*w,'51332a',8)
        cord(eye(x,bottom,.13),.05+.48*w,'905345',6)
        for radius,col,off in [(6.13,'382a26',.15),(5.15,'705038',.28),(3.12,'201b1a',.43)]:
            grid=np.linspace(-radius,radius,15)[:,None]+.59
            xhalf=np.sqrt(np.clip(radius**2-(grid-.59)**2,0,None))
            xx=np.linspace(-1,1,16)*xhalf-.4
            yy=np.clip(grid-2.52*down+0*xx,-3.22*(1-((xx-.3)/14.15)**2),4.21*(1-((xx-.3)/14.15)**2))
            shell(eye(xx,yy,off),col,d<0,False)
        ell((d*31.6-1.57,1.94-2.52*down,112.32),(.89,.87,.41),'fff5db',n=8,m=6)

def haircut():
    select('Portrait')
    # A continuous cut, following a short side part and tapered at the temples.
    t=np.arange(168)*2*PI/168
    phi=np.arccos(np.cos(t))
    low=np.interp(phi,[0,.25,.52,.65,.76,.93,1.04,1.13,1.20,1.26,1.33,1.45,1.63,1.84,2.12,2.55,PI],
                  [199,201,206,204,192,185,173,149,119,118,148,154,151,115,78,65,63])
    low+=2.2*np.sin(t*4+.75)+1.85*np.sin(t*11)+.71*np.cos(23*t)
    a=np.linspace(np.arcsin((low-158)/107),PI/2,36)
    x=85*np.cos(a)*np.sin(t)
    y=158+107*np.sin(a)
    z=20+107*np.cos(a)*np.cos(t)
    front=np.clip((z-6)/81,0,1)
    crown=np.clip((y-174)/34,0,1)
    # Hair sweeps diagonally across the crown, with a valley at the part.
    part=x+38-.25*(y-202)
    fan=y-.36*x+.003*x*x-.18*z+2.9*np.sin(.043*x+.031*y)
    sweep=np.sin(fan*.28)+.52*np.sin(fan*.57+.05*x+1.8)
    taper=np.cos(.20*y-.135*z+np.sin(.065*y+.057*z))+.45*np.sin(.54*y-.17*z+.12*x)
    strands=sweep*crown*front+taper*(1-crown*front)
    lift=np.exp(-((x-8)/55)**2-((y-237)/38)**2)*front
    valley=np.exp(-(part/6)**2)*front*crown
    roll=np.clip((y-low+1.4)/14,0,1)
    amount=(.66*strands+15*lift-5*valley)*roll*np.clip((265-y)/13,0,1)
    amount-=4*(1-roll)
    normal=unit(np.stack([x,y-158,z-20],-1))
    v=np.stack([x,y,z],-1)+amount[:,:,None]*normal
    c=mix(rgb('251e1d'),'70554a',.29+.078*strands+.19*lift-.44*valley)
    grey=np.exp(-((phi-1.39)/.48)**2-((y-155)/39)**2)
    c=mix(c,'aaa19a',grey*(.67+.20*strands))
    rim=v[0].copy()
    rim[:,0]*=.81
    rim[:,2]=20+(rim[:,2]-20)*.77
    rim[:,1]+=2
    shell(np.vstack((rim[None],v)),lambda _:np.vstack((c[0:1]*.82,c)))
    # Combed locks, each defined on the scalp so both ends disappear into it.
    from scipy.spatial import cKDTree
    ctr=A([0,158,20])
    tree=cKDTree(unit(v.reshape(-1,3)-ctr))
    def lock(path,w,bump,tint):
        q=unit(spline(path,26)-ctr)
        dist,idx=tree.query(q,6)
        weights=1/(.00003+dist**2)
        weights=weights/weights.sum(1,keepdims=True)
        length=(np.linalg.norm(v.reshape(-1,3)[idx]-ctr,axis=2)*weights).sum(1)
        core=ctr+(length[:,None]-2.1)*q
        across=unit(np.cross(q,np.gradient(core,axis=0)))
        along=np.linspace(0,1,len(q))[:,None]
        width=w*np.sin(PI*along)**.6
        angle=np.arange(12)*PI/6
        cross=(width*np.sin(angle))[:,:,None]*across[:,None]
        height=(width*bump*np.cos(angle))[:,:,None]*q[:,None]
        strand=core[:,None]+cross+height
        dy=mix(rgb(tint),'967661',(.05+.18*np.cos(angle))*np.sin(PI*along))
        shell(strand,lambda _:dy,True)
    lock([(-43,207,102),(-20,211,118),(13,218,122),(48,223,99),(70,217,46),(78,184,-9)],12,.32,'382d26')
    lock([(-41,213,101),(-19,223,116),(13,234,103),(50,234,71),(69,219,17),(76,173,-19)],13,.31,'392d29')
    lock([(-40,225,89),(-7,244,99),(35,248,69),(65,227,29),(74,197,-26)],11,.29,'352822')


def palm(side,pinch=False,curl=False):
    """Pose the cropped CC0 hand around five chains, in forearm coordinates."""
    from scipy.spatial.transform import Rotation
    data=(ROOT/'tools/regular/palm.obj').read_text().splitlines()
    def values(prefix):
        return A([[float(x) for x in line.split()[-3:]] for line in data if line.startswith(prefix)])
    v=values('v ')
    f=values('f ').astype(int)-1
    joints=values('# joint').reshape(5,4,3)
    # Position of each knuckle, first bend, last bend and tip. Keep the
    # little finger closer to the palm than the index in the resting pose.
    target=A([
       [[-14,-33,22],[-22,-53,36],[-31,-82,44],[-38,-104,40]],
       [[  0,-97,25],[ -3,-122,27],[-17,-140,28],[-37,-150,27]],
       [[  0,-96, 2],[ -6,-128, 3],[-23,-144, 5],[-45,-151, 6]],
       [[  1,-91,-18],[-7,-118,-18],[-25,-132,-16],[-46,-138,-14]],
       [[  0,-82,-36],[-10,-102,-37],[-20,-112,-36],[-37,-118,-33]]],float)
    if curl:
        target[:]=[
           [[-14,-33,22],[-22,-53,36],[-40,-78,36],[-58,-94,28]],
           [[0,-96,24],[-13,-118,23],[-34,-121,22],[-51,-108,22]],
           [[0,-96,3],[-19,-122,3],[-42,-124,3],[-61,-109,4]],
           [[1,-91,-18],[-16,-113,-17],[-38,-115,-16],[-58,-102,-16]],
           [[1,-82,-36],[-14,-98,-36],[-29,-98,-35],[-43,-89,-33]]]
        target=target*.93+.07*joints
    if pinch:
        target[:]=[
           [[-17,-34,22],[-29,-57,35],[-47,-95,34],[-54,-123,24]],
           [[0,-96,24],[-6,-120,25],[-25,-135,24],[-47,-136,22]],
           [[0,-96,2],[-9,-126,1],[-28,-141,1],[-52,-142,2]],
           [[0,-91,-18],[-11,-116,-18],[-30,-129,-18],[-53,-129,-17]],
           [[0,-82,-36],[-11,-101,-36],[-26,-108,-35],[-42,-107,-32]]]
    a=joints[:,:-1].reshape(-1,3)
    b=joints[:,1:].reshape(-1,3)-a
    dest=target[:,:-1].reshape(-1,3)
    direction=unit(target[:,1:].reshape(-1,3)-dest)
    axis=np.cross(unit(b),direction)
    angle=np.arctan2(np.linalg.norm(axis,axis=1),(unit(b)*direction).sum(1))
    transforms=Rotation.from_rotvec(unit(axis)*angle[:,None]).as_matrix()
    local=v[:,None]-a
    along=np.clip((local*b).sum(2)/(b*b).sum(1),0,1)
    dist2=np.sum((local-along[:,:,None]*b)**2,axis=2)
    w=np.exp(-dist2/69)
    displaced=dest+np.einsum('bij,nbj->nbi',transforms,local)
    palm=np.clip((v[:,1]+97)/46,0,1)**2
    palm*=np.clip((v[:,0]+34)/18,0,1)*np.clip((45-v[:,2])/19,0,1)
    w0=palm+1.e-10
    p=((w[:,:,None]*displaced).sum(1)+w0[:,None]*v)/(w0+w.sum(1))[:,None]
    x,y,z=v.T
    p[:,0]+=(6+np.maximum(0,y)*.22)*np.clip((y+83)/59,0,1)
    p[:,0]*=1.16
    p[:,2]*=1.015+.25*np.clip((y+39)/33,0,1)
    p[:,0]*=side
    p[:,1]-=259
    tint=mix(rgb(SKIN),'925043',.23*np.clip((-y-70)/50,0,1)+.46*np.clip((y+28)/24,0,1))
    tint=mix(tint,'e8ac8b',.37*np.clip(x/12,0,1))
    if curl:return p
    if pinch:
        # Keep the inner pads on opposite faces of the 2.4 mm card, with
        # clearance around its near edge. Coordinates are local to the card.
        rot=Rotation.from_euler('YXZ',[0,-.27,1.323]).as_matrix()
        center=A([-74,-378,17])
        local=(p-center)@rot
        thumb=np.argmax(w,1)<3
        side=np.where(thumb,1,-1)
        depth=local[:,0]*side
        influence=np.clip((local[:,1]+62)/16,0,1)
        influence*=np.clip((38-np.abs(local[:,2]))/8,0,1)
        influence*=np.clip((44-np.abs(local[:,0]))/18,0,1)
        pad=np.logaddexp(0,(1.9-depth)*.55)/.55
        local[:,0]+=side*influence*pad
        # Assert clearance at every crossing of a hand triangle and card plane.
        a,b=local[f].reshape(-1,3),np.roll(local[f],1,axis=1).reshape(-1,3)
        cuts=(a[:,0]*b[:,0]<0)
        a,b=a[cuts],b[cuts]
        q=a+(b-a)*a[:,0:1]/(a[:,0:1]-b[:,0:1])
        assert not np.any((np.abs(q[:,1])<43)&(np.abs(q[:,2])<27))
        for sign in (-1,1):
            d=sign*local[:,0]
            assert np.any((np.abs(local[:,1])<41)&(np.abs(local[:,2])<26)&(d>1.3)&(d<4.2))
        return local@rot.T+center
    add(p,f if side==1 else f[:,::-1],tint)

def arms():
    select('sleeve')
    def fold(v,t):
        y=v[:,:,1].copy()
        factor=np.clip((-y-92)/105,0,1)
        v[:,:,1]+=factor*(7*np.sin(t+0.013*y)+4*np.cos(2*t-0.037*y))
        v[:,:,0]+=factor*2*np.cos(3*t+y*.012)
        return v
    def dye(v):
        x,y,z=v.transpose(2,0,1)
        return mix(rgb(CANVAS),'192432',.39*np.exp(-((y+265)/39)**2)+.32*np.exp(-((y+440)/16)**2)+.15*np.cos(x*.057+z*.022)**2)
    rings([(-460,39,39),(-447,47,51),(-437,53,56),(-425,54,55),(-417,51,54),
           (-399,55,59),(-351,59,65),(-321,61,65),(-305,59,62),(-291,62,64),
           (-282,59,61),(-264,63,64),(-243,60,62),(-232,62,65),(-222,67,69),
           (-209,62,65),(-188,66,72),(-130,67,76),(-82,70,80),(-39,69,77),
           (-9,70,74),(14,64,69),(34,52,55),(45,38,38),(53,18,16),(55,1,1)],dye,24,.97,fold,2)
    for d,name in [(-1,'grip'),(1,'payment')]:
        select(name)
        cuff=-215 if d<0 else -245
        rings([(cuff,27,29),(cuff+2,46,48),(cuff+7,48,50),(-172,50,53),
              (-161,52,55),(-151,51,53),(-143,46,48)],'29394a',24,.94,sub=2)
        for h in [cuff+6,cuff+35]:
            rings([(h,51,54),(h+1.6,51,54)],'465562',24,.94)
        ell((d*48,cuff+20,0),(3.8,7.1,7.1),'776654',n=10,m=7)
        ell((d*51,cuff+20,0),(1.6,5.1,5.1),'b8aa8a',n=10,m=7)
        if d<0:
            rings([(-241,24,29),(-236,29,33),(-222,31,34),(-192,36,41)],'99543c',22)
            rings([(-237,29,34),(-234,30,34)],'bc8157',22)
        palm(d)
    card()

def denim():
    select('pants')
    def fold(v,t):
        x,y,z=v.transpose(2,0,1).copy()
        a=np.clip((-y-189)/110,0,1)
        v[:,:,1]+=a*(8*np.sin(2*t+.025*y)+6*np.sin(t+.012*y))
        v[:,:,2]+=a*2.7*np.sin(t*5+.009*y)
        return v
    def dye(v):
        x,y,z=v.transpose(2,0,1)
        wear=.48*np.exp(-((y+306)/100)**2)*np.clip(z/80,0,1)
        wash=mix(rgb('364b63'),'8595a3',wear+.21*np.exp(-((z-12)/46)**2))
        shade=.64*np.clip((y+225)/168,0,1)+.52*np.exp(-((y+437)/51)**2)*np.clip(-z/71,0,1)
        return mix(wash,'182635',shade)
    shape=[(-834,42,50,5),(-828,61,72,5),(-817,64,74,7),(-803,65,73,4),
           (-782,60,67,0),(-765,65,70,2),(-749,60,66,2),(-733,63,69,-4),(-694,60,65,-10),
           (-584,65,79,-13),(-523,68,82,-11),(-474,67,74,-4),(-451,68,77,-1),(-424,67,76,3),
           (-408,69,76,4),(-387,67,77,1),(-370,72,80,2),(-350,69,80,2),(-315,74,87,-2),
           (-233,81,100,-7),(-156,85,105,-6),(-96,85,103,-6),(-78,80,94,-8),(-26,76,88,-8),(35,61,57,0),(49,1,1,0)]
    rings(shape,dye,28,.94,fold,2)
    # Parallel outseams and the turned hem, on the same deformed surface.
    for sign in (-1,1):
        for dx in [-4,3]:
            line=[]
            for y,w,d,z in shape[1:-2]:
                pt=A([[[float(sign*w)*1.006,y,z+dx]]])
                line.append(fold(pt,sign*PI/2)[0,0])
            cord(line,1.3,'2a3e52' if dx<0 else '526173',5,axis=(1,0,0))
    rings([(-828,62,73,5),(-826,64,75,5),(-812,66,76,6)],'465a71',28,.94,fold)
    rings([(-817,66,77,6),(-815,66,77,6)],'817667',28,.94,fold)
    select('shin')
    def toe(v,t):
        x,y,z=v.transpose(2,0,1).copy()
        v[:,:,1]+=12*np.clip((z-139)/64,0,1)
        v[:,:,0]*=1+.101*np.sin((z-45)/56)
        return v
    rings([(-480,1,1,61),(-479,50,131,61),(-475,55,136,61),(-467,56,138,61)],'48413b',32,.68,toe)
    rings([(-471,56,138,61),(-467,57,139,61),(-447,58,139,61),(-444,56,136,61)],'cdc3ac',32,.68,toe)
    rings([(-458,58,140,61),(-456,58,140,61)],'96836d',32,.68,toe)
    rings([(-446,56,136,61),(-427,56,132,60),(-418,54,123,54),(-410,53,99,36),
           (-392,53,81,14),(-366,50,61,4),(-344,47,52,1)],'988776',32,.76,toe,2)
    for d in (-1,1):
        cord([(d*49,-424,136),(d*59,-424,99),(d*55,-414,55),(d*49,-399,21),
              (d*44,-403,-19),(d*47,-428,-41),(d*41,-444,-53)],3,'685d4f',6,18,axis=(1,0,0))
    for j,(y,z) in enumerate([(-411,136),(-405,120),(-397,106),(-389,92)]):
        for d in [-1,1]:
            ell((d*26,y,z-6),(5,4,4),'554e44',n=8,m=5)
        cord([(-27,y,z-6),(0,y+1,z+4),(27,y,z-6)],3.3,'e1d9c4',7,8,axis=(0,1,0))

def jacket():
    select('jacket')
    rings([(-129,5,4),(-120,49,59,-3),(-109,121,99,-6),(-91,160,119,-6),
           (-16,174,128,-7),(49,164,116)],'25374a',30,.79,sub=2)
    form=A([(-99,5,5,-4),(-97,175,134,-5),(-92,194,144,-5),(-66,196,144,-5),
            (-47,198,147,-5),(-32,198,147,-5),(-9,201,146,-4),(14,199,147,-5),
            (31,195,144,-3),(76,193,143,0),(158,183,140,4),(207,182,136,5),
            (264,185,134,8),(341,198,142,8),(389,205,142,5),(436,207,136,1),
            (477,204,120,-6),(504,188,107,-8),(521,173,100,-9),(542,124,88,-10),
            (549,88,78,-10),(550,63,58,0),(551,1,1,0)])
    def folds(v,t):
        x,y,z=v.transpose(2,0,1).copy()
        s=np.sin(t)
        w=np.exp(-((y-83)/165)**2)
        fold=(3*np.sin(t*8+y*.006)+2.5*np.cos(t*13-.004*y)+1.4*np.sin(t*19+.017*y))*w
        fold+=np.exp(-((y-310-41*s)/96)**2)*4.3*np.sin(7*t+y*.021)
        v[:,:,1]+=3.3*w*np.sin(t*4+.01*y)
        v[:,:,2]+=fold*np.cos(t)
        v[:,:,0]+=fold*s
        return v
    def dye(v):
        x,y,z=v.transpose(2,0,1)
        shade=.56*np.clip((abs(x)-131)/66,0,1)*np.exp(-((y-338)/149)**2)
        shade+=.24*np.exp(-((y-27)/12)**2)+.55*np.exp(-((y-557)/40)**2)
        shade+=.3*np.exp(-((y-216)/123)**2)
        return mix(rgb(CANVAS),'121921',shade)
    rings(form,dye,56,.91,folds,3)
    # Lay the front pieces directly on the same cloth, folds included.
    def front(x,y,back=False):
        w,d,z=(np.interp(y,form[:,0],a) for a in form[:,1:].T)
        t=np.arcsin(spow(np.clip(x/w,-1,1),1/.91))
        if back:t=PI-t
        raw=np.stack([x,y,z+d*spow(np.cos(t),.91)],-1)
        return folds(raw,t)
    def band(rows,color,rise,rounding=0,n=9):
        y,l,h=A(rows).T
        x=np.linspace(l,h,n).T
        v=front(x,y[:,None]+0*x)
        v[:,:,2]+=rise+rounding*np.sin(np.linspace(0,PI,n))
        shell(v,color,closed=False)
        return v
    for a,b,col in [(-91,-51,'2b3c4d'),(-55,-53,'51606e')]:
        rings([(i,201,150,-5) for i in [a,b]],col,56,.91,folds)
    # Ribbing follows the slope from the nape to the sternum.
    def neck(v,t):
        v[:,:,1]-=14*np.cos(t)+3*np.sin(t)
        return v

    def knit_color(v):
        x,y,z=v.transpose(2,0,1)
        r=np.sqrt(x*x+(z-15)**2)
        return mix(rgb('a65c38'),'512919',np.clip((76-r)/22,0,1)*.86)
    rings([(480,96,81,12),(527,97,88,9),(549,87,84,12),(556,83,81,12),(564,82,80,12),
           (574,76,69,11),(579,70,62,11),(580,63,56,11),(578,57,51,11),(569,53,48,11),(551,51,46,11)],knit_color,48,.98,neck,2)
    rings([(556,84,82,12),(559,84,82,12)],'bd7952',48,.98,neck)
    for i in range(-10,11):
        t=i*.119
        cord([(np.sin(t)*w,y-14*np.cos(t)-3*np.sin(t),z+np.cos(t)*r) for w,y,z,r in
            [(83,561,12,81),(78,573,11,71),(70,579,11,63)]],1.45,'aa623f',5)
    band([(282,-3,4),(341,-24,23),(389,-43,37),(436,-57,51),(477,-65,63),
               (504,-73,70),(521,-75,71),(542,-65,61),(547,-55,55)],'aa5c39',5,3)
    placket=band([(y,-8,8) for y in [405,436,477,504,518,532]],'8e482f',10,1)
    cord(placket[:,0],1.1,'ba744f')
    for y in [423,463,502]:
        x,h,z=front(np.zeros((1,1)),np.full((1,1),y))[0,0]
        ell((x,h,z+13),(5,5,2.4),'62362b',n=11,m=6)
        ell((x,h+1,z+14),(3.8,3.8,1.8),'965638',n=11,m=6)
    panel=[(h,-14,12) for h in [-91,-66,-47,-32,-9,14,31,76,158,207,264,298]]
    closure=band(panel,SEAM,4,2)
    cord(closure[:,0],1.6,'475969')
    cord(closure[:,5],2,'788081')
    for h in range(-55,290,9):
        p=front(A([[4]]),A([[h]]))[0,0]+[0,0,8]
        cord([p-[2,0,0],p+[2,0,0]],1.5,'988e78',5)
    x,y,z=closure[-1,5]
    ell((x,y-9,z+8),(7,18,3),'af956d',(9,0,-12),p=.52,n=9,m=6)
    ell((x,y-13,z+11),(3,7,1.8),'453f36',(9,0,-12),p=.6,n=8,m=5)
    for d in (-1,1):
        def mirror(rows):
            return rows if d==1 else [(y,-h,-l) for y,l,h in rows]
        strip=band(mirror([(292,1,15),(341,20,36),(389,36,55),(436,51,70),(477,61,82),
                            (504,66,90),(521,70,95),(542,60,81)]),SEAM,10,3)
        shell(strip-[0,0,3],SEAM,True,False)
        cord(strip[:,0 if d>0 else -1],1.8,'8f897b')
        opening=band(mirror([(16,147,169),(36,140,165),(76,126,150),(115,110,135),(158,91,117),(176,84,109)]),'182838',5,1)
        cord(opening[:,0 if d>0 else -1],2,'415264')
        cord(opening[:,6 if d>0 else 2],6,'415366')
        # The front roll joins the full stand. Both ends of the stand
        # are capped to keep a real thickness in profile and over the shoulder.
        rows=[(399,42,45,150,149),(437,52,80,148,135),(480,66,133,141,101),
              (513,68,124,122,77),(544,69,105,110,58),(555,68,98,101,46),
              (570,67,90,88,44),(579,70,83,77,49)]
        a=np.linspace(0,1,13)
        surf=[]
        for h,l,r,inner,outer in rows:
            x=(l+(r-l)*a)*d
            surf.append(np.stack([x,h+0*a,inner+(outer-inner)*a+7*np.sin(a*PI)],1))
        surf=A(surf)
        lining=surf-A([d*4,2,9])
        depth=A([12,18,24,29,32,31,20,10])
        lining[:,:,2]=surf[:,:,2]-depth[:,None]
        shell(surf,'3c5166',d<0,False)
        shell(A([surf[0],lining[0]]),'283b4c',d>0,False)
        shell(lining,'233446',d>0,False)
        for i in [0,-1]:
            shell(A([surf[:,i],lining[:,i]]),'29394d',(i==0)!=(d>0),False)
            cord(surf[:,i],2.65,'2a3d50',7)
        cord(surf[:,-1]+[0,0,1.8],1.2,'697683',6)
        cord(surf[2],1.05,'4c6173')
        shell(A([surf[-1],lining[-1]]),'516172',d<0,False)
    arc=np.linspace(.78,PI*2-.78,40)
    geom=A([np.stack([w*np.sin(arc),h+0*arc-5*np.cos(arc)-np.clip((h-524)/73,0,1)*(15+4*np.cos(arc)),z+r*np.cos(arc)],-1) for h,w,r,z in [
        (511,110,110,4),(554,103,103,5),(594,100,100,4),(601,96,98,4),
        (600,84,86,3),(594,82,84,3),(530,81,79,3)]])
    shell(geom,'35485b',closed=False)
    cord(geom[3],2.2,'536475',7,axis=(0,1,0))
    for d in (-1,1):
        # Lining closes the corner where the high stand turns forward.
        rings([(519,16,30,43,d*71),(546,15,29,44,d*70),
               (558,14,25,43,d*70),(572,13,22,43,d*70),
               (577,13,20,43,d*69),(579,12,17,43,d*69),
               (580,1,1,43,d*69)],'283949',18,.76,sub=2)
    # Anchor snap at each root of the collar.
    for d in (-1,1):
        p=A([d*87,499,126])
        ell(p,(6,6,3),'213546',(0,d*21,0),n=11,m=6)
        ell(p+[0,0,2],(4.5,4.5,2.4),'b19269',(0,d*21,0),n=11,m=6)
    pocket=band([(232,92,138),(243,59,168),(264,58,167),(309,59,168),(341,60,169),(364,61,169)],'34485d',5,4)
    for edge in [pocket[:,0],pocket[:,-1],pocket[0]]:
        cord(edge,1.25,'4b5c6e',6)
    flap=band([(319,111,128),(331,57,171),(341,57,171),(363,59,170),(368,61,170)],'415568',13,2)
    cord(flap[1],1.45,'526476',6)
    p=flap[2,4]
    ell(p+[0,0,2],(7.5,7.5,4),'253140',(0,24,0),n=11,m=6)
    ell(p+[1,0,4],(6,6,3),'a48c6a',(0,24,0),n=11,m=6)
    band([(258,155,172),(273,155,172)],'99613a',8,1)
    x=np.linspace(-185,185,33)[None]
    for h in [423,428]:
        cord(front(x,h-12*np.cos(x/135),True)[0]-[0,0,2],1.4,'44586a')
def timepiece():
    # +Z along the dial normal. The wrist local -Y axis points to the hand.
    select('watch')
    rings([(-12,35,28),(-11,36,29),(11,36,29),(12,35,28)],'613929',32)
    for h in (-10,9):
        rings([(h,36.4,29.4),(h+1,36.4,29.4)],'b3845a',28)
    # A keeper and dull brass buckle on the underside of the strap.
    for y in (-10,10):
        cord([(-7,y,-29),(0,y,-30),(8,y,-29)],1.5,'a6906b',7,axis=(0,0,1))
    for x in (-7,8):
        cord([(x,-10,-29),(x,10,-29)],1.55,'ad9773',7)
    cord([(-7,0,-30),(4,0,-30)],1.25,'97805e',6)
    ell((14,0,-27),(2.8,12,1.9),'492f24',p=.6,n=10,m=6)
    for x in [-22,22]:
        ell((x,0,23),(6,13,4),'7c7c75',n=10,m=7,p=.5)
    for z,r,h,c in [(29,23,5,'848681'),(33,22,3,'d0c8b7'),(35,20,2,'29353a'),(36,18,1.65,'e6dfc9')]:
        ell((0,0,z),(r,r,h),c,n=32,m=8)
    for i in range(12):
        t=i*PI/6
        vec=A([math.sin(t),math.cos(t),0])
        cord([vec*13+[0,0,37.5],vec*16+[0,0,37.5]],1.15 if i%3==0 else .7,'3b4243',6)
    ell((0,0,39),(1.6,1.6,1),'b37e4b',n=8,m=6)
    ell((0,23,30),(4,2,3),'b4aa96',n=9,m=5)
    select('HourHand')
    cord([(0,-2,0),(0,7.5,0),(0,9.5,0)],[1.35,1.58,.65],'202d35',8)
    select('MinuteHand')
    cord([(0,-3,0),(0,12,0),(0,14,0)],[1.27,1.13,.46],'8f302a',8)


if __name__=='__main__':
    face()
    haircut()
    jacket()
    arms()
    timepiece()
    denim()
    gaze(True)
    looking=np.vstack([v for v,_,_ in parts.pop('LookDown')])
    save('watch.glb',.18,.012,{'payment':('Hold',palm(1,True)),
                              'grip':('Rest',palm(-1,curl=True)),
                              'Eyes':('Glance',looking)},head_height=.575)
