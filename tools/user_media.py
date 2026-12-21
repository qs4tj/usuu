"""Run from the project root with the supplied zip path as the only argument."""
import zipfile,sys,tempfile,subprocess
from pathlib import Path
def convert(src,dest,*args):
 subprocess.run(['ffmpeg','-nostdin','-v','error','-y','-i',str(src),*args,str(dest)],check=True)
with tempfile.TemporaryDirectory() as tmp, zipfile.ZipFile(sys.argv[1]) as archive:
 files={}
 for member in archive.infolist():
  if member.filename.startswith('__MACOSX/') or member.is_dir(): continue
  ext=Path(member.filename).suffix.lower()
  if ext not in ['.wav','.mp4','.mp3','.m4a']: continue
  files[ext]=Path(tmp)/('recording'+ext)
  files[ext].write_bytes(archive.read(member))
 Path('media').mkdir(exist_ok=True)
 convert(files['.m4a'],'media/soundtrack.ogg','-af','volume=9dB,afade=t=out:st=43.5:d=0.36','-c:a','libvorbis','-q:a','6')
 convert(files['.wav'],'media/growl.wav','-ac','1','-ar','32000','-af','atrim=end=4.28')
 convert(files['.wav'],'media/snarl.wav','-ac','1','-ar','32000','-af','atrim=start=0.23:end=1.39,asetpts=PTS-STARTPTS,afade=t=in:d=0.02,afade=t=out:st=1:d=0.16')
 cuts=[0.,1.62,5.16,9.79,12.76,16.19,18.42,20.06,22.26,25.52]
 for i,(a,b) in enumerate(zip(cuts,cuts[1:])):
  convert(files['.mp3'],'media/transmission%d.wav'%i,'-af',f'atrim=start={a}:end={b},asetpts=PTS-STARTPTS,highpass=f=155,afade=t=in:d=0.028,afade=t=out:st={b-a-.049}:d=0.045','-ar','32000')
 convert(files['.mp4'],'media/opening.ogv','-vf','pad=864:480:6:0:black','-c:v','libtheora','-q:v','8','-pix_fmt','yuv420p','-an')
 convert(files['.mp4'],'media/opening_audio.wav','-vn','-ar','48000','-c:a','pcm_s16le')
