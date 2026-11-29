"""Original synthesized spy-comedy victory preview; no sampled recordings or existing themes."""
from pathlib import Path
import sys, wave, json, subprocess
import numpy as np
from scipy.signal import butter, sosfilt
ROOT=Path(__file__).resolve().parents[1]
sys.path.insert(0,str(ROOT/'work/music-tools'))
import imageio_ffmpeg
SR=44100; BPM=132; BEAT=60/BPM; N=int(round(24*BEAT*SR))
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
# A small original fanfare, then a playful pizzicato victory stroll.
for at,m,d in [(0,69,.28),(.4,74,.3),(.85,78,.4),(1.5,81,1.2),(3,78,.32),(3.5,83,.32),(4,81,1.5)]:
 play(m,at,d,'brass',.27,.1)
 if at>=1.5:play(m-12,at,d,'brass',.12,-.2)
add(hit('kick'),0,.28)
add(hit('cymbal'),1.5,.07)
for at in [0,.25,.5,.75]:add(hit('snare'),at,.06)
chords=[(38,[62,66,69,71]),(43,[62,67,71,76]),(47,[62,66,69,74]),(45,[61,64,67,69]),(43,[62,67,71,76]),(38,[62,66,69,71])]
for bar,(root,chord) in enumerate(chords):
 base=bar*4
 for at,m in [(0,root),(2,root+7)]:play(m,base+at,.8,'bass',.28)
 for at in [1,3]:
  for j,m in enumerate(chord[:3]):play(m,base+at+j*.012,.48,'pizz',.15,-.32+j*.12)
 for j in range(8):add(hit('hat'),base+j*.5,.025 if j%2==0 else .04,.4)
 if bar>=2:
  phrase=[[78,76,74,71],[73,76,79,81],[83,81,78,76],[78,76,73,74]][bar-2]
  for j,m in enumerate(phrase):
   play(m,base+.5+j*.75,.5,'pizz',.22,.2)
  if bar in [2,4]:play(chord[2]+12,base,.8,'bell',.12,.4)
# Small comic flourish resolves into a warm major-sixth chord.
for j,m in enumerate([78,77,76,74]):play(m,21.5+j*.35,.32,'pizz',.13,.15)
for j,m in enumerate([50,62,66,69,71]):play(m,23+j*.008,1.8,'brass' if j<2 else 'bell',.11,-.3+j*.15)
dry=mix.copy()
for delay,gain in [(.09,.08),(.18,.05),(.31,.035)]:
 shift=int(delay*SR)
 mix+=np.roll(dry,shift,axis=0)[:,::-1]*gain
mix-=mix.mean(axis=0)
mix*=.70/max(np.max(np.abs(mix)),.001)
name='05-mission-wobble-complete-loop';wav=OUT/(name+'.wav');ogg=OUT/(name+'.ogg')
with wave.open(str(wav),'wb') as w:
 w.setnchannels(2);w.setsampwidth(2);w.setframerate(SR);w.writeframes(np.round(mix*32767).astype('<i2').tobytes())
ff=imageio_ffmpeg.get_ffmpeg_exe()
subprocess.run([ff,'-v','error','-y','-i',str(wav),'-c:a','libvorbis','-q:a','5','-metadata','LOOPSTART=0','-metadata',f'LOOPEND={N}',str(ogg)],check=True)
r=subprocess.run([ff,'-v','error','-i',str(ogg),'-f','f32le','-acodec','pcm_f32le','-'],capture_output=True,check=True)
a=np.frombuffer(r.stdout,dtype='<f4').reshape(-1,2)
info={'file':ogg.name,'bpm':BPM,'seconds':N/SR,'decoded_frames':len(a),'peak':float(np.max(np.abs(a))),'boundary_step':float(np.max(np.abs(a[-1]-a[0]))),'loop_start':0,'loop_end':N,'description':'Seamless six-bar spy-comedy victory loop; preview only'}
assert abs(len(a)-N)<=1 and info['peak']<.9 and info['boundary_step']<.06,info
(OUT/(name+'.json')).write_text(json.dumps(info,indent=2)+'\n')
print(json.dumps(info),flush=True)

# Two consecutive cycles let the listener assess the join in the preview player.
preview=OUT/(name+'-2x-preview.ogg')
pcm=np.round(np.tile(mix,(2,1))*32767).astype('<i2').tobytes()
subprocess.run([ff,'-v','error','-y','-f','s16le','-ar',str(SR),'-ac','2','-i','pipe:0','-c:a','libvorbis','-q:a','5',str(preview)],input=pcm,check=True)
print('Two-cycle listening preview: '+str(preview))
