"""Trees, street furniture and the shop sign atlas."""
import os, math, numpy as np
from meshlib import Mesh, write_glb
from build_vehicles import tube
from PIL import Image, ImageDraw, ImageFont, features
R = os.path.join(os.path.dirname(__file__), "..", "game", "assets"); O = f"{R}/models/props"; os.makedirs(O, exist_ok=True)
def leaves(m, cards, centre):
    """cards: centre, right, up, size ; normals bent outwards for soft light"""
    V, N, U, I = [], [], [], []
    for c, r, u, w, h, y0 in cards:
        b = len(V)
        for a, t in ((-.5,0),(.5,0),(.5,1),(-.5,1)): p = c + r*a*w + u*(t+y0)*h; n = p-centre; n[1] += .35*np.linalg.norm(n); V.append(p); N.append(n/np.linalg.norm(n)); U.append((a+.5, 1-t))
        I += [b,b+1,b+2,b,b+2,b+3]
    return np.array(V,np.float32), np.array(N,np.float32), np.array(U,np.float32), np.array(I,np.uint32)
def unit(v): return v/np.linalg.norm(v)
def broad(name, seed, H, spread, trunk_r, ncl, card, low=False):
    r = np.random.default_rng(seed); m = Mesh(); fork = H*.36; tips = []
    tube(m, "bark", [(0,-.2,0),(.03,fork*.4,.02),(-.05,fork*.75,.05),(0,fork,0)], trunk_r, 10 if not low else 6); m.lathe("bark", [(trunk_r*1.9,-.1),(trunk_r*1.2,.35),(trunk_r,.9)], 10)
    nb = 7 if not low else 4
    for i in range(nb):
        a = i/nb*6.283+r.uniform(-.3,.3); e = np.array([math.cos(a)*spread*r.uniform(.5,.8), H*r.uniform(.74,.9), math.sin(a)*spread*r.uniform(.5,.8)]); mid = np.array([e[0]*.42, fork+(e[1]-fork)*.62, e[2]*.42]); tube(m, "bark", [(0,fork*.92,0), tuple(mid), tuple(e)], trunk_r*.36, 6 if not low else 4); tips.append(e)
    cards = []; cen = np.array([0, H*.62, 0])
    for i in range(ncl):
        a = r.uniform(0, 6.283); q = math.sqrt(r.uniform(.02,1)); y = H*(.80+.2*math.sqrt(max(0,1-q*q)))*r.uniform(.86,1.0)-H*.12*q; p = np.array([math.cos(a)*spread*q, y, math.sin(a)*spread*q]); n = unit(r.normal(size=3)*[1,.45,1]+[0,.75,0]); rt = unit(np.cross(n, r.normal(size=3))); up = np.cross(rt, n); s = card*r.uniform(.75,1.25); cards.append((p, rt, up, s, s, -.5))
    A = m.arrays(60); A["leaf_card"] = leaves(m, cards, cen); return A
def palm(seed, H, nf, low=False):
    r = np.random.default_rng(seed); m = Mesh(); bend = .9; pts = [(bend*(t**2)*1.4, H*t, .3*math.sin(t*2)) for t in np.linspace(-.02, 1, 7 if not low else 4)]
    for i in range(len(pts)-1): tube(m, "bark", [pts[i], pts[i+1]], .2-.09*i/len(pts), 9 if not low else 5)
    top = np.array(pts[-1]); V, N, U, I = [], [], [], []
    for k in range(nf):
        a = k*2.39996; el = math.radians(68-100*(k/nf)); L = r.uniform(3.2,4.1); d = np.array([math.cos(a),0,math.sin(a)]); s = np.array([-d[2],0,d[0]]); p = top.copy(); seg = 6 if not low else 3; ang = el; b0 = len(V)
        for i in range(seg+1):
            t = i/seg; w = 1.35*L/3.6; drop = -.18*w
            for x, y in ((-.5, drop), (0, 0), (.5, drop)): V.append(p+s*x*w+np.array([0,y,0])); nn = unit(np.array([d[0]*.3,1,d[2]*.3])+s*x*.9); N.append(nn); U.append((x+.5, 1-t))
            p = p+(d*math.cos(ang)+np.array([0,math.sin(ang),0]))*L/seg; ang -= (1.25 if not low else 2.4)/seg*1.0
        for i in range(seg):
            for j in (0,1): q = b0+i*3+j; I += [q,q+1,q+4,q,q+4,q+3]
    A = m.arrays(60)
    if not low:
        c = Mesh(); [c.dome("coconut", *(top+[math.cos(q)*.27,-.42,math.sin(q)*.27]), .13, .2, 10, 5) for q in np.arange(0,6.2,.9)]; [c.dome("coconut", *(top+[math.cos(q)*.27,-.42,math.sin(q)*.27]), .13, -.14, 10, 4) for q in ()]; A.update(c.arrays())
    A["leaf_card"] = (np.array(V,np.float32), np.array(N,np.float32), np.array(U,np.float32), np.array(I,np.uint32)); return A
if __name__ == "__main__":
    for n, A in (("rain", broad("rain",1,11.5,6.6,.34,150,3.1)),("rain_far", broad("rain",1,11.5,6.6,.34,34,6.0,True)),("palm", palm(2,9.5,22)),("palm_far", palm(2,9.5,12,True)),("flower", broad("fl",3,5.8,2.9,.15,80,1.9)),("flower_far", broad("fl",3,5.8,2.9,.15,18,3.5,True))): print(n, write_glb(f"{O}/tree_{n}.glb", [(n, A, (0,0,0))]))
    m = Mesh(); m.lathe("lamp_pole", [(.2,0),(.2,.12),(.12,.3),(.1,.9),(.065,5.6),(.05,7.6)], 10); tube(m, "lamp_pole", [(0,7.5,0),(.35,8.0,0),(1.0,8.2,0),(1.9,8.25,0)], .04, 6); m.box("lamp_pole", 2.15, 8.2, 0, .85, .1, .28); m.box("lamp_light", 2.17, 8.17, 0, .68, .035, .2, bottom=True); write_glb(f"{O}/lamp.glb", [("lamp", m, (0,0,0))])
    m = Mesh(); [m.box("wood", 0, .44, z, 1.7, .045, .1, bottom=True) for z in (-.17,-.05,.07,.19)]; [m.box("wood", 0, y, .3, 1.7, .1, .04, bottom=True) for y in (.58,.72,.86)]; [m.box("lamp_pole", sx*.68, 0, 0, .07, .45, .44) or m.box("lamp_pole", sx*.68, .4, .33, .07, .55, .05) for sx in (-1,1)]; write_glb(f"{O}/bench.glb", [("bench", m, (0,0,0))])
    # commuter train
    m = Mesh(); L = 18
    m.box("train_body", 0, 1.0, 0, 2.7, 2.5, L); m.hip("roof_metal", 0, 3.5, 0, 2.7, L, .5, 1.2, .05); m.box("train_band", 0, 1.35, 0, 2.74, .35, L+.02); m.box("under", 0, .35, 0, 2.2, .7, L-1, bottom=True)
    for i in range(9): [m.box("glass_dark", sx*1.36, 2.2, -L/2+2+i*1.75, .03, .85, 1.25) for sx in (-1,1)]
    for z in (-L/2,L/2): m.box("glass_dark", 0, 2.3, z, 2.0, .8, .06); [m.box("lamp_light", sx*.95, 1.15, z, .25, .2, .08) for sx in (-1,1)]
    write_glb(f"{O}/train.glb", [("train", m, (0,0,0))])
    S = ["Nuwara Tea House","Saman Stores","Lanka Book Corner","Kottu Junction","Cinnamon Bakery","Pettah Fabrics","Ocean Pharmacy","Araliya Flowers","Isuru Electronics","Ran Jewellers","Hela Batik","Monsoon Cafe","Sithumina Sarees","Galle Road Cycles","Mango Juice Bar","Samudra Seafood","Nimali Salon","Kandy Spice Shop","Lotus Mobile","String Hopper Hut","Ayubowan Gifts","Palmyra Crafts","Ceylon Hardware","Jana Kade","Vihanga Travels","King Coconut Stop","Suwanda Perfumes","Rasa Restaurant","Little Lanka Toys","Curd and Honey","Deepa Lighting","Blue Water Optics"]
    SI = ["තේ හල","ස්ටෝර්ස්","පොත්","කොත්තු","බේකරි","රෙදි","ෆාමසි","මල්","ඉලෙක්ට්‍රොනික්","රන්","බතික්","කැෆේ","සාරි","සයිකල්","පලතුරු","මුහුදු කෑම","සැලෝන්","කුළුබඩු","මොබයිල්","ඉඳිආප්ප","තෑගි","අත්කම්","හාඩ්වෙයාර්","කඩේ","ට්‍රැවල්ස්","තැඹිලි","සුවඳ","රස","සෙල්ලම්","කිරි පැණි","විදුලි","කණ්ණාඩි"]
    C = [("14213d","ffffff"),("b3202a","fff4d6"),("0f5a45","f7e9b0"),("f2b71c","20160a"),("0b7a99","ffffff"),("f4efe2","8a1f2f"),("4a1d5e","ffd9f2"),("e2571e","fffaf0")]
    im = Image.new("RGB", (1024, 2048)); d = ImageDraw.Draw(im); h = 128; f = ImageFont.truetype(f"{R}/fonts/Outfit-ExtraBold.ttf", 54); g = ImageFont.truetype(f"{R}/fonts/NotoSansSinhala-Bold.ttf", 34); raqm = features.check("raqm"); print("raqm", raqm)
    for i in range(32):
        x, y = (i % 2)*512, (i//2)*h; bg, fg = C[(i*5+i//8) % 8]; d.rectangle([x,y,x+511,y+h-1], fill="#"+bg); d.rectangle([x+5,y+5,x+506,y+h-6], outline="#"+fg, width=3)
        t = S[i]; ff = f
        while ff.getlength(t) > 470: ff = ImageFont.truetype(f"{R}/fonts/Outfit-ExtraBold.ttf", ff.size-2)
        d.text((x+256, y+(44 if raqm else 64)), t, font=ff, fill="#"+fg, anchor="mm")
        if raqm: d.text((x+256, y+94), SI[i], font=g, fill="#"+fg, anchor="mm", language="si")
    im.save(f"{R}/textures/signs.png")
