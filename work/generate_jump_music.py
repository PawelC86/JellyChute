"""Original synthesized spy-action sketch; no sampled recordings or existing themes."""
from pathlib import Path
import sys, wave, json, subprocess
import numpy as np
from scipy.signal import butter, sosfilt
ROOT=Path(__file__).resolve().parents[1]
sys.path.insert(0,str(ROOT/'work/music-tools'))
import imageio_ffmpeg
SR=44100; BPM=124; BEAT=60/BPM; N=int(round(64*BEAT*SR))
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
# Original D-minor progression with a tense dominant turnaround.
progression=[(38,[62,65,69,76]),(38,[62,65,69,72]),(34,[62,65,69,70]),(43,[62,65,67,69]),(38,[62,65,69,76]),(34,[62,65,69,70]),(43,[62,64,67,70]),(33,[61,64,67,70])]
phrases=[[(0,74,.6),(.75,77,.35),(1.5,76,.7),(3,69,.6)],[(.5,72,.4),(1.25,74,.7),(2.5,65,.45),(3.25,69,.6)],[(0,77,.65),(1.5,81,.5),(2.25,79,.6),(3.25,77,.5)],[(.5,74,.6),(1.75,72,.5),(3,69,.7)]]
for bar in range(16):
 root,chord=progression[bar%8];base=bar*4;energy=1.0 if bar>=8 else .82
 # Syncopated low pulse and interlocking staccato strings.
 for j,pos in enumerate([0,.5,1.25,1.75,2.5,3,3.5]):
  m=root+([0,12,0,7,0,12,7][j]);play(m,base+pos,.42,'bass',.35)
 for j in range(8):
  m=chord[[0,2,1,2,0,3,1,2][j]]
  play(m,base+j*.5,.34,'strings',.145*energy,-.38 if j%2==0 else .38)
 for pos in [0,1.75,2.5]:add(hit('kick'),base+pos,.26)
 for pos in [1,3]:add(hit('snare'),base+pos,.16*energy,.12)
 for j in range(8):add(hit('hat'),base+j*.5,.035 if j%2==0 else .055,.46)
 if bar%4==0:add(hit('cymbal'),base,.045,-.2)
 # Guitar lead answers brass accents rather than playing a constant melody.
 if bar%4 in [0,2]:
  for pos,m,d in phrases[(bar//2)%4]:play(m,base+pos,d,'guitar',.25,.15)
 else:
  for pos in [.5,2.25]:
   for j,m in enumerate(chord[:3]):play(m-12,base+pos+j*.012,.65,'brass',.10*energy,-.18+j*.16)
 if bar>=8:
  for pos in [1.25,3.25]:play(chord[2]+12,base+pos,.3,'strings',.065,.45)
 if bar%4==3:
  for j,pos in enumerate([2.5,3,3.5,3.75]):add(hit('tom' if j<2 else 'snare'),base+pos,.11,-.3+j*.2)
# Circular echoes retain release tails at the loop join.
dry=mix.copy()
for delay,gain in [(.085,.08),(.16,.06),(.27,.04),(.39,.025)]:mix+=np.roll(dry,int(delay*SR),axis=0)[:,::-1]*gain
mix-=mix.mean(axis=0);mix*=.70/max(np.max(np.abs(mix)),.001)
name='04-operation-jellyfall';wav=OUT/(name+'.wav');ogg=OUT/(name+'.ogg')
with wave.open(str(wav),'wb') as w:
 w.setnchannels(2);w.setsampwidth(2);w.setframerate(SR);w.writeframes(np.round(mix*32767).astype('<i2').tobytes())
ff=imageio_ffmpeg.get_ffmpeg_exe()
subprocess.run([ff,'-v','error','-y','-i',str(wav),'-c:a','libvorbis','-q:a','5',str(ogg)],check=True)
r=subprocess.run([ff,'-v','error','-i',str(ogg),'-f','f32le','-acodec','pcm_f32le','-'],capture_output=True,check=True)
a=np.frombuffer(r.stdout,dtype='<f4').reshape(-1,2)
info={'file':ogg.name,'bpm':BPM,'bars':16,'seconds':N/SR,'frames':N,'decoded_frames':len(a),'peak':float(np.max(np.abs(a))),'boundary_step':float(np.max(np.abs(a[-1]-a[0]))),'description':'Original synthesized spy-action loop in D minor'}
assert abs(len(a)-N)<=1 and info['peak']<.9 and info['boundary_step']<.06,info
(OUT/(name+'.json')).write_text(json.dumps(info,indent=2)+'\n')
print(json.dumps(info),flush=True)
