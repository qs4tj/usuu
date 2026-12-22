"""Bake the original modular operator and weapon meshes. Run from the project root.
Coordinates in cm, -Z forward, Y up. Alpha in COLOR_0 selects the surface finish.
Requires NumPy and SciPy only. The resulting glTF is self-contained.
"""
from pathlib import Path
import numpy as np, json, struct
from scipy.spatial.transform import Rotation
from scipy.spatial import cKDTree
from math import pi, sin, cos
out=Path("art/taskforce")
out.mkdir(exist_ok=True)
parts={}
# hex sRGB swatches and material indices. Cloth, gear, steel, polymer, lens, insignia, accents.
ink=('232426',0)
uniform=('393a3c',0)
seam=('4a4a49',0)
black=('212225',3)
rubber=('343434',3)
tan=('897f69',1)
web=('696354',1)
tape=('aaa18a',1)
olive=('615d47',1)
gun=('45474a',2)
edge=('626365',2)
dark=('292b2e',2)
shell=('7a6d60',3)
stock=('918373',3)
lens=('4b5c65',4)
patch=('b3a582',5)
rust=('b7522d',6)
glass=('263f41',4)
white=('d7d4bf',6)
def group(name):
 global chunk
 chunk=parts.setdefault(name,[])
def rot(t):
 return Rotation.from_euler('xyz',t,degrees=True).as_matrix()
def unit(v):
 return v/np.maximum(np.linalg.norm(v,axis=-1,keepdims=True),1e-9)
def mesh(v,f,c,uv=None):
 v=np.array(v,float).reshape(-1,3)
 f=np.array(f,int).reshape(-1,3)
 n=np.zeros_like(v)
 a,b,d=v[f].transpose(1,0,2)
 fn=unit(np.cross(b-a,d-a))
 for i in range(3):np.add.at(n,f[:,i],fn)
 n=unit(n)
 if uv is None:uv=np.stack([v[:,0]+.7*v[:,2],v[:,1]+.32*v[:,2]],1)*.055
 col=np.ones((len(v),4))
 col[:,:3]=(np.array(list(bytes.fromhex(c[0])))/255.)**2.2
 col[:,3]=(c[1]+.5)/8
 chunk.append([v,n,uv,col,f])
def sp(v,p):return np.sign(v)*abs(v)**p
def loft(c,center,rows,p=1,n=16,angle=(0,0,0),fold=0,seed=0,closed=False):
 # rows: height, x radius, depth radius, depth offset, lateral offset
 t=np.arange(n)*2*pi/n+pi/n
 xx,zz=sp(np.cos(t),p),sp(np.sin(t),p)
 verts=[]
 for row in rows:
  y,rx,rz,z,x=(list(row)+[0]*3)[:5]
  w=1.
  if fold:
   u=y+1.5*np.sin(2*t+seed+.23*y)+.42*np.sin(4*t-.32*y+seed)
   w+=fold*(.045*np.sin(7*t+.18*y)+.035*np.sin(4*t+.36*y+seed)-.092*(.5+.5*np.sin(u*1.38))**6+.046*np.cos(u*1.55))
  verts.append(np.stack([x+rx*xx*w,y+0*t,z+rz*zz*w],1))
 v=np.vstack(verts)
 f=[]
 for j in range(len(rows) if closed else len(rows)-1):
  for i in range(n):
   a=j*n+i;b=j*n+(i+1)%n;d=(a+n)%len(v);e=(b+n)%len(v)
   f.extend([(a,d,b),(d,e,b)])
 if not closed:
  last=len(v)-n
  for i in range(1,n-1):f.extend([(0,i,i+1),(last,last+i+1,last+i)])
 mesh(v@rot(angle).T+center,f,c)
def pad(c,pt,size,r=.14,angle=(0,0,0),n=8,ex=.24):
 w,h,d=np.array(size)*.5
 f=min(r*min(size),h*.68,w*.65,d*.65)
 loft(c,pt,[(-h,w-f,d-f),(-h+f,w,d),(h-f,w,d),(h,w-f,d-f)],ex,n,angle)
def roundel(c,pt,dim,angle=(0,0,0),n=12):
 x,y,z=np.array(dim)*.5
 loft(c,pt,[(y*sin(t),x*cos(t),z*cos(t)) for t in np.linspace(-1.49,1.49,8)],1,n,angle)
def tube(c,a,b,r,n=10):
 a,b=np.array(a),np.array(b)
 y=unit(b-a)
 x=unit(np.cross(y,[0,0,1] if abs(y[2])<.95 else [1,0,0]))
 z=np.cross(x,y)
 t=(np.arange(n)+.5)*2*pi/n
 v=r*(np.outer(np.cos(t),x)+np.outer(np.sin(t),z))
 f=[]
 for i in range(n):
  j=(i+1)%n
  f.extend([(i,i+n,j),(i+n,j+n,j)])
 for i in range(1,n-1): f.extend([(0,i,i+1),(n,n+i+1,n+i)])
 mesh(np.vstack([a+v,b+v]),f,c)
def wire(c,pts,r,n=6):
 for a,b in zip(pts,pts[1:]):tube(c,a,b,r,n)
def sleeve(rows,seed):
 profiles=np.array(rows)
 ys=np.linspace(rows[0][0],rows[-1][0],int((rows[-1][0]-rows[0][0])*1.4))
 curve=np.array([np.interp(ys,profiles[:,0],r) for r in profiles.T]).T
 loft(uniform,(0,0,0),curve,.89,24,fold=.46,seed=seed)
def band(c,y,x,z,h):
 loft(c,(0,y,0),[(-h/2,x-.2,z-.2),(-h*.42,x,z),(h*.42,x,z),(h/2,x-.2,z-.2)],.82,16)
def pack(c,x,y,z,w,h,d):
 pad(c,(x,y,z),(w,h,d),.21,n=12,ex=.45)
 pad(web,(x,y+h*.22,z-d*.38),(w*.98,h*.48,d*.36),.18,n=12,ex=.4)
 pad(tape,(x,y+h*.08,z-d*.59),(w*.88,.27,.18))
 pad(olive,(x,y-h*.03,z-d*.59),(w*.22,h*.34,.45))
 tube(dark,(x,y-.09*h,z-.59*d),(x,y-.09*h,z-.65*d),.47)
def bake(filename="fieldkit.glb", build_mesh=None):
 blob=bytearray()
 gl={'asset':{'version':'2.0','generator':'SVZ Taskforce'},'scenes':[{'nodes':[]}],'scene':0,'nodes':[],'meshes':[],'buffers':[],'accessors':[],'bufferViews':[]}
 def data(ar):
  a=np.ascontiguousarray(ar,dtype='<u4' if ar.ndim==1 else '<f4')
  info={'bufferView':len(gl['bufferViews']),'componentType':5125 if a.ndim==1 else 5126,'count':len(a),'type':'SCALAR' if a.ndim==1 else 'VEC'+str(a.shape[1])}
  if a.ndim>1:info.update(min=a.min(0).tolist(),max=a.max(0).tolist())
  gl['bufferViews'].append({'buffer':0,'byteOffset':len(blob),'byteLength':a.nbytes})
  blob.extend(a.tobytes());gl['accessors'].append(info)
  return len(gl['accessors'])-1
 for i,(key,ch) in enumerate(parts.items()):
  if not ch:raise RuntimeError(key)
  v,n,uv,c=[np.vstack([x[j] for x in ch]) for j in range(4)]
  f=np.vstack([row[4]+offset for row,offset in zip(ch,np.cumsum([0]+[len(q[0]) for q in ch]))])
  # Bake contact darkening from adjacent surfaces and light wear on hard edges.
  tree=cKDTree(np.vstack((v,v[f].mean(1))))
  ao=np.ones(len(v))
  for dist in (.68,2.2,5.4):
   nearest=tree.query(v+n*dist)[0]
   ao*=np.clip(.5+.53*nearest/dist,.54,1)
  c[:,:3]*=ao[:,None]
  c[:,:3]*=np.where(((c[:,3]*8).astype(int)==2)[:,None],1.12,1.)
  if build_mesh: build_mesh(key,v,n,uv,c,f)
  at={name:data(arr) for name,arr in [('POSITION',v*.01),('NORMAL',n),('TEXCOORD_0',uv),('COLOR_0',c)]}
  gl['meshes'].append({'name':key,'primitives':[{'attributes':at,'indices':data(f.flatten())}]})
  gl['nodes'].append({'name':key,'mesh':i})
  gl['scenes'][0]['nodes'].append(i)
  print(key,len(f))
 gl['buffers'].append({'byteLength':len(blob)})
 raw=json.dumps(gl,separators=(',',':')).encode()
 raw+=b' '*(-len(raw)%4)
 (out/filename).write_bytes(struct.pack('<4s4I',b'glTF',2,28+len(blob)+len(raw),len(raw),0x4e4f534a)+raw+struct.pack('<I4s',len(blob),b'BIN\0')+blob)

def operator():
 group("Torso")
 sleeve([(-11,12,9,0),(-6,17,12,1),(2,16,11,0),(10,15,10,0),(32,18,12,0),(42,20,10,0),(46,15,9,0),(50,7,7,0)],2)
 # Padded carrier with side cummerbund and layered webbing.
 loft(olive,(0,0,0),[(6,16,12),(9,18,13.3),(22,18,14.2),(32,16,14.8),(42,14,11.9),(44,12,10)],.52,24)
 pad(web,(0,25,-11.7),(30,33,8),.24,n=16,ex=.39)
 for i in range(6):
  pad(tan,(0,20+i*3.3,-15.6),(27,2.45,.97))
  for j in range(-3,4):
   pad(olive,(j*3.82,20+i*3.3,-16.13),(.34,2.6,.28),n=6)
 band(ink,1,18.7,13.7,6)
 for s in (-1,1):
  pad(web,(s*12.8,39,-10.1),(5.8,19,5.4),.23,(28,0,-s*11),12,.37)
  pad(tan,(s*13.9,44,-4.9),(6.1,7.1,16),.25,(17,0,0),12,.5)
  pad(black,(s*12.3,37.8,-14.6),(5.2,6,1.7),.16,(20,0,0))
  for j in (-1,1):pad(tape,(s*12.3,37.9+j*1.87,-15.6),(4.1,.69,1),.18,(20,0,0))
  pack(web,16.8*s,13,-8,8.5,17,10)
  pack(olive,18.6*s,10,1.5,7.1,16,8.6)
  pack(olive,s*17.1,3.3,5.9,6.4,11,10)
  for j in range(3):pad(tan,(s*16.9,21.5+j*2.3,5.6),(1.14,1.8,10))
  for j in range(2):pad(olive,(s*(7+j*4.3),1,-12.5),(2.7,6.8,2.5))
 pad(gun,(0,1,-13.4),(7.4,4.3,2.1))
 pad(black,(0,1,-14.4),(4.2,2.8,.55))
 for j in range(4):
  x=(j-1.5)*7.35
  pack(tan,x,14.2,-16,7.23,15.4,7.1)
  pad(olive,(x,23,-17),(6.5,4.8,4.8),.09)
  for a in (-1,1):pad(tape,(x+a*2,17,-20.18),(.25,5.2,.18))
 for x in [-6.8,0,6.8]:
  pack(web,x,28.5,-16.7,6.2,9.9,4.5)
 pad(patch,(0,37.8,-16.45),(10,3,.64))
 for s in [-1,1]:
  pad(black,(s*2.2,37.8,-16.81),(.7,2,.3),.13,(0,0,-21))
 loft(ink,(0,0,0),[(40,15,12,-1),(44,16,13,-1),(48,14,13,-1.4),(53,11,11,-1),(56,9,10,0)],.85,22)
 for i in range(3):
  roundel(ink if i%2 else uniform,(0,46+i*2.4,-1.7),(29-i*2,8.3,25-i),angle=(10,0,i*9-13),n=20)
 # Rear hydration pack.
 pad(tan,(0,25,14.1),(29,39,13),.23,n=20,ex=.49)
 pad(olive,(0,23,19.7),(24,31,8),.25,n=16,ex=.6)
 pad(web,(0,27,22.1),(20,21,5.6),.25,n=16,ex=.5)
 for i in range(5):pad(tan,(0,19+i*3.4,24.64),(17,2.2,.6))
 for s in [-1,1]:
  pad(ink,(s*10,24,22.4),(2.7,34,2.4))
  pad(rubber,(s*10,18,23.97),(3.6,5,1.5))
  wire(tape,[(s*9,41,18),(s*11,37,21),(s*11,15,21),(s*8,8,20)],.43)
 pad(patch,(0,36.5,23.8),(14,3.6,.64))
 group("Hood")
 loft(ink,(0,0,0),[(-17,6,7,1),(-11,7.8,9,-.4),(-8,8,10,-1),(-4,8.5,10.8,-1),(1,9,10.7,-.4),(6,9,11),(10,7,8),(12,3,4)],.86,28)
 loft(uniform,(0,0,0),[(-12.1,6,7.6,-1),(-9,7.5,9.3,-2),(-5,8.3,10.4,-2),(-2,8.5,10.7,-2),(0,6.6,10,-2)],.77,22,fold=.32)
 for s in (-1,1):
  for j in range(3):
   wire(ink,[(s*1.3,-4.1-j*1.73,-12.45+j*.19),(s*4,-4.35-j*1.64,-11.65+j*.31),(s*6.9,-2.9-j*1.74,-9.2+j*.36)],.18)
  for i in range(3):
   pad(web,(s*(7.6+.76*i),10.1-i,3.9),(1.72,3.45,9.72),.21,(8,0,25*s))
 pad(olive,(0,9.67,10.78),(12,5.7,3),.15,(21,0,0))
 pad(ink,(0,10.11,12.17),(9.5,3,1.1),.15,(21,0,0))
 loft(olive,(0,0,0),[(3.4,10.1,12),(4.1,11.4,13.6),(8.5,11.1,13.3),(12.8,9.6,11.1),(14.7,6.2,8.2),(15.5,2,4)],.83,32)
 band(black,4,11.58,13.8,1.25)
 for s in [-1,1]:
  # Comms headset, retention rails and smoked wraparound goggles.
  roundel(rubber,(s*9.75,-.59,1.8),(6.2,13,10.7))
  pad(web,(s*11.42,-.64,1.34),(3.67,10,8.3),.27,(9,0,0),12,.61)
  pad(olive,(s*11.34,6.5,1),(1.4,3.6,17.4),.18,(-9,0,0))
  wire(black,[(s*10,7,-6),(s*12.8,5.8,-3),(s*13.4,-2,-2),(s*12.6,-4,3)],.45)
  for j in range(4):
   tube(gun,(s*11.7,6.6,-5+3*j),(s*12.2,6.6,-5+3*j),.55)
  pad(black,(s*5.04,.68,-10.4),(11,6.75,5.2),.29,(0,-s*18,-s*4),16,.58)
  pad(lens,(s*5.14,.81,-11.42),(10.1,5.6,4.6),.34,(0,-s*18,-s*5),20,.56)
  wire(web,[(s*.6,3,-13.2),(s*6,3,-12.9),(s*9,2,-10),(s*10.9,1.5,-4.5)],.45)
  pad(web,(s*5.7,11.6,-6.1),(1.35,4.7,12),.13,(-28,0,s*15))
 wire(black,[(11,-3,0),(12,-6,-6),(8,-8,-13),(3,-7.7,-14.1)],.33)
 roundel(rubber,(3,-7.7,-14),(3.8,2,2))
 pad(black,(0,8.97,-12.4),(6,7,2),.2,(-20,0,0))
 pad(gun,(0,8.97,-13.1),(4.6,4,2))
 group("Night")
 pad(gun,(0,13,-13.4),(3.7,11,4),.14,(-7,0,0))
 tube(black,(-7,16,-12),(7,16,-12),1.9)
 for s in (-1,1):
  x=4.05*s
  for i,r in enumerate([2.7,2.5,2.3,2.53,2.82,2.81]):
   tube(gun if i in (1,4) else dark,(x,12.5+i*1.5,-13+i*.68),(x,14+i*1.5,-12.32+i*.68),r,16)
  tube(glass,(x,21.5,-8.92),(x,21.77,-8.81),2.22,16)
  tube(lens,(x,12.59,-12.92),(x,12.2,-13.16),2.08,16)
 group("Defender")
 pad(olive,(0,-6,-10),(15,9,7),.27,(15,0,0),16,.48)
 for x in range(-4,5):pad(black,(x,-6,-13.56),(.52,4,.52),.2,(14,0,0))
 for s in [-1,1]:
  pad(web,(9*s,-6,-4),(4,12,15),.21,(26,-19*s,0),12,.48)
 group("Recon")
 for s in [-1,1]:
  for i in range(8):
   pad(olive if i%3 else web,(s*(10+.12*i),4-i*.86,1+i*1.32),(2,5.6,4),.3,(30,0,14*s))
 group("Radio")
 pad(dark,(-15,29,14),(7,17,7))
 tube(black,(-16,36,14),(-16,48,14),.91)
 tube(black,(-16,45,14),(-19,66,17),.39)
 group("Medic")
 for dim in [(14,4,1),(4,14,1)]:pad(white,(0,25,25.5),dim)
 group("Shells")
 for j in range(6):
  x=10-j*4
  tube(rust,(x,25,-20.7),(x,32,-20.7),1.22)
  tube(tape,(x,32,-20.7),(x,33,-20.7),1.27)
 group("Thigh")
 sleeve([(-44,6.6,7,0),(-40,7.4,8,0),(-34,9.2,9.5,0),(-30,9.45,10.2,0),(-23,9.3,10,0),(-11,9.6,11,0),(1,9.2,11.6,0),(5,7.6,10,1)],3)
 for y in (-14,-25):band(ink,y,9.87,10.7,3.5)
 pad(uniform,(8,-20,1),(5,18,15),.23,(8,0,0),12,.34)
 pad(seam,(10.1,-15,.4),(2,6,14),.15,(8,0,0))
 pad(web,(11.5,-19,-1),(5.91,17,10.7),.19,(7,0,0),12,.32)
 pad(tan,(14,-14,-1.45),(1.63,7,10.5),.2,(7,0,0))
 pad(olive,(15,-17,-1.4),(.81,7,1.96))
 group("Shin")
 sleeve([(-34,5.3,5.6,1),(-29,6.4,7.1,1),(-25,7.3,7.6,1),(-22,6.6,7.3,1),(-19,7.1,7.5,.6),(-13,7.4,7.8,.5),(-4,6.8,7,0),(1,7.4,7.3,0),(5,5,5,0)],5)
 for y in [1,-6]:band(black,y,7.68,8,2.8)
 pad(olive,(0,-1,-6.8),(14.2,17,6),.27,n=16,ex=.56)
 loft(tan,(0,-1,-8.52),[(-7,3.5,1),(-5,5.41,1.79),(-1,6.04,2.49),(4,5.98,1.9),(7,3.8,1.5)],.66,16)
 for j in [-1,1]:
  for s in [-1,1]:roundel(dark,(s*4.34,-1+j*4.4,-9.94),(1.1,1.1,.88))
 for i in range(3):pad(web,(0,-5.6+i*1.08,-10.22-i*.19),(6+i,.36,.42))
 loft(black,(0,0,0),[(-50.1,5.81,13.5,-5),(-49.46,6.15,14,-5),(-47.3,6.4,14,-5),(-44.2,6.1,13.4,-5),(-43,6,12,-4),(-40,5.4,8,-1),(-37,5.3,6.7,1),(-27,5.66,6.6,1)],.65,18)
 pad(ink,(0,-49,-5),(12.7,3.1,28.8),.18,n=16,ex=.55)
 for j in range(8):pad(rubber,(0,-50,-16+j*3.18),(12.44,1.36,2.34))
 for j in range(6):
  for s in (-1,1):tube(seam,(s*3,-44+j*2,-11+min(j*2,5)),(-s*3,-42+j*2,-9.6+min(j*2,4)),.28,5)
 group("Sleeve")
 sleeve([(-32,5,5,0),(-26,6.1,6.3,0),(-20,6.33,6.67,0),(-11,7.45,7.61,0),(-3,8.12,8.32,0),(1,7.9,7.8,0),(5,6,6,0),(7.7,2,2,0)],1)
 pad(ink,(6.02,-8,0),(4.72,15,12.8),.2,n=12,ex=.52)
 pad(olive,(8.3,-8,0),(1.1,9.6,9.4))
 pad(patch,(8.95,-6,0),(.39,3.6,8.6))
 for j in range(3):pad(ink,(9.21,-6,2.1-j*2),(.31,2.6,.78),.13,(20,0,0))
 group("Fore")
 sleeve([(-27,4.1,4.6,0),(-23,4.9,5,0),(-19,5.76,6,0),(-14,5.11,5.73,0),(-7,6.7,6.81,0),(0,5.91,6.13,0),(4,4.51,4.5,0)],7)
 band(ink,-24.4,5.31,5.55,4.1)
 pad(rubber,(4.8,-24,0),(1,3.24,5))
 group("Glove")
 pad(ink,(0,-5,0),(7.6,11,9),.35,n=12,ex=.73)
 for i in range(4):
  z=i*2.04-3.1
  roundel(rubber,(3.4,-7,z),(2.5,4.8,2.3),n=8)
  wire(ink,[(2,-8,z),(1.3,-12,z),(-2.8,-12.5,z),(-4.5,-10,z)],1.25,8)
  tube(seam,(-1,-12.35,z),(-1.76,-12.41,z),1.3,8)
 tube(ink,(-3,-4,-3),(-4.55,-8,-4),1.86)

def barrel(c,z0,z1,r,y=0,n=12,x=0):
 tube(c,(x,y,z0),(x,y,z1),r,n)
def bolt(x,y,z,r):
 s=np.sign(x)
 tube(gun,(x-s*.45,y,z),(x+s*.17,y,z),r,10)
 tube(dark,(x+s*.17,y,z),(x+s*.22,y,z),r*.61,6)
def rifle():
 group("Receiver")
 pad(gun,(0,-.51,7),(6.9,9.4,32),.17,n=12)
 # Stamped dust cover, with ribs, rear latch and hinge.
 loft(gun,(0,2,7),[(-16.8,2.8,2.2),(-16.3,3.45,3.6),(-15.8,3.55,3.8),(14.8,3.55,3.8),(16,3.28,3.45),(16.24,2.73,3.2)],.69,20,(90,0,0))
 for j in [-6,0,7,13,21]:
  barrel(dark,j,j+.54,3.81,2,16)
  barrel(edge,j+.49,j+.64,3.83,2,16)
 pad(dark,(0,1.67,22.9),(6.2,6.9,2.9),.26,n=12,ex=.6)
 pad(edge,(0,2.36,24.52),(2.63,1.42,1.6))
 for j in range(4):pad(dark,(0,2+j*.25,25.34),(2.44,.1,.15))
 for s in [-1,1]:
  pad(dark,(s*3.5,-2,6),(.45,3.91,31),.12)
  pad(gun,(s*3.51,-1.,-1),(.85,3.4,7),.23,n=12)
  for z in (-7.2,-4.5,7.3,10.6,17.2,20.4):bolt(s*3.73,-2.5,z,.54)
  bolt(s*3.75,.38,15,.99)
  pad(dark,(s*3.58,1.1,-.7),(.59,1.84,14),.15)
  pad(edge,(s*3.86,1.24,-4.7),(.65,.78,4))
  for j in range(4):pad(edge,(s*3.83,-1.72,8+j*.38),(.08,.78,.11))
 for side in [-1,1]:
  bolt(side*4.44,-1.31,17,1.44)
  pad(edge,(side*4.03,-.72,12.8),(.45,.96,8.44),.18,(7,0,0))
  for j in range(6):
   pad(dark,(side*4.28,-1+j*.16,10),(.21,.106,2.4))
  tube(gun,(side*3.2,1.98,-9.7),(side*4.22,1.98,-9.7),1.41)
  for j in range(3):pad(edge,(side*3.94,.61,-6+j*.91),(.12,.73,.32))
 tube(black,(3.5,1,-4.1),(6.61,2.1,-4.5),.67)
 tube(gun,(6.31,2,-4.5),(7.18,2.42,-4.78),.95)
 # Grip, trigger guard and two-tone stock.
 pad(shell,(0,-10.9,18.87),(5.3,14.6,7),.21,(-13,0,0),12,.47)
 for j in range(9):pad(stock,(0,-7-j,18.1+j*.227),(5.46,.48,6.27),.21,(-13,0,0))
 pad(black,(0,-17.2,20.21),(5.68,1.1,7.36),.23,(-13,0,0))
 wire(dark,[(0,-4,5),(0,-9,6.1),(0,-10,8),(0,-10,15.11),(0,-6,16.2)],.63)
 wire(gun,[(0,-4,11),(0,-7,11),(0,-9,10)],.6)
 group("Buttstock")
 pad(black,(0,-1,24),(5.84,7.2,4))
 loft(shell,(0,0,0),[(24,2.4,2.84),(26,3.3,3.79),(36,3.56,4.84,1),(49,3.63,7.84,3),(51,3.46,8.31,3)],.39,12,(90,0,0))
 pad(black,(0,-3,51),(7.31,17,1.79),.28,n=12)
 for s in [-1,1]:
  pad(stock,(s*3.39,1.7,38),(.55,1.65,21))
  for j in range(12):pad(web,(s*3.68,1.68,27.8+1.74*j),(.17,.71,1))
 group("Stock1")
 loft(olive,(0,0,0),[(23,2.9,3.53,1),(26,3.46,4,1.4),(35,3.2,4.4,3.2),(39,3.1,5.2,4.5),(54,3.5,8.4,6.6)],.55,14,(90,0,0))
 pad(black,(0,-6.4,54),(7.4,18,1.85),.21,n=12)
 for x in [-3.1,3.1]:
  for j in range(5):
   tube(rust,(x,-12,41+j*2.33),(x,-4,41+j*2.33),1.27)
   tube(tape,(x,-4.2,41+j*2.33),(x,-3.1,41+j*2.33),1.35)
 group("Stock2")
 pad(black,(0,0,25),(6,8,4.2))
 for s in [-1,1]:
  barrel(gun,24,42,1.36,1.93,10,1.95*s)
  tube(dark,(s*1.95,-2,24),(s*1.95,-8,41),.84)
 pad(rubber,(0,-2.72,42.33),(6.6,16,3),.25,n=12)
 group("Stock3")
 barrel(dark,23,51,2.66,0,16)
 pad(olive,(0,-4.81,42),(6.71,7.22,23),.24,n=12)
 pad(black,(0,-2.1,54),(7.11,18.14,2.92),.17,n=12)
 for j in range(7):pad(rubber,(0,5.7-j*2.33,55.9),(7,.78,1))
 for z in [36,45]:
  tube(edge,(0,-.2,z),(0,4,z),.98)
  for x in [-3.45,3.45]:bolt(x,-3,z,1.3)
 pad(shell,(0,4,41),(7.45,3.2,19),.29,n=16,ex=.62)
 group("Receiver")
 for j in range(13):pad(gun,(0,6.45,3+j*1.03),(4.93,.61,.69))
 pad(black,(0,5.97,9),(3.75,.67,14.4))
 group("Reflex")
 pad(dark,(0,7.31,10),(7.81,1.66,11.5))
 pad(gun,(0,8.6,12.65),(7.62,1.42,6.5),.25,n=12)
 for s in [-1,1]:
  x=4.23*s
  pad(dark,(x,10.71,9.27),(1.12,5.87,5.5),.16)
  pad(gun,(x,13.01,8.52),(.91,5.46,4.34),.23)
  pad(gun,(s*3.35,16.42,8.52),(1,2.67,4.36),.16,(0,0,42*s))
  pad(dark,(s*3.87,12.35,8.4),(.91,6.5,3.62),.18)
  bolt(x,8.38,12,1.12)
  bolt(x,10.01,10.5,.62)
  barrel(black,15.3,16.31,.74,8.51,14,s*2.32)
 pad(gun,(0,17.31,8.53),(5.37,.97,4.32),.14)
 pad(dark,(0,16.74,8.47),(5.67,.61,3.25),.19)
 pad(black,(0,9.39,12.65),(5.74,1.69,4.1))
 pad(rust,(0,9.55,14.79),(.52,.36,.51))
 group("Scope")
 for z in [2,15]:pad(dark,(0,8,z),(4,5,3.45))
 barrel(black,-13,24,3.75,12.55,20)
 for z,r in [(-14,5.7),(-11,5.56),(-7,4.91),(-4,4.46),(2,4.47),(15,4.47),(19,4.6),(22,4.96),(24,5)]:
  barrel(gun,z,z+3.34,r,12.55,18)
  barrel(dark,z,z+.54,r+.14,12.55,18)
 barrel(lens,27.32,27.55,4.45,12.55,24)
 tube(gun,(0,14,9),(0,18.7,9),2.88,16)
 tube(gun,(2,12,9),(6.1,12,9),2.48,16)
 for i in range(4):tube(dark,(0,17+.48*i,9),(0,17.22+.48*i,9),3.01,16)
 for k in range(4):
  group('Upper'+str(k))
  length=[52,65,34,88][k]
  r=[1.38,2.21,1.5,1.74][k]
  barrel(gun,-length,-8,r,0,16)
  end=[32,35,23,41][k]
  barrel(dark,-end,-8,3.4,-.35,16)
  if k==1:barrel(dark,-59,-8,1.9,-4)
  else:barrel(gun,-end-3,-8,1.49,3)
  bodycolor=[stock,web,rubber,shell][k]
  pad(bodycolor,(0,-1,-.5*(end+9)),(7.52,8.36,end-9),.18,n=16,ex=.49)
  for j in range(4 if k==2 else 7):
   z=-11-j*(end-12)/(3 if k==2 else 6)
   for s in [-1,1]:
    pad(black,(3.66*s,1.4,z),(.53,1.04,1.57))
    pad(shell if k==0 else gun,(3.73*s,-2.32,z),(.54,2.86,.51))
  for z in [-9,-end]:
   pad(dark,(0,-.37,z),(8,9.9,1.7),.18,n=12,ex=.36)
  for j in range(end-11):pad(dark,(0,4.71,-10-j),(4.62,.72,.61))
  barrel(black,-length-2,-length+5,r+.46)
  barrel(gun,-length-2.3,-length-1.4,r+.59)
  barrel(ink,-length-2.33,-length-2.31,r*.81)
  if k==3:
   barrel(dark,-length-1,-length+23,3.21,0,18)
   for j in range(7):barrel(gun,-length+j*1.74,-length+j*1.74+.48,3.24)
  else:
   pad(dark,(0,4.9,-length+7),(1.55,10,2.56),.12,(-8,0,0))
   for s in [-1,1]:pad(gun,(1.34*s,9.17,-length+6),(.45,3.9,2),.18,(0,0,-s*15))
  if k==1:
   pad(rubber,(0,-2,-24),(8.82,8.91,21),.24,n=16,ex=.63)
   for z in range(-33,-15,2):
    pad(dark,(0,-2.1,z),(9.22,9.1,1.12),.14,n=12,ex=.63)
   for s in (-1,1):
    for j in range(5):
     tube(rust,(s*4.48,-4,-5+j*2.44),(s*4.48,2.2,-5+j*2.44),1.14)
     tube(tape,(s*4.48,2.2,-5+j*2.44),(s*4.48,3.2,-5+j*2.44),1.22)
  if k==2:
   barrel(black,-43,-26,3.27,0,16)
   for j in range(6):barrel(gun,-42+j,-41.65+j,3.31,0,16)
   barrel(ink,-43.08,-43,1.76)
  if k==3:
   for s in [-1,1]:
    tube(dark,(s*3,-4,-31),(s*4,-6,-59),.83)
    barrel(black,-60,-58,1.26,-6,10,s*4)
    bolt(4.2*s,-4,-31,1.45)
   tube(gun,(3.2,-1,18),(7.1,-3,20),.91)
   roundel(black,(7.1,-3,20),(3.8,3.7,4))
  if k in [0,2]:
   pad(black,(0,-5.26,-17),(5.2,1.84,6.12))
   tube(rubber,(0,-5,-17),(0,-17,-17),2.28,16)
   for j in range(10):tube(black,(0,-8-j*.82,-17),(0,-8.42-j*.82,-17),2.42,12)
  group("Clip"+str(k))
  h=[22,6,19,12][k]
  width=[3,3.1,2.4,3.45][k]
  dep=[5.3,4.3,3.54,6.7][k]
  finish=[shell,gun,dark,olive][k]
  def curve(y):return .44-(y/h)**2*[7,0,3,1][k]
  loft(finish,(0,-4,0),[(y,width,dep,curve(y)) for y in np.linspace(-h,1,13)],.27,12)
  for s in [-1,1]:
   for j in [-.6,-.24,.24,.6]:
    loft(web if k==0 else rubber,(s*width,-4,dep*j),[(y,.13,.41,curve(y)) for y in np.linspace(-h+.7,-.51,7)],.38,6)
  pad(black,(0,-h-4,curve(-h)),(2*width+.52,1.42,dep*2+.47),.18)
def handguns():
 for k in range(4):
  group("Backup"+str(k))
  shade=[shell,gun,olive,dark][k]
  pad(shade,(0,-2.68,9.93),(5.3,4.58,24.61),.16,n=12)
  for s in [-1,1]:
   pad(black,(s*2.63,-1.3,9),(.4,.54,20))
   pad(gun,(s*2.77,-2.52,13.8),(.86,1.47,4.58))
   bolt(s*2.71,-3.34,9,.52)
   bolt(s*2.78,-6.27,16.84,.71)
   pad(edge,(s*2.87,1.7,4.57),(.13,2.96,7.6))
   pad(dark,(s*2.99,1.93,4.48),(.13,2.55,6.9))
   for j in range(4):pad(gun,(s*3,1.81,-4+j*.87),(.27,2.31,.43),.15,(-14,0,0))
   for j in range(3):pad(black,(s*2.16,-4.64,-1.5+j*1.25),(.9,.86,.7))
   pad(rust,(s*1.66,5.19,21.1),(.6,.63,.3))
  pad(black,(0,4.8,-5),(.92,1.4,1.2))
  pad(white,(0,4.98,-4.36),(.47,.54,.13))
  wire(gun,[(0,-4.38,10),(0,-7.15,9),(0,-8.1,10)],.59)
  barrel(black,-8.24,-7.22,1.35,1)
  pad(black,(0,-2.61,-3.42),(4.9,3.3,5.1),.21)
  barrel(gun,-6.56,-5.63,1.41,-2.52)
  pad(dark,(0,1.3,8),(5.7,6,29),.2,n=12,ex=.42)
  pad(gun,(0,3.65,7),(5.63,1.28,28.5),.21)
  pad(rubber,(0,-10.2,18),(5.2,15.4,7.14),.26,(-12,0,0),12,.55)
  wire(black,[(0,-4,4),(0,-9,6),(0,-9,15)],.62)
  for s in [-1,1]:
   for j in range(8):pad(edge,(s*2.91,1.68,14+j*.9),(.22,4.21,.32),.23,(-14,0,0))
   pad(gun,(s*1.66,4.83,20),(1.17,1.64,2))
   for j in range(7):pad(ink,(s*2.64,-6-j*1.44,17.3+j*.25),(.32,.88,4.6))
  barrel(gun,-8,-4,1.8,1)
  if k==1:
   barrel(edge,2,11,4.7,-1.4,16)
   for i in range(6):
    t=(i+.5)*pi/3
    barrel(gun,3,10,.69,-1.4+4.46*sin(t),8,4.46*cos(t))
   pad(gun,(0,-.4,-9),(4.1,6.61,20),.2,n=12)
   pad(black,(0,3,-18),(1.22,2.2,2.6))
   barrel(dark,-20,2,2.12,1)
  if k==2:
   pad(shade,(0,-1,-6),(6.42,8.6,13))
   for j in range(8):pad(black,(0,3.65,-10+j),(6.61,.61,.61))
  if k==3:
   barrel(black,-29,-7,3,1,18)
   for j in range(12):barrel(gun,-28+j*.86,-27.6+j*.86,3.05,1,16)
 group("SmallClip")
 pad(dark,(0,-15,19),(5.47,7,7.7),.16,(-12,0,0))
 pad(gun,(0,-18.42,19.73),(5.75,1.17,7.9))
if __name__ == "__main__":
 operator()
 rifle()
 handguns()
 bake()
