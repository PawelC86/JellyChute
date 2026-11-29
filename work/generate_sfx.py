"""Original procedural cartoon SFX. No recordings, samples or third-party licenses."""
from pathlib import Path
import wave, json
import numpy as np
RATE=44100
ROOT=Path(__file__).resolve().parents[1]
OUT=ROOT/'assets/audio/sfx'
OUT.mkdir(parents=True,exist_ok=True)
rng=np.random.default_rng(72931)
def tone(duration,f0,f1=None,amp=1.0,decay=5.0):
 t=np.arange(int(RATE*duration))/RATE
 f1=f0 if f1 is None else f1
 phase=2*np.pi*(f0*t+(f1-f0)*t*t/(2*duration))
 env=(1-np.exp(-t/0.002))*np.exp(-decay*t/duration)*np.minimum(1,(duration-t)/0.012)
 return amp*env*(np.sin(phase)+.18*np.sin(phase*2)+.06*np.sin(phase*3))
def noise(duration,amp=1.0):
 t=np.arange(int(RATE*duration))/RATE
 n=np.convolve(rng.normal(size=len(t)),np.ones(7)/7,mode='same')
 return amp*n*np.sin(np.pi*t/duration)**1.5
def mix(duration,*parts):
 out=np.zeros(int(RATE*duration))
 for at,a in parts:
  i=int(at*RATE); n=min(len(a),len(out)-i)
  if n>0:out[i:i+n]+=a[:n]
 return out
sounds={}
for n,f in [(3,523.25),(2,659.25),(1,783.99)]:
 sounds[f'countdown_{n}']=mix(.18,(0,tone(.16,f*.94,f, .75,3)),(.005,tone(.09,f*2,f*2,.12,4)))
sounds['go']=mix(.42,(0,tone(.32,1046,1175,.65,3)),(.07,tone(.3,1568,1568,.32,4)),(.14,tone(.24,2093,2093,.16,4)))
sounds['deploy']=mix(.36,(0,noise(.25,.5)),(.015,tone(.22,160,75,.48,5)),(.07,tone(.21,550,900,.12,4)))
sounds['land']=mix(.38,(0,tone(.18,180,65,.7,5)),(.035,tone(.19,660,880,.32,5)),(.12,tone(.18,1320,1320,.16,5)))
sounds['crash']=mix(.55,(0,tone(.24,145,36,.85,4)),(0,noise(.12,.85)),(.08,tone(.27,330,65,.4,3)),(.24,tone(.24,100,45,.2,6)))
sounds['browse']=mix(.085,(0,tone(.08,480,760,.55,5)),(.003,noise(.026,.17)))
sounds['ui_click']=tone(.085,600,400,.45,5)
sounds['ui_open']=mix(.18,(0,tone(.13,380,620,.4,4)),(.06,tone(.1,760,760,.18,4)))
sounds['ui_back']=tone(.14,620,320,.38,4)
sounds['ui_toggle']=mix(.15,(0,tone(.09,740,900,.4,4)),(.045,tone(.09,1110,1110,.16,4)))
sounds['equip']=mix(.26,(0,tone(.14,660,660,.45,4)),(.08,tone(.17,990,990,.3,4)))
sounds['error']=mix(.26,(0,tone(.1,220,190,.45,4)),(.12,tone(.12,175,145,.4,4)))
for name,notes,spacing in [('purchase',[880,1175,1568],.075),('reward',[660,880,1175,1568],.09),('victory',[523.25,659.25,783.99,1046.5],.14),('podium',[523.25,659.25,783.99],.12)]:
 sounds[name]=mix(spacing*(len(notes)-1)+.38,*[(i*spacing,tone(.36,f,f,.5 if i==0 else .36,3)) for i,f in enumerate(notes)])
def save(path,a):
 a=np.asarray(a,dtype=float)
 a-=np.mean(a)
 a*=.62/max(float(np.max(np.abs(a))),.001)
 a[:48]*=np.linspace(0,1,48); a[-100:]*=np.linspace(1,0,100)
 with wave.open(str(path),'wb') as w:
  w.setnchannels(1);w.setsampwidth(2);w.setframerate(RATE)
  w.writeframes(np.round(a*32767).astype('<i2').tobytes())
manifest={}
for name,a in sounds.items():
 save(OUT/(name+'.wav'),a)
 manifest[name]={'seconds':round(len(a)/RATE,3),'sample_rate':RATE,'channels':1,'bits':16,'peak_limit':.62}
(OUT/'manifest.json').write_text(json.dumps(manifest, indent=2) + chr(10))
preview=np.concatenate([np.concatenate([sounds[n],np.zeros(int(.25*RATE))]) for n in ['countdown_3','countdown_2','countdown_1','go','deploy','land','crash','browse','ui_toggle','purchase','reward','victory']])
save(ROOT/'work/sfx-preview.wav',preview)
print(f'Generated {len(sounds)} original WAV effects and preview')
