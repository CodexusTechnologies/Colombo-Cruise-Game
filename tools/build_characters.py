"""Builds the player characters from the CC0 MakeHuman base mesh.

usage: build_characters.py <path to makehuman/data>
Only CC0 assets are read (base mesh, targets, rig weights, eyes). Clothes, hair,
skin paint and all animation are original work for Colombo Cruise.
"""
import sys, os, json, math, struct, glob, numpy as np, cv2
from scipy.sparse import coo_matrix, diags
from scipy.spatial import cKDTree
D = sys.argv[1]; OUT = os.path.join(os.path.dirname(__file__), "..", "game", "assets", "models", "characters"); os.makedirs(OUT, exist_ok=True)
V0, VT, F, FT, GR = [], [], {}, {}, None
for l in open(f"{D}/3dobjs/base.obj"):
    if l.startswith("v "): V0.append([float(q) for q in l.split()[1:4]])
    elif l.startswith("vt "): VT.append([float(q) for q in l.split()[1:3]])
    elif l.startswith("g "): GR = l.split()[1]
    elif l.startswith("f "):
        p = [q.split("/") for q in l.split()[1:]]; p = p if len(p) == 4 else p + [p[-1]]
        F.setdefault(GR, []).append([int(q[0])-1 for q in p]); FT.setdefault(GR, []).append([int(q[1])-1 for q in p])
V0, VT = np.array(V0), np.array(VT); F = {k: np.array(v) for k, v in F.items()}; FT = {k: np.array(v) for k, v in FT.items()}
def target(v, name, w):
    p = f"{D}/targets/{name}.target"
    if not os.path.exists(p): print("missing", name); return
    for l in open(p):
        if l.strip() and l[0] != "#": q = l.split(); v[int(q[0])] += w*np.array([float(x) for x in q[1:4]])
RIG = json.load(open(f"{D}/rigs/default.mhskel")); WT = json.load(open(f"{D}/rigs/default_weights.mhw"))["weights"]
def under(b, top):
    while b: 
        if b == top: return True
        b = RIG["bones"][b]["parent"]
    return False
BONES = [("hips",None,"root"),("spine","hips","spine04"),("chest","spine","spine02"),("neck","chest","neck01"),("head","neck","head")]
for s in "LR": BONES += [(f"shoulder.{s}","chest",f"clavicle.{s}"),(f"upperarm.{s}",f"shoulder.{s}",f"upperarm01.{s}"),(f"forearm.{s}",f"upperarm.{s}",f"lowerarm01.{s}"),(f"hand.{s}",f"forearm.{s}",f"wrist.{s}"),(f"fingers.{s}",f"hand.{s}",f"finger3-1.{s}"),(f"tips.{s}",f"fingers.{s}",f"finger3-2.{s}"),(f"thumb.{s}",f"hand.{s}",f"finger1-2.{s}"),(f"thigh.{s}","hips",f"upperleg01.{s}"),(f"shin.{s}",f"thigh.{s}",f"lowerleg01.{s}"),(f"foot.{s}",f"shin.{s}",f"foot.{s}"),(f"toes.{s}",f"foot.{s}",f"toe2-1.{s}")]
BI = {b[0]: i for i, b in enumerate(BONES)}
def bmap(b):
    s = b[-1]
    if b.startswith("finger1"): return f"thumb.{s}" if b[7:9] in ("-2","-3") else f"hand.{s}"
    if b.startswith("finger"): return f"fingers.{s}" if b[7:9] == "-1" else f"tips.{s}"
    if b.startswith("toe"): return f"toes.{s}"
    while b:
        for n, _, src in BONES:
            if src == b: return n
        b = RIG["bones"][b]["parent"]
        if b == "root": return "hips"
    return "hips"
W = np.zeros((len(V0), len(BONES)))
for b, lst in WT.items():
    k = BI[bmap(b)]
    for i, w in lst: W[i, k] += w
W[W.sum(1) == 0, BI["hips"]] = 1; W /= W.sum(1, keepdims=True)
def lap(f, n):
    e = np.concatenate([f[:, [i, (i+1) % 4]] for i in range(4)]); e = e[e[:,0] != e[:,1]]; e = np.unique(np.sort(e, 1), axis=0); A = coo_matrix((np.ones(len(e)*2), (np.r_[e[:,0],e[:,1]], np.r_[e[:,1],e[:,0]])), (n, n)).tocsr(); d = np.maximum(np.asarray(A.sum(1)).ravel(), 1); return diags(1/d) @ A, d > 1
def normals(v, f):
    n = np.zeros_like(v); c = np.cross(v[f[:,2]]-v[f[:,0]], v[f[:,3]]-v[f[:,1]]); deg = f[:,2] == f[:,3]; c[deg] = np.cross(v[f[deg,1]]-v[f[deg,0]], v[f[deg,2]]-v[f[deg,0]])
    for i in range(4): np.add.at(n, f[:,i], c)
    return n/np.maximum(np.linalg.norm(n, axis=1, keepdims=True), 1e-12)

def build(sex):
    v = V0.copy(); 
    target(v, f"macrodetails/universal-{sex}-young-averagemuscle-averageweight", 1.0)
    for e, w in (("caucasian", .5), ("asian", .2), ("african", .3)): target(v, f"macrodetails/{e}-{sex}-young", w)
    for e, w in (("caucasian", .5), ("asian", .2), ("african", .3)):   # a relaxed, friendly face
        for t_, k_ in (("mouth-corner-puller", .42), ("eyebrows-left-inner-up", .30), ("eyebrows-right-inner-up", .30), ("eyebrows-left-up", .18), ("eyebrows-right-up", .18)): target(v, f"expression/units/{e}/{t_}", w*k_)
    for sd_ in "lr": target(v, f"eyes/{sd_}-eye-scale-incr", .42)
    body, TI, HA, SK = F["body"], F["helper-tights"], F["helper-hair"], F["helper-skirt"]
    J = lambda n: v[RIG["joints"][n]].mean(0)
    B = {n: J(f"{s}____head") for n, _, s in BONES}; ground = v[np.unique(body)][:,1].min()
    N = normals(v, body); TN = normals(v, TI)
    eye = v[np.unique(F["joint-l-eye"])].mean(0); mouth = np.array([0, 7.455, 1.56] if sex == "male" else [0, 6.19, 1.42]); hd = v[np.unique(F["joint-head"])].mean(0); print(sex, "height", v[np.unique(body)][:,1].max()-ground, "eye", eye, "mouth", mouth, "head", hd)
    top = v[np.unique(body)][:,1].max(); hc = np.array([0, eye[1]+.25, eye[2]-.85])
    meshes = []   # name, verts, norm, uv, uv2, faces(tri), weights
    def quads(f): t = np.concatenate([f[:, [0,1,2]], f[:, [0,2,3]]]); return t[(t[:,1] != t[:,2]) & (t[:,0] != t[:,2])]
    cols = {}
    def emit(name, p, n, f, w, uv=None, uv2=None, ftex=None, tex=None, col=None):
        if ftex is not None:   # split by uv
            key = f.ravel()*100000 + ftex.ravel(); u, inv = np.unique(key, return_inverse=True); vi, ti = u//100000, u % 100000; f = inv.reshape(-1, 4); p, n, w = p[vi], n[vi], w[vi]; uv = tex[ti]*[1,-1]+[0,1]; uv2 = uv2[vi] if uv2 is not None else None
        else: vi = np.unique(f); rm = np.full(len(p), -1); rm[vi] = np.arange(len(vi)); f = rm[f]; p, n, w = p[vi], n[vi], w[vi]; uv = uv[vi]
        if col is not None: cols[name] = col[vi]
        uv2 = uv2[vi] if uv2 is not None else None
        meshes.append((name, (p-[0,ground,0])*.1, n, uv, uv2, quads(f) if f.shape[1] == 4 else f, w))
    # body split by region so clothes can hide what they cover
    dom = lambda f: W[f].mean(1); Wb = dom(body); fc = v[body].mean(1); reg = np.full(len(body), "torso", object); k = Wb.argmax(1); nm = [b[0] for b in BONES]
    sh = B["shoulder.L"]; 
    for i in range(len(body)):
        b = nm[k[i]].split(".")[0]; c = fc[i]
        if b in ("head",) or (b == "neck"): reg[i] = "head"
        elif b in ("hand","fingers","tips","thumb"): reg[i] = "hand"
        elif b == "forearm": reg[i] = "forearm"
        elif b == "upperarm": reg[i] = "upperarm"
        elif b == "thigh": reg[i] = "thigh"
        elif b == "shin": reg[i] = "shin"
        elif b in ("foot","toes"): reg[i] = "foot"
        elif b in ("chest","shoulder") and c[1] > B["neck"][1]-.55 and abs(c[0]) < 1.05: reg[i] = "collar"
    for r in ("head","hand","forearm","upperarm","collar","torso","thigh","shin","foot"): m = reg == r; emit("skin_"+r, v, N, body[m], W, ftex=FT["body"][m], tex=VT)
    # skin paint: per texel position
    S = 1024; pos = np.zeros((S, S, 3), np.float32); nor = np.zeros((S, S, 3), np.float32); cov = np.zeros((S, S), np.uint8)
    for f, t in zip(np.concatenate([body[:,[0,1,2]], body[:,[0,2,3]]]), np.concatenate([FT["body"][:,[0,1,2]], FT["body"][:,[0,2,3]]])):
        uv = VT[t]*[S,-S]+[0,S]; x0, y0 = np.floor(uv.min(0)-1).astype(int); x1, y1 = np.ceil(uv.max(0)+1).astype(int); x0, y0 = max(x0,0), max(y0,0); x1, y1 = min(x1,S-1), min(y1,S-1)
        if x1 <= x0 or y1 <= y0: continue
        X, Y = np.meshgrid(np.arange(x0,x1+1)+.5, np.arange(y0,y1+1)+.5); a, b, c = uv; d = (b[0]-a[0])*(c[1]-a[1])-(b[1]-a[1])*(c[0]-a[0])
        if abs(d) < 1e-9: continue
        u = ((X-a[0])*(c[1]-a[1])-(Y-a[1])*(c[0]-a[0]))/d; w = ((b[0]-a[0])*(Y-a[1])-(b[1]-a[1])*(X-a[0]))/d; m = (u > -.12) & (w > -.12) & (u+w < 1.12); q = (1-u-w)[...,None]*v[f[0]]+u[...,None]*v[f[1]]+w[...,None]*v[f[2]]
        pos[y0:y1+1,x0:x1+1][m] = q[m]; cov[y0:y1+1,x0:x1+1][m] = 1; nor[y0:y1+1,x0:x1+1][m] = ((1-u-w)[...,None]*N[f[0]]+u[...,None]*N[f[1]]+w[...,None]*N[f[2]])[m]
    r = np.random.default_rng(7); g = cv2.GaussianBlur(r.random((S,S),np.float32),(0,0),1.2); g = (g-g.mean())/g.std(); g2 = cv2.GaussianBlur(r.random((S,S),np.float32),(0,0),9); g2 = (g2-g2.mean())/g2.std()
    P = pos; ax = np.abs(P[...,0]); col = np.ones((S,S,3),np.float32)*np.array([.86,.84,.83]); col *= (1+.022*g+.03*g2)[...,None]
    gs = lambda c, s: np.exp(-(((P-np.array(c))*[1,1,.6]/np.array(s))**2).sum(-1)); face = P[...,2] > hd[2]
    mir = np.stack([ax, P[...,1], P[...,2]], -1); gm = lambda c, s: np.exp(-(((mir-np.array(c))/np.array(s))**2).sum(-1))
    def mul(m, c): col[:] = col*(1-m[...,None])+col*np.array(c)*m[...,None]
    mul(gm([eye[0]+.12, eye[1]-.48, eye[2]+.1], [.32,.26,.6])*.2, (1.12,.86,.82)); mul(gs([0,mouth[1]+.42,mouth[2]+.25],[.2,.16,.4])*.12, (1.08,.88,.84)); mul(gm([eye[0],eye[1]-.02,eye[2]+.2],[.24,.14,.35])*.24, (.70,.60,.60))
    lip = np.clip(1.30-np.sqrt((ax/.265)**2+((P[...,1]-mouth[1]-.030*(ax/.27)**2)/(.066 if sex == "male" else .072))**2)*1.05, 0, 1)*face*(P[...,2] > mouth[2]-.4); lip = np.clip(lip*2.2, 0, 1); mul(lip*.70, (.82,.64,.62) if sex == "male" else (.93,.58,.58))
    seam = np.exp(-((P[...,1]-mouth[1]-.034*(ax/.27)**2)/.012)**2)*(ax < .26)*face; mul(seam*.7, (.35,.25,.25))
    # brows drawn as fine strokes
    bx = (ax-(eye[0]-.19))/.47; by = eye[1]+(.205 if sex == "male" else .225)+.022+.048*np.sin(np.clip(bx,0,1)*2.5)-.055*np.clip(bx,0,1)**2; th = (.052 if sex == "male" else .034)*(1-.55*np.clip(bx,0,1)); st = np.sin((ax*1.0+(P[...,1]-by)*-.9)*230+g*1.2)*.5+.5
    br = np.exp(-((P[...,1]-by)/th)**4)*(1/(1+np.exp(-(bx+.0)*34)))*(1/(1+np.exp((bx-.98)*26)))*face*(P[...,2] > eye[2]-.45); mul(np.clip(br*(.55+.5*st),0,1)*.95, (.12,.10,.10))
    ex_ = ax-eye[0]; ey_ = P[...,1]-eye[1]; fr_ = (P[...,2] > eye[2]-.3); lid = np.exp(-(ex_/.165)**6)*np.exp(-((ey_-.092+.9*ex_**2)/.018)**2)*fr_; mul(lid*(.60 if sex == "male" else .85), (.22,.17,.17)); low_ = np.exp(-(ex_/.15)**6)*np.exp(-((ey_+.090-.9*ex_**2)/.013)**2)*fr_; mul(low_*.35, (.45,.32,.30)); mul(gs([0,mouth[1]+.36,mouth[2]+.35],[.13,.035,.3])*.35, (.55,.42,.40))
    if sex == "male":   # stubble
        ch = np.clip(1.25-np.sqrt((ax/.72)**2+((P[...,1]-mouth[1]+.32)/.52)**2),0,1)*(P[...,1] < mouth[1]+.24)*(P[...,2] > hd[2]+.1); ch *= 1-np.clip(lip*1.5,0,1); mul(np.clip(ch*1.6,0,1)*(.30+.12*(g > .4)), (.42,.42,.46))
    for bone in ("fingers.L","fingers.R"): c = B[bone]; mul(np.exp(-(((P-c)/.35)**2).sum(-1))*.25, (1.05,.82,.78))
    kk = cv2.dilate(col*cov[...,None], np.ones((9,9))); m = cov[...,None] > 0; col = np.where(m, col, kk); cv2.imwrite(f"{OUT}/skin_{sex}.png", (np.clip(col[...,::-1],0,1)*255).astype(np.uint8))
    # eyes
    ev, et, ef, eft = [], [], [], []
    for l in open(f"{D}/eyes/high-poly/high-poly.obj"):
        q = l.split()
        if not q: continue
        if q[0] == "v": ev.append([float(x) for x in q[1:4]])
        elif q[0] == "vt": et.append([float(x) for x in q[1:3]])
        elif q[0] == "f": p = [x.split("/") for x in q[1:]]; p = p if len(p) == 4 else p+[p[-1]]; ef.append([int(x[0])-1 for x in p]); eft.append([int(x[1])-1 for x in p])
    fit, sc, on = [], {}, False
    for l in open(f"{D}/eyes/high-poly/high-poly.mhclo"):
        q = l.split()
        if len(q) == 4 and q[0] in ("x_scale","y_scale","z_scale"): i = "xyz".index(q[0][0]); sc[i] = abs(v[int(q[1])][i]-v[int(q[2])][i])/float(q[3])
        elif q and q[0] == "verts": on = True
        elif on and len(q) == 9: a = [int(x) for x in q[:3]]; b = [float(x) for x in q[3:]]; fit.append(v[a[0]]*b[0]+v[a[1]]*b[1]+v[a[2]]*b[2]+np.array(b[3:])*[sc[0],sc[1],sc[2]])
        elif on and len(q) == 1 and q[0].isdigit(): fit.append(v[int(q[0])])
        elif on and q and not q[0][0].isdigit(): on = False
    E = np.array(fit); ef = np.array(ef); we = np.zeros((len(E), len(BONES))); we[:, BI["head"]] = 1; emit("eyes", E, normals(E, ef), ef, we, ftex=np.array(eft), tex=np.array(et))
    # garments grown from the fitted suit
    tc = v[TI].mean(1); tW = W[TI].mean(1); tk = np.array([nm[i].split(".")[0] for i in tW.argmax(1)]); A = {q: B[q] for q in B}
    bt = cKDTree(v[np.unique(body)]); bidx = np.unique(body); L, inner = lap(TI, len(v))
    ua, fa, ha = B["upperarm.L"], B["forearm.L"], B["hand.L"]; armt = np.zeros(len(TI))
    for i, c in enumerate(tc):
        q = np.array([abs(c[0]), c[1], c[2]]); armt[i] = np.dot(q-ua, fa-ua)/np.dot(fa-ua, fa-ua) if tk[i] == "upperarm" else (1+np.dot(q-fa, ha-fa)/np.dot(ha-fa, ha-fa) if tk[i] in ("forearm","hand","fingers") else -1)
    hipy, kneey, anky, necky = B["thigh.L"][1], B["shin.L"][1], B["foot.L"][1], B["neck"][1]
    waist = B["spine"][1]+.05
    def garment(name, mask, off, smooth, minoff, extra=None, uvs=.45, hem=None):
        f = TI[mask]; p = v.copy(); L_, _ = lap(f, len(v)); vi = np.unique(f); n = normals(v, TI); cnt = np.zeros(len(v)); ed = {}
        for q in f:
            for a in range(4): e = tuple(sorted((q[a], q[(a+1) % 4]))); ed[e] = ed.get(e, 0)+1
        rim = np.zeros(len(v), bool); [rim.__setitem__(list(e), True) for e, c in ed.items() if c == 1 and e[0] != e[1]]
        p[vi] += n[vi]*(off if np.isscalar(off) else off(v[vi], vi)[:,None]); base = p.copy()
        for _ in range(smooth): q = L_ @ p; p[vi] = np.where(rim[vi][:,None], p[vi]*.75+q[vi]*.25, p[vi]*.45+q[vi]*.55)
        if hem is not None: r_ = vi[rim[vi] & (np.abs(v[vi][:,1]-hem) < .75) & (np.abs(v[vi][:,0]) < 2.3)]; p[r_,1] = hem
        if name.startswith("top_"):   # an even collar line
            dr_ = {"top_tshirt":0,"top_shirt":-.08,"top_polo":-.1,"top_tank":.18,"top_sweat":-.06,"top_hoodie":-.12}[name]; r_ = vi[rim[vi] & (v[vi][:,1] > necky-.75) & (np.abs(v[vi][:,0]) < 1.05)]; cz_ = B["neck"][2]; p[r_,1] = necky+.12-dr_-(.35 if sex == "female" else .22)*np.clip((p[r_,2]-cz_)/.8, 0, 1)*1.3; k_ = vi[(~rim[vi]) & (v[vi][:,1] > necky-1.0)]
            for _ in range(3): q = L_ @ p; p[k_] = p[k_]*.4+q[k_]*.6
        if extra: p[vi] = extra(p[vi], v[vi], vi)
        dd, j = bt.query(p[vi]); bn = N[bidx[j]]; dep = ((p[vi]-v[bidx[j]])*bn).sum(1); near = dd < 1.0; fix = np.where(near & (dep < minoff), minoff-dep, 0); p[vi] += bn*fix[:,None]
        n2 = normals(p, f); uv = np.stack([np.arctan2(p[:,0], p[:,2]+.3)*1.6*(np.abs(p[:,0]) < 2.6)+p[:,0]*(np.abs(p[:,0]) >= 2.6), p[:,1]], 1)*uvs
        # turned hem gives cloth thickness
        rv = vi[rim[vi]]; rm = np.full(len(v), -1); rm[rv] = np.arange(len(rv))+len(v); P2 = np.concatenate([p, p[rv]-n2[rv]*.09]); N2 = np.concatenate([n2, -n2[rv]]); W2 = np.concatenate([W, W[rv]]); U2 = np.concatenate([uv, uv[rv]]); hem = []
        for q in f:
            for a in range(4):
                e = (q[a], q[(a+1) % 4])
                if e[0] != e[1] and ed[tuple(sorted(e))] == 1: hem.append([e[1], e[0], rm[e[0]], rm[e[1]]])
        # marks used by the cloth shader: print position, trims and side stripes
        u2 = np.stack([p[:,0]+np.where(n2[:,2] < 0, 50, 0), necky-p[:,1]], 1); cl = np.zeros((len(v), 4)); rp = p[rv]; top_ = np.array([name.startswith("top_")]*len(rv)); low = p[rv][:,1] < (hipy+1.2 if name.startswith("top_") else -99); low &= np.abs(p[rv][:,0]) < 2.3
        for ch, m_ in ((0, ~low), (3, low)):
            if m_.any(): d_, _ = cKDTree(rp[m_]).query(p[vi]); cl[vi, ch] = np.clip(1-d_/.42, 0, 1)
        cl[:, 1:3] = 1   # angle from the outer line of the sleeve and leg, 0 on the line and 1 opposite
        if name.startswith("top_"):
            for sd_ in (1, -1):
                m_ = p[:,0]*sd_ > abs(ua[0])*.9; k_ = [sd_,1,1]; best = np.full(len(p), 1e9)
                for a_, b_ in ((ua, fa), (fa, ha)):
                    ax_ = (b_-a_)*k_; ln_ = np.linalg.norm(ax_); ax_ /= ln_; o_ = p-a_*k_; t_ = np.clip(o_@ax_, 0, ln_); pr = o_-t_[:,None]*ax_; d_ = np.linalg.norm(pr, axis=1); pr /= np.maximum(d_, 1e-6)[:,None]; up = np.array([0,1.,0])-ax_*ax_[1]; up /= np.linalg.norm(up); bi = np.cross(ax_, up); g_ = m_ & (d_ < best); best[g_] = d_[g_]; cl[g_, 1] = np.abs(np.arctan2(pr[g_]@bi, pr[g_]@up))/np.pi
        else:
            for sd_ in (1, -1): m_ = p[:,0]*sd_ > 0; cx_ = np.interp(p[:,1], [B["foot.L"][1], B["shin.L"][1], B["thigh.L"][1]], [abs(B[q][0]) for q in ("foot.L", "shin.L", "thigh.L")]); cz_ = np.interp(p[:,1], [B["foot.L"][1], B["shin.L"][1], B["thigh.L"][1]], [B[q][2] for q in ("foot.L", "shin.L", "thigh.L")]); cl[m_, 2] = (np.abs(np.arctan2(p[:,2]-cz_, p[:,0]*sd_-cx_))/np.pi)[m_]
        emit(name, P2, N2, np.concatenate([f, np.array(hem)]) if hem else f, W2, U2, uv2=np.concatenate([u2, u2[rv]]), col=np.concatenate([cl, cl[rv]]))
    isarm = np.isin(tk, ["upperarm","forearm","hand","fingers"]); trunk = np.isin(tk, ["hips","spine","chest","shoulder","neck"]); fem = sex == "female"
    coll = lambda drop: tc[:,1] < necky+.18-drop-(.35 if fem else .22)*np.clip((tc[:,2]-B["neck"][2])/.8, 0, 1)*(np.abs(tc[:,0]) < 1.0)
    loose = lambda lo, hi: (lambda q, vi: lo+.07*(np.abs(q[:,0]) > 2.0)+(hi-lo)*np.clip((B["chest"][1]-q[:,1])/(B["chest"][1]-hipy), 0, 1))
    legs = np.isin(tk, ["thigh","shin"]); lowtrunk = trunk & (tc[:,1] < B["spine"][1]+.35)
    garment("top_tshirt", (((trunk | (tk == "thigh")) & (tc[:,1] > hipy+.1) & coll(.0)) | (isarm & (armt < .72))), loose(.12,.24), 10, .08, hem=hipy+.0)
    garment("top_shirt", (((trunk | (tk == "thigh")) & (tc[:,1] > hipy-.1) & coll(-.08)) | (isarm & (armt < 1.86))), loose(.14,.29), 12, .09, hem=hipy-.25)
    garment("top_polo", (((trunk | (tk == "thigh")) & (tc[:,1] > hipy+.1) & coll(-.1)) | (isarm & (armt < .62))), loose(.13,.24), 8, .08, hem=hipy+.0)
    garment("top_tank", (((trunk | (tk == "thigh")) & (tc[:,1] > hipy+.1) & coll(.18)) | (isarm & (armt < .4))), loose(.08,.15), 8, .06, hem=hipy+.0)
    garment("top_sweat", (((trunk | (tk == "thigh")) & (tc[:,1] > hipy+.25) & coll(-.06)) | (isarm & (armt < 1.93))), loose(.19,.3), 13, .1, hem=hipy+.2)
    garment("top_hoodie", (((trunk | (tk == "thigh")) & (tc[:,1] > hipy+.15) & coll(-.12)) | (isarm & (armt < 1.93))), loose(.24,.38), 14, .1, hem=hipy+.05)
    ltr = lambda base, wide: (lambda q, vi: base+wide*np.clip((kneey+1.2-q[:,1])/(kneey+1.2-anky), 0, 1))
    waist = B["spine"][1]+.05
    garment("bot_trousers", ((legs & (tc[:,1] > anky-.02)) | (trunk & (tc[:,1] < waist))), ltr(.10,.26), 9, .055)
    garment("bot_jeans", ((legs & (tc[:,1] > anky+.02)) | (trunk & (tc[:,1] < waist))), ltr(.07,.1), 6, .045)
    garment("bot_shorts", ((legs & (tc[:,1] > kneey+.35)) | (trunk & (tc[:,1] < waist))), lambda q, vi: .11+.2*np.clip((hipy-q[:,1])/(hipy-kneey), 0, 1), 8, .06)
    # shoes: smooth last over the foot with a flat sole
    ft = np.isin(tk, ["foot","toes"]) | ((tk == "shin") & (tc[:,1] < anky+.12)); gy = ground
    def last(h):
        def g(p, o, vi):
            y = p[:,1]-gy; t = np.clip((B["foot.L"][2]+1.6-p[:,2])/1.6, 0, 1); q = p.copy(); q[:,1] = gy+np.where(y < .34, np.maximum(y*.35+.0, -.02), y+.02); s = np.sign(p[:,0]); cx = s*np.interp(p[:,2], [B["foot.L"][2]-.6, B["foot.L"][2], B["foot.L"][2]+1.7], [abs(B["foot.L"][0]), abs(B["foot.L"][0]), abs(B["toes.L"][0])]); wd = np.where(y < .5, 1.07, 1.02); q[:,0] = cx+(p[:,0]-cx)*wd; return q
        return g
    garment("shoe_sneaker", ft & (tc[:,1] < anky+.1), .11, 14, .05, last(0)); garment("shoe_formal", ft & (tc[:,1] < anky-.12), .08, 10, .04, last(0))
    # sandals: sole plates and straps
    # sarong and long skirt from the skirt form
    sv = np.unique(SK); sf = SK; n = normals(v, SK); p = v.copy(); p[sv] += n[sv]*.05; ph = np.arctan2(p[:,0], p[:,2]); kn = np.clip((hipy-p[:,1])/(hipy-anky), 0, 1); p[sv] += (n[sv]*(np.sin(ph[sv]*11)*.10*kn[sv])[:,None]); Ws = W.copy(); sd = 1/(1+np.exp(-p[:,0]*1.6)); 
    for i in sv:
        t = kn[i]; Ws[i] = 0; Ws[i, BI["hips"]] = 1-min(1,t*1.5); q = min(1, t*1.5); kk_ = np.clip((kneey+.4-p[i,1])/1.6, 0, 1)*.75
        for sdn, sw in (("L", sd[i]), ("R", 1-sd[i])): Ws[i, BI[f"thigh.{sdn}"]] += q*sw*(1-kk_); Ws[i, BI[f"shin.{sdn}"]] += q*sw*kk_
    m = v[SK].mean(1)[:,1] > anky+.35; emit("bot_sarong", p, normals(p, SK), SK[m], Ws, np.stack([ph*1.7, p[:,1]], 1)*.45); print("skirt y", v[sv][:,1].min()-ground, v[sv][:,1].max()-ground)
    # hair shells over the scalp
    hv = v-hc; th = np.abs(np.arctan2(hv[:,0], hv[:,2])); line = eye[1]+np.interp(th, np.radians([0,18,36,50,62,74,84,100,118,150,180]), [.66,.70,.60,.40,.34,.10,-.02,-.22,-.44,-.50,-.52] if sex == "male" else [.72,.72,.62,.44,.32,.12,-.02,-.16,-.30,-.42,-.46])
    ear = v[np.unique(body)]; isb = np.zeros(len(v), bool); isb[bidx] = True; earm = (np.abs(v[:,0]) > np.interp(v[:,1]-eye[1], [-1,0,.4,1.2], [.55,.745,.77,.8])) & (np.abs(hv[:,2]) < .55) & (v[:,1] < eye[1]+.28)
    s = np.clip((v[:,1]-line)/np.interp(th, np.radians([0,70,110,180]), [.16,.16,.42,.50]), 0, 1)*(~earm); s[v[:,1] < necky+.2] = 0; hf = body[(s[body].max(1) > 0) & (earm[body].sum(1) == 0) & (fc[:,1] > necky+.4)]
    lay = 14; Hv, Hn, Hu, H2, Hf, Hw = [], [], [], [], [], []; L_, _ = lap(hf, len(v)); hb = v.copy(); hvi = np.unique(hf); sn = N.copy(); 
    for _ in range(6): q = L_ @ sn; sn[hvi] = q[hvi]; 
    sn /= np.maximum(np.linalg.norm(sn, axis=1, keepdims=True), 1e-9); up = np.clip((v[:,1]-eye[1]+.05)/.95, 0, 1); up = up*up*(3-2*up); ln = (.035+.34*up*(1+.25*np.clip(hv[:,2]/1.0, -.4, 1))) if sex == "male" else (.05+.10*up); comb = np.array([0,-.10,-.30]) if sex == "female" else np.array([.16,-.05,.34])
    for i in range(lay):
        t = i/(lay-1); Hv.append(v+sn*(.012+ln*t)[:,None]*np.maximum(s,.15)[:,None]+comb*(t*t)*(ln*2)[:,None]); Hn.append(sn); Hu.append(np.stack([np.arctan2(hv[:,0], np.maximum(hv[:,1]+.55, .05)), hv[:,2]+hv[:,1]*.25], 1)); H2.append(np.stack([np.full(len(v), t), s], 1)); Hf.append(hf+i*len(v)); Hw.append(W)
    emit("hair_short", *map(np.concatenate, (Hv, Hn)), np.concatenate(Hf), np.concatenate(Hw), np.concatenate(Hu), np.concatenate(H2))
    if sex == "female":   # swept back into a ponytail made of tapered locks
        r = np.random.default_rng(11); Pv, Pf, Pu, P2_ = [], [], [], []; knot = np.array([0, eye[1]+.35, hd[2]-1.12]); tail = [knot, knot+[0,-.05,-.32], knot+[0,-.75,-.42], knot+[0,-1.7,-.30], knot+[0,-2.6,-.16], knot+[0,-3.1,-.10]]
        from scipy.interpolate import CubicSpline
        cs = CubicSpline(np.linspace(0, 1, 6), np.array(tail)); T = np.linspace(0, 1, 26)
        def lock(ang, rad, w, ph_):
            base = sum(len(q) for q in Pv); ring = 8; o = []
            for t in T:
                c = cs(t); d = cs(t, 1); d /= np.linalg.norm(d); u = np.cross(d, [1,0,0]); u /= np.linalg.norm(u); s_ = np.cross(d, u); R_ = rad*(.35+1.25*np.sin(min(1, t*1.5+.12)*math.pi*.62))*(1-t**4*.6); ce = c+(u*np.sin(ang+t*.8*ph_)+s_*np.cos(ang+t*.8*ph_))*R_; ww = w*(1-t**3*.93)*(.7+.5*min(1,t*5))
                for a in np.linspace(0, 2*math.pi, ring, endpoint=False): o.append(ce+(u*np.sin(a)+s_*np.cos(a))*ww)
            Pv.append(np.array(o)); f = [[base+i*ring+j, base+i*ring+(j+1) % ring, base+(i+1)*ring+(j+1) % ring, base+(i+1)*ring+j] for i in range(len(T)-1) for j in range(ring)]; Pf.append(np.array(f)); Pu.append(np.array([[ang+j*.09, t] for t in T for j in range(ring)])); P2_.append(np.array([[.35+.6*r.random(), 1]]*len(o)))
        lock(0, 0, .2, 0)
        for i in range(34): lock(r.uniform(0,6.28), r.uniform(.10,.27), r.uniform(.05,.095), r.uniform(-1,1))
        Pv, Pf, Pu, P2_ = map(np.concatenate, (Pv, Pf, Pu, P2_)); Wp = np.zeros((len(Pv), len(BONES))); tt = np.clip((necky+.6-Pv[:,1])/1.6, 0, 1)*.8; Wp[:, BI["head"]] = 1-tt; Wp[:, BI["chest"]] = tt
        emit("hair_long", Pv, normals(Pv, Pf), Pf, Wp, Pu, P2_); q = np.array([[math.sin(a)*(.17+.055*math.cos(b)), math.cos(a)*(.17+.055*math.cos(b)), .055*math.sin(b)] for a in np.linspace(0,6.283,17) for b in np.linspace(0,6.283,9)])+knot+[0,-.02,-.12]
        ff = np.array([[i*9+j, i*9+j+1, (i+1)*9+j+1, (i+1)*9+j] for i in range(16) for j in range(8)]); wq = np.zeros((len(q), len(BONES))); wq[:, BI["head"]] = 1; emit("hair_tie", q, normals(q, ff), ff, wq, q[:, :2])
    # write
    write(f"{OUT}/{sex}.glb", meshes, B, ground, cols); info = dict(eye=((eye-[0,ground,0])*.1).round(4).tolist(), top=round((top-ground)*.1, 4), head=((B["head"]-[0,ground,0])*.1).round(4).tolist(), ankle=((B["foot.L"]-[0,ground,0])*.1).round(4).tolist(), hc=((hc-[0,ground,0])*.1).round(4).tolist())
    return info
def write(path, meshes, B, ground, cols={}):
    g = dict(asset=dict(version="2.0"), scene=0, nodes=[], meshes=[], materials=[], accessors=[], bufferViews=[], skins=[]); buf = bytearray()
    def acc(a, typ, ct, tgt=None):
        while len(buf) % 4: buf.append(0)
        bv = dict(buffer=0, byteOffset=len(buf), byteLength=a.nbytes); 
        if tgt: bv["target"] = tgt
        g["bufferViews"].append(bv); buf.extend(a.tobytes()); d = dict(bufferView=len(g["bufferViews"])-1, componentType=ct, count=len(a), type=typ)
        if typ == "VEC3": d["min"] = a.min(0).tolist(); d["max"] = a.max(0).tolist()
        g["accessors"].append(d); return len(g["accessors"])-1
    pos = {n: (B[n]-[0,ground,0])*.1 for n, _, _ in BONES}
    for n, par, _ in BONES: g["nodes"].append(dict(name=n, translation=(pos[n]-(pos[par] if par else 0)).tolist(), children=[]))
    for i, (n, par, _) in enumerate(BONES):
        if par: g["nodes"][BI[par]]["children"].append(i)
    for q in g["nodes"]:
        if not q["children"]: del q["children"]
    ib = np.tile(np.eye(4, dtype=np.float32), (len(BONES), 1, 1))
    for i, (n, _, _) in enumerate(BONES): ib[i, 3, :3] = -pos[n]
    g["skins"].append(dict(joints=list(range(len(BONES))), skeleton=0, inverseBindMatrices=acc(ib, "MAT4", 5126))); roots = [0]; tot = 0
    for name, p, n, uv, uv2, f, w in meshes:
        ix = np.argsort(-w, 1)[:, :4]; ww = np.take_along_axis(w, ix, 1); ww /= ww.sum(1, keepdims=True); n = n/np.maximum(np.linalg.norm(n, axis=1, keepdims=True), 1e-9)
        at = dict(POSITION=acc(p.astype(np.float32), "VEC3", 5126, 34962), NORMAL=acc(n.astype(np.float32), "VEC3", 5126, 34962), TEXCOORD_0=acc(uv.astype(np.float32), "VEC2", 5126, 34962), JOINTS_0=acc(ix.astype(np.uint16), "VEC4", 5123, 34962), WEIGHTS_0=acc(ww.astype(np.float32), "VEC4", 5126, 34962))
        if name in cols: at["COLOR_0"] = acc(cols[name].astype(np.float32), "VEC4", 5126, 34962)
        if uv2 is not None: at["TEXCOORD_1"] = acc(uv2.astype(np.float32), "VEC2", 5126, 34962)
        g["materials"].append(dict(name=name)); g["meshes"].append(dict(name=name, primitives=[dict(attributes=at, indices=acc(f.astype(np.uint32).ravel(), "SCALAR", 5125, 34963), material=len(g["materials"])-1)])); roots.append(len(g["nodes"])); g["nodes"].append(dict(name=name, mesh=len(g["meshes"])-1, skin=0)); tot += len(f)
    g["scenes"] = [dict(nodes=roots)]
    while len(buf) % 4: buf.append(0)
    g["buffers"] = [dict(byteLength=len(buf))]; j = json.dumps(g, separators=(",", ":")).encode(); j += b" "*(-len(j) % 4)
    open(path, "wb").write(struct.pack("<III", 0x46546C67, 2, 28+len(j)+len(buf))+struct.pack("<II", len(j), 0x4E4F534A)+j+struct.pack("<II", len(buf), 0x004E4942)+buf); print(path, tot, "tris", len(buf)//1024, "KB")
json.dump({s: build(s) for s in ("male", "female")}, open(f"{OUT}/characters.json", "w"), indent=1)
import shutil; shutil.copy(f"{D}/eyes/materials/brown_eye.png", f"{OUT}/eye_brown.png")
