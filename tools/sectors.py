"""Modular, metre-scale environment kit. Front faces local +Z in Godot."""
import os,sys,math,random
sys.path.insert(0,os.path.dirname(__file__))
from foundry import B,E,T,C,reset,save
def depot(mode):
    reset()
    urban=mode=='ruin'
    ice=mode=='lodge'
    h=6.9 if urban else 4.15
    a,b=('brick','cement') if urban else (('wood','strap') if ice else ('marine','steel'))
    B(a,(0,0,h/2),(7.94,5.94,h),.055)
    B('cement',(0,0,.4),(8.07,6.07,.8),.04)
    for i in [-1,1]:
        for j in [-1,1]:
            B(b,(i*3.94,j*2.94,h/2),(.26,.26,h))
        for t in range(1,20):
            if not urban:B(b,(-4+.4*t,i*2.988,h/2),(.051,.091,h))
            if t<15:B(b,(i*3.988,-3+.4*t,h/2),(.094,.074,h))
        for j in range(2 if urban else 1):
            z=2.28+j*3
            B(b,(0,i*3.01,z+1.16),(8.1,.16,.17))
            for x in [-2.54,0,2.54]:
                B('ink',(x,i*3.063,z),(1.72,.1,1.66))
                for u in [-1,1]:
                    B('lamp' if (i*u<0 and x!=0 and j==0 and not urban) or (urban and x>0 and j==1) else 'lead',(x+u*.395,i*3.132,z),(.729,.042,1.39))
                B('coal',(x,i*3.16,z+.17),(1.6,.068,.084))
                B('steel',(x,i*3.152,z-.817),(1.95,.28,.127))
                if urban:
                    B('wood',(x,i*3.214,z+.061),(2.13,.089,.215),.013,(0,22*i,0))
            for y in [-1.6,1.6]:
                B('ink',(i*4.11,y,z),(.172,1.74,1.39))
                for t in range(7):B('steel',(i*4.204,y,z-.5+t*.16),(.101,1.59,.097),.005,(0,25,0))
        B('copper',(i*3.59,-3.123,2.46),(.14,.125,3.34))
    if ice:
        for i in [-1,1]:
            B('snow',(0,i*1.63,h+.626),(8.77,3.98,.341),.087,(-i*26,0,0))
        B('brick',(-2,1.2,5.014),(.671,.628,2.44))
        B('snow',(-2,1.2,6.2),(.83,.82,.22))
    else:
        B('lead',(0,0,h),(8.32,6.31,.353),.049)
        B('cement',(-1,1,h+.513),(3.36,2.17,.97))
        for j in range(6):B('coal',(-1,-.101,h+.29+j*.093),(3,.085,.045))
        C('steel',(2.41,1.97,h+1.99),.073,4)
        for t in range(3):B('ink',(2.41,1.97,h+3.7-t*.59),(2.07-t*.46,.08,.063))
        C('ember',(2.41,1.97,h+4),.101,.216)
    save(mode)
for mode in ['ruin','lodge','hangar']:depot(mode)
reset()
B('copper',(0,0,1.39),(5.97,2.37,2.78),.037)
for i in [-1,1]:
    for j in range(22):B('brick',(-2.866+j*.272,i*1.211,1.391),(.147,.104,2.67))
    for j in [-1,1]:
        B('coal',(i*3.004,j*.571,1.386),(.089,1.123,2.69))
        B('copper',(i*3.053,j*.571,1.386),(.066,1.058,2.58))
        B('steel',(i*3.117,j*.766,1.398),(.072,.067,2.65))
        B('steel',(i*3.117,j*.261,1.398),(.072,.067,2.65))
        B('chalk',(j*2.317,i*1.278,1.912),(.82,.031,.346))
        B('ink',(j*2.317,i*1.305,1.908),(.621,.039,.127))
    for z in [.07,2.72]:B('lead',(0,i*1.26,z),(6.172,.169,.16))
save('freight')
reset()
B('canvas',(0,0,.685),(2.44,1.41,1.37),.047)
for i in [-1,1]:
    for z in [.13,1.23]:
        B('coal',(0,i*.7,z),(2.55,.14,.19))
        B('coal',(i*1.242,0,z),(.098,1.47,.19))
    B('strap',(i*.834,0,.701),(.142,1.494,1.402))
    B('steel',(i*1.236,0,.673),(.059,.58,.263))
    B('ink',(0,i*.733,.717),(.92,.088,.451))
    for j in range(-2,3):B('brass',(j*.16,i*.788,.71),(.098,.036,.31),.005,(0,-24,0))
save('cache')
reset()
C('lead',(0,0,.36),1.48,.72,n=24)
C('steel',(0,0,.723),1.287,.197,n=24)
for i in [-1,1]:
    C('coal',(0,0,1.79),.942,2.173,n=24)
    for j in range(7):
        a=j*2*math.pi/7
        C('glass',(math.sin(a)*.949,math.cos(a)*.949,1.86),.073,1.71)
    T('copper',[(i*1.32,0,.36),(i*1.32,0,2.67),(i*.811,0,3.182)],.099)
for z in [.88,2.91,3.23]:C('lead',(0,0,z),1.12,.211,n=24)
C('lamp',(0,0,3.084),1.08,.114,n=24)
C('ink',(0,0,3.44),.76,.29,n=24)
save('reactor')
reset()
C('wood',(0,0,3.8),.29,7.6,top=.063)
rnd=random.Random(52)
for j in range(8):
    z=1.96+j*.8
    for i in range(8):
        a=i*math.pi/4+j*1.6;r=2.046-j*.201
        x=math.sin(a)*r;y=math.cos(a)*r
        T('pine',[(x,y,z-.58),(x*.59,y*.59,z-.047),(0,0,z+.58)],[0,r*.264,r*.196],6)
        T('snow',[(x,y,z-.521),(x*.59,y*.59,z+r*.17),(0,0,z+.811)],[0,r*.18,r*.16],6)
C('snow',(0,0,7.88),.618,2.39,top=0,n=9)
save('spruce')
reset()
for s in [-1,1]:
    for i in [-1,1]:
        C('steel',(i*1.41,s*1.41,6.17),.157,12.34)
        for j in range(4):
            T('lead',[(i*1.41,s*1.41,j*3),(-i*1.41,s*1.41,j*3+3)],.077)
            T('lead',[(i*1.41,s*1.41,j*3),(i*1.41,-s*1.41,j*3+3)],.077)
for z in [6,12]:B('coal',(0,0,z),(4.03,4.03,.311))
C('steel',(0,0,13.43),.409,2.933)
for j in range(16):
    a=j*math.pi/8
    def dish(t):
        return (3.45*math.cos(t),-.96+1.3*math.sin(t),15.08+3.12*math.sin(t))
    T('chalk',[dish(a),(0,0,14.61)],.086)
    T('copper',[dish(a),dish(a+math.pi/8)],.142)
    if j%4==0:T('lead',[dish(a),(0,-3.31,15.92)],.068)
E('ember',(0,-3.31,15.92),(.216,.21,.23))
save('uplink')
reset()
for i in [-1,1]:
    B('lead',(i*2.851,0,2.71),(.841,1.571,5.42),.093)
    B('brass',(i*2.851,-.801,1.421),(.837,.04,.554))
    for j in range(4):B('coal',(i*2.851,-.821,2.169+j*.241),(.511,.069,.132))
    B('lamp',(i*2.847,-.842,4.039),(.232,.111,1.419))
B('steel',(0,0,5.251),(6.949,1.845,.816),.069)
B('ink',(0,-.939,5.224),(5.223,.071,.533))
for j in range(-4,5):B('gold',(j*.492,-1,5.247),(.272,.053,.343),.005,(0,-29,0))
save('gateway')
