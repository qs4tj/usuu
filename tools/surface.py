"""Geometry primitives for the project, in centimetres, Y up."""
import numpy as np
from math import pi, sin, cos
from scipy.spatial.transform import Rotation
parts = {}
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
