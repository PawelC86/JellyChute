"""Original procedural music sketches for JellyChute; 16-bar seamless loops."""
from pathlib import Path
import sys, json, subprocess, wave
import numpy as np
from scipy.signal import butter, sosfilt
ROOT=Path(__file__).resolve().parents[1]
sys.path.insert(0,str(ROOT/'work/music-tools'))
import imageio_ffmpeg
SR=44100
OUT=ROOT/'assets/audio/music/proposals'
OUT.mkdir(parents=True,exist_ok=True)
rng=np.random.default_rng(20261129)
def hz(m): return 440*2**((m-69)/12)
def note(m,d,kind):
 t=np.arange(int(d*SR))/SR; f=hz(m)
 if kind=='bell':
  a=(np.sin(2*np.pi*f*t+1.3*np.sin(2*np.pi*2*f*t)*np.exp(-12*t))+.12*np.sin(2*np.pi*3*f*t))*np.exp(-7*t)
 elif kind=='pluck':
  a=(np.sin(2*np.pi*f*t)+.28*np.sin(2*np.pi*2*f*t)+.1*np.sin(2*np.pi*3*f*t))*np.exp(-10*t)
 elif kind=='bass':
  a=(np.sin(2*np.pi*f*t)+.18*np.sin(2*np.pi*2*f*t))*np.exp(-3*t)
 elif kind=='uke':
  a=sum(np.sin(2*np.pi*f*k*t)*np.exp(-k*2.4*t)/k**1.7 for k in range(1,7))*np.exp(-4*t)
 else:
  a=(np.sin(2*np.pi*f*t)+.12*np.sin(2*np.pi*2*f*t))*np.exp(-4*t)
 a*=np.minimum(1,t/.008)*np.minimum(1,(d-t)/.035)
 return a

def drum(kind):
 d={'kick':.22,'snare':.15,'hat':.065,'shaker':.10,'wood':.075}[kind]
 t=np.arange(int(d*SR))/SR; n=rng.normal(size=len(t))
 if kind=='kick': a=np.sin(2*np.pi*(52*t+5*(1-np.exp(-30*t))))*np.exp(-23*t)
 elif kind=='snare': a=(sosfilt(butter(2,1100,fs=SR,btype='high',output='sos'),n)*.45+np.sin(2*np.pi*185*t)*.2)*np.exp(-34*t)
 elif kind=='wood': a=(np.sin(2*np.pi*810*t)+.4*np.sin(2*np.pi*1220*t))*np.exp(-65*t)
 else: a=sosfilt(butter(2,4500,fs=SR,btype='high',output='sos'),n)*np.exp(-55*t)
 return a*np.minimum(1,t/.002)*np.minimum(1,(d-t)/.008)

def make(name,bpm,style):
 beat=60/bpm; length=int(round(64*beat*SR)); mix=np.zeros((length,2))
 def add(a,b,gain=1,pan=0):
  start=int(round(b*beat*SR)); ids=(start+np.arange(len(a)))%length
  mix[ids,0]+=a*gain*np.sqrt((1-pan)/2)
  mix[ids,1]+=a*gain*np.sqrt((1+pan)/2)
 def play(m,b,d,kind,g=.2,pan=0): add(note(m,d*beat,kind),b,g,pan)
 # C6, Am7, F6, G6; then C6, F6, Dm7, G7. Two passes.
 chords=[(48,[60,64,67,69]),(45,[60,64,67,69]),(41,[60,65,69,74]),(43,[59,62,67,76]),(48,[60,64,67,69]),(41,[60,65,69,74]),(38,[60,62,65,69]),(43,[59,62,65,67])]
 motifs=[[76,79,81,79,76,74],[76,72,76,79,76,72],[77,81,84,81,79,77],[79,74,76,74,71,74],[76,79,84,83,81,79],[81,77,76,77,79,81],[77,74,72,74,77,81],[79,77,74,71,74,72]]
 for bar in range(16):
  root,chord=chords[bar%8]; base=bar*4
  lead={'funk':'pluck','tropical':'bell','pizzicato':'pluck'}[style]
  # Leave air between melody phrases; second half answers the first.
  positions=[0,.75,1.5,2,2.75,3.5] if style!='pizzicato' else [0,.5,1.5,2.25,2.75,3.5]
  for j,(pos,m) in enumerate(zip(positions,motifs[bar%8])):
   if bar>=8 and j==2: m+=12 if style=='tropical' else 0
   play(m,base+pos,.48 if j<5 else .7,lead,.20 if style=='tropical' else .24,.12)
  if style=='funk':
   for pos,m in [(0,root),(.75,root),(1.5,root+12),(2,root+7),(2.75,root+12),(3.5,root+7)]: play(m,base+pos,.42,'bass',.32,-.12)
   for pos in [.5,1.75,2.5,3.75]:
    for j,m in enumerate(chord):play(m,base+pos+j*.008,.25,'uke',.075,-.3)
   for pos in [0,1.5,2.5]:add(drum('kick'),base+pos,.25)
   for pos in [1,3]:add(drum('snare'),base+pos,.17,.1)
   for j in range(8):add(drum('hat'),base+j*.5,.045 if j%2==0 else .07,.35)
  elif style=='tropical':
   for pos in [.5,1.5,2.5,3.5]:
    for j,m in enumerate(chord):play(m,base+pos+j*.016,.55,'uke',.09,-.35)
   for pos,m in [(0,root),(2,root+7)]:play(m,base+pos,1.3,'bass',.28)
   for j in range(8):add(drum('shaker'),base+j*.5,.05,.4)
   for pos in [1,3]:add(drum('wood'),base+pos,.10,-.3)
   for pos in [0,2]:add(drum('kick'),base+pos,.17)
  else:
   for pos,m in [(0,root),(2,root+7)]:play(m,base+pos,.7,'bass',.33,-.15)
   for pos in [1,3]:
    for j,m in enumerate(chord[:3]):play(m,base+pos+j*.012,.45,'pluck',.14,-.35)
   for pos in [.5,1.5,2.5,3.5]:add(drum('wood'),base+pos,.075,.35)
   if bar%4==3:
    for j,m in enumerate([84,83,81,79]):play(m,base+2+j*.5,.3,'bell',.08,.4)
 # Circular room echoes preserve the loop's tail across the boundary.
 dry=mix.copy()
 for delay,gain in [(.11,.09),(.19,.06),(.31,.035)]:mix+=np.roll(dry,int(delay*SR),axis=0)[:,::-1]*gain
 mix-=mix.mean(axis=0)
 mix*=.68/max(np.max(np.abs(mix)),.001)
 pcm=np.round(mix*32767).astype('<i2')
 wav=OUT/(name+'.wav')
 with wave.open(str(wav),'wb') as w:
  w.setnchannels(2);w.setsampwidth(2);w.setframerate(SR);w.writeframes(pcm.tobytes())
 ogg=OUT/(name+'.ogg')
 subprocess.run([imageio_ffmpeg.get_ffmpeg_exe(),'-v','error','-y','-i',str(wav),'-c:a','libvorbis','-q:a','5',str(ogg)],check=True)
 # Decode to verify sample length and a clean periodic boundary.
 result=subprocess.run([imageio_ffmpeg.get_ffmpeg_exe(),'-v','error','-i',str(ogg),'-f','f32le','-acodec','pcm_f32le','-'],capture_output=True,check=True)
 decoded=np.frombuffer(result.stdout,dtype='<f4').reshape(-1,2)
 info={'file':ogg.name,'bpm':bpm,'bars':16,'seconds':round(length/SR,5),'frames':length,'decoded_frames':len(decoded),'peak':float(np.max(np.abs(decoded))),'boundary_step':float(np.max(np.abs(decoded[-1]-decoded[0])))}
 assert abs(len(decoded)-length)<=1,info
 assert info['peak']<.9 and info['boundary_step']<.06,info
 print(json.dumps(info),flush=True)
 return info
infos=[make('01-jelly-bounce',112,'funk'),make('02-cloud-cocktail',104,'tropical'),make('03-wobble-parade',120,'pizzicato')]
(OUT/'manifest.json').write_text(json.dumps(infos,indent=2)+'\n')
