"""Offline original stereo sound design for The Span. No samples required."""
from pathlib import Path
import math, numpy as np
from scipy import signal as sig
from scipy.io.wavfile import write
out=Path(__file__).resolve().parents[1]/'Assets'
S=24000; tau=math.tau
def times(duration):return np.arange(int(round(S*duration)))/S
def norm(x):return x/(np.mean(x*x)**.5+1e-12)
def bp(x,l,h,order=2):
 return sig.sosfilt(sig.butter(order,(l,h),'bandpass',fs=S,output='sos'),x)
def grain(t,l,h):return norm(bp(rand.standard_normal(len(t)),l,h))
def envelope(t,up,down):return -np.expm1(-t/up)*np.exp(-t/down)
def osc(t,f):return np.sin(t*tau*f)
def start(n,seconds):
 global rand,R,duration,track,t
 duration=seconds;rand=np.random.default_rng(2160+n);R=rand.uniform
 t=times(seconds);track=np.zeros((len(t),2))
def put(st,y,pan=0):
 i=round(st*S)%len(t);k=min(len(t)-i,len(y))
 v=y[:,None]*np.sqrt([1-pan,1+pan])
 track[i:i+k]+=v[:k]
 if k<len(y):track[:len(y)-k]+=v[k:]
def bed(lo,hi,gain,speed,pan,width=.8):
 # cyclic overlap between two contiguous portions
 z=grain(times(duration+1),lo,hi);a=np.linspace(0,math.pi*.5,S)
 z[:S]=z[:S]*np.sin(a)+z[-S:]*np.cos(a)
 mod=1+width*(.36*osc(t+R(0,2),round(speed*duration)/duration)+.27*osc(t,round(speed*2.7*duration)/duration)+.2*osc(t+3,round(speed*.34*duration)/duration))
 put(R(0,duration),gain*z[:-S]*mod,pan)
def finish(name,db,room=.3,decay=.45):
 y=track.copy()
 for c in [0,1]:
  if room:
   h=times(8*decay)
   ir=bp(rand.standard_normal(len(h)),140,5100)*envelope(h,.028,decay)
   ir/=np.linalg.norm(ir)
   padded=sig.oaconvolve(track[:,c],ir);padded[:len(padded)-len(t)]+=padded[len(t):]
   y[:,c]+=room*padded[:len(t)]
   for dt in [.031,.075,.113]:y[:,c]+=.18*room*np.roll(track[:,1-c],round(S*dt*(1+.07*c)))
  y[:,c]=bp(np.tile(y[:,c],2),46,10000)[len(t):]
 y=norm(y)*10**(db/20)
 # soft overload protection, with the most transient layers kept below -5 dBFS
 y=.55*np.tanh(y/.55)
 assert np.isfinite(y).all()
 print(name,duration,round(20*np.log10(y.std()),1),round(abs(y).max(),3),round(max(abs(y[0]-y[-1])),4),flush=True)
 write(out/(name+'.wav'),S,np.rint(y*32767).astype('<i2'))
def stream():
 start(1,31)
 for p in [-.82,.82,0]:
  bed(98,344,.38,.1,p);bed(420,1810,.24,.31,p)
  bed(1920,5550,.075,.6,p)
 for i in range(5200):
  a=R(0,duration);u=times(R(.026,.11));f=R(320,1810)
  e=envelope(u,.0013,R(.003,.018));w=R(.13,1.3)*(1.2-.48*math.sin(1.13*a))
  put(a,e*w*.46*osc(u,f*(1+u*R(1.2,7))),R(-.88,.88))
 for i in range(44):
  a=R(0,duration);p=R(-.95,.95);u=times(R(.43,1.8))
  put(a,grain(u,670,2600)*np.sin(math.pi*u/u[-1])**2*R(.12,.58),p)
 finish('river',-21,.08)
def wind():
 start(2,43)
 for p in [0,-.9,.9]:
  bed(85,303,.69,.083,p);bed(250,690,.23,.145,p);bed(710,2390,.065,.09,p)
  for i in range(10):
   u=times(R(4,10));v=np.sin(math.pi*u/u[-1])**3
   put(R(0,duration),v*(grain(u,145,250)*.47+grain(u,680,2000)*.22),p)
 finish('wind',-21,.08)
def bell():
 start(3,59)
 for a,f in [(4,293.665),(10,440),(38,220),(42.5,293.665)]:
  u=times(11);p=R(-.49,.49)
  for mult,weight,release in [(.5,.31,2.1),(1,1,1.8),(1.2,.09,.91),(1.502,.28,1.2),(2.005,.35,1.5),(2.7,.06,.37),(3,.18,.7),(4.1,.07,.45)]:
   v=weight*osc(u,f*mult)*envelope(u,.034,release)*(.76+.22*osc(u,.67))
   put(a,v,p)
   put(a+.23,v*.24,-p)
 finish('bell',-29,.7,.95)
def rain():
 start(4,37)
 for p in [-.86,.86,0]:
  bed(180,720,.26,.12,p);bed(800,4270,.152,.1,p);bed(4100,9000,.072,.16,p)
 for j in range(7400):
  u=times(.046);f=R(530,6000);z=R(0,1)**4
  y=.78*osc(u,f*(1+.73*u))+rand.normal(0,.66,len(u))
  put(R(0,duration),y*envelope(u,.00045,R(.0018,.007))*(.16+z*1.03),R(-.99,.99))
 for j in range(160):
  u=times(.135);f=R(290,1030)
  put(R(0,duration),envelope(u,.0005,.016)*R(.13,1.35)*(osc(u,f)+.7*osc(u,f*2.56)+.6*grain(u,700,4600)),R(-.96,.96))
 finish('rain',-23,.18,.17)
def fire():
 start(5,29)
 for p in [-.81,.81,0]:
  bed(65,236,.31,.29,p);bed(826,3120,.057,.77,p)
 for i in range(1180):
  u=times(.065);a=R(0,duration);p=R(-.81,.81);f=R(540,3700)
  snap=R(.22,1.22)**3*(1+.58*math.cos(1.69*a))
  y=(osc(u,f*np.exp(-u*21))+.47*osc(u,f*.33)+rand.normal(0,.84,len(u)))*envelope(u,.00016,R(.001,.006))*snap*1.36
  put(a,y,p)
  if i%7==0:put(a+.043,y*.53,-p*.8)
 finish('fire',-23,.19,.28)
def pages():
 start(6,47)
 for a in [1.8,14.4,29.3,30.6,40.5]:
  u=times(R(.57,.98));n=u/u[-1]
  for peak,l,h,v in [(.12,600,5200,.24),(.29,350,2400,.57),(.49,1500,7200,.32),(.68,510,2000,.67),(.77,120,350,.76)]:
   put(a,np.exp(-((n-peak)/R(.036,.16))**2)*grain(u,l,h)*v,.58-peak*1.6)
  for i in range(24):
   b=R(.17,.8);w=times(.052)
   put(a+b*u[-1],grain(w,320,2190)*envelope(w,.002,.009)*R(.13,.74),.5-b)
 finish('pages',-34,.31,.19)
def pencil():
 start(7,23)
 for a in [.7,5.3,10.5,13,18.3]:
  p=R(-.48,.06)
  for j in range(int(R(8,19))):
   u=times(R(.045,.198));env=np.maximum(np.sin(math.pi*u/u[-1]),0)**R(.72,2)
   y=grain(u,1100,5300)+.7*grain(u,480,1180)+.16*osc(u,R(850,1130)*(1+u*.36))
   put(a,env*y*R(.26,1),p);a+=u[-1]+R(.002,.047);p+=.028
 finish('pencil',-33,.24,.21)
def clock():
 start(8,12)
 for j in range(12):
  u=times(.115);f=[816,639][j%2]
  y=(osc(u,f)+.67*osc(u,f*2.23)+.37*osc(u,f*4.12))*envelope(u,.0004,.012)
  y+=grain(u,480,3400)*envelope(u,.00015,.003)
  put(j+.27,y,-.35);put(j+.294,y*.44,-.23)
 finish('clock',-37,.22,.21)
def piano():
 start(9,79)
 score=[(0,[38,57,64,66]),(5.4,[69,73]),(9.7,[45,52,59,64]),(16,[62,57]),(20,[35,50,54,61]),(26.3,[69,66]),(30,[43,50,57,62]),(35,[64,69]),(41,[38,54,61,64]),(46.4,[69,76,73]),(51,[33,52,59,61]),(57,[57,62]),(61,[43,50,57,66]),(67,[64,62]),(71,[38,57,64,69])]
 for a,notes in score:
  for j,n in enumerate(notes):
   u=times(14);f=440*2**((n-69)/12);v=R(.54,.91);p=(n-55)/53
   y=0
   for h,factor in [(1,1),(2,.31),(3,.147),(4,.049),(5,.021)]:
    z=f*h*(1+.00016*h*h)
    y+=factor*(osc(u,z)+.51*osc(u,z*1.0014))*envelope(u,.015/h,2.06*(220/f)**.17/h**.6)
   y*=np.minimum(1,(14-u)/2)
   put(a+.12+j*(.83 if j>1 else .32),y*v,p)
   put(a+.159+j*(.83 if j>1 else .32),y*v*.39,-p)
 finish('keys',-24,.68,1.21)
def birds():
 start(10,53)
 for a in [1.03,4.7,10.8,14,23.2,29.3,32,33.2,41.35,48]:
  p=R(-.91,.91);base=R(1510,2720);vol=R(.36,1)
  for j in range(int(R(3,8))):
   u=times(R(.066,.295));s=u/u[-1]
   f=base*R(.86,1.18)*(1+R(-.22,.21)*s+.12*np.sin(math.pi*s)+.018*osc(u,26))
   y=np.sin(tau*np.cumsum(f)/S)*np.maximum(np.sin(math.pi*s),0)**1.43
   put(a,y*vol,p);put(a+.09,y*vol*.16,-p)
   a+=u[-1]+R(.022,.18)
 finish('birds',-39,.43,.33)
def dock():
 start(11,41)
 for i in range(24):
  a=i*1.72+R(0,.44);u=times(R(1.2,3.8));p=R(-.8,.8)
  y=np.sin(math.pi*u/u[-1])**2*(grain(u,95,390)+.38*grain(u,590,1580))
  put(a,y*R(.18,.92),p)
  for j in range(21):
   w=times(.09);put(a+R(.2,1.53),osc(w,R(335,990)*(1+w*3))*envelope(w,.0007,.016)*R(.15,.55),p)
 for a in [3.1,10.6,14.8,25.9,37.4]:
  u=times(R(.5,.99));z=u/u[-1]
  f=R(138,208)*(1+.28*osc(z,.58)+.014*osc(u,18))
  v=tau*np.cumsum(f)/S
  y=np.sin(z*math.pi)**2*(np.sin(v)+.37*np.sin(v*2)+.18*np.sin(v*3)+grain(u,250,650)*.45)
  put(a,y*(.65+.35*osc(u,14))*1.41,.4)
 finish('dock',-23,.25,.25)
def night():
 start(12,33)
 for p in [.81,-.71]:
  bed(169,496,.18,.26,p);bed(2440,5540,.014,.21,p)
  a=R(.2,3)
  while a<31:
   f=R(3170,4140);v=R(.055,.175)
   for j in range(int(R(5,12))):
    u=times(.12);s=u/u[-1]
    put(a,osc(u,f+12*s)*np.sin(math.pi*s)**2*(.55+.45*osc(u,55))*v,p)
    a+=R(.185,.24)
   a+=R(1,4)
 finish('night',-29,.23,.42)
if __name__=='__main__':
 for fn in (stream,wind,bell,rain,fire,pages,pencil,clock,piano,birds,dock,night):fn()
