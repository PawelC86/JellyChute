"""Original round-results musical accent; no sampled recordings or existing themes."""
from pathlib import Path
import sys, wave, json, subprocess
import numpy as np
from scipy.signal import butter, sosfilt
ROOT=Path(__file__).resolve().parents[1]
sys.path.insert(0,str(ROOT/'work/music-tools'))
import imageio_ffmpeg
SR=44100; BPM=132; BEAT=60/BPM; N=int(round(3.1*SR))
OUT=ROOT/'assets/audio/music/proposals';OUT.mkdir(parents=True,exist_ok=True)
rng=np.random.default_rng(48172); mix=np.zeros((N,2))
def hz(m):return 440*2**((m-69)/12)
def voice(m,beats,kind):
 d=beats*BEAT;t=np.arange(int(d*SR))/SR;f=hz(m)
 if kind=='strings':
  a=np.zeros(len(t))
  for det in [-.003,0,.0035]:
   phase=2*np.pi*f*(1+det)*t+.025*np.sin(2*np.pi*5*t)
   a+=sum(np.sin(k*phase)/k**1.65 for k in range(1,9))/3
  env=np.minimum(1,t/.016)*np.exp(-5*t/d)*np.minimum(1,(d-t)/.035)
 elif kind=='brass':
  phase=2*np.pi*f*t+.025*np.sin(2*np.pi*5.2*t)
  a=np.sin(phase+(.6+1.1*np.exp(-10*t))*np.sin(phase))+.12*np.sin(3*phase)
  env=np.minimum(1,t/.028)*np.exp(-2.4*t/d)*np.minimum(1,(d-t)/.07)
 elif kind=='guitar':
  a=np.tanh(1.8*(np.sin(2*np.pi*f*t)+.25*np.sin(4*np.pi*f*t)))*.65
  env=np.minimum(1,t/.003)*np.exp(-8*t/d)*np.minimum(1,(d-t)/.02)
 elif kind=='bell':
  a=np.sin(2*np.pi*f*t+.7*np.sin(4*np.pi*f*t)*np.exp(-15*t))+.08*np.sin(6*np.pi*f*t)
  env=np.minimum(1,t/.006)*np.exp(-6*t/d)*np.minimum(1,(d-t)/.035)
 elif kind=='pizz':
  a=np.sin(2*np.pi*f*t)+.25*np.sin(4*np.pi*f*t)+.10*np.sin(6*np.pi*f*t)
  env=np.minimum(1,t/.004)*np.exp(-8*t/d)*np.minimum(1,(d-t)/.025)
 else:
  a=np.sin(2*np.pi*f*t)+.18*np.sin(4*np.pi*f*t)
  env=np.minimum(1,t/.006)*np.exp(-3*t/d)*np.minimum(1,(d-t)/.025)
 return a*env

def hit(kind):
 d=.5 if kind=='cymbal' else .24;t=np.arange(int(d*SR))/SR;n=rng.normal(size=len(t))
 if kind=='kick':a=np.sin(2*np.pi*(48*t+3.8*(1-np.exp(-38*t))))*np.exp(-22*t)
 elif kind=='snare':a=(sosfilt(butter(2,1300,fs=SR,btype='high',output='sos'),n)*.45+.2*np.sin(2*np.pi*190*t))*np.exp(-27*t)
 elif kind=='tom':a=np.sin(2*np.pi*(95*t+2*(1-np.exp(-24*t))))*np.exp(-17*t)
 else:a=sosfilt(butter(2,6000,fs=SR,btype='high',output='sos'),n)*np.exp(-9*t if kind=='cymbal' else -65*t)
 return a*np.minimum(1,t/.002)*np.minimum(1,(d-t)/.018)

def add(a,b,g=.2,pan=0):
 ids=(int(round(b*BEAT*SR))+np.arange(len(a)))%N
 mix[ids,0]+=g*a*np.sqrt((1-pan)/2);mix[ids,1]+=g*a*np.sqrt((1+pan)/2)
def play(m,b,d,kind,g=.2,pan=0):add(voice(m,d,kind),b,g,pan)
# A concise answer to the full podium theme: a brass wink, then two bells.
for at,m,d,g in [(0,69,.3,.22),(.4,74,.35,.25),(.85,78,.4,.25),(1.4,81,1.0,.24)]:
 play(m,at,d,'brass',g,.1)
 play(m-12,at,d,'pizz',.10,-.25)
for m in [38,50]:play(m,0,.8,'bass',.20)
add(hit('kick'),0,.19)
add(hit('snare'),.85,.10,.15)
for j,m in enumerate([62,66,69,71]):play(m,1.4+j*.01,1.0,'pizz',.13,-.3+j*.2)
play(86,2.65,.6,'bell',.12,.3)
play(81,3.35,.75,'bell',.14,-.2)
dry=mix.copy()
for delay,gain in [(.085,.09),(.17,.055),(.29,.03)]:
 shift=int(delay*SR)
 mix[shift:]+=dry[:-shift,::-1]*gain
mix-=mix.mean(axis=0)
mix*=.68/max(np.max(np.abs(mix)),.001)
fade=int(.25*SR);mix[-fade:]*=np.linspace(1,0,fade)[:,None]
name='06-round-complete-accent';wav=OUT/(name+'.wav');ogg=OUT/(name+'.ogg')
with wave.open(str(wav),'wb') as w:
 w.setnchannels(2);w.setsampwidth(2);w.setframerate(SR);w.writeframes(np.round(mix*32767).astype('<i2').tobytes())
ff=imageio_ffmpeg.get_ffmpeg_exe()
subprocess.run([ff,'-v','error','-y','-i',str(wav),'-c:a','libvorbis','-q:a','5',str(ogg)],check=True)
r=subprocess.run([ff,'-v','error','-i',str(ogg),'-f','f32le','-acodec','pcm_f32le','-'],capture_output=True,check=True)
a=np.frombuffer(r.stdout,dtype='<f4').reshape(-1,2)
info={'file':ogg.name,'seconds':N/SR,'decoded_frames':len(a),'peak':float(np.max(np.abs(a))),'description':'Short original brass and pizzicato round-results accent; preview only'}
assert abs(len(a)-N)<=1 and info['peak']<.9 and np.max(np.abs(a[-1]))<.002,info
(OUT/(name+'.json')).write_text(json.dumps(info,indent=2)+'\n')
print(json.dumps(info),flush=True)
