"""Create original dramatic game audio for bunker doors and the strike."""
import numpy as np
from scipy.signal import butter,sosfilt
import wave
rng = np.random.default_rng(49)
rate = 32000
for key,secs in [('shutter',1.48),('descent',3.92),('shock',4.48),('travel',1.65)]:
 t=np.arange(int(rate*secs))/rate
 def noise(lo,hi):
  sig=sosfilt(butter(3,[lo,hi],fs=rate,btype='bandpass',output='sos'),rng.normal(size=t.size))
  return sig/np.std(sig)
 def pitch(f):return np.sin(2*np.pi*np.cumsum(f+0*t)/rate)
 def decay(x,k):return (t>=x)*np.exp(-np.maximum(t-x,0)*k)
 if key=='shutter':
  rattle=1.3+np.cos(2*np.pi*t*(7+11*t))
  a=(noise(80,330)*.18+pitch(118-24*t)*.19+noise(2600,5800)*.049*rattle)*np.minimum(1,np.maximum(.66-t,0)*20)
  a+=(noise(41,120)*.98+noise(200,1200)*.47)*decay(.65,5)+noise(2100,4600)*.4*decay(.66,16)+pitch(56)*.26*decay(.65,3)
 elif key=='descent':
  a=(pitch(1090-171*t+5*np.sin(33*t))*.19+pitch(545-85*t)*.102+noise(220,1800)*.15+noise(50,330)*.28)*np.clip(.19+t*.26,0,1)
 elif key=='shock':
  a=(noise(38,110)*.69+pitch(59-5*t)*.3)*decay(0,.63)+noise(90,940)*.46*decay(.022,1.25)+noise(1800,6700)*.5*decay(.012,9)
  for delay in [.34,.71,1.16,1.53]:a+=noise(65,250)*.26*decay(delay,4)
 elif key=='travel':
  a=.12*noise(52,218)*np.sin(t*1.91)**2+.09*pitch(55)*decay(0,1.72)
  for j in range(4):a+=pitch(220*2**([0,7,12,14][j]/12))*.12*decay(.02+.101*j,4)
 a=np.tanh(a)*np.minimum(1,t*240)*np.minimum(1,(secs-t)*4.5)
 with wave.open('audio/'+key+'.wav','wb') as w:
  w.setparams((1,2,rate,0,'NONE','NONE'));w.writeframes((a*28700).astype('<i2').tobytes())
