"""Original implicit surface models. Python 3, numpy, scikit-image, trimesh, fast-simplification."""
import numpy as np, trimesh
from skimage.measure import marching_cubes
from scipy.ndimage import gaussian_filter
from math import radians,sin,cos
def canvas(bounds,step):
 global X,Y,Z,d,O,dx
 O=np.array(bounds[0]);dx=step
 X,Y,Z=np.ogrid[tuple(slice(a,b,step) for a,b in zip(*bounds))]
 X=X.astype('f');Y=Y.astype('f');Z=Z.astype('f');d=100
def merge(a,b,k):
 if k==0:return np.minimum(a,b)
 return np.minimum(a,b)-np.maximum(k-abs(a-b),0)**2/(4*k)
def form(cx,cy,cz,w,h,l,k=.8,r=0,p=2,cut=False,mirror=False,tilt=0):
 global d
 x,y,z=(abs(X) if mirror else X)-cx,Y-cy,Z-cz
 t=radians(r);a,b=x*cos(t)+y*sin(t),y*cos(t)-x*sin(t)
 t=radians(tilt);b,c=b*cos(t)+z*sin(t),z*cos(t)-b*sin(t)
 f=((abs(a/w)**p+abs(b/h)**p+abs(c/l)**p)**(1/p)-1)*min(w,h,l)
 d=-merge(-d,f,k) if cut else merge(d,f,k)
def sym(*args,**kwargs):form(*args,**kwargs,mirror=True)
def out(name,count=2600,noise=0,cloth=0):
 global d
 rng=np.random.default_rng(134)
 if cloth:d+=cloth*np.sin(Y*1.58+np.sin(X*.49)+np.sin(Z*.63)+np.sin(Y*.83))*(.24+.76*np.cos(Y*.22)**4)
 if noise:
  d+=noise*gaussian_filter(rng.normal(size=d.shape).astype('f'),1)*5
 v,f,_,_=marching_cubes(d,0,gradient_direction='ascent')
 m=trimesh.Trimesh((v*dx+O)*.01,f)
 m=m.simplify_quadric_decimation(face_count=count)
 m.fix_normals()
 trimesh.smoothing.filter_taubin(m,iterations=3)
 # OBJ coordinates face -Z. Seam-correct cylindrical UVs.
 p=m.vertices;n=m.vertex_normals
 uv=np.stack([np.arctan2(p[:,0],-p[:,2])/(2*np.pi)+.5,p[:,1]*2.6],-1)
 with open('art/sculpts/'+name+'.obj','w') as o:
  for v in p:o.write('v %.6f %.6f %.6f\n'%tuple(v))
  for v in n:o.write('vn %.5f %.5f %.5f\n'%tuple(v))
  for v in np.vstack([uv,uv+[1,0]]):o.write('vt %.5f %.5f\n'%tuple(v))
  for face in m.faces:
   du=uv[face,0].ptp() if hasattr(uv[face,0],'ptp') else np.ptp(uv[face,0])
   o.write('f '+' '.join('%d/%d/%d'%(i+1,i+1+len(p)*int(du>.5 and uv[i,0]<.5),i+1) for i in face)+'\n')
 print(name,len(m.faces),flush=True)
canvas(((-14,-20,-18),(14,17,17)),.28)
form(0,2,1.5,9.6,12,11.2)
form(0,-3,-3,8.1,10.5,7.6,2.5,p=2.5)
sym(7,-6,-1,1.6,8.3,4.4,1.3,-14,tilt=29)
form(0,-13,-6.4,5.7,3.8,5.2,1.3,p=2.6)
sym(4.2,-2.8,-8.7,4.4,2.4,2.8,.85,23)
sym(4,3.2,-8.4,4.9,1.85,3.1,1.2,18)
form(0,-.7,-10,1.7,4.6,2.5,.8,tilt=17)
sym(1.15,-3.7,-11.9,.87,1.26,1.14,.7)
sym(9.45,-1,1,1.08,3,1.9,.6,-6)
sym(4.04,.39,-10.49,3.18,2.12,3.61,.52,16,cut=True)
sym(.65,-3.5,-12.3,.74,1.45,1.4,.37,10,cut=True)
form(0,-8.77,-10.72,5.01,3.89,4.63,.48,-6,p=2.47,cut=True)
sym(5.9,-6.7,-8.4,1.45,3.18,2.1,.45,-17,cut=True)
for x,y,z in [(5,8,-7),(-6,5,-8),(7.6,2,-6),(-6,-10,-7),(3,9,-6),(6,-3,-10)]:
 form(x,y,z,1,.8,1,.3,cut=True)
out('hollow',9700,.09)
canvas(((-14,-13,-18),(14,18,18)),.34)
form(0,0,1,9.7,13.6,11.9)
form(0,-6,-2,8.4,8.6,9.5,2.)
out('hood',1750,.045,.1)
canvas(((-15,-10,-17),(15,19,19)),.34)
form(0,4,1.6,11.99,12.1,14.33,p=2.4)
d=np.maximum(d,2.4-Y-0.25*Z+2*np.exp(-Z**2/30)*np.clip(abs(X)-9,0,1))
form(0,5.65,-9.4,10.42,1.16,5.43,.48,tilt=5)
out('helmet',3150,.027)
canvas(((-14,-15,-22),(14,11,4)),.24)
form(0,-5.91,-9.65,7.87,7.36,5.85,p=2.52)
form(0,-6,-12.25,5.14,6.7,4.55,1.72,tilt=13)
sym(6.31,-4.12,-8,3.47,4.67,4.71,.75,24)
form(0,1.4,-8.38,10.31,4.75,5.63,.59,p=2.69)
out('mask',3820,.024)
canvas(((-12,-5,-17),(12,8,1)),.22)
sym(4.57,1.89,-10.61,5.27,3.13,3.91,.56,10,p=2.62)
form(0,-1.6,-13.8,2.25,2.26,3,.42,cut=True)
out('visor',2380)
canvas(((-25,-10,-19),(25,60,22)),.57)
form(0,21,1,16.6,26,12.5,p=2.5)
form(0,36,1,22.4,14.8,13,4.5)
form(0,48,1,8.4,10,8.4,3.4)
sym(10,43,1,6.8,12,9,2.3,57)
out('jacket',3560,.132,.35)
canvas(((-28,-12,-21),(28,60,21)),.55)
form(0,18,1,14,24,10.3)
form(0,33,2,19.5,17.3,12,3)
form(0,46,1,7,12,7,3.)
sym(12,44,1,13,5,9.3,2.11,-20)
sym(8.8,35,-7,9,6.8,5.1,1.8,-5)
for j in range(5):
 sym(10,29-j*2.7,-4.2,8.55,1.62,6.6-j*.21,.6,21)
 sym(3.21,24-j*4,-8.4,3.,2.73,1.97,1.4)
sym(11,25,8,6,17,4.8,1.9,-17)
out('ribs',4950,.21)
for name,l,r in [('arm',31,8.9),('fore',27,7.7),('thigh',42,10.2),('calf',37,8.9)]:
 for z in [0,1] if name in ['arm','fore'] else [0]:
  canvas(((-16,-l-9,-16),(16,12,16)),.48)
  form(0,-l*.53,0,r*.76,l*.55,r*.8)
  form(0,-l*.24,.32,r,l*.47,r*1.04,2.2)
  form(0,-l*.86,0,r*.696,l*.254,r*.71,2.,p=2.6)
  if z:form(0,-l*.49,-3,r*.61,l*.389,r*.73,1.6)
  out(('z' if z else '')+name,1480,.134,.058 if z else .37)
canvas(((-12,-18,-23),(12,10,14)),.42)
form(0,-1,1,7,8,7.2,p=2.55)
form(0,-7,-5,7.04,5.6,15.2,1.95,p=2.5)
form(0,-11,-5,7.46,2.5,15.66,.3,p=3.5)
out('boot',1440,.069)
canvas(((-10,-20,-11),(10,7,10)),.29)
form(0,-1,0,4.3,6.4,4.11,p=2.2)
form(0,-5,-.51,5.,6.,3.33,1.2,p=2.6)
for i in range(4):
 x=(i-1.5)*2.34
 form(x,-10.5,0,1.23,5.7-abs(i-1),1.56,.32,tilt=-11)
 form(x,-14+abs(i-1),2.05,1.14,1.57,2.36,.48,tilt=-7)
form(-4.26,-6,2,1.85,4,2,.74,-17)
out('hand',2010,.053)
