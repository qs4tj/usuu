"""Synthesize environmental cues and feedback, with no sample dependencies."""
import numpy as np,wave
from scipy.signal import butter,sosfilt
S=32000
rng=np.random.default_rng(557)
for key,sec in [('groan',2),('alarm',2),('blast',4.3),('head',.35),('swap',.45),('embers',6)]:
 t=np.arange(int(sec*S))/S
 def noise(freq):return sosfilt(butter(2,freq,fs=S,btype='lowpass',output='sos'),rng.normal(size=t.size))
 def tone(f):return np.sin(2*np.pi*np.cumsum(f+0*t)/S)
 if key=='groan':
  f=76+11*np.sin(5*t)+3*np.sin(41*t)+noise(80)*11
  y=(sum(tone(f*i)/i**.43 for i in range(1,10))*.29+noise(1200))*(.62+.4*np.sin(4*t))
 if key=='alarm':y=.27*(tone(484+30*np.sin(t*4))+tone(489))*(np.sin(np.pi*t*2)**2)
 if key=='blast':y=(noise(230)*14+tone(55-7*t)+noise(8200)*np.exp(-t*3))*np.exp(-t*.78)
 if key=='head':y=(tone(1830)*.53+noise(9500)*1.4+noise(380)*4)*np.exp(-t*17)
 if key=='swap':y=(noise(6100)+4*noise(670))*(np.exp(-t*21)+np.exp(-abs(t-.26)*52))
 if key=='embers':y=(noise(500)+noise(7200)*np.maximum(0,noise(12)*40-.5)*.34)*.6
 y=np.tanh(y)*np.minimum(1,t*200)*np.minimum(1,(sec-t)*8)
 with wave.open('audio/'+key+'.wav','wb') as w:
  w.setparams((1,2,S,0,'NONE','NONE'));w.writeframes((y*26500).astype('<i2').tobytes())
