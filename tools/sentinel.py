"""Run blender -b -t 2 -P tools/sentinel.py -- OUTPUT_DIRECTORY
Blender 4.3 with NumPy and SciPy. All geometry is in centimetres before binding.
MakeHuman CC0 anatomical head excerpt in cranial.npz, see licenses/Assets.txt.
"""
from pathlib import Path
import sys
import bpy
import numpy as np
from math import pi, sin, cos, radians
from mathutils import Vector, Matrix, Euler
from scipy.spatial import cKDTree
here = Path(__file__).resolve().parent
sys.path.insert(0,str(here))
sys.dont_write_bytecode=True
from surface import group, parts, loft, pad, wire, tube, roundel, mesh, unit, rot, sp

out=Path(sys.argv[sys.argv.index('--')+1]).resolve()
out.mkdir(parents=True,exist_ok=True)
bpy.ops.wm.read_factory_settings(use_empty=True)
sc=bpy.context.scene
sides=(-1,1)
fatigue=('3c403b',0)
denim=('353d3e',0)
canvas=('73654e',1)
cord=('a39675',1)
vest=('524f3e',1)
black=('1b1c19',3)
rubber=('32312b',3)
leather=('47392d',3)
steel=('565955',2)
edge=('777975',2)
blued=('393d3e',2)
sand=('79674f',3)
optic=('263833',4)
signal=('b18749',5)
skin=('907d6d',6)
wound=('56342b',6)
milky=('d0c995',7)
ivory=('b7ac91',6)
oxide=('934c2f',6)
bones={}
bindings={}
def bone(name,parent,origin,end):
    bones[name]=(parent,np.array(origin,float),np.array(end,float))

bone('Pelvis',None,(0,93,0),(0,100,0))
bone('Lumbar','Pelvis',(0,100,0),(0,118,0))
bone('Chest','Lumbar',(0,118,0),(0,146,0))
bone('Neck','Chest',(0,146,0),(0,157,-1))
bone('Head','Neck',(0,157,-1),(0,175,-2))
bone('Jaw','Head',(0,162,-4),(0,155,-12))
for side in sides:
    end='_R' if side>0 else '_L'
    x=20.6*side
    bone('Clavicle'+end,'Chest',(side*4,141,0),(x,142,0))
    bone('Arm'+end,'Clavicle'+end,(x,142,0),(x,112.7,0))
    bone('Elbow'+end,'Arm'+end,(x,112.7,0),(x,86.4,0))
    bone('Wrist'+end,'Elbow'+end,(x,86.4,0),(x,78,0))
    for j in range(5):
        z=-3.6+1.93*j
        base=np.array([x+side*(1 if j else -3),79 if j else 82,z])
        tip=base+[-side*(2 if j else 3),-[3.55,4.08,4.41,4,3.44][j],0]
        bone('Digit%d'%j+end,'Wrist'+end,base,tip)
        bone('Tip%d'%j+end,'Digit%d'%j+end,tip,tip+[-side*3,0,1.3])
    x=9.6*side
    bone('Thigh'+end,'Pelvis',(x,92.6,0),(x,50.9,0))
    bone('Knee'+end,'Thigh'+end,(x,50.9,0),(x,8,1))
    bone('Foot'+end,'Knee'+end,(x,8,1),(x,3,-13))
    bone('Toes'+end,'Foot'+end,(x,3,-13),(x,3,-19))

def bind(name,weights=None):
    group(name)
    bindings[name]=weights

def blend(low,high,y,width):
    def fn(v):
        t=np.clip(.5+(v[:,1]-y)/width,0,1)
        t=t*t*(3-2*t)
        return {low:1-t,high:t}
    return fn

def joint_chain(links):
    def fn(v):
        rest=np.ones(len(v))
        result={}
        for name,y,w in links[:-1]:
            t=np.clip(.5+(v[:,1]-y)/w,0,1)
            t=t*t*(3-2*t)
            result[name]=rest*(1-t)
            rest*=t
        result[links[-1][0]]=rest
        return result
    return fn

def tailored(mat,x,profile,seed,n=32,fold=1,flatten=.9):
    # Sloping compression folds wrap around the joint and fade along each dart.
    rng=np.random.default_rng(seed)
    prof=np.array([list(r)+[0]*(5-len(r)) for r in profile])
    bottom,top=prof[0,0],prof[-1,0]
    h=np.linspace(bottom,top,int((top-bottom)*1.13)+2)[:,None]
    t=np.linspace(0,2*pi,n,endpoint=False)[None,:]
    a,b,z,dx=[np.interp(h,prof[:,0],col) for col in prof.T[1:]]
    drape=.13*np.sin(7*t+seed+.19*h)+.17*np.sin(5*t-.08*h+seed)
    for y in np.arange(bottom+1,top,2.4):
        phase=rng.uniform(-pi,pi)
        d=h-y-rng.uniform(1,4.7)*np.sin(t+phase)-.43*np.sin(3*t-phase)
        drape+=(.47*np.exp(-d*d*.65)-.72*np.exp(-(d-.91)**2*1.25))*(.5+.5*np.cos(t-phase))**1.6
    drape*=fold*np.minimum(np.minimum((h-bottom)/2,(top-h)/2),1)
    v=np.stack([x+dx+(a+drape)*sp(np.cos(t),flatten),
                np.broadcast_to(h,drape.shape),z+(b+drape)*sp(np.sin(t),flatten)],2)
    i=np.arange((len(h)-1)*n)
    j=i+1-(i%n==n-1)*n
    f=np.concatenate([np.stack([i,i+n,j],1),np.stack([i+n,j+n,j],1)])
    mesh(v,f,mat)

def strap(mat,x,y,z,rx,rz,h,angle=0):
    loft(mat,(x,y,z),[(-h/2,rx-.3,rz-.3),(-h*.43,rx,rz),
                       (h*.43,rx,rz),(h/2,rx-.3,rz-.3)],.78,22,(angle,0,0))

def seam(mat,points,r=.14):
    wire(mat,points,r,6)

def pouch(x,y,z,w,h,d,mat):
    pad(mat,(x,y,z),(w,h,d),.19,n=12,ex=.4)
    pad(vest,(x,y+h*.32,z-d*.32),(w+.22,h*.43,d*.61),.18,(6,0,0),12,.48)
    pad(mat,(x,y+.2,z-d*.56),(w*.24,h*.54,.64))
    for s in sides:
        seam(cord,[(x+s*w*.41,y+h*.45,z-d*.54),(x+s*w*.41,y+.13*h,z-d*.61),
                   (x+s*w*.23,y+.095*h,z-d*.64)],.066)
    tube(black,(x,y-.08*h,z-d*.54),(x,y-.08*h,z-d*.68),.52)

def clothing(zombie):
    base='Sick' if zombie else 'Patrol'
    cloth=denim if zombie else fatigue
    bind(base+'Body',joint_chain([('Pelvis',101,12),('Lumbar',116,18),('Chest',146,8),('Neck',)]))
    tailored(cloth,0,[(87,14,10),(91,17.4,12,1),(102,15,10.7),(109,14.4,10.8),
        (120,15.1,11.1),(133,17.7,12.6),(140,19,10.6),(145,16.9,8.7),
        (149,8,7.3),(153,6.6,6)],42,40,.64,.83)
    strap(leather,0,99,0,16.5,12,4.1)
    for i in range(-3,4):
        a=i*.76
        pad(black,(16.1*sin(a),99,12*cos(a)),(2,5,1.7),.12,(0,i*43,0))
    pad(steel,(0,99,-12),(6.5,3.8,1))
    pad(black,(0,99,-12.63),(5,2.8,.56))
    for s in sides:
        suf='_R' if s>0 else '_L'
        x=9.6*s
        bind(base+'Leg'+suf,joint_chain([('Foot'+suf,11,7),
              ('Knee'+suf,51,13),('Thigh'+suf,94,12),('Pelvis',)]))
        tailored(('41382e',0) if zombie else ('313530',0),x,[
             (11,5.6,6,1),(16,7,7.1,1),(20,6.2,6.8,1),(26,7.3,8.1,1.6),
             (35,7.7,8.3,1.6),(41,7.2,7.6,1),(46,6.6,7.5),(51,7.3,8,-.4),
             (58,8,9,-.6),(68,9.3,10.3),(81,9.55,11.3),(91,9.5,12,1,-1.3*s),
             (97,8,10,1,-2*s)],32+s+zombie*5,28,1.17)
        seam(vest,[(x+s*r,y,z) for r,y,z in [(6.2,16,2),(7.2,36,3),(6.4,51,1),(8.3,63,2),(9.2,80,2)]],.16)
        # Angled cargo flap and inset stretch panel.
        pad(cloth,(x+8.8*s,72,1.5),(4.1,16,14),.21,(-6,0,-s*5),12,.4)
        pad(cloth,(x+10.9*s,77,1.3),(1.2,5.1,14.3),.15,(-6,0,-s*5))
        for j in [-1,1]:
            tube(black,(x+s*11,76,j*4+1),(x+s*11.7,76,j*4+1),.42,8)
        if not zombie:
            for y in [45,58]: strap(vest,x,y,0,8.2,9.54,2.4)
            loft(vest,(x,51,-7.2),[(-9,3.7,.6),(-6,6,1.7),(-1,6.6,2.7),(4,6.4,2.3),(9,4.1,1.1)],.59,16)
            loft(sand,(x,51,-8.6),[(-6,3,.9),(-3,5,1.7),(0,5.4,2.2),(4,4.5,1.5),(6,3,1)],.61,18)
            for i in range(3): pad(vest,(x,51-i*1.67,-10.7+i*.29),(6.5-i*.45,.45,.26))
            for j in sides:
                for k in sides: roundel(black,(x+j*4.33,51+k*4,-9.6),(1,.99,.56),n=7)
        else:
            for j in range(3):
                strap(('70685b',1),x,27+j*2.9+s*4,1.5,7.81,8.73,2.6,6*j*s)
            for j in range(4):
                pad(wound,(x+j-1.6,54-j*1.3,-8.63),(6,.51,.37),.2,(0,0,-s*25))
        # Asymmetric boot last, rubber rand, suede overlays and crossed lacing.
        boot=leather if zombie else ('514c3b',1)
        loft(boot,(x,0,0),[(1.4,5.45,13.4,-5.7),(2.7,5.64,13.7,-5.7),
             (5,5.65,13.3,-5.7),(6.3,5.33,12.1,-4.8),(7.4,5.3,9,-2.5),
             (10,5.6,6.8,.24),(14.6,5.54,6.5,1),(18,6,6.6,1)],.73,22)
        for j in range(11):
            pad(black,(x,.78,-17+j*2.28),(10.7-abs(j-4)*.26,1.55,1.94),.18,(0,5*s*(-1)**j,0))
        strap(rubber,x,2.27,-5.7,5.94,14,1.65)
        strap(vest,x,16.4,1,6.42,7.2,2.2)
        for j in range(6):
            for d in sides:
                z=-12.2+min(j*1.55,6)
                seam(rubber,[(x+d*3,6.7+j*1.6,z),(x-d*3,8+j*1.6,min(z+1,-5.7))],.205)
        x=20.6*s
        bind(base+'Arms'+suf,joint_chain([('Wrist'+suf,86.4,5),('Elbow'+suf,112.7,12),
               ('Arm'+suf,143,12),('Clavicle'+suf,)]))
        tailored(cloth,x,[(85,4,4.6),(89,5,5.3),(92,5.8,6),(97,5.27,5.35),
            (104,6.23,6.42),(111,5.44,6.3),(115,5.53,6.1),(120,5.94,6.3),
            (129,6.71,7.26),(137,7.4,8),(142,7.2,7.5),(146,6,6,-.1,-1.4*s),
            (148,3.2,4,0,-2.4*s),(148.6,.24,.31,0,-2.6*s)],17+s,24,1.04)
        strap(vest,x,87.6,0,4.83,5.23,3.8)
        pad(cloth,(x+s*6.37,132,0),(3.4,14.6,11.7),.19,(-12,0,-s*4),12,.44)
        pad(vest,(x+s*8,133,0),(.96,9.4,8.2),.15,(-12,0,0))
        for j in range(2):
            pad(signal if not zombie else wound,(x+s*8.6,134+j*1.22,-.54),(.36,.86,6.2),.13,(-12,0,0))
        if zombie:
            for j in range(4):
                seam(wound,[(x+s*6.3,106-j*2,0),(x+s*5.7,103-j*2,-3),(x+s*2,101-j*2,-5.5)],.32)
        palm(s,zombie)

def palm(s,dead):
    suf='_R' if s>0 else '_L'
    x=s*20.6
    mat=skin if dead else rubber
    bind(('Sick' if dead else 'Patrol')+'Palm'+suf,'Wrist'+suf)
    loft(mat,(x,86,0),[(-9,2.1,4),(-6,2.58,4.6),(-3,2.86,4.33),(1,3.22,3.7),(3,3.36,3.8)],.79,18)
    for j in range(5):
        base=bones['Digit%d'%j+suf][1].copy()
        tip=bones['Tip%d'%j+suf][1].copy()
        last=bones['Tip%d'%j+suf][2].copy()
        if dead and j:
            tip+=np.array([s*.19,-.1,(j-2.5)*.13])
            last=tip+np.array([-.62*s, -[0,3.9,4.1,3.67,3.22][j],(j-2.5)*.87])
        for loc,rad in [(base,1.21),(tip,1.02),(last,.87)]:
            roundel(mat,loc,(rad*1.89,rad*2.16,rad*1.92),n=7)
        tube(mat,base,tip,1.08,8)
        tube(mat,tip,last,.91,8)
        if dead: tube(ivory,last,last+[-1.42*s,-1.63,.18],.49,6)
        else: roundel(black,base+[1.11*s,.91,0],(1.47,2.4,1.86),n=7)
    key=('Sick' if dead else 'Patrol')+'Palm'+suf
    def fingers(v):
        result={'Wrist'+suf:np.zeros(len(v))}
        result['Wrist'+suf][:len(parts[key][0][0])]=1
        i=len(parts[key][0][0])
        for j in range(5):
            for name in ['Digit','Tip']:
                result[name+str(j)+suf]=np.zeros(len(v))
            for b in range(6):
                size=len(parts[key][1+j*6+b][0])
                result[('Tip' if b in [1,2,4] or (b==5 and dead) else 'Digit')+str(j)+suf][i:i+size]=1
                i+=size
        return result
    bindings[key]=fingers


def combat_gear():
    bind('Carrier','Chest')
    loft(vest,(0,0,0),[(107,14,10),(109,17.2,12.4),(128,18.3,14),
         (135,16,13.2),(142,12,10.8)],.62,28)
    for s in sides:
        for i in range(3):
            y=112+i*3.1
            pad(canvas,(s*17,y,0),(1.8,2.4,18),.18,(0,0,-s*4))
        for z in (-1,1):
            pad(canvas,(s*11.7,140,8*z),(6,15,5.4),.25,(z*-31,0,s*7),14,.42)
        pad(vest,(s*12.7,146,0),(6,5.2,14),.21,(-8,0,0),12,.48)
        pad(black,(s*12,137,-13),(5.5,5.8,1.4),.16,(12,0,0))
        for d in sides:
            pad(canvas,(s*12,137+d*1.52,-13.93),(4.5,.87,.61),.16,(12,0,0))
        for j in range(3):
            pouch(s*(16+j*.65),111+j%2,-9+8*j,6.4,11+j,8,canvas)
        pad(black,(s*16,100,2),(4,7,8))
        seam(black,[(s*14,123,-12),(s*16,131,-11),(s*16,143,-8),(s*13,150,0),(s*12,141,11)],.5)
    loft(canvas,(0,0,-12.7),[(108,12,2),(111,14,3.8),(132,14,3.2),
        (141,9,2.1),(142,8,1.4)],.33,16)
    for j in range(6):
        y=114+j*3.84
        pad(vest,(0,y,-16),(26-j*.35,2.58,.78),.16)
        for k in range(-3,4):
            pad(canvas,(k*3.54,y,-16.46),(.37,2.52,.38))
    for j in range(3):
        x=(j-1)*8.34
        pad(blued,(x,119,-18),(7.22,17,4.7),.12,(0,0,2*j-2))
        pouch(x,115,-18.54,8.17,13,5.7,canvas)
        for d in sides:
            seam(black,[(x+d*2,119,-21.5),(x+d*1.2,128,-20),(x+d*.62,127,-15)],.18)
    pad(vest,(0,134.5,-16.5),(13.8,5.7,.73))
    for i in range(4): pad(cord,(-5+i*2.7,134.5,-17),(.73,3.71,.56),.14,(0,0,-15))
    # Hydration bladder, zipped cover and retention straps.
    pad(vest,(0,126,14.4),(27,35,10),.28,n=18,ex=.56)
    pad(canvas,(0,122,19),(23,23,6),.26,n=16,ex=.53)
    for s in sides:
        seam(black,[(s*11,113,19),(s*11,132,19),(s*7,140,18),(0,141,18)],.28)
        seam(cord,[(s*9,108,16),(s*11,112,22),(s*11,131,22),(s*8,139,19)],.37)
        pad(rubber,(s*10,118,22),(3.7,6,1.7))
    for j in range(4): pad(vest,(0,119+j*3.2,22),(18,1.55,.62))
    # ID tab, load lifters, hose and retention ladder.
    seam(black,[(-12,115,21),(-13,137,19),(-14,144,12),(-15,148,4),(-15,143,-11),(-14,131,-16)],.59)
    for i in range(9):
        pad(vest,(-13,119+i*1.52,20),(1.4,.61,1.55))
    for j in range(2):
        pad(black,(0,135-j*5,21.5),(12,4,1.12))
        for i in range(8):
            pad(cord if i%3 else canvas,(-4+i*1.22,135-j*5,22.14),(.32,1.66+.6*sin(i),.3),.15,(0,0,i*5))
    for s in sides:
        seam(vest,[(s*14,129,-11),(s*16,137,-9),(s*15,148,-1),(s*11,148,9),
                  (s*10,140,21),(s*10,124,22)],.92)
    bind('Harness','Pelvis')
    pouch(11,97,-10.7,8.6,9,5,vest)
    pouch(-13,99,-8,8,10,6,canvas)
    bind('Holster','Thigh_R')
    for y in [70,79]: strap(black,9.6,y,0,10.7,11.44,2.8)
    pad(rubber,(22,75,0),(6,17,11),.19,(10,0,0),14,.45)
    pad(sand,(25,75,0),(2,15,8.4),.17,(10,0,0))
    for j in range(3): tube(steel,(26,71+j*3,0),(26.42,71+j*3,0),.5,9)
    bind('Radio','Chest')
    pad(blued,(-16,128,12),(6,16,6))
    seam(black,[(-16,135,12),(-16,144,12),(-19,161,13)],.36)
    pad(black,(-12,131,-15),(6,7,3),.17,(0,0,9))
    for i in range(5): pad(edge,(-12,129+i,-16.6),(4,.24,.21))
    # Field blanket nested in two cinch straps on the pack.
    tube(canvas,(-12,140,21),(12,140,21),4.13,26)
    for side in sides:
        for i in range(3):
            p=side*(11.91+.18*i)
            tube(vest if i%2==0 else canvas,(p,140,21),(p+side*.19,140,21),3.7-i*.72,19)
        tube(black,(side*7,140,21),(side*9.4,140,21),4.34,22)
        pad(steel,(side*8.15,139,25.25),(2.87,2.08,.63),.14)
        pad(black,(side*8.15,139,25.54),(1.6,1.42,.24),.11)
    bind('Guard','Chest')
    loft(vest,(0,118,-15),[(-16,6.41,1),(-13,10,1.89),(6,13,2.8),(9,14,2)],.36,18)
    for s in sides:
        pad(vest,(s*17,141,0),(11,12,21),.34,(0,0,s*25),16,.67)
        for j in range(4):
            x=s*(2+2.56*j)
            tube(oxide,(x,127,-18),(x,133,-18),1.14)
            tube(('af9761',2),(x,133,-18),(x,134,-18),1.16)
    bind('Medic','Chest')
    for s in sides:
        pad(('a19275',1),(s*12,140,-10),(5,13,3.85),.16,(24,0,-s*12))
        for j in range(3):
            tube(('38575b',3),(s*16,121,-13+j*2.2),(s*16,129,-13+j*2.2),.85)
            tube(ivory,(s*16,129,-13+j*2.2),(s*16,130,-13+j*2.2),.92)
    bind('MedicBand','Arm_L')
    strap(('b6ac8a',1),-20.6,128,0,8.91,8.37,7.46)
    for w,h in [(5.9,1.84),(1.84,5.9)]:
        pad(('5c2920',3),(-22,128,-8.32),(w,h,.42))
    bind('Medic','Chest')
    pouch(0,128,-19,20,10,5,('665442',1))
    for z in [-22.4,22.64]:
        for w,h in [(6.6,2.44),(2.44,6.6)]:
            pad(ivory,(0,128,z),(w,h,.42))
    bind('Mantle','Chest')
    rng=np.random.default_rng(42)
    for j in range(75):
        t=rng.uniform(-2.2,2.2)
        x,z=19*sin(t),16*cos(t)+2
        y=rng.uniform(126,149)
        loft([vest,canvas,cord,fatigue][j%4],(x,y,z),[(-rng.uniform(10,26),.12,.15,4),
            (-8,1.7,.65,2),(0,1.14,.45)],.7,6,(-18*cos(t),j*27,18*sin(t)))

def helmet():
    bind('Mask','Head')
    loft(('272a24',0),(0,164,-2.5),[(-15,5.6,6),(-11,6.1,8.2,-1.7),
         (-8,7.17,9.61,-1.3),(-4,7.56,10.7,-1.35),(-1,7.9,10.8,-1),
         (5,8.3,10.2),(9,6.5,8.4),(11,4,4)],.87,32,fold=.18)
    # Balaclava, formed bridge and low-profile smoked ballistic lenses.
    for j in range(5):
        h=158-j*1.16
        seam(('383a34',0),[(-7,h+1,-9),(-4,h,-12.8+j*.28),(1,h-.7,-14+j*.39),(6,h+.3,-11+j*.3)],.19)
    for s in sides:
        pad(black,(s*4.27,164,-12.27),(9.42,5.93,4.54),.31,(0,-s*21,-s*5),18,.54)
        pad(optic,(s*4.36,163.94,-13.21),(8.29,4.87,3.4),.35,(0,-s*21,-s*6),20,.61)
        seam(rubber,[(0,166,-15.62),(s*5,166.4,-15),(s*8.52,166,-12),
                     (s*9.63,165,-5),(s*9.4,163,1)],.44)
        roundel(black,(s*9,162,-1),(5.2,11.5,8.9))
        pad(vest,(s*10.51,162,-1),(3.2,9.6,7.24),.32,(13,0,0),14,.65)
        seam(black,[(s*10,171,-6),(s*12.2,167,-5),(s*12.37,161,-4),(s*11.9,159,1)],.34)
        seam(canvas,[(s*8.7,164,-7),(s*7.82,157,-7),(s*5.3,153,-10),(0,152,-12)],.65)
    seam(black,[(-11,160,-3),(-11,157,-10),(-7,156,-15),(-3,157,-16)],.28)
    roundel(black,(-2,157,-16),(4.15,1.82,2.39))
    bind('Shell','Head')
    loft(vest,(0,164,-2),[(2.8,9.72,12),(3.9,10.42,12.86),(8,10,12.2),
        (11,8.92,10.7),(13,6.53,8.4),(14.6,3.84,5.44),(15,1.2,2.26)],.86,28,fold=.08)
    strap(black,0,167.88,-2,10.64,13,1.22)
    pad(black,(0,172,-14),(5.86,6.66,1.6),.17,(-15,0,0))
    pad(steel,(0,172,-14.8),(3.51,4.28,.92),.15,(-15,0,0))
    for s in sides:
        pad(black,(s*10.09,170.4,-2),(1.66,3.31,15.2),.16,(-10,0,0))
        for j in range(4):
            tube(steel,(s*10.7,171.23-j*.48,-7+j*3),(s*11.27,171.23-j*.48,-7+j*3),.53,8)
        seam(canvas,[(s*8,172,-10),(s*6,176,-8),(s*4,179,-3),(s*6,176,5),(s*8,172,7)],.69)
    pad(vest,(0,171,10.2),(13,6,3),.28,(17,0,0))
    pad(black,(0,171,11.9),(9.7,4,1.1))
    bind('Night','Head')
    pad(steel,(0,176,-15.3),(3.84,10.5,3.14),.15,(-16,0,0))
    tube(black,(-6,180,-14),(6,180,-14),1.4)
    for s in sides:
        for j,r in enumerate([2.31,2.64,2.83,2.59,2.38,2.25,2.49]):
            y=175+j*1.21
            z=-15+j*.64
            tube(black if j%3 else steel,(s*3.28,y,z),(s*3.28,y+1.23,z+.66),r,16)
        tube(optic,(s*3.28,183.45,-10.51),(s*3.28,183.56,-10.46),2.1,16)
    bind('Breather','Head')
    loft(rubber,(0,158,-12),[(-6,3.8,3),(-3,6.2,4.64),(1,6.4,4.2),(5,2,3.2)],.71,18)
    for x in (-5.61,5.61):
        for i,mat in enumerate([black,vest,black,rubber,black]):
            tube(mat,(x,157,-14-i),(x,157,-15-i),3.29-.18*(i==4),16)
        for j in range(5):
            pad(steel,(x,155+j,-19),(4.2,.3,.28))
    bind('Hood','Head')
    loft(fatigue,(0,165,1),[(-21,14,10,4),(-13,12.5,9,3),(-2,12,10,1),
            (5,11,14,-1),(11,9,12,-2),(14,6,9),(15,1,1)],.86,28,fold=.48)
    for s in sides:
        seam(vest,[(s*8,149,-5),(s*11,157,-7),(s*10,165,-10),(s*7,171,-13),(0,173,-14)],1.08)
    bind('Shemagh','Neck')
    for j in range(5):
        loft([vest,canvas,fatigue][j%3],(0,146+j*1.35,-2),[(-2,10.5-j*.45,11),
            (0,12.4-j*.5,12-j*.45),(2.6,11-j*.47,12-j*.45)],.85,22,(j-6,0,8*sin(j)),fold=.47)

def pathogen():
    data=np.load(here/'cranial.npz')
    q=data['quads']
    bind('Face',blend('Neck','Head',155,8))
    v=data['verts'].astype(float)
    x,y,z=v.T.copy()
    mask=np.exp(-((y+6.6)/1.39)**2-((z+11)/3.2)**2)
    mouth=np.clip((-y-6.02)*1.6,0,1)*np.clip((-z-4)/5,0,1)
    v[:,1]-=mouth*(1.34+.42*np.sin(.63*x))
    v[:,2]+=np.exp(-((np.abs(x)-4.5)/2.24)**2-((y+3.46)/1.94)**2)*1.56
    v[:,0]*=1.04-.126*np.exp(-((y+5.6)/2.16)**2)
    v[:,2]-=np.exp(-((y-1.6)/1.5)**2)*.49
    v*=1.067
    v+=[0,164,-2.45]
    mesh(v,np.concatenate([q[:,[0,1,2]],q[:,[0,2,3]]]),skin)
    c=parts['Face'][0][3]
    bruise=np.exp(-((abs(x)-3.13)/2.46)**2-(y/1.94)**2)
    c[:,:3]*=1-.82*bruise[:,None]-.57*mask[:,None]
    patches=np.sin(x*2+z)*np.sin(.71*y+x)+.6*np.cos(5*y+z)
    c[:,:3]*=(.78+.22*patches)[:,None]
    temple=np.exp(-((x-5)/2.54)**2-((y-1)/5.38)**2)
    c[:,1:3]*=(1-.64*temple)[:,None]
    c[:,:3]*=1-.33*temple[:,None]
    for s in sides:
        roundel(('91866b',6),(s*3.27,164,-11.48),(2.47,2.47,2.47))
        roundel(milky,(s*3.27,164,-12.84),(1.12,1.05,.25))
        roundel(rotor,(s*3.27,164,-13.02),(.32,.33,.15))
        for j in range(3):
            seam(wound,[(s*(4+j*.38),162-j*.53,-12.74),(s*(4.4+j*.4),160-j*.46,-11.8),
                        (s*(4.1+j*.29),158-j,-11.2)],.08+j*.026)
    roundel(rotor,(0,156.32,-13.12),(6.1,3.12,2.45))
    for i in range(9):
        x=(i-4)*.68
        pad(('938369',6),(x,156.98+.19*sin(i*2),-14.49+.094*x*x),(.6,.81,.62),.26,(9,0,i*3))
    # Preserve the shared jaw hinge and eye line while varying skull width,
    # lower cheek volume and discolouration across the infected roster.
    for role,wide,hollow,pigment in [
        ('CragFace',1.092,-.069,[.78,.74,.68]),
        ('WailerFace',.95,.072,[1.09,1.08,.94]),
        ('WraithFace',.907,.046,[.68,.78,.85])]:
        bind(role,bindings['Face'])
        for pts,normal,uv,colors,indices in parts['Face']:
            coords=pts.copy()
            a,b,d=pts.T
            coords[:,0]*=wide-hollow*np.exp(-((b-159)/2.8)**2)
            coords[:,2]+=hollow*9*np.exp(-((b-160)/2.35)**2-((abs(a)-4.)/2.2)**2)
            t=colors.copy()
            if role!='WailerFace':
                coords[:,0]*=-1
                indices=indices[:,::-1]
            t[:,:3]*=pigment
            norm=normal.copy()
            if role!='WailerFace': norm[:,0]*=-1
            parts[role].append((coords,norm,uv,t,indices))
    bind('Mandible','Jaw')
    for i in range(7):
        x=(i-3)*.74
        pad(('88785a',6),(x,155.44+.11*sin(i),-14.3+.08*x*x),(.67,.67,.67),.23)
    bind('Quarantine','Chest')
    # Torn hooded jacket around a worn, zipped inner layer.
    for s in sides:
        tailored(('494a3b',0),s*11,[(94,6,8,0),(105,6.44,10,0),(118,5.21,12),
               (132,7.6,12.92),(141,8.21,11),(146,6,9),(149,2,7)],s+7,22,.95)
        seam(vest,[(s*7,94,-10),(s*7,106,-11),(s*5,122,-12.3),(s*5,133,-13.5),
                   (s*10,143,-10),(s*9,149,-6)],.85)
        pad(denim,(s*10,130,-12.7),(9,12,2.8),.19,(0,0,-s*8),12,.39)
        pad(vest,(s*10,134,-14.11),(9.4,3.65,1.6),.15,(0,0,-s*8))
        for j in range(4):
            seam(wound,[(s*12,136-j*2,-14),(s*7,132-j*3,-14.6),(s*6,124-j*2,-13)],.25)
    for i in range(12):
        y=104+i*2.9
        pad(steel,(0,y,-11.6-1.55*sin(i*.27)),(.6,2.83,.77))
    for j in range(3):
        strap(denim,0,146+j*2,-1,12.6-j*.81,12.1-j*.43,3.8,12-3*j)
    for i in range(2):
        x=14-i*1.1
        seam(leather,[(x,102,-10),(7-i,116,-13),(0-i,127,-15),(-11-i,143,-13),
                  (-11-i,149,-1),(-13-i,142,10),(-1-i,121,13),(14,108,8)],.79)
    pad(steel,(-7,138,-14.5),(4,5,1.81),.14,(0,0,29))
    pad(leather,(-7,138,-15.31),(3,2,1.12),.14,(0,0,29))
    pouch(12,104,-10,10,14,9,leather)
    for i in range(5):
        a=i*.7
        seam(wound,[(-12,140-i*1.2,9),(-7,138-i*1.9,11.3),(2,132-i*.6,13),
              (7,129-i,11.27)],.15+.18*cos(a)**2)
    bind('Runners','Head')
    rng=np.random.default_rng(379)
    hair=('342c22',0)
    # Receding hairline following the cranium, with clumps swept to one side.
    xx,yy,zz=v.T
    scalp=(yy>171.6+.40*(-zz-6)+.83*np.sin(xx*.82+zz*.7)) | ((yy>163)&(zz>-.25))
    fq=q[scalp[q].all(1)]
    ids,remap=np.unique(fq,return_inverse=True)
    scalp_v=v[ids].copy()
    f2=remap.reshape(-1,4)
    scalp_v+=(scalp_v-[0,164,-2.5])*.049
    mesh(scalp_v,np.vstack([f2[:,[0,1,2]],f2[:,[0,2,3]]]),hair)
    for pt in scalp_v[::2]:
        normal=unit(pt-[0,164,-2.5])
        direction=unit(np.cross(normal,[1,.27,.15]))
        tip=pt+direction*rng.uniform(1,3.8)
        seam(hair,[pt,pt+normal*.42+direction,tip+normal*.27],rng.uniform(.14,.28))
    bind('Broken','Head')
    for s in sides:
        pad(leather,(s*7,157,-7),(3.6,8,9),.29,(14,s*17,s*22),14,.65)
    strap(leather,0,158,-2,8.44,11.57,2.68,-7)
    bind('Feral','Chest')
    for s in sides:
        pad(vest,(16*s,139,0),(13,14,21),.25,(0,0,26*s),18,.63)
        for j in range(4):
            pad(leather,(s*14,139-j*3.1,-10),(7,1.91,1.54),.13,(0,0,s*13))
    bind('Growth','Head')
    for j in range(3):
        seam(('534334',6),[(6+j*.61,167,-10),(7+j,165,-9),(9+j*.42,160,-6),
                    (7+j*.24,153,-3)],.58)
    bind('Contagion','Chest')
    for s in sides:
        for i in range(3):
            roundel([wound,skin,('604730',6)][i],(s*(11+i*2),144-i*3,-7-i),
                    (7+i,8-i,9))
    strap(('816643',1),0,146,0,14,13,4.7)
    bind('Growth','Head')
    for j in range(21):
        t=rng.random()*2*pi
        r=rng.uniform(1,2.9)
        roundel([wound,skin,('78613d',6)][j%3],(6+2*cos(t),166+4*sin(t),-6+3*sin(j)),(r,r*1.6,r))
    # Torn seams across the back panel where the liner shows through.
    bind('Quarantine','Chest')
    for j in range(4):
        seam(('482e26',0),[(-8,137-j*1.5,12),(-3,135-j*1.65,13.43),(4-j*.84,131-j*1.82,13.4)],.33)
    bind('Wards','Chest')
    seam(leather,[(-15,142,-6),(-10,139,-13),(-4,132,-14),(9,113,-13),(16,103,-7)],1.87)
    for j in range(5): pouch(-15+j*6,100,-11,5.6,10,5.7,vest)
    bind('Shroud','Chest')
    for j in range(18):
        t=(j-9)*.26
        loft(('373939',0),(sin(t)*19,143,cos(t)*12),[(-61+11*sin(j*4),1.47,.56,6),
             (-30,4,1.61,4),(1,4,1.8)],.65,9,(0,0,sin(t)*7),fold=.8)
rotor=('241d19',6)


def axial(mat,z1,z2,r,y=0,x=0,n=16):
    tube(mat,(x,y,z1),(x,y,z2),r,n)

def panel(mat,width,outline,x=0):
    # A machined profile in side elevation, with a pair of small bevels.
    shape=np.array(outline,dtype=float)
    n=len(shape)
    if np.sum(shape[:,0]*np.roll(shape[:,1],-1)-shape[:,1]*np.roll(shape[:,0],-1))<0:
        shape=shape[::-1]
    eps=min(.19,width*.12)
    centre=shape.mean(0)
    v=[]
    for offset,scale in [(-width/2,.963),(-width/2+eps,1),(width/2-eps,1),(width/2,.963)]:
        v.extend([(x+offset,y,z) for z,y in (shape-centre)*scale+centre])
    f=[]
    for j in range(3):
        for i in range(n):
            a=j*n+i
            b=j*n+(i+1)%n
            f.extend([(a,a+n,b),(a+n,b+n,b)])
    from mathutils.geometry import tessellate_polygon
    triangles=tessellate_polygon([[Vector((z,y,0)) for z,y in shape]])
    f+=list(triangles)+[(i+3*n,k+3*n,j+3*n) for i,j,k in triangles]
    mesh(v,f,mat)

def pin(x,y,z,r):
    s=1 if x>0 else -1
    tube(steel,(x-s*.16,y,z),(x+s*.21,y,z),r,12)
    tube(black,(x+s*.21,y,z),(x+s*.27,y,z),r*.48,6)

def rails(start,num,y):
    pad(blued,(0,y-.57,start+.6*(num-1)),(2.94,1.05,num*1.2))
    for j in range(num):
        pad(steel,(0,y,start+j*1.2),(3.21,.56,.71),.15,n=8)

def trigger():
    seam(blued,[(0,-4,4.7),(0,-8,6),(0,-9,8),(0,-9,14.4),(0,-6,16)],.49)
    seam(steel,[(0,-4,11.3),(0,-6.8,11),(0,-8,10.36)],.52)

def armory():
    for k in range(4):
        bind('Upper'+str(k))
        length=[54,67,43,90][k]
        fore=[32,37,24,44][k]
        tone=[('736650',3),blued,('373b37',3),sand][k]
        panel(blued,5.94,[(-9,2),(-7,4.3),(18,4.3),(22,3.8),(24,1.4),
            (24,-2.61),(15,-3.75),(14,-5),(5,-4),(4,-6),(-5.3,-7.2),(-8,-4)])
        loft(steel,(0,2.52,6),[(-15,2.66,1.74),(-14.6,3,2),(15,3,2),(17,2,1.71)],
             .47,16,(90,0,0))
        rails(-6,22,5.36)
        # Finish the rear sight line with a recessed latch and two retaining pins.
        pad(steel,(0,1.08,23.53),(5.76,5.66,2.1),.29,n=16,ex=.52)
        pad(blued,(0,1.29,24.53),(4.87,4.52,.62),.2,n=12,ex=.47)
        pad(black,(0,1.72,24.92),(2.81,2.72,.44),.21,n=12)
        for j in range(5): pad(edge,(0,.73+j*.45,25.24),(2.55,.14,.22))
        for s in sides:
            axial(black,24.59,24.99,.39,.04,s*1.72)
            axial(edge,24.99,25.09,.22,.04,s*1.72,6)
            pad(steel,(s*2.7,2.4,19.5),(.74,2.1,7),.16)
            for i in range(6):
                pad(black,(s*3.13,2.4,17.4+i*.82),(.18,1.68,.37),.14,(-22,0,0))
            # White paint witness marks on the selector.
            for j in range(3):
                pad(ivory,(s*3.49,.74,15+j*.62),(.16,.42,.28))
        if k in [0,2]:
            axial(blued,-fore-2,-fore+8,1.57,.14,4.71)
            axial(steel,-fore-3.1,-fore,1.84,.14,4.71)
            axial(optic,-fore-3.21,-fore-3.09,1.48,.14,4.71)
            pad(black,(3.95,.13,-fore+4.4),(2.25,4.68,6.51))
            for j in range(4): axial(rubber,-fore+j,-fore+j+.41,1.74,.14,4.71)
        if k==0:
            pad(blued,(0,3.54,-44),(1.6,7.27,2.12),.1,(-9,0,0))
            for s in sides: pad(steel,(s*1.11,7.61,-44),(.38,2.91,1.82),.12,(0,0,-12*s))
        for s in sides:
            panel(tone,.58,[(-7,1),(-6,2.7),(17,2.7),(21,.2),(19,-1.7),
                 (6,-1.7),(3,-4.32),(-5,-5.7)],s*3)
            pad(black,(3.36*s,1.24,2.52),(.36,1.96,15.6))
            pad(steel,(3.62*s,1.16,4.3),(.45,1.4,8.64))
            for z in (-5.1,3.2,15,19.5): pin(3.43*s,-1.89,z,.43)
            for i in range(4):
                pad(edge,(s*3.42,-.49,10+i*.63),(.3,.48,.21))
            pin(3.5*s,-.43,15,.88)
            pad(black,(3.68*s,-1.07,13),(.44,.8,4.36),.15,(-21,0,0))
        panel(rubber,4.59,[(14.2,-3),(21,-3),(20.3,-7),(24,-17.4),
                            (18.2,-18.68),(16,-14),(15,-8)])
        for j in range(10):
            pad(black,(0,-7.66-j*.89,17.92+j*.28),(4.71,.43,5.23),.16,(-14,0,0),12,.54)
        trigger()
        axial(blued,-length,-6,1.21 if k!=1 else 1.77)
        axial(steel,-length,-length+7,1.81)
        axial(black,-length-.14,-length+.13,1.05)
        for j in range(4): axial(black,-length+1+j,-length+1.4+j,1.89)
        if k in (2,3):
            axial(blued,-length,-length+14,2.7)
            for j in range(6): axial(steel,-length+10+j*.6,-length+10.25+j*.6,2.75)
            axial(black,-length-.26,-length-.01,1.36)
        if k==1:
            axial(steel,-length+6,-7,1.35,-3.51)
            for j in range(11): axial(rubber,-fore+j*1.76,-fore+1.4+j*1.76,3.47,-2.56)
            for i in range(5):
                z=-4+i*2.7
                tube(('713628',3),(-4,-3.8,z),(-4,2.65,z),1.22)
                tube(('b99559',2),(-4,2.65,z),(-4,3.2,z),1.27)
        else:
            loft(tone,(0,.07,0),[(-fore,2.95,3.32),(-fore+.61,3.33,3.94),
                (-9,3.35,3.94),(-8,3,3.8)],.56,16,(90,0,0))
            rails(-fore+1,round((fore-9)/1.2),4.6)
            for s in sides:
                for j in range((fore-9)//4):
                    for y in [-1.17,1.39]:
                        pad(black,(s*3.3,y,-fore+2.56+j*4),(.34,1.1,3.24),.32,n=12,ex=.56)
                for z in [-9.56,-fore+1]: pin(3.45*s,-.08,z,.51)
            if k!=3:
                panel(rubber,4.32,[(-20,-3),(-13,-3),(-13,-6),(-14,-7),(-13,-15),
                                   (-18,-15),(-18.4,-7)])
                for j in range(7):
                    strap(black,0,-8-j,-16+j*.07,2.32,2.71,.52)
            else:
                for s in sides:
                    tube(steel,(s*3,-3,-35),(s*4,-5.2,-59),.74)
                    axial(rubber,-60,-58,1.24,-5.2,4*s)
        bind('Stock'+str(k))
        axial(steel,21,49,2.59,.66)
        for i in range(5): axial(blued,24+i*1.2,24.6+i*1.2,2.73,.66)
        end=[55,56,48,60][k]
        panel(tone,5.64,[(31,2.75),(end-4,3.61),(end,1.74),(end,-12.1),
            (end-4,-11.6),(35,-4.2),(31,-3.72)])
        pad(rubber,(0,-4,end),(6,16.9,1.87),.21,(-6,0,0),12,.44)
        for s in sides:
            panel(black,.36,[(38,-2),(end-3,-2),(end-3,-8)],s*2.88)
            pin(s*2.98,.2,end-4,.83)
            # Recessed sling point, ribbed cheek rest and insert mould seam.
            for j in range(6):
                pad(blued,(s*2.85,1.05,33+j*1.41),(.42,1.89,.54),.18,(14,0,0))
            pad(rubber,(s*2.92,-3.69,end-5.22),(.47,1.83,3.54),.24)
            pin(s*3.13,-3.69,end-5.15,.62)
            seam(steel,[(s*2.84,-1,32),(s*2.84,-.86,end-7),(s*2.84,-1.47,end-1.42)],.076)
        for j in range(9): pad(black,(0,2.1-1.57*j,end+.97),(5.4,.61,.38),.2)
        bind('Clip'+str(k))
        h=[21,7,19,12][k]
        d=[5.42,5.4,3.28,5.74][k]
        rows=[(-4-t*h,2.49,d,-t*t*(6 if not k else 1)) for t in np.linspace(1,0,10)]
        loft(steel,(0,0,0),rows,.32,14)
        for s in sides:
            for j in [-.63,0,.63]:
                loft(blued,(s*2.5,0,j*d),[(y,.16,.41,z) for y,a,b,z in rows],.45,6)
        pad(rubber,(0,-4-h,rows[0][-1]),(5.42,1.27,2*d+.44),.17,(22 if not k else 0,0,0))
        bind('Backup'+str(k))
        front=[-8,-20,-13,-29][k]
        panel(rubber,4.32,[(-3,.66),(21,.66),(22,-3.84),(20.45,-5.36),(23,-17),
                         (17,-18),(14,-6),(10,-4.7),(-3,-4)])
        trigger()
        panel(steel if k==1 else blued,4.79,[(max(-11,front),-.45),(max(-10,front+1),3.7),
            (20,3.72),(22,2.45),(22,-1.27),(7,-1.5)])
        axial(blued,front,-1,1.53,1.52)
        axial(black,front-.19,front,1.02,1.52)
        if k==3:
            axial(rubber,front,-6,2.24,1.52)
            for i in range(5): axial(steel,front+i*.91,front+i*.91+.32,2.31,1.52)
        if k==1:
            axial(steel,-5,9,3.64,.15)
            for j in range(6):
                axial(blued,-4,8,.92,3.12*cos(j*pi/3),3.12*sin(j*pi/3))
        if k==2: pad(tone,(0,-1,-5),(5.14,6,11))
        for s in sides:
            for i in range(8):
                pad(rubber,(s*2.46,1.62,13.55+i*.82),(.16,3.45,.42),.13,(-17,0,0))
            pad(blued,(s*1.42,4.6,19),(1.29,1.83,1.76))
            pad(ivory,(s*1.42,4.6,20),(.44,.59,.22))
            pin(s*2.43,-2,12,.54)
            panel(tone,.54,[(15,-6),(20,-6),(22,-16),(17.3,-16.5)],s*2.16)
        pad(blued,(0,4.51,-5),(.86,1.62,1.5))
        pad(ivory,(0,4.67,-4.16),(.38,.47,.18))
    bind('SmallClip')
    pad(black,(0,-14,19),(4.64,8,6.41),.17,(-12,0,0))
    pad(rubber,(0,-18.21,20),(5.11,1.31,7.36))
    bind('Reflex')
    pad(blued,(0,6.62,9),(7.7,2,12))
    pad(steel,(0,8.22,10),(7.41,1.58,8.44))
    for s in sides:
        x=4.09*s
        pad(blued,(x,11,8),(.96,6.6,4.43))
        pad(blued,(3.31*s,15.28,8),(.88,3.7,4.46),.13,(0,0,s*32))
        pad(steel,(s*3.96,8.24,10.25),(1.32,3.85,6.37),.14)
        pad(steel,(s*4.38,11.86,8.3),(.89,6.1,4.57))
        pad(sand,(s*4.67,11.81,8.32),(.56,5.94,4.61))
        for j in range(3): pad(black,(s*5,10.64+j*.95,8.52),(.18,.44,2.38))
        pin(4.67*s,9.44,10,1)
        pin(4.67*s,7.26,12,.68)
        axial(black,10.5,10.9,.45,11,x)
        axial(edge,10.85,10.97,.25,11,x,6)
    pad(blued,(0,16.77,8),(5.41,.84,4.46))
    pad(rubber,(0,8.72,14.49),(5.2,2.51,2.2))
    for s in sides:
        axial(black,15.45,15.87,.76,8.89,s*1.15)
        pad(ivory,(s*1.15,8.89,15.92),(.74,.11,.08))
    pad(ivory,(1.15,8.89,15.92),(.1,.76,.08))
    bind('Scope')
    for z in [2,13]:
        pad(steel,(0,7,z),(4.72,3.94,3))
        axial(black,z-1,z+1,3.64,12.58)
    axial(blued,-16,23,2.76,12.58)
    for z,r in [(-16,4.26),(17,3.72)]:
        axial(rubber,z,z+7,r,12.58)
        for i in range(5): axial(steel,z+i,z+i+.33,r+.14,12.58)
    axial(optic,24,24.17,3,12.58)
    tube(steel,(0,15,5),(0,18,5),2.61)


def view_parts():
    bind('Fore')
    tailored(fatigue,0,[(-27,4.22,4.3),(-22,5.1,5.21),(-12,5.3,5.8),(-5,6.4,6.7),(1,5.6,6)],7,30)
    bind('Tendon')
    tailored(denim,0,[(-27,4.22,4.3),(-22,5.1,5.21),(-12,5.3,5.8),(-5,6.4,6.7),(1,5.6,6)],14,28)
    for k in ['Claw','Fist']:
        bind(k)
        for v,n,uv,c,f in parts['SickPalm_R']:
            d=v-[20.6,86.4,0]
            if k=='Fist':
                d[:,1]*=.69
                d[:,0]*=1.27
            mesh(d,f,skin,uv)
    bind('Cuff')
    for j in range(6):
        axial(canvas if j%2 else vest,1.4*j,1.41*j+1.6,4.65+j*.17)
    bind('Chrono')
    axial(black,5,9,5.64)
    for r,y,m in [(3.1,5.45,blued),(2.86,5.92,rubber),(2.44,6.15,black)]:
        tube(m,(0,y-.32,7),(0,y+.24,7),r,32)
    for j in range(12):
        t=j*pi/6
        seam(ivory,[(sin(t)*r,6.42,7+r*cos(t)) for r in [1.88,2.18]],.079)
    seam(ivory,[(-1,6.51,8),(0,6.51,7),(1.6,6.51,7.3)],.077)
    for s in sides:
        bind('TriggerGlove' if s>0 else 'SupportGlove')
        roundel(rubber,(4.3*s,0,1.64),(5.4,10.64,8.52),(-14,0,0))
        roundel(black,(s*4.45,-1,4.44),(6.3,8.7,7.87))
        for j in range(4):
            h=3-j*2.06
            pts=[(s*4.2,h,1.2),(s*3.1,h,-2.61),(-s*.5,h,-3.69),(-s*3.24,h,-1.7),(-s*3.4,h,.74)]
            if s==1 and j==0: pts=[(4.4,h,1.2),(4.1,h,-3.8),(2.6,h,-6.3),(0,h,-7)]
            wire(rubber,pts,1.08,10)
            for pt in pts: roundel(rubber,pt,(2.25,2.08,2.54),n=8)
            pad(black,(s*5.96,h,-.5),(1.32,1.75,3.8),.32,(-5,-19*s,0),12,.62)
        wire(rubber,[(4*s,0,4.61),(2*s,3,4.27),(-1*s,4,3.22),(-4*s,3,1)],1.42,12)

for z in [False,True]: clothing(z)
combat_gear()
helmet()
pathogen()
armory()
view_parts()
mats=[]
for i,label in enumerate(['Ripstop','Webbing','Anodized','Polymer','Lens','Patch','Skin','Iris']):
    m=bpy.data.materials.new(label)
    m.use_nodes=True
    nodes=m.node_tree.nodes
    links=m.node_tree.links
    bs=nodes.get('Principled BSDF')
    bs.inputs['Metallic'].default_value=[0,0,.68,.09,.75,0,0,0][i]
    bs.inputs['Roughness'].default_value=[.77,.82,.39,.61,.14,.8,.58,.34][i]
    color=nodes.new('ShaderNodeVertexColor')
    color.layer_name='Pigment'
    links.new(color.outputs[0],bs.inputs['Base Color'])
    if i in (0,1,2,3,6):
        dirt=nodes.new('ShaderNodeTexNoise')
        dirt.inputs['Scale'].default_value=31 if i<2 else 59
        dirt.inputs['Detail'].default_value=6
        dirt.inputs['Roughness'].default_value=.73
        links.new(nodes.new('ShaderNodeTexCoord').outputs['Object'],dirt.inputs['Vector'])
        ramp=nodes.new('ShaderNodeValToRGB')
        ramp.color_ramp.elements[0].position=.32
        ramp.color_ramp.elements[0].color=(.24,.225,.21,1)
        ramp.color_ramp.elements[1].position=.66
        ramp.color_ramp.elements[1].color=(1.68,1.56,1.44,1)
        links.new(dirt.outputs[0],ramp.inputs[0])
        tint=nodes.new('ShaderNodeMixRGB')
        tint.blend_type='MULTIPLY'
        tint.inputs[0].default_value=.82
        links.new(color.outputs[0],tint.inputs[1])
        links.new(ramp.outputs[0],tint.inputs[2])
        links.new(tint.outputs[0],bs.inputs['Base Color'])
    if i!=4:
        coords=nodes.new('ShaderNodeTexCoord')
        noise=nodes.new('ShaderNodeTexNoise')
        noise.inputs['Scale'].default_value=380 if i!=6 else 210
        noise.inputs['Detail'].default_value=2
        links.new(coords.outputs['Object'],noise.inputs['Vector'])
        bump=nodes.new('ShaderNodeBump')
        bump.inputs['Strength'].default_value=.31
        bump.inputs['Distance'].default_value=.001
        links.new(noise.outputs[0],bump.inputs['Height'])
        links.new(bump.outputs[0],bs.inputs['Normal'])
    mats.append(m)

def xyz(pt):
    return Vector((pt[0],-pt[2],pt[1]))*.01

def skeleton():
    arm=bpy.data.armatures.new('Human')
    rig=bpy.data.objects.new('Operator',arm)
    sc.collection.objects.link(rig)
    bpy.context.view_layer.objects.active=rig
    bpy.ops.object.mode_set(mode='EDIT')
    for name,(parent,a,b) in bones.items():
        joint=arm.edit_bones.new(name)
        joint.head=xyz(a)
        joint.tail=xyz(b)
        if parent: joint.parent=arm.edit_bones[parent]
    bpy.ops.object.mode_set(mode='OBJECT')
    arm.display_type='OCTAHEDRAL'
    return rig

rig=skeleton()
objects={}
def build(name,chunks):
    v,n,uv,c=[np.vstack([row[i] for row in chunks]) for i in range(4)]
    f=np.vstack([row[4]+k for row,k in zip(chunks,np.cumsum([0]+[len(row[0]) for row in chunks]))])
    tree=cKDTree(np.vstack((v,v[f].mean(1))))
    ao=np.ones(len(v))
    for distance in [.75,1.9,4.3]:
        ao*=np.clip(.46+.56*tree.query(v+n*distance)[0]/distance,.56,1.)
    x,y,z=v.T
    channel=(8*c[:,3]).astype(int)
    wear=np.sin(.42*x+.25*y+.57*z)+.61*np.cos(.79*x-.23*z+.53*y)+.44*np.sin(1.34*x+1.28*z)
    tint=np.where(channel==0,1+.28*wear+.07*np.sin(3*y),1+.087*wear)
    c[:,:3]*=np.clip(ao*tint,.18,1.7)[:,None]
    # Mud spray follows the folds and accumulates around boots and trouser cuffs.
    if name.startswith(('SickLeg','PatrolLeg','PatrolArms','SickArms','Quarantine')):
        fleck=np.cos(x*3.3+y*.88+z*.74)*np.sin(z*1.9+y*2.15)
        dirt=np.clip(.39+.37*wear+.68*fleck,0,1)*np.where(y<28,.73,.31)
        if name.startswith('Sick') or name=='Quarantine': dirt*=1.24
        c[:,:3]*=1-dirt[:,None]*np.array([.18,.39,.61])
        c[:,:3]+=np.maximum(dirt-.29,0)[:,None]*np.array([.066,.037,.014])
    if name.startswith(('Upper','Backup','Stock','Clip')):
        scuff=np.clip((wear-1.12)*.72,0,.7)*np.clip(ao-.54,0,.46)
        c[:,:3]+=scuff[:,None]*np.array([.178,.167,.148])
    data=bpy.data.meshes.new(name)
    points=v[:,[0,2,1]]*[.01,-.01,.01]
    data.from_pydata(points.tolist(),[],f.tolist())
    data.update()
    shade=data.color_attributes.new(name='Pigment',type='FLOAT_COLOR',domain='POINT')
    shade.data.foreach_set('color',c.astype('f').ravel())
    layer=data.uv_layers.new(name='UVMap')
    layer.data.foreach_set('uv',uv[f].astype('f').ravel())
    data.polygons.foreach_set('use_smooth',np.ones(len(f),bool))
    data.normals_split_custom_set_from_vertices((n[:,[0,2,1]]*[1,-1,1]).tolist())
    obj=bpy.data.objects.new(name,data)
    sc.collection.objects.link(obj)
    objects[name]=obj
    binding=bindings[name]
    if binding:
        obj.parent=rig
        obj.modifiers.new('Weighted skin','ARMATURE').object=rig
        weights=binding(v) if callable(binding) else {binding:np.ones(len(v))}
        # Split the sole across the ball of the foot independently of ankle height.
        if name.startswith(('SickLeg','PatrolLeg')):
            side=name[-2:]
            t=np.clip((-v[:,2]-10)/6,0,1)
            toe=weights['Foot'+side]*t*t*(3-2*t)
            weights['Foot'+side]-=toe
            weights['Toes'+side]=toe
            assert np.max(toe)>.99
        if name.endswith('Face'):
            # Move the chin with the lower teeth but leave the skull and neck fixed.
            jaw=np.clip((156.5-v[:,1])*.52,0,1)*np.clip((-v[:,2]-4)*.19,0,1)
            weights['Jaw']=jaw*.87
            for key in ['Head','Neck']:
                weights[key]*=1-weights['Jaw']
        assert np.allclose(sum(weights.values()),1),name
        for key,w in weights.items():
            w=np.rint(w*100).astype(int)
            if w.max()==0: continue
            vg=obj.vertex_groups.new(name=key)
            for val in np.unique(w[w>0]):
                vg.add(np.nonzero(w==val)[0].tolist(),val/100,'REPLACE')
    return channel[f[:,0]]

faces={key:build(key,ch) for key,ch in parts.items()}
def export(filename,weighted):
    bpy.ops.object.select_all(action='DESELECT')
    rig.select_set(weighted)
    for k,obj in objects.items(): obj.select_set(bool(bindings[k])==weighted)
    bpy.ops.export_scene.gltf(filepath=str(out/filename),export_format='GLB',use_selection=True,
        export_animations=False,export_skins=True,export_materials='NONE',export_vertex_color='ACTIVE',
        export_active_vertex_color_when_no_material=True,export_yup=True,export_rest_position_armature=True)

export('personnel.glb',True)
export('fieldkit.glb',False)
for key,obj in objects.items():
    for m in mats: obj.data.materials.append(m)
    obj.data.polygons.foreach_set('material_index',faces[key].astype('i'))
    obj.hide_render=obj.hide_viewport=True

roles=[
    ['Night','Radio'],['Breather','Guard'],['Medic','MedicBand'],['Hood','Mantle'],
    ['Runners'],['Broken','Shell','Wards','Feral'],['Growth','Contagion'],['Hood','Shroud']]
def pose(arm,name,angles):
    pb=arm.pose.bones[name]
    axis=pb.bone.matrix_local.to_3x3()
    delta=Euler(tuple(map(radians,angles))).to_matrix()
    pb.rotation_quaternion=(axis.inverted() @ delta @ axis).to_quaternion()

def equip(arm,k):
    gun=bpy.data.objects.new('Grip socket',None)
    sc.collection.objects.link(gun)
    gun.empty_display_size=.04
    gun.parent=arm
    gun.location=xyz((1,128,-33))
    gun.rotation_euler=(radians(-18),0,radians(61))
    gun.scale=(.77,)*3
    for name in ['Upper'+str(k),'Stock'+str(k),'Clip'+str(k),'Scope' if k==3 else 'Reflex']:
        obj=bpy.data.objects.new(name,objects[name].data)
        sc.collection.objects.link(obj)
        obj.parent=gun
    for s in sides:
        suf='_R' if s>0 else '_L'
        shoulder=xyz((20.6*s,142,0))
        grip=(0,-10.5,19.2) if s>0 else (-2.7,-9,-17)
        delta=gun.location+gun.rotation_euler.to_matrix() @ (xyz(grip)*.77)-shoulder
        d=min(delta.length,.638)
        aim=delta.normalized()
        pole=Vector((s*.52,-.17,-1))
        bend=(pole-aim*pole.dot(aim)).normalized()
        split=(.293**2-.348**2+d*d)/(2*d)
        elbow=aim*split+bend*max(.293**2-split**2,0)**.5
        a=Vector((0,0,-1)).rotation_difference(elbow.normalized())
        b=Vector((0,0,-1)).rotation_difference((aim*d-elbow).normalized())
        for part,q in [('Arm',a),('Elbow',a.inverted()@b)]:
            pb=arm.pose.bones[part+suf]
            basis=pb.bone.matrix_local.to_quaternion()
            pb.rotation_quaternion=basis.inverted() @ q @ basis
    def follow(obj, joint):
        bpy.context.view_layer.update()
        world=obj.matrix_world.copy()
        obj.parent_type='BONE'
        obj.parent_bone=joint
        obj.matrix_world=world
    follow(gun,'Wrist_R')
    for key in ['Backup'+str(k),'SmallClip']:
        obj=bpy.data.objects.new(key,objects[key].data)
        sc.collection.objects.link(obj)
        obj.parent=arm
        obj.location=xyz((22,78,-1))
        obj.rotation_euler.x=-pi/2
        obj.scale=(.7,)*3
        follow(obj,'Thigh_R')

def assemble(k):
    dead=k>=4
    arm=rig.copy()
    arm.data=rig.data.copy()
    arm.name=['Falcon','Bastion','Spark','Ghost','Fang','Crag','Wailer','Wraith'][k]
    arm.data.name=arm.name+" skeleton"
    sc.collection.objects.link(arm)
    arm.location=((k%4)*4+(-.46 if dead else .46),0,0)
    arm.rotation_euler.z=radians(-18 if dead else 32)
    keys=roles[k]+([['Face','CragFace','WailerFace','WraithFace'][k-4],'Mandible','Quarantine'] if dead else
            ['Carrier','Harness','Mask','Shemagh','Holster']+(['Shell'] if k!=3 else []))
    for name,src in objects.items():
        if name not in keys and not name.startswith('Sick' if dead else 'Patrol'): continue
        obj=bpy.data.objects.new(name,src.data)
        sc.collection.objects.link(obj)
        obj.parent=arm
        obj.modifiers.new('Skin','ARMATURE').object=arm
    pose(arm,'Thigh_L',(4,5,0))
    pose(arm,'Thigh_R',(-4,-6,0))
    pose(arm,'Knee_L',(-9,0,0))
    if dead:
        pose(arm,'Jaw',(-7,0,0))
        pose(arm,'Chest',(13,0,0))
        pose(arm,'Head',(-8,8,7))
        pose(arm,'Arm_L',(-3,12,0))
        pose(arm,'Arm_R',(3,-14,0))
        pose(arm,'Elbow_R',(19,0,0))
        pose(arm,'Elbow_L',(23,0,0))
    else:
        pose(arm,'Head',(0,0,-14))
        equip(arm,k)

for k in range(8): assemble(k)
# Keep the separate first-person parts editable without cluttering the studio.
library=bpy.data.collections.new('First person parts')
sc.collection.children.link(library)
library.hide_render=True
library.hide_viewport=True
for name,obj in objects.items():
    if name in ['Claw','Fist','Tendon','TriggerGlove','SupportGlove','Fore','Cuff','Chrono']:
        sc.collection.objects.unlink(obj)
        library.objects.link(obj)
        obj.hide_render=obj.hide_viewport=False
    else: bpy.data.objects.remove(obj,do_unlink=True)
bpy.data.objects.remove(rig,do_unlink=True)


sc.world=bpy.data.worlds.new("Slate")
sc.world.color=(.015,.018,.021)
bpy.ops.mesh.primitive_plane_add(size=200, location=(0,0,-.007))
floor=bpy.data.materials.new('Studio slate')
floor.diffuse_color=(.044,.053,.064,1)
bpy.context.object.data.materials.append(floor)
profile=[(2.1,-.01),(2.65,.08),(2.99,.36),(3.18,.74),(3.21,1.3),(3.22,7.)]
curve=bpy.data.meshes.new("Cove")
curve.from_pydata([((r+1.6)*cos(i*pi/40),(r+1.6)*sin(i*pi/40),z) for r,z in profile for i in range(80)],[],
    [(j+i,j+80+i,j+80+(i+1)%80,j+(i+1)%80) for j in range(0,(len(profile)-1)*80,80) for i in range(80)])
curve.materials.append(floor)
for face in curve.polygons: face.use_smooth=True
stage=bpy.data.objects.new('Cove',curve)
stage.hide_viewport=True
sc.collection.objects.link(stage)
def point(obj, target):
    obj.rotation_euler=(Vector(target)-obj.location).to_track_quat('-Z','Y').to_euler()
def softbox(pos,power,size,color):
    bpy.ops.object.light_add(type='AREA',location=pos)
    lamp=bpy.context.object
    lamp.data.energy=power
    lamp.data.shape='DISK'
    lamp.data.size=size
    lamp.data.color=color
    point(lamp,(0,0,1.2))
softbox((2.3,3,3.8),245,2.1,(1,.86,.69))
softbox((-2,2,2.2),86,2.4,(.68,.8,1))
softbox((1,-1.7,2.9),225,1.8,(.56,.75,1))
softbox((-2,-.8,1.8),165,1.3,(1,.58,.29))
bpy.ops.object.camera_add()
cam=sc.camera=bpy.context.object
sc.render.engine='CYCLES'
sc.cycles.samples=64
sc.cycles.use_denoising=False
sc.cycles.max_bounces=1
sc.cycles.sample_clamp_indirect=1.6
sc.render.resolution_x=sc.render.resolution_y=512
sc.render.resolution_percentage=100
sc.render.image_settings.file_format='PNG'
sc.view_settings.look='AgX - Medium High Contrast'
bpy.context.preferences.filepaths.save_version=0
for index,(angle,height,focus,width) in enumerate([(0,1.98,.96,2.14),(31,2.04,1.40,1.62),(161,2.31,.98,2.22)]):
    cam.location=(sin(radians(angle))*4,cos(radians(angle))*4,height)
    cam.data.lens=36*4/width
    cam.data.clip_end=88
    point(cam,(0,0,focus))
    if index==0:
        sc.render.filepath="//angle0.png"
        for area in bpy.context.screen.areas:
            if area.type=='VIEW_3D':
                space=area.spaces.active
                space.overlay.show_overlays=False
                space.shading.color_type='VERTEX'
                space.region_3d.view_perspective='CAMERA'
        bpy.ops.wm.save_as_mainfile(filepath=str(out/'Sentinel.blend'),compress=True)
    sc.render.filepath=str(out/f'angle{index}.png')
    bpy.ops.render.render(write_still=True)
