"""Prepares the Codexus family brand assets for the game.

usage: build_brands.py <"Businesses" folder> [logos|ads|wear]
"""
import sys, os, glob, math, random, numpy as np, cv2
from PIL import Image, ImageDraw, ImageFont, ImageFilter, ImageOps, ImageChops
B = sys.argv[1]; G = os.path.join(os.path.dirname(__file__), "..", "game", "assets"); O = f"{G}/brands"; os.makedirs(O, exist_ok=True); what = sys.argv[2] if len(sys.argv) > 2 else "all"
F = lambda n, s: ImageFont.truetype(f"{G}/fonts/{n}", s); XB, SB, RG, SI = "Outfit-ExtraBold.ttf", "Outfit-SemiBold.ttf", "Outfit-Regular.ttf", "NotoSansSinhala-Bold.ttf"
def op(p): return ImageOps.exif_transpose(Image.open(glob.glob(f"{B}/{p}")[0]))
def trim(im, pad=4): bb = im.getchannel("A").point(lambda v: 255 if v > 12 else 0).getbbox(); return im.crop((max(0,bb[0]-pad), max(0,bb[1]-pad), bb[2]+pad, bb[3]+pad))
def lum(im, lo=10): a = np.asarray(im.convert("RGB")).astype(float); m = a.max(-1); al = np.clip((m-lo)/(200-lo), 0, 1); rgb = np.clip(a/np.maximum(al, .25)[...,None], 0, 255); return trim(Image.fromarray(np.dstack([rgb, al*255]).astype(np.uint8)))
def chroma(im, tol=46):   # remove the flat background colour
    a = np.asarray(im.convert("RGB")).astype(float); bg = a[8,8]; d = np.linalg.norm(a-bg, axis=-1); al = np.clip((d-tol*.5)/tol, 0, 1); return trim(Image.fromarray(np.dstack([a, al*255]).astype(np.uint8)))
def logos():
    L = {}
    L["adlab"] = lum(ImageChops.subtract(op("AdLab/Logo*").convert("L"), Image.new("L", op("AdLab/Logo*").size, 95)).convert("RGB"), 20); w = L["adlab"]; L["adlab"] = Image.merge("RGBA", (*[Image.new("L", w.size, 255)]*3, w.getchannel("A").point(lambda v: min(255, int(v*1.9)))))
    for n, d in (("agro","CT Agro"),("electronics","CT Electronics"),("codexus","Codexus Technologies")): L[n] = trim(op(d+"/Logo*").convert("RGBA"))
    L["motors"] = chroma(op("CT Motors/Logo*")); L["publications"] = chroma(op("CT Publications/Logo*"), 60); L["flaventia"] = chroma(op("Flaventia/Logo*"), 60); L["estates"] = chroma(op("CT Estates/Logo*"), 60)
    for n, d in (("ewowe","EWOWE"),("savion","Savion"),("vagrona","Vagrona"),("xivix","XIVIX")): L[n] = lum(op(d+"/Logo*").convert("RGB"), 26 if n == "xivix" else 14)
    for n, im in L.items(): im.thumbnail((1024, 512)); im.save(f"{O}/logo_{n}.png")
    b = Image.new("RGB", (1024, 200), (6, 6, 8)); d = ImageDraw.Draw(b); d.rounded_rectangle([5, 5, 1018, 194], 40, outline=(190, 194, 200), width=7); s = L["savion"].copy(); s = s.resize((880, int(880*s.height/s.width))); s = s.resize((880, 142)); b.paste(s, (72, 29), s); b.save(f"{O}/badge.png")
    P = Image.new("RGB", (2048, 1024)); d = ImageDraw.Draw(P); r = random.Random(4)
    for i in range(32):
        x, y = (i % 4)*512, (i//4)*128; d.rectangle([x, y, x+511, y+127], fill="white"); d.rounded_rectangle([x+4, y+4, x+507, y+123], 14, outline="black", width=5); t = "C"+r.choice("ABCDEFGH")+r.choice("ABDEGHKLMPRSTVX")+" "+str(r.randint(1000, 9999)); d.text((x+36, y+40), "WP", font=F(SB, 34), fill="black", anchor="mm"); d.text((x+282, y+64), t, font=F(XB, 88), fill="black", anchor="mm")
    P.save(f"{O}/plates.png"); print({k: v.size for k, v in L.items()})
if what in ("all", "logos"): logos()
LG = lambda n: Image.open(f"{O}/logo_{n}.png").convert("RGBA")
W, H = 1024, 512
def grad(w, h, a, b, ang=0):
    y, x = np.mgrid[0:h, 0:w]; t = np.clip((x/w*math.cos(ang)+y/h*math.sin(ang))/max(1e-6, abs(math.cos(ang))+abs(math.sin(ang))), 0, 1)[...,None]; return Image.fromarray((np.array(a)*(1-t)+np.array(b)*t).astype(np.uint8)).convert("RGBA")
C = lambda h: tuple(int(h[i:i+2], 16) for i in (0, 2, 4))
def cover(im, w, h, fy=.35): s = max(w/im.width, h/im.height); im = im.convert("RGB").resize((round(im.width*s), round(im.height*s)), Image.LANCZOS); x = (im.width-w)//2; y = int((im.height-h)*fy); return im.crop((x, y, x+w, y+h)).convert("RGBA")
def put(c, im, x, y, w=None, h=None, anchor="lt", shadow=0):
    im = im.convert("RGBA"); s = min((w/im.width) if w else 9, (h/im.height) if h else 9) if (w or h) else 1; im = im.resize((max(1, round(im.width*s)), max(1, round(im.height*s))), Image.LANCZOS)
    if anchor == "c": x -= im.width//2; y -= im.height//2
    if shadow: sh = Image.new("RGBA", c.size, (0,0,0,0)); sh.paste((0,0,0,150), (int(x+shadow*.4), int(y+shadow)), im.getchannel("A")); c.alpha_composite(sh.filter(ImageFilter.GaussianBlur(shadow)))
    c.alpha_composite(im, (int(x), int(y))) if x >= 0 and y >= 0 else c.paste(im, (int(x), int(y)), im); return im.size
def text(c, x, y, t, size, fill, f=XB, anchor="la", maxw=None, sp=1.02):
    d = ImageDraw.Draw(c)
    for l in t.split("\n"):
        s = size; ff = F(f, s)
        while maxw and ff.getlength(l) > maxw: s -= 2; ff = F(f, s)
        d.text((x, y), l, font=ff, fill=fill, anchor=anchor); y += int(size*sp)
    return y
def glow(c, x, y, r, col, a=150): g = Image.new("RGBA", c.size, (0,0,0,0)); ImageDraw.Draw(g).ellipse([x-r, y-r, x+r, y+r], fill=(*col, a)); c.alpha_composite(g.filter(ImageFilter.GaussianBlur(r*.55)))
def shade(c, box, col=(0,0,0), a0=220, a1=0, vert=False):
    x0, y0, x1, y1 = box; w, h = x1-x0, y1-y0; t = np.linspace(a0, a1, h if vert else w); m = np.tile(t[:,None], (1, w)) if vert else np.tile(t, (h, 1)); im = np.zeros((h, w, 4), np.uint8); im[..., :3] = col; im[..., 3] = m; c.alpha_composite(Image.fromarray(im), (x0, y0))
def can(i):   # cut the product out of its flat backdrop
    p = op(f"Flaventia/Flaventia - Product {i}.png" if i != 1 else "Flaventia/Flaventia - Product 1 (*.png").convert("RGB"); a = np.asarray(p); m = np.full(a.shape[:2], cv2.GC_BGD, np.uint8); x0, x1 = ((355, 725) if i >= 7 else (265, 815)); m[120:1010, x0:x1] = cv2.GC_PR_FGD; m[180:950, x0+45:x1-45] = cv2.GC_FGD; bg, fg = np.zeros((1,65)), np.zeros((1,65)); cv2.grabCut(a[...,::-1].copy(), m, None, bg, fg, 4, cv2.GC_INIT_WITH_MASK); al = np.isin(m, (1,3)).astype(np.uint8)*255; al = cv2.morphologyEx(al, cv2.MORPH_OPEN, np.ones((9,9))); al = cv2.GaussianBlur(cv2.erode(al, np.ones((3,3))), (0,0), 1.2); return trim(Image.fromarray(np.dstack([a, al])))
V = lambda n: op(f"Vagrona/Ad {n}.*")
def car(n):
    p = f"/tmp/studio_{n}.png"
    if not os.path.exists(p): return Image.new("RGBA", (800, 360), (120, 120, 130, 255))
    return trim(Image.open(p).convert("RGBA"))
def phone(w, h, scr):
    c = Image.new("RGBA", (w, h), (0,0,0,0)); d = ImageDraw.Draw(c); d.rounded_rectangle([0,0,w-1,h-1], w*.13, fill=(38,40,46), outline=(150,155,165), width=3); s = cover(scr, w-14, h-14); m = Image.new("L", s.size, 0); ImageDraw.Draw(m).rounded_rectangle([0,0,s.width-1,s.height-1], w*.1, fill=255); c.paste(s, (7,7), m); d.rounded_rectangle([w*.36, 14, w*.64, 26], 6, fill=(5,5,6)); return c
def tv(w, h, scr): c = Image.new("RGBA", (w, h+26), (0,0,0,0)); d = ImageDraw.Draw(c); d.rectangle([0,0,w-1,h-1], fill=(12,12,14)); c.paste(cover(scr, w-12, h-12), (6,6)); d.polygon([(w*.3,h+25),(w*.34,h),(w*.36,h),(w*.33,h+25)], fill=(90,92,98)); d.polygon([(w*.7,h+25),(w*.66,h),(w*.64,h),(w*.67,h+25)], fill=(90,92,98)); return c
def scenic(k=0):
    im = grad(900, 600, *( [C("ff9a5a"), C("7a2f8f")] if k == 0 else [C("18d2c8"), C("1546a0")]), math.pi/2); d = ImageDraw.Draw(im); d.ellipse([560,240,700,380], fill=C("ffe9b0")); r = random.Random(3+k)
    for l in range(3):
        for i in range(26): w = r.randint(24,60); h = r.randint(30,170)*(3-l)//2; d.rectangle([i*38-20, 600-h-l*10, i*38-20+w, 600], fill=tuple(int(v*(.55-.15*l)) for v in C("3a2a66" if k == 0 else "0c3f6f")))
    return im
def book(w, h, a, t, sub): c = grad(w, h, a, tuple(int(v*.55) for v in a), 1.0); d = ImageDraw.Draw(c); d.rectangle([0,0,int(w*.07),h], fill=(0,0,0,60)); d.rectangle([w*.14,h*.1,w*.92,h*.9], outline=(255,255,255,120), width=2); text(c, w*.53, h*.24, t, int(w*.15), "white", XB, "ma", w*.7); text(c, w*.53, h*.74, sub, int(w*.075), (255,255,255), RG, "ma", w*.7); return c
def leafy(c, seed, col=(60,140,50), n=26, y0=.5):
    r = random.Random(seed); g = Image.new("RGBA", c.size, (0,0,0,0)); d = ImageDraw.Draw(g)
    for _ in range(n):
        x, y, a, l = r.uniform(0, c.width), r.uniform(c.height*y0, c.height*1.05), r.uniform(-2.6, -.5), r.uniform(50, 150); u = np.array([math.cos(a), math.sin(a)]); v = np.array([-u[1], u[0]]); p = np.array([x, y]); k = r.uniform(.6, 1.3); q = [p+u*l*t+v*l*.19*math.sin(math.pi*t)*s for s, ts in ((1, np.linspace(0,1,9)), (-1, np.linspace(1,0,9))) for t in ts]; d.polygon([tuple(z) for z in q], fill=tuple(min(255, int(z*k)) for z in col)); d.line([tuple(p), tuple(p+u*l*.95)], fill=tuple(min(255, int(z*k*1.25)) for z in col), width=2)
    c.alpha_composite(g)
def net(c, col, seed, n=34):
    r = random.Random(seed); P = [(r.uniform(0,c.width), r.uniform(0,c.height)) for _ in range(n)]; g = Image.new("RGBA", c.size, (0,0,0,0)); d = ImageDraw.Draw(g)
    for i, a in enumerate(P):
        for b in P[i+1:]:
            if math.dist(a, b) < 190: d.line([a, b], fill=(*col, 70), width=2)
        d.ellipse([a[0]-4, a[1]-4, a[0]+4, a[1]+4], fill=(*col, 210))
    c.alpha_composite(g)
def ads():
    A = []; new = lambda a, b, ang=.6: grad(W, H, C(a), C(b), ang)
    def pic(n, side, fy, head, sub, bg="000000", fg="white", acc="ffffff"):
        c = new(bg, bg); im = cover(V(n), 560, H, fy); x = 0 if side else W-560; c.paste(im, (x, 0)); shade(c, (x+300, 0, x+560, H) if side else (x, 0, x+260, H), C(bg), 0 if side else 255, 255 if side else 0); tx = 590 if side else 56; w = LG("vagrona"); put(c, w, tx, 56, w=300); text(c, tx, 190, head, 74, fg, XB, maxw=400); text(c, tx, 400, sub, 30, C(acc), RG, maxw=400); return c
    car_ad = lambda n, a, b, head, sub, lg="savion": (lambda c: (glow(c, 690, 280, 240, C(b), 170), put(c, car(n), 690, 290, w=620, h=350, anchor="c", shadow=22), put(c, LG(lg), 52, 44, w=300 if lg == "savion" else 170, h=150), text(c, 52, 214 if lg == "savion" else 220, head, 62, "white", XB, maxw=310), text(c, 54, 440, sub, 28, (215,222,240), RG, maxw=480), c)[-1])(new("05060a", a))
    # 0 to 4 cars and dealer
    A += [car_ad("comet","3a0d10","b3202a","Savion\nApex V8","Low, light and unforgettable"), car_ad("nelum_e","06253a","18b7e0","Aero EV","Electric calm for a busy city"), car_ad("yala","12261a","3f8f5a","Summit 4X4","Room for every adventure"), car_ad("tharu","1a1238","4b3bd1","Find yours\ntoday","Showroom on Union Place","motors"), car_ad("punchi_tuk","3a2600","ffb020","Trio 200","Three wheels, one big smile")]
    # 5 to 11 vagrona
    A += [pic("1 2", False, .2, "Every day\nis game day", "The 23 jersey"), pic("4 1", True, .25, "After\ndark", "Oversized graphic tee"), pic("5 1", False, .15, "Sharp\nlines", "Pinstripe polo", "2a0c02", "white", "ffb98a"), pic("1 6", True, .3, "Own the\nstreet", "Script sweatshirt", "300405", "white", "ffd0d0"), pic("2 1", False, .3, "Made for\nsea air", "Tipped collar polo", "0b2417", "white", "d8c9a4"), pic("3 1", True, .15, "Train\nharder", "Active range", "050b18", "white", "9fc3ff"), pic("1 5", False, .25, "Soft\nstart", "Everyday sweatshirt", "3a1626", "white", "ffc6da")]
    # 12 to 16 flaventia
    c = cover(op("Flaventia/*All juices*"), W, H, .5); shade(c, (0, 0, 620, H), C("002a38"), 235, 0); put(c, LG("flaventia"), 52, 60, w=330); text(c, 54, 200, "Ice cold\nreal fruit", 78, "white", maxw=470); text(c, 56, 392, "Six flavours in 250 ml cans", 30, C("e6ff00"), RG); A.append(c)
    def row(ids, a, b, head, sub, col="white", x0=470): c = new(a, b, .4); glow(c, 720, 270, 250, (255,255,255), 90); n = len(ids); [put(c, can(i), x0+70+j*(500//n), 262, h=430, w=480//n+20, anchor="c", shadow=16) for j, i in enumerate(ids)]; put(c, LG("flaventia"), 52, 60, w=300); text(c, 54, 200, head, 74, col, maxw=400); text(c, 56, 400, sub, 28, col, RG, maxw=400); return c
    A += [row([7,10,8],"ff9d00","ffd34a","Fresh fruit\nin a can","Mango, orange and pineapple","#202000"), row([9,11,12],"d61f4a","8f2fc0","Pick your\nmood","Watermelon, grapes and avocado"), row([1,3,2],"5a2410","b3541e","The taste\nof home","Cinnamon, chili and turmeric"), row([4,5,6],"17301f","4c6b34","Spice up\ndinner","Pepper, garlic and cardamom")]
    # 17 to 20 ewowe
    c = new("000000","1b1d24"); glow(c, 740, 260, 220, C("7a4bff"), 150); put(c, phone(200, 410, scenic(0)), 640, 262, anchor="c", shadow=18); put(c, phone(200, 410, scenic(1)), 850, 262, anchor="c", shadow=18); put(c, LG("ewowe"), 56, 70, w=330); text(c, 56, 220, "See more.\nDo more.", 70, "white", maxw=430); text(c, 58, 400, "The new EWOWE phone", 30, (180,185,200), RG); A.append(c)
    c = new("05060c","101a33"); glow(c, 700, 250, 250, C("ff8a4a"), 110); put(c, tv(560, 320, scenic(0)), 700, 250, anchor="c", shadow=18); put(c, LG("ewowe"), 48, 70, w=280); text(c, 48, 230, "Cinema\nat home", 68, "white", maxw=330); text(c, 50, 400, "EWOWE vision TV", 28, (180,185,200), RG); A.append(c)
    c = new("f2f3f6","c9ced8"); put(c, ImageOps.colorize(LG("ewowe").getchannel("A"), "white", "black").convert("RGBA"), -9999, 0) if 0 else None; k = LG("ewowe"); k = Image.merge("RGBA", (*[Image.new("L", k.size, 12)]*3, k.getchannel("A"))); put(c, k, 56, 70, w=330); text(c, 56, 210, "Smart\nhomes,\nsimple lives", 66, (14,16,22), maxw=460); put(c, tv(360, 210, scenic(1)), 740, 190, anchor="c", shadow=14); put(c, phone(110, 226, scenic(0)), 930, 350, anchor="c", shadow=12); d = ImageDraw.Draw(c); d.rounded_rectangle([600,330,720,470], 16, fill=(235,238,243), outline=(150,156,168), width=3); d.ellipse([622,360,698,436], fill=(60,70,92), outline=(120,128,142), width=5); A.append(c)
    # electronics x2
    c = new("2c2cff","1212a0"); [ImageDraw.Draw(c).arc([W-560-i*60, -80-i*30, W+140+i*60, 620+i*30], 90, 270, fill=(255,255,20,120), width=4) for i in range(5)]; put(c, LG("electronics"), 48, 54, w=560); text(c, 52, 230, "Repairs, parts\nand friendly help", 62, "white", maxw=640); text(c, 54, 390, "All electronic services under one roof", 30, C("f2f200"), RG); put(c, phone(150, 310, scenic(1)), 860, 270, anchor="c", shadow=16); A.append(c)
    c = new("0a0a50","2c2cff"); net(c, C("f2f200"), 5); put(c, LG("electronics"), 512, 170, w=760, anchor="c", shadow=14); text(c, 512, 330, "Switch on something good", 56, "white", anchor="ma", maxw=900); A.append(c)
    # agro x2
    c = new("0f4a10","5fa336",1.2); leafy(c, 2, (70,160,60), 46, .35); shade(c, (0,0,720,H), C("06270a"), 235, 0); put(c, LG("agro"), 52, 56, h=400); text(c, 360, 150, "Grow your\nown Colombo", 66, "white", maxw=520); text(c, 362, 320, "Plants, soil and garden care", 30, C("f3e20a"), RG); A.append(c)
    c = new("e9f3d2","9ccc65",1.2); leafy(c, 8, (56,130,50), 40, .86); text(c, 60, 70, "A greener\nbalcony starts\nsmall", 70, C("12480f"), maxw=600); put(c, LG("agro"), 860, 220, h=360, anchor="c", shadow=14); A.append(c)
    # publications x2
    c = new("0f9bff","0b63c9"); [put(c, book(190, 270, C(q), t, s).rotate(a, expand=True, resample=Image.BICUBIC), x, 280, anchor="c", shadow=14) for q, t, s, a, x in (("e8415f","Ocean\nTales","Short stories",8,590),("0f7a5a","Island\nGardens","A field guide",-4,760),("6a3fa0","City of\nLight","Photography",-12,920))]; put(c, LG("publications"), 150, 140, h=220, anchor="c"); text(c, 48, 280, "Read the\ncity", 74, "white", maxw=430); text(c, 50, 446, "Books, newspapers and magazines", 26, C("ffff30"), RG); A.append(c)
    c = new("ffee00","ffc400"); put(c, LG("publications"), 800, 256, h=430, anchor="c", shadow=14); text(c, 56, 120, "Good morning\nstarts with\na good page", 68, C("b3203c"), maxw=560); text(c, 58, 400, "Your daily paper is here", 30, C("5a1020"), RG); A.append(c)
    # adlab x2
    c = new("ff1010","a80000"); o = Image.new("RGBA", c.size, (0,0,0,0)); [ImageDraw.Draw(o).polygon([(560+i*120, H),(700+i*120, 0),(740+i*120, 0),(600+i*120, H)], fill=(255,255,255,34)) for i in range(5)]; c.alpha_composite(o); put(c, LG("adlab"), 60, 60, w=420); text(c, 62, 240, "Your brand\ncould be here", 72, "white", maxw=700); text(c, 64, 412, "Advertising and marketing", 30, (255,220,220), RG); A.append(c)
    c = new("16161a","2a0406"); glow(c, 512, 230, 300, (255,20,20), 120); put(c, LG("adlab"), 512, 210, w=640, anchor="c", shadow=16); text(c, 512, 370, "Ideas that stop traffic", 50, "white", anchor="ma"); A.append(c)
    # xivix x2
    c = new("02030f","1a0a3c"); net(c, C("a04bff"), 9, 44); put(c, LG("xivix"), 60, 80, w=460); text(c, 62, 250, "Building\ntomorrow", 76, "white", maxw=520); text(c, 64, 430, "AI, robotics and research", 30, C("f0b26a"), RG); A.append(c)
    c = new("0a0420","5a12a8"); [ImageDraw.Draw(c).ellipse([700-r, 256-r, 700+r, 256+r], outline=(240,178,106,int(200-r*.5)), width=3) for r in range(30, 300, 34)]; put(c, LG("xivix"), 700, 256, w=360, anchor="c", shadow=16); text(c, 56, 140, "Curious\nminds\nwelcome", 74, "white", maxw=360); A.append(c)
    # codexus x3
    c = new("02031a","00006e"); net(c, C("00e5ff"), 12, 40); put(c, LG("codexus"), 56, 66, w=560); text(c, 58, 260, "IT solutions that\nmove Sri Lanka", 60, "white", maxw=700); text(c, 60, 410, "Software, cloud and design", 30, C("00f0ff"), RG); A.append(c)
    # ct estates
    c = new("0a0a3c","1a1aff",.5); d = ImageDraw.Draw(c); r_ = random.Random(12)
    for k in range(3):
        for q in range(16): w_ = r_.randint(40, 74); h_ = r_.randint(60, 200)*(3-k)//2; x_ = 330+q*48; d.rectangle([x_, H-h_, x_+w_, H], fill=tuple(int(v*(.34+.22*k)) for v in C("4a5cff"))); [d.rectangle([x_+8+a_*14, H-h_+10+b_*18, x_+15+a_*14, H-h_+19+b_*18], fill=(255,214,120,190)) for a_ in range((w_-12)//14) for b_ in range(max(0, h_//18-1)) if r_.random() < .45]
    shade(c, (0,0,640,H), C("05052a"), 240, 0); put(c, LG("estates"), 830, 220, h=350, anchor="c", shadow=18); text(c, 54, 110, "Find the home\nthat fits you", 72, "white", maxw=560); text(c, 56, 290, "Homes, apartments and villas in Colombo", 30, (255,214,120), RG, maxw=560); text(c, 56, 420, "Property management by CT Estates", 26, (220,226,255), RG); A.append(c)
    print("wide ads", len(A)); S = Image.new("RGB", (4096, 4096)); [S.paste(a.convert("RGB"), ((i % 4)*W, (i//4)*H)) for i, a in enumerate((A*2)[:32])]; S.save(f"{O}/ads_wide.jpg", quality=90)
    # tall posters
    T = []; w, h = 512, 768; tn = lambda a, b, g=1.3: grad(w, h, C(a), C(b), g)
    for n, fy, t in (("1 1",.3,"Cafe days"),("1 2",.3,"Number 23"),("1 3",.3,"Night bloom"),("1 4",.4,"Warm tones"),("1 5",.4,"Soft pink"),("1 6",.3,"Script red"),("2 1",.4,"Sea air polo"),("3 1",.3,"Active"),("3 2",.3,"Ready to train"),("4 1",.3,"After dark"),("5 1",.2,"Pinstripe")): c = cover(V(n), w, h, fy); shade(c, (0, 470, w, h), (0,0,0), 0, 225, True); put(c, LG("vagrona"), w//2, 650, w=300, anchor="c"); text(c, w//2, 690, t, 34, "white", RG, "ma"); T.append(c)
    c = cover(V("6"), w, h, 0).convert("RGBA"); im = V("6").convert("RGB"); k = im.crop((0, 0, im.width, int(im.height*.84))); q = cover(k, w, h, .5).filter(ImageFilter.GaussianBlur(14)); k = k.resize((w, int(w*k.height/k.width)), Image.LANCZOS).convert("RGBA"); q.alpha_composite(k, (0, (h-k.height)//2)); shade(q, (0, (h-k.height)//2+k.height-2, w, h), (12,12,12), 255, 255, True); T.append(q)
    for i, a, b, t in ((7,"ffb300","ffe08a","Mango"),(9,"ff5a6a","ffd0c0","Watermelon"),(11,"9a4be0","e3c4ff","Grapes"),(12,"7fae3a","eef5c8","Avocado"),(1,"7a3b1c","d99a6c","Cinnamon")): c = tn(a, b); glow(c, 256, 380, 210, (255,255,255), 120); put(c, can(i), 256, 400, h=520, w=400, anchor="c", shadow=18); put(c, LG("flaventia"), 256, 72, w=300, anchor="c"); text(c, 256, 690, t, 46, (30,20,10), XB, "ma"); T.append(c)
    for n, a, t in (("comet","5a0d12","Apex V8"),("royale","1a1a22","Sovereign"),("monsoon","3a0a0a","SX 600 R")): c = tn("050508", a); glow(c, 256, 420, 200, (255,255,255), 40); put(c, car(n), 256, 430, w=480, h=380, anchor="c", shadow=20); put(c, LG("savion"), 256, 110, w=380, anchor="c"); text(c, 256, 610, t, 50, "white", XB, "ma"); text(c, 256, 680, "See it at CT Motors", 26, (200,205,215), RG, "ma"); T.append(c)
    c = tn("000000","20222b"); glow(c, 256, 400, 200, C("7a4bff"), 150); put(c, phone(230, 470, scenic(0)), 256, 400, anchor="c", shadow=20); put(c, LG("ewowe"), 256, 90, w=320, anchor="c"); text(c, 256, 680, "See more. Do more.", 34, "white", RG, "ma"); T.append(c)
    c = tn("02030f","3a1080"); net(c, C("a04bff"), 3, 30); put(c, LG("xivix"), 256, 300, w=400, anchor="c"); text(c, 256, 480, "Building\ntomorrow", 58, "white", XB, "ma"); T.append(c)
    c = tn("ff1515","9a0000"); put(c, LG("adlab"), 256, 260, w=400, anchor="c"); text(c, 256, 430, "Your brand\ncould be here", 52, "white", XB, "ma"); T.append(c)
    c = tn("02031a","000070"); net(c, C("00e5ff"), 6, 26); put(c, LG("codexus"), 256, 300, w=430, anchor="c"); text(c, 256, 470, "IT solutions that\nmove Sri Lanka", 40, "white", SB, "ma"); T.append(c)
    print("tall", len(T)); S = Image.new("RGB", (3072, 3072)); [S.paste(a.convert("RGB"), ((i % 6)*w, (i//6)*h)) for i, a in enumerate((T*2)[:24])]; S.save(f"{O}/ads_tall.jpg", quality=90)
    # street signs: only family businesses, English with a Sinhala line
    Q = [("electronics","1a1aff","f2f200","CT Electronics","ඉලෙක්ට්‍රොනික සේවා"),("flaventia","002a38","e6ff00","Flaventia","පලතුරු බීම සහ කුළුබඩු"),("publications","0f9bff","ffff30","CT Publications","පොත් සහ පුවත්පත්"),("vagrona","070707","ffffff","VAGRONA","ඇඳුම්"),("ewowe","050505","ffffff","EWOWE","ජංගම දුරකථන සහ රූපවාහිනී"),("agro","1a6a10","f3e20a","CT Agro","පැළ සහ ගෙවතු"),("motors","1b1145","ffffff","CT Motors","වාහන"),("codexus","02031a","00f0ff","Codexus Technologies","තොරතුරු තාක්ෂණය"),("adlab","e00000","ffffff","AdLab","වෙළඳ දැන්වීම්"),("xivix","02030f","f0b26a","XIVIX","පර්යේෂණ සහ සංවර්ධන"),("estates","0000e6","ffffff","CT Estates","දේපළ කළමනාකරණය")]
    order = [1,2,0,3,4,5,1,3,2,7,4,8,1,5,0,3,9,1,2,4,3,10,5,0,1,6,2,3,8,4,1,5]; S = Image.new("RGB", (2048, 4096)); fr = Image.new("RGB", (4096, 2048))
    for i, k in enumerate(order):
        n, bg, fg, t, si = Q[k]; c = grad(1024, 256, C(bg), tuple(int(v*.72) for v in C(bg)), 1.57); g = LG(n); ImageDraw.Draw(c).rectangle([8,8,1015,247], outline=(*C(fg), 255), width=5)
        if n in ("motors","agro","publications","estates"): put(c, g, 128, 128, h=212, w=200, anchor="c"); text(c, 610, 58, t, 96, C(fg), XB, "ma", 720); text(c, 610, 172, si, 42, C(fg), SI, "ma", 720)
        else: put(c, g, 512, 100, w=860, h=126, anchor="c"); text(c, 512, 178, si, 42, C(fg), SI, "ma", 900)
        S.paste(c.convert("RGB"), ((i % 2)*1024, (i//2)*256))
    S = S.resize((1024, 2048), Image.LANCZOS); S.save(f"{G}/textures/signs.png")
    # shop windows seen through open fronts, one for each sign slot: 4 columns by 8 rows of 512 x 256
    win = {}; r = random.Random(5); cans = {i: can(i) for i in range(1, 13)}
    def room(a, b): c = grad(512, 256, C(a), C(b), 1.57); d = ImageDraw.Draw(c); d.polygon([(0,256),(512,256),(440,206),(72,206)], fill=(*[int(v*.5) for v in C(b)], 255)); [d.rectangle([90+i*120, 8, 170+i*120, 14], fill=(255,246,220)) for i in range(3)]; return c
    c = room("f4f0e0","d8cfb4"); [ImageDraw.Draw(c).rectangle([14, y, 498, y+6], fill=(120,86,50)) for y in (92, 172, 246)]; [put(c, cans[ids[j % len(ids)]], 34+j*(484//n), y, h=66, w=60, anchor="c") for y, ids, n in ((58,(7,8,9,10,11,12),14),(138,(1,2,3,4,5,6),10),(212,(12,11,10,9,8,7),14)) for j in range(n)]; win["flaventia"] = c
    c = room("2b2320","191412"); [ImageDraw.Draw(c).rectangle([12+j*12+r.randint(0,2), y-r.randint(44,60), 12+j*12+9, y], fill=tuple(r.choice([C("e8415f"),C("0f9bff"),C("ffd92e"),C("0f7a5a"),C("f4efe2"),C("6a3fa0"),C("e2711d")]))) for y in (74,152,230) for j in range(40)]; [ImageDraw.Draw(c).rectangle([8, y, 504, y+6], fill=(150,104,60)) for y in (74,152,230)]; win["publications"] = c
    c = room("eef1f6","b9c0cc"); put(c, tv(190,110,scenic(0)), 130, 80, anchor="c"); put(c, tv(190,110,scenic(1)), 380, 80, anchor="c"); [put(c, phone(30,62,scenic(j % 2)), 60+j*56, 190, anchor="c") for j in range(8)]; ImageDraw.Draw(c).rectangle([30,224,482,236], fill=(240,240,244)); win["ewowe"] = c
    c = room("d8dcff","8f96e0"); put(c, tv(150,90,scenic(1)), 100, 80, anchor="c"); [ImageDraw.Draw(c).rounded_rectangle([200+j*76, 40, 262+j*76, 116], 8, fill=C(q), outline=(30,30,60), width=2) for j, q in enumerate(("2c2cff","f2f200","ffffff","22252e"))]; [put(c, phone(34,70,scenic(j % 2)), 60+j*66, 190, anchor="c") for j in range(7)]; win["electronics"] = c
    c = room("1a1a1c","0c0c0d"); [c.paste(cover(V(n), 92, 176, .3), (18+j*98, 34)) for j, n in enumerate(("1 2","4 1","5 1","1 6","2 1"))]; put(c, LG("vagrona"), 256, 18, w=150, anchor="c"); win["vagrona"] = c
    c = room("e6f2d4","a9cf86"); leafy(c, 3, (52,130,46), 60, .3); [ImageDraw.Draw(c).polygon([(20+j*70,214),(70+j*70,214),(62+j*70,252),(28+j*70,252)], fill=C("b5623a")) for j in range(7)]; win["agro"] = c
    for n, a in (("motors","2a2060"),("codexus","02031a"),("estates","0a0a3c"),("adlab","7a0000"),("xivix","12062e")): c = room(a, "101018"); net(c, (255,255,255), 4, 14) if n in ("codexus","xivix") else None; put(c, LG(n), 256, 104, h=130, w=360, anchor="c"); ImageDraw.Draw(c).rounded_rectangle([150,196,362,250], 8, fill=(236,238,244)); win[n] = c
    S = Image.new("RGB", (2048, 2048)); [S.paste(win[Q[k][0]].convert("RGB"), ((i % 4)*512, (i//4)*256)) for i, k in enumerate(order)]; S.save(f"{O}/windows.jpg", quality=90)
    [c_.save(f"{O}/product_{i}.png") for i, c_ in ((i, cans[i].copy()) for i in cans) if not c_.thumbnail((256, 384))]
if what in ("all", "ads"): ads()
def wear():
    def crop(n, box, thr=110, soft=60, col=None, sat=None):
        im = V(n).convert("RGB"); s = im.size; a = np.asarray(im.crop([int(box[0]*s[0]), int(box[1]*s[1]), int(box[2]*s[0]), int(box[3]*s[1])])).astype(float); m = np.clip((a.min(-1)-thr)/soft, 0, 1); rgb = np.zeros_like(a)+(col or (255,255,255)); return trim(Image.fromarray(np.dstack([rgb, m*255]).astype(np.uint8)))
    P = {}; S = 512
    def cv(): return Image.new("RGBA", (S, S), (0,0,0,0))
    vg = LG("vagrona"); tint = lambda im, c: Image.merge("RGBA", (*[Image.new("L", im.size, v) for v in c], im.getchannel("A")))
    def jersey(col): c = cv(); put(c, tint(vg, col), 256, 90, w=330, anchor="c"); text(c, 256, 130, "23", 330, (*col,255), XB, "ma"); return c
    P["jersey_f"] = jersey((255,255,255)); P["jersey_pink_f"] = jersey(C("e79ab8"))
    def arch(im, k=.32):
        a = np.asarray(im.resize((420, int(420*im.height/im.width*1.6)))); h, w = a.shape[:2]; H2 = h+int(k*h)+6; o = np.zeros((H2, w, 4), np.uint8)
        for x in range(w): y = int(k*h*((x-w/2)/(w/2))**2); o[y:y+h, x] = a[:, x]
        return Image.fromarray(o)
    c = cv(); put(c, tint(arch(vg), C("e87a9c")), 256, 200, w=400, anchor="c"); P["college_f"] = c; c = cv(); put(c, tint(arch(vg), (255,240,246)), 256, 200, w=400, anchor="c"); P["college_white_f"] = c
    s_ = crop("1 6", (.225,.485,.46,.575), 150, 50); c = cv(); put(c, s_, 256, 200, w=420, anchor="c"); P["script_f"] = c
    g = crop("4 1", (.25,.40,.715,.578), 78, 70, (214,216,214)); c = cv(); put(c, g, 256, 200, w=450, anchor="c"); P["gothic_f"] = c
    im = V("1 3").convert("RGB"); w, h = im.size; src = np.float32([(.435,.452),(.652,.458),(.640,.716),(.432,.700)])*np.float32([w, h]); M = cv2.getPerspectiveTransform(src, np.float32([(0,0),(430,0),(430,512),(0,512)])); a = cv2.warpPerspective(np.asarray(im), M, (430, 512), flags=cv2.INTER_AREA); m = np.clip((a.max(-1).astype(float)-26)/40, 0, 1); c = cv(); q = Image.fromarray(np.dstack([a, m*255]).astype(np.uint8)); put(c, q, 256, 256, h=505, anchor="c"); P["bloom_b"] = c
    c = cv(); put(c, tint(vg, C("ff5a1e")), 256, 110, w=440, anchor="c"); P["train_b"] = c; c = cv(); put(c, tint(vg, (235,238,245)), 330, 120, w=86, anchor="c"); P["chest_f"] = c
    for n, im in P.items(): im.save(f"{O}/wear_{n}.png")
    Sx = Image.new("RGB", (512*5, 1024), (60,60,66)); [Sx.paste(im, ((i % 5)*512, (i//5)*512), im) for i, im in enumerate(P.values())]; Sx.save("/tmp/wear.png")
if what in ("all", "wear"): wear()
