"""Generates all surface textures, leaves and the app icons."""
import os, sys, math, numpy as np, cv2
R = os.path.join(os.path.dirname(__file__), "..", "game", "assets"); T = os.path.join(R, "textures"); os.makedirs(T, exist_ok=True)
rng = np.random.default_rng(1505)
def noise(n, scales, seed=0):
    r = np.random.default_rng(seed); out = np.zeros((n, n), np.float32); tot = 0
    for s, w in scales:
        g = r.random((s, s), np.float32); g = np.pad(g, ((2, 2), (2, 2)), "wrap"); k = n // s; b = cv2.resize(g, ((s+4)*k, (s+4)*k), interpolation=cv2.INTER_CUBIC)[2*k:2*k+n, 2*k:2*k+n]; out += b*w; tot += w
    return out / tot
def normal(h, s):
    dx = (np.roll(h, -1, 1) - np.roll(h, 1, 1))*s; dy = (np.roll(h, -1, 0) - np.roll(h, 1, 0))*s; n = np.stack([-dx, dy, np.ones_like(h)], -1); n /= np.linalg.norm(n, axis=-1, keepdims=True); return (n*.5+.5)
def save(name, rgb, q=None): 
    a = (np.clip(rgb, 0, 1)*255).astype(np.uint8); a = a[..., ::-1] if a.shape[-1] == 3 else a[..., [2,1,0,3]]; cv2.imwrite(os.path.join(T, name), a)
def tint(v, lo, hi): return np.array(lo)[None,None]*(1-v[...,None]) + np.array(hi)[None,None]*v[...,None]
N = 1024
g = noise(N, [(512,1),(256,.8),(128,.3)], 1); l = noise(N, [(8,1),(16,.6),(32,.4)], 2); chips = np.clip((noise(N, [(512,1),(256,1.2)], 91)-.60)*9, 0, 1)
a = np.clip((g-.5)*1.5+.5, 0, 1); save("asphalt.png", tint(np.clip(a*.55+l*.35+chips*.35-.04, 0, 1), (.13,.13,.135), (.38,.375,.365))); save("asphalt_n.png", normal(g*.8+chips*.5, 2.4))
# paving slabs
y, x = np.mgrid[0:N, 0:N]; s = 128; row = y//s; j = np.minimum((x+(row%2)*64) % s, y % s); j = np.minimum(j, np.minimum(s-1-(x+(row%2)*64) % s, s-1-y % s)); m = np.clip(j/4., 0, 1)
idc = noise(8, [(8,1)], 5); pid = np.random.default_rng(3).random((8,9))[row, ((x+(row%2)*64)//s) % 8]
save("paving.png", tint(np.clip(.25+.35*pid+.4*noise(N,[(256,1),(64,.7),(16,.5)],6), 0, 1), (.42,.39,.36), (.68,.65,.60))*(.45+.55*m)[...,None]); save("paving_n.png", normal(m*.8+noise(N,[(256,1)],7)*.12, 1.6))
gr = noise(N, [(512,1),(256,.7)], 8); gl = noise(N, [(8,1),(16,.7),(64,.5)], 9); save("grass.png", tint(np.clip(gr*.75+gl*.5-.1,0,1), (.10,.17,.045), (.34,.44,.15))); save("grass_n.png", normal(gr, 3))
d = noise(N, [(256,1),(64,.6),(16,.8)], 10); gmask = np.clip((noise(N,[(16,1),(32,.7),(8,.8)],11)-.47)*7, 0, 1)[...,None]
save("ground.png", tint(d,(.36,.29,.21),(.58,.49,.38))*(1-gmask*.8)+tint(gr,(.13,.2,.06),(.32,.4,.16))*gmask*.8)
sd = noise(N,[(512,.8),(128,.5),(16,.6)],12); save("sand.png", tint(sd,(.66,.55,.40),(.90,.80,.63))); save("sand_n.png", normal(noise(N,[(128,1),(64,1)],13), 2.2))
pl = noise(N,[(256,.5),(64,.6),(8,1),(16,.8)],14); save("plaster.png", tint(pl,(.80,.80,.80),(1,1,1))); save("noise.png", np.repeat(noise(N,[(8,1),(16,.7),(32,.5),(64,.3)],15)[...,None],3,2))
# roof tiles (half round), 0.25 m repeat in 8 columns
tx = (x % 64)/64; ty = (y % 128)/128; h = np.sqrt(np.clip(1-(tx*2-1)**2, 0, 1))*.7+ty*.5; v = np.random.default_rng(4).random((8,16))[y//128, x//64]
save("tiles.png", tint(np.clip(.2+.5*v+.3*pl,0,1),(.42,.17,.10),(.72,.36,.22))*(.45+.55*np.clip(h,0,1))[...,None]); save("tiles_n.png", normal(h, 5))
wv = noise(512,[(16,1),(32,.8),(64,.5),(128,.25)],20); save("water_n.png", normal(wv, 7)); 
# foliage
def leafcard(name, n, draw):
    im = np.zeros((n*2, n*2, 4), np.float32); draw(im, n*2); im = cv2.resize(im, (n, n), interpolation=cv2.INTER_AREA); al = im[...,3:]; rgb = im[...,:3]/np.maximum(al, 1e-3)
    m = (al > .05).astype(np.float32); av = (rgb*m).sum((0,1))/m.sum(); rgb = rgb*m+av*(1-m); save(name, np.concatenate([rgb, al], -1))
def poly(im, pts, c): cv2.fillPoly(im, [np.int32(np.array(pts)*16)], (*c, 1.0), cv2.LINE_AA, 4)
def cluster(cols, k, fl=None):
    def f(im, n):
        r = np.random.default_rng(k)
        for tw in range(26):
            a = r.uniform(0, 6.28); L = n*r.uniform(.2,.44); c0 = np.array([n/2, n/2]); u = np.array([math.cos(a), math.sin(a)])
            cv2.line(im, tuple(np.int32(c0)), tuple(np.int32(c0+u*L)), (.22,.16,.09,1), 5, cv2.LINE_AA)
        for i in range(1500):
            q = n/2 + (r.normal(size=2)*n*.17); 
            if np.hypot(*(q-n/2)) > n*.47: continue
            a = r.uniform(0, 6.28); l, w = n*r.uniform(.022,.036), n*r.uniform(.009,.014); u = np.array([math.cos(a),math.sin(a)]); v = np.array([-u[1],u[0]]); c = np.array(cols[r.integers(len(cols))])*r.uniform(.6,1.15)*(.55+.45*i/1500)
            if fl and i > 1000 and r.random() < .62: c = np.array(fl)*r.uniform(.8,1.1); l *= .8; w *= 1.6
            poly(im, [q-u*l, q-u*l*.3+v*w, q+u*l*.5+v*w*.8, q+u*l, q+u*l*.5-v*w*.8, q-u*l*.3-v*w], c)
    return f
leafcard("leaf_rain.png", 512, cluster([(.16,.30,.07),(.22,.38,.10),(.12,.24,.06),(.30,.42,.13)], 1)); leafcard("leaf_flower.png", 512, cluster([(.18,.33,.08),(.24,.40,.12)], 2, (.86,.22,.36)))
def frond(im, n):
    r = np.random.default_rng(5); cv2.line(im, (n//2, n), (n//2, int(n*.04)), (.45,.46,.2,1), 14, cv2.LINE_AA)
    for i in range(64):
        t = i/64; y0 = n*(.97-.92*t); L = n*.47*math.sin(math.pi*min(1,.25+.72*t))**.8+n*.02
        for s in (-1, 1): p = np.array([n/2, y0+r.uniform(-4,4)]); e = p+np.array([s*L*.93, -L*r.uniform(.32,.5)]); w = n*.0085; c = np.array((.24,.38,.10))*r.uniform(.7,1.25); mid = (p+e)/2+[0,-w*2]; poly(im, [p+[0,-w],mid+[0,-w],e,mid+[0,w],p+[0,w]], c)
leafcard("leaf_palm.png", 512, frond)
bk = noise(512,[(8,.6),(32,1),(128,.6)],30); bk = cv2.resize(cv2.resize(bk,(512,64)),(512,512))*.0+cv2.GaussianBlur(np.random.default_rng(6).random((512,512),np.float32),(0,0),sigmaX=2.5,sigmaY=22)*3-1; bk=np.clip(bk,0,1); save("bark.png", tint(bk,(.20,.15,.11),(.50,.42,.34)))
# icons from the supplied artwork
if len(sys.argv) > 2:
    ic = cv2.imread(sys.argv[1]); lg = cv2.imread(sys.argv[2], cv2.IMREAD_UNCHANGED); U = os.path.join(R, "ui"); os.makedirs(U, exist_ok=True)
    cv2.imwrite(os.path.join(U, "icon.png"), ic); cv2.imwrite(os.path.join(U, "codexus_logo.png"), lg); cv2.imwrite(os.path.join(U, "codexus_mark.png"), lg[:, :530])
    cv2.imwrite(os.path.join(U, "icon_1024.png"), cv2.resize(ic, (1024,1024), interpolation=cv2.INTER_CUBIC)); cv2.imwrite(os.path.join(U, "icon_192.png"), cv2.resize(ic, (192,192), interpolation=cv2.INTER_AREA)); fg = np.zeros((432,432,4), np.uint8); fg[...,3] = 255; fg[:,:,:3] = cv2.resize(ic,(432,432)); cv2.imwrite(os.path.join(U, "icon_fg.png"), fg)
# wear shared by streets and walls. red cracks, green stains, blue drip streaks
def voro(n, k, seed):
    r = np.random.default_rng(seed); p = (np.stack(np.meshgrid(np.arange(k), np.arange(k)), -1)+r.random((k,k,2)))/k; Y, X = np.mgrid[0:n,0:n]/n; X = X+(noise(n,[(16,1),(32,.7),(128,.35)],seed+1)-.5)*.16; Y = Y+(noise(n,[(16,1),(32,.7),(128,.35)],seed+2)-.5)*.16
    from scipy.spatial import cKDTree
    q = np.concatenate([p.reshape(-1,2)+[a,b] for a in (-1,0,1) for b in (-1,0,1)]); d, _ = cKDTree(q).query(np.c_[X.ravel(),Y.ravel()], k=2); return (d[:,1]-d[:,0]).reshape(n,n)
ck = np.exp(-(voro(N,5,41)/.0022)**1.0)*np.clip((noise(N,[(8,1),(16,.7)],43)-.42)*6,0,1); ck = np.maximum(ck, np.exp(-(voro(N,14,44)/.0016)**1.0)*np.clip((noise(N,[(8,1),(16,.8)],45)-.60)*9,0,1))
st = np.clip((noise(N,[(8,1),(16,.8),(64,.5),(256,.25)],46)-.52)*4,0,1); rr = np.random.default_rng(47); dr = cv2.GaussianBlur(rr.random((N,N),np.float32),(0,0),sigmaX=2.2,sigmaY=90,borderType=cv2.BORDER_WRAP if False else cv2.BORDER_REFLECT); dr = (dr-dr.min())/(dr.max()-dr.min()); dr = np.clip((dr-.45)*2.6,0,1)*(.6+.4*noise(N,[(64,1),(256,.6)],48))
save("wear.png", np.stack([np.clip(ck,0,1), st, dr], -1)); save("plaster_n.png", normal(noise(N,[(512,.8),(256,1),(64,.7),(16,.8)],49), 2.6))
cn = noise(N,[(512,.7),(256,.8),(64,.5),(16,.8)],60); yy, xx = np.mgrid[0:N,0:N]; jn = np.minimum(np.minimum(xx%512, 511-xx%512), np.minimum(yy%512, 511-yy%512)); save("concrete.png", tint(np.clip(cn*1.2-.1,0,1), (.40,.39,.37), (.66,.65,.62))*(.45+.55*np.clip(jn/5.,0,1))[...,None])
