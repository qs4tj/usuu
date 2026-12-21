"""Generate tileable materials and the original mono sound library. Run from project root."""
from PIL import Image, ImageDraw, ImageFont
import numpy as np, wave
from scipy.ndimage import gaussian_filter,zoom
from scipy.signal import butter,sosfilt
rng=np.random.default_rng(901)
N=512
y,x=np.indices((N,N))
def noise(period):
 a=rng.normal(size=(N//period,)*2)
 return zoom(a,period,mode='grid-wrap',grid_mode=True,order=1)
grit=noise(1)*0.55+noise(2)*.45+noise(8)*.35+noise(32)*.4+noise(128)*.45
for name,tex in {
 'slab':175+grit*22-(x%256<3)*42-(y%128<3)*38-(((x+15)%256<30)&((y+15)%128<30)&((x%16-8)**2+(y%16-8)**2<15))*36,
 'asphalt':163+grit*26+noise(1)*26-((abs(noise(32))<.035)&(grit<.5))*55,
 'snow':223+grit*11+noise(2)*8+noise(64)*9,
 'cloth':180+grit*12+np.sin((x+y)*1.57)*14+np.sin((x-y)*1.57)*15,
 'steel':188+grit*14+np.clip(noise(16)-.9,0,1)*32,
 'camo':155+grit*14+(noise(32)>0)*40+(noise(16)>.6)*30-(noise(16)<-.7)*38,
 'wood':168+grit*16-(y%32<3)*52+rng.normal(size=(N,1))*13+gaussian_filter(noise(2),(0,13),mode='wrap')*65,
 'skin':168+grit*24+np.sin(noise(64)*5)*12,
}.items():
 im=Image.fromarray(np.uint8(np.clip(tex,0,255)))
 if name=='steel':
  d=ImageDraw.Draw(im)
  for i in range(230):
   a,b=rng.integers(N,size=2)
   d.line((a,b,a+rng.normal()*21,b+rng.normal()*15),fill=int(rng.integers(106,247)))
 im.save('art/'+name+'.png')
 g=gaussian_filter(np.array(im,dtype=float),1.1,mode='wrap')
 v=np.dstack([np.roll(g,-1,axis=1)-np.roll(g,1,axis=1),np.roll(g,1,axis=0)-np.roll(g,-1,axis=0),np.full(g.shape,44)])
 v/=np.linalg.norm(v,axis=2)[:,:,None]
 Image.fromarray(np.uint8(127.5-v*[127,127,-127])).save('art/'+name+'_n.png')
S=32000
def sound(name,sec,recipe,vol=.85):
 t=np.arange(int(sec*S))/S
 def band(f,h):
  return sosfilt(butter(2,[f,h],fs=S,btype='bandpass',output='sos'),rng.normal(size=t.size))
 def tone(f):return np.sin(2*np.pi*t*f)
 def env(decay,start=0):return np.where(t>=start,np.exp(-np.maximum(t-start,0)/decay),0)
 a=recipe(t,band,tone,env)
 a=np.tanh(a)*vol
 a*=np.minimum(1,(sec-t)*30)
 with wave.open('audio/'+name+'.wav','wb') as w:
  w.setparams((1,2,S,0,'NONE','NONE'));w.writeframes((a*32000).astype('<i2').tobytes())
for i,(freq,length) in enumerate([(92,.15),(64,.29),(153,.095),(48,.46)]):
 def shot(t,b,s,e):
  a=3.6*b(400,9500)*e(.025)+7*b(68,1000+i*250)*e(length*.66)+1.5*s(freq+160*np.exp(-t*62))*e(length*.33)+b(4000,12000)*e(.02,.093)
  return a+np.roll(a,int(S*.119))*.21+np.roll(a,int(S*.213))*.12
 sound('shot'+str(i),1.35,shot)
for i,f in enumerate([770,485,1480,220,1160]):
 sound(['tick','accept','lock','fail','hit'][i],.38,lambda t,b,s,e:(s(f)+.32*s(f*1.5))*e(.045)+b(2000,9400)*e(.016)+s(f*[1,2,1.5,.7,1.1][i])*e(.09,.064)*(.05 if i in [0,4] else .62),.5)
sound('reload',1,lambda t,b,s,e: (b(2300,9500)+4*b(330,1380))*(e(.04)+e(.06,.46)+e(.04,.68)+e(.025,.73)))
sound('claw',.53,lambda t,b,s,e:5*b(130,1740)*t*11*e(.087)+8*b(63,360)*e(.085,.12))
sound('pulse',1.15,lambda t,b,s,e:(s(105+50*t)+s(104+49*t)+b(200,1800))*e(.37))
sound('end',3,lambda t,b,s,e: (s(68)+s(68.6)+b(50,1500)*5)*e(1.2)+s(136)*e(.53,.43))
sound('step',.3,lambda t,b,s,e:(12*b(58,370)+b(700,5600))*e(.048),.46)
sound('wind',9,lambda t,b,s,e:(6*b(60,700)+s(54)+.38*s(81)+s(54.3))*np.minimum(1,t)*np.minimum(1,9-t)*.38,.52)
