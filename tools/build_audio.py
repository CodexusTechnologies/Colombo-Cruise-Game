"""Synthesises every sound in the game: engines, horns, sea, rain, birds, UI and music."""
import os, numpy as np, wave
O = os.path.join(os.path.dirname(__file__), "..", "game", "assets", "audio"); os.makedirs(O, exist_ok=True); SR = 32000; r = np.random.default_rng(5)
def save(n, x, g=.85):
    x = np.asarray(x); x = x/np.abs(x).max()*g; w = wave.open(f"{O}/{n}.wav", "wb"); w.setnchannels(1 if x.ndim == 1 else 2); w.setsampwidth(2); w.setframerate(SR); w.writeframes((x*32767).astype("<i2").tobytes()); w.close()
def band(n, lo, hi, p=0): f = np.fft.rfftfreq(n, 1/SR); s = r.normal(size=len(f))+1j*r.normal(size=len(f)); s[(f < lo) | (f > hi)] = 0; s /= np.maximum(f, 20)**p; return np.fft.irfft(s, n)/np.abs(np.fft.irfft(s, n)).max()
N = SR*2; t = np.arange(N)/SR
def eng(base, cyl, bright, rough, amp=()):   # exact loop: integer cycles in 2 s
    x = np.zeros(N)
    for k in range(1, 40): f = round(base*k*2/2)/1*.5; f = round(f*2)/2; x += np.sin(2*np.pi*f*t+r.uniform(0,6.28))*(1/k**bright)*(1.8 if k % cyl == 0 else .55)
    m = 1+rough*np.sin(2*np.pi*round(base/2)*t); return np.tanh(x*.7)*m+band(N, 200, 2600, .4)*.10
save("eng_petrol", eng(58,4,1.05,.12)); save("eng_diesel", eng(38,4,.8,.35)); save("eng_v8", eng(46,8,.85,.3)); save("eng_sport", eng(92,3,.72,.1)); save("eng_bike", eng(52,1,.9,.3)); 
pulse = np.zeros(N); 
for i in range(52): a = int(i*N/52); q = np.arange(min(900, N-a)); pulse[a:a+len(q)] += np.exp(-q/170)*np.sin(2*np.pi*190*q/SR*(1-q/3000))*(1.0 if i % 2 else .8)
save("eng_tuk", pulse+band(N,500,3000,.3)*.09); save("eng_ev", sum(np.sin(2*np.pi*f*t)*a for f, a in ((220,.6),(331,.3),(442,.25),(883,.1)))+band(N,300,1500,.5)*.2)
sq = lambda f: np.tanh(3*np.sin(2*np.pi*f*t)); save("horn_car", sq(415)+sq(523)); save("horn_bus", sq(233)+sq(294)+.6*sq(349)); save("horn_tuk", sq(622)*(1+.2*np.sin(2*np.pi*30*t))); save("horn_bike", sq(740)+.4*sq(932))
def skid():   # rubber on tar: noise shaped by a few wandering resonances, no steady whistle
    K = SR*4; f = np.fft.rfftfreq(K, 1/SR); s = r.normal(size=len(f))+1j*r.normal(size=len(f)); g = sum(a*np.exp(-((f-c)/w)**2) for c, w, a in ((620,90,.8),(930,130,1),(1430,210,.55),(2300,600,.2),(300,160,.35))); x = np.fft.irfft(s*g, K); lf = np.fft.rfft(r.normal(size=K)); lf[np.fft.rfftfreq(K, 1/SR) > 14] = 0; e = np.fft.irfft(lf, K); e = e/np.abs(e).max(); return x*(1+.45*e)
save("skid", skid(), .7)
def road(): K = SR*4; f = np.fft.rfftfreq(K, 1/SR); s = r.normal(size=len(f))+1j*r.normal(size=len(f)); s *= (f > 40)*1/(1+(f/420)**2)+.05*np.exp(-((f-1000)/500)**2); return np.fft.irfft(s, K)
save("road", road(), .7)
def amb(n, f): x = f(n+SR); k = np.linspace(0,1,SR); x[:SR] = x[:SR]*np.sqrt(k)+x[n:]*np.sqrt(1-k); return x[:n]
M = SR*12; save("sea", amb(M, lambda n: band(n,60,2600,.55)*(.35+.65*np.clip(np.sin(2*np.pi*np.arange(n)/SR/6.0),0,1)**1.5))); save("rain", amb(SR*6, lambda n: band(n,600,9000,.25)+.4*band(n,2500,12000)))
def city(n):
    x = band(n,50,420,.8)*.8+band(n,300,1200,.6)*.12; return x
save("city", amb(M, city))
def birds(n):
    x = np.zeros(n)
    for _ in range(26): a = r.integers(0, n-SR); f0 = r.uniform(2300,4600); 
    for _ in range(30):
        a = r.integers(0, n-SR); f0 = r.uniform(2200,4300); g = r.uniform(.2,.8)
        for j in range(r.integers(2,6)): L = int(SR*r.uniform(.05,.11)); q = np.arange(L)/SR; o = a+int(j*SR*.13); x[o:o+L] += g*np.sin(2*np.pi*(f0*q+r.uniform(-9000,9000)*q*q))*np.hanning(L) if o+L < n else 0
    return x
save("birds", amb(M, birds)); 
def cr(n): q = np.arange(n)/SR; return np.sin(2*np.pi*4300*q)*(np.sin(2*np.pi*17*q) > .2)*(np.sin(2*np.pi*.8*q) > -.2)+.5*np.sin(2*np.pi*5100*q)*(np.sin(2*np.pi*23*q) > .3)
save("night", amb(M, cr), .5)
def env(L, a, d): q = np.arange(int(L*SR))/SR; return np.minimum(1, q/a)*np.exp(-q/d), q
def tone(fs, L, a, d): e, q = env(L, a, d); return sum(np.sin(2*np.pi*f*q)*g for f, g in fs)*e
save("click", tone([(1250,1),(2500,.3)],.09,.002,.018),.5); save("hover", tone([(1800,1)],.05,.002,.012),.25); save("back", tone([(620,1),(930,.3)],.12,.003,.03),.5)
def seq(ns, st, L, d): x = np.zeros(int((st*len(ns)+L)*SR)); [x.__setitem__(slice(int(i*st*SR), int(i*st*SR)+len(y)), x[int(i*st*SR):int(i*st*SR)+len(y)]+y) for i, n in enumerate(ns) for y in [tone([(n,1),(n*2,.35),(n*3,.12)],L,.004,d)]]; return x
save("coin", seq([1318,1760],.07,.5,.12),.6); save("reward", seq([784,988,1175,1568],.09,.8,.25),.7); save("level", seq([523,659,784,1046,1318],.11,1.4,.4),.75); save("fail", seq([440,370,311],.14,.5,.16),.5); save("check", seq([988,1318],.06,.4,.12),.6)
q = np.arange(int(.35*SR))/SR; save("bump", np.sin(2*np.pi*70*q)*np.exp(-q/.06)+band(len(q),100,1500,.5)*np.exp(-q/.04)*.7); save("door", np.sin(2*np.pi*95*q)*np.exp(-q/.035)+band(len(q),300,3000,.4)*np.exp(-q/.02)*.6,.6); q = np.arange(int(.13*SR))/SR; save("step", band(len(q),150,1900,.6)*np.exp(-q/.022),.5); q = np.arange(int(.25*SR))/SR; save("shutter", band(len(q),1500,9000)*(np.exp(-q/.008)+np.where(q > .11, np.exp(-(q-.11)/.01), 0)),.6)
# music: gentle coastal loop, 32 bars at 88 bpm in stereo
bpm = 88; b = 60/bpm; bars = 16; n = int(bars*4*b*SR); L_ = np.zeros(n+SR*4); R_ = np.zeros(n+SR*4); mid = lambda m: 440*2**((m-69)/12)
def put(y, at, pan, g): a = int(at*SR); L_[a:a+len(y)] += y*g*(1-pan); R_[a:a+len(y)] += y*g*pan
CH = [[57,60,64,67],[53,57,60,64],[48,55,60,64],[55,59,62,67]]; SC = [69,72,74,76,79,81,84]
for bar in range(bars):
    c = CH[bar % 4]; T0 = bar*4*b
    for i, m in enumerate(c):
        e, q = env(4*b+1.2, .9, 6); e *= np.clip((4*b+1.2-q)/1.2,0,1); y = sum(np.sin(2*np.pi*mid(m)*(1+d)*q+i)/k for d in (-.0016,.0014) for k, _ in ((1,0),))*e; put(y, T0, .3+.13*i, .06)
    for k, s in ((0,0),(1.5,0),(2.5,7 if bar % 2 else 0)): put(tone([(mid(c[0]-12+s),1),(mid(c[0]-12+s)*2,.3)], .9, .008, .35), T0+k*b, .5, .16)
    for k in range(8):
        m = c[[0,2,1,3,2,1,3,2][k]]+12; y = tone([(mid(m),1),(mid(m)*2,.25),(mid(m)*4,.06)], 1.2, .003, .28); put(y, T0+k*b/2, .35+.3*(k % 2), .055); put(y*.4, T0+k*b/2+b*.75, .7-.4*(k % 2), .055)
    for k in range(4): 
        h = np.arange(int(.05*SR))/SR; put(band(len(h),6000,14000)*np.exp(-h/.012), T0+(k+.5)*b, .6, .03)
        if k % 2 == 0: h = np.arange(int(.3*SR))/SR; put(np.sin(2*np.pi*(52+60*np.exp(-h/.02))*h)*np.exp(-h/.1), T0+k*b, .5, .16)
        else: h = np.arange(int(.15*SR))/SR; put(band(len(h),900,6000,.3)*np.exp(-h/.03), T0+k*b, .45, .05)
    if bar % 8 >= 2:
        k = 0
        while k < 4:
            d = r.choice([.5,1,1.5]); 
            if r.random() < .72: m = SC[r.integers(len(SC))]; y = tone([(mid(m),1),(mid(m)*2,.12),(mid(m)*3,.1)], 1.6, .012, .45); put(y, T0+k*b, .55, .07); put(y*.35, T0+(k+.75)*b, .25, .07)
            k += d
L_[:SR*4] += L_[n:]; R_[:SR*4] += R_[n:]; save("music", np.stack([L_[:n], R_[:n]], 1), .7)

def ringtone():   # two soft marimba phrases
    x = np.zeros(int(SR*1.9)); 
    for i, f in enumerate((659, 784, 988, 784, 659, 784, 1175, 988)): a = int(SR*(.11*i+(.35 if i > 3 else 0))); q = np.arange(int(SR*.4)); x[a:a+len(q)] += np.exp(-q/SR*9)*(np.sin(2*np.pi*f*q/SR)+.35*np.sin(2*np.pi*f*4*q/SR)*np.exp(-q/SR*22))
    return x
save("ring", ringtone(), .55); q = np.arange(int(SR*.9))/SR; save("dial", (np.sin(2*np.pi*440*q)+np.sin(2*np.pi*480*q))*np.clip(q*40,0,1)*np.clip((.9-q)*40,0,1), .22)
