"""Optional desktop accessory for a single DualSense. Use pydualsense 0.7.5."""
from pathlib import Path
import sys,time,os

def read(path):
 try:
  if time.time()-path.stat().st_mtime<.85:
   k,aim=map(int,path.read_text().split())
   if k in (0,1,2,3,8,9,10,11):return k,bool(aim)
 except (OSError,ValueError):pass
 return -1,False

def profile(k,aim):
 strengths={0:48,1:78,2:35,3:85,8:34,9:67,10:31,11:38}
 if k not in strengths:return ((0,0),(0,0))
 return ((40,24 if aim else 14),(65,strengths[k]))

def run():
 from pydualsense import pydualsense,TriggerModes
 base=Path(os.getenv("APPDATA",Path(os.getenv("XDG_DATA_HOME",Path.home()/".local/share"))))
 path=Path(sys.argv[1]) if len(sys.argv)>1 else base/("Godot" if os.name=="nt" else "godot")/"app_userdata"/"Soldiers vs Zombies"/"triggers.txt"
 print("Listening for game state at",path)
 pad=pydualsense()
 pad.init()
 last=None
 def send(pair):
  for trigger,(start,strength) in zip([pad.triggerL,pad.triggerR],pair):
   trigger.setForce(0,start)
   trigger.setForce(1,strength)
   trigger.setMode(TriggerModes.Rigid if strength else TriggerModes.Off)
 try:
  while True:
   values=profile(*read(path))
   if values!=last:send(values)
   last=values
   time.sleep(.04)
 finally:
  send(profile(-1,False))
  time.sleep(.1)
  pad.close()

if __name__=="__main__":run()
