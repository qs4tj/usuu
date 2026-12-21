"""Original score, Foley, weapon sounds and in-engine radio prompts."""
import numpy as np, subprocess, wave
from scipy.signal import butter,sosfilt
rate=32000
r=np.random.default_rng(8217)
def wav(key,a):
 a=np.tanh(a)
 a=a/max(np.max(abs(a)),.08)
 with wave.open('audio/'+key+'.wav','wb') as f:
  f.setparams((1,2,rate,0,'NONE','NONE'))
  f.writeframes((a*27400).astype('<i2').tobytes())
def noise(t,lo,hi):
 a=sosfilt(butter(3,[lo,hi],btype='bandpass',fs=rate,output='sos'),r.normal(size=len(t)))
 return a/np.std(a)
def tone(freq):return np.sin(2*np.pi*np.cumsum(freq)/rate)
# 8 bars of a minor ostinato and filtered metallic percussion. Wrap tails.
t=np.arange(rate*6)/rate
loop=np.zeros(24*rate)
def add(p,a):
 j=round(p*rate)
 h=min(len(loop)-j,len(a));loop[j:j+h]+=a[:h];loop[:len(a)-h]+=a[h:]
for i,n in enumerate([0,0,-4,-5,0,3,-4,-2]):
 f=55*2**(n/12)
 pad=sum(tone(f*k+.12*np.sin(t*3+k)) for k in [1,2,2.997,4,6.01])
 add(i*3,.051*pad*np.sin(np.pi*t/6)**2)
 for j in range(8):
  u=i*3+j*.375
  if j in (0,3,6):
   add(u,.43*tone(46+119*np.exp(-49*t))*np.exp(-8*t))
   add(u,.088*noise(t,60,462)*np.exp(-7*t))
  if i>=2:add(u,.064*noise(t,4200,7600)*np.exp(-35*t))
  if j in [1,4,5,7]:
   note=f*[4,6,4,4,8,12,8,6][j]
   for k in range(3):
    add((u+.56*k)%24,.14*(.46**k)*(tone(note+.13*np.sin(15*t))+.29*tone(note*2.01+0*t))*np.exp(-3.9*t)*np.minimum(1,t*170))
wav('perimeter',loop)
t=np.arange(rate)/rate
for i in range(4):
 s=.6*noise(t,100,1620)*np.exp(-t*[27,16,34,51][i])
 s+=tone(49+28*i+180*np.exp(-t*81))*.74*np.exp(-t*20)
 s+=.5*noise(t,1800,7700)*np.exp(-t*120)
 wav('shot'+str(i+8),s+.16*np.roll(s,3100)+.066*np.roll(s,5190))
wav('gravel',noise(t,193,3643)*np.maximum(0,1.-t*1.6)**2*(.19+.18*np.sin(t*27)**2))
wav('mend',tone((461+t*260)*(1+np.floor(t*4)*.12))*np.exp(-t*4)*.3)
for key,voice,words in [('deploy','rms','Squad in position. Secure shelter nine.'),('hunt','slt','Containment lost. Do not let them reach the core.'),('breach','rms','Door open. Move to the core.'),('save','slt','Back on your feet.'),('countdown','slt','Strike confirmed. Get inside.'),('close','rms','Core locked down.'),('help','rms','I need a hand over here.')]:
 cmd=['ffmpeg','-v','error','-f','lavfi','-i','flite=text='+words+':voice='+voice,'-ar',str(rate),'-ac','1','-f','f32le','-']
 x=np.frombuffer(subprocess.check_output(cmd),dtype='<f4')
 a=sosfilt(butter(2,[350,3900],fs=rate,btype='bandpass',output='sos'),x)
 a=np.tanh(6*a);a+=.02*r.normal(size=len(a))
 a[:1200]+=.093*r.normal(size=1200)
 wav('radio_'+key,a)
