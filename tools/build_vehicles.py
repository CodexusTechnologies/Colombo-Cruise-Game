"""Original vehicle designs for Colombo Cruise. Front is -Z, right hand drive (+X)."""
import math, os, json, numpy as np
from meshlib import Mesh, write_glb
from scipy.interpolate import PchipInterpolator as Pc
from matplotlib.path import Path
OUT = os.path.join(os.path.dirname(__file__), "..", "game", "assets", "models", "vehicles"); os.makedirs(OUT, exist_ok=True)
pi, sin, cos = math.pi, math.sin, math.cos
def interp(pts): z, y = zip(*pts); return Pc(z, y)
def inside(poly, a, b): return Path(poly).contains_points(np.c_[np.ravel(a), np.ravel(b)])
def rnd(poly, k=2, r=.055):
    """fillet the corners by a real distance so panels stay crisp"""
    if k == 0: return np.array(poly, float)
    p = np.array(poly, float); n = len(p); out = []
    for i in range(n):
        a, b, c = p[i-1], p[i], p[(i+1) % n]; u, v = a-b, c-b; lu, lv = np.linalg.norm(u), np.linalg.norm(v)
        if lu < 1e-6 or lv < 1e-6: continue
        d = min(r, lu*.42, lv*.42); q0, q1 = b+u/lu*d, b+v/lv*d
        for t in np.linspace(0, 1, 5): out.append((1-t)**2*q0+2*t*(1-t)*b+t*t*q1)
    q = np.array(out); res = []
    for a, b in zip(q, np.roll(q, -1, 0)):   # keep long edges finely sampled so they follow the body
        m = max(1, int(np.linalg.norm(b-a)/.07)); res += [a+(b-a)*t for t in np.linspace(0, 1, m, endpoint=False)]
    return np.array(res)
def shrink(poly, d):
    from shapely.geometry import Polygon
    g = Polygon(poly).buffer(-d) if d > 0 else Polygon(poly).buffer(-d, join_style=1)
    if g.is_empty: return None
    if g.geom_type != "Polygon": g = max(g.geoms, key=lambda q: q.area)
    return np.array(g.exterior.coords)[:-1]

class Body:
    def __init__(s): s.t = np.zeros((0,3,3)); s.kind = []
    def grid(s, G, mat):
        """G [i][j] points"""
        a, b, c, d = G[:-1,:-1], G[:-1,1:], G[1:,1:], G[1:,:-1]
        T = np.concatenate([np.stack([a,b,c], 2).reshape(-1,3,3), np.stack([a,c,d], 2).reshape(-1,3,3)]); s.t = np.concatenate([s.t, T]); s.kind += [mat]*len(T)
    def cut(s, poly, axis, sign, only=None):
        ax = [i for i in range(3) if i != axis]; c = s.t.mean(1); n = np.cross(s.t[:,1]-s.t[:,0], s.t[:,2]-s.t[:,0])
        m = inside(poly, c[:,ax[0]], c[:,ax[1]]) & (n[:,axis]*sign > 0)
        if only: m &= np.array([k == only for k in s.kind])
        s.t = s.t[~m]; s.kind = [k for k, q in zip(s.kind, m) if not q]
    def ray(s, P, axis, sign, src=None):
        """P (n,2) in the other two axes. returns outermost coordinate"""
        T = s.t if src is None else src; ax = [i for i in range(3) if i != axis]
        A, B, C = T[:,0][:,ax], T[:,1][:,ax], T[:,2][:,ax]; out = np.full(len(P), np.nan)
        d = (B[:,0]-A[:,0])*(C[:,1]-A[:,1]) - (B[:,1]-A[:,1])*(C[:,0]-A[:,0]); ok = np.abs(d) > 1e-10; A, B, C, d, H = A[ok], B[ok], C[ok], d[ok], T[ok][:,:,axis]
        for i, p in enumerate(P):
            u = ((p[0]-A[:,0])*(C[:,1]-A[:,1]) - (p[1]-A[:,1])*(C[:,0]-A[:,0]))/d; v = ((B[:,0]-A[:,0])*(p[1]-A[:,1]) - (B[:,1]-A[:,1])*(p[0]-A[:,0]))/d
            m = (u >= -1e-6) & (v >= -1e-6) & (u+v <= 1+1e-6)
            if m.any(): h = H[m,0]*(1-u[m]-v[m]) + H[m,1]*u[m] + H[m,2]*v[m]; out[i] = h.max() if sign > 0 else h.min()
        return out

def decal(m, B, mat, poly, axis, sign, off=.004, src=None, n=9, mirror=True):
    """conform a flat polygon to the body surface as concentric rings"""
    p = np.array(poly, float); c = p.mean(0)
    if mat == "reverse": off = .019
    if mat in ("tail", "head", "drl", "lamp_glass", "indicator", "reverse"):   # follow curved panels closely, tail lamps sit in a dark housing
        if mat == "tail": decal(m, B, "grille", c+(p-c)*np.array([1.05, 1.32])+np.sign(p-c)*np.array([.012, .012]), axis, sign, .007, src, n, mirror); off = .015
        p = np.concatenate([p[i]+(p[(i+1) % len(p)]-p[i])*np.linspace(0, 1, 7)[:-1,None] for i in range(len(p))])
    rings = [c + (p-c)*k for k in np.linspace(1, 0, n)[:-1]]
    pts = np.concatenate(rings + [c[None]]); hc_ = B.ray(c[None], axis, sign, src)[0]; lim = .13 if mat in ("tail", "grille", "head", "drl", "lamp_glass") and axis == 2 and not np.isnan(hc_) else 9
    def ray(q): z = B.ray(q, axis, sign, src); return np.where(np.abs(z-(hc_ if lim < 9 else 0)) > lim, np.nan, z)
    h = ray(pts); bad = np.isnan(h)
    if bad.all(): return
    for _ in range(12):   # pull points that miss the body back towards the middle
        if not bad.any(): break
        pts[bad] = c+(pts[bad]-c)*.94; h[bad] = ray(pts[bad]); bad = np.isnan(h)
    if bad.any():
        g = np.where(~bad)[0]
        for i in np.where(bad)[0]: h[i] = h[g[np.argmin(((pts[g]-pts[i])**2).sum(1))]]
    ax = [i for i in range(3) if i != axis]; V = np.zeros((len(pts), 3)); V[:,ax] = pts; V[:,axis] = h + off*sign
    k = len(p); N = n - 1; F = []
    for r in range(N-1):
        for i in range(k): a, b = r*k+i, r*k+(i+1) % k; F += [(a,b,b+k),(a,b+k,a+k)]
    F += [((N-1)*k+i, (N-1)*k+(i+1) % k, N*k) for i in range(k)]
    put(m, mat, V, F, axis, sign, mirror)
def ring(m, B, mat, poly, d_in, d_out, axis, sign, off=.006, src=None, mirror=True):
    p = np.array(poly, float); c = p.mean(0)
    def offs(d):
        q = np.roll(p, 1, 0); r = np.roll(p, -1, 0); t = r - q; t /= np.linalg.norm(t, axis=1)[:,None] + 1e-9; n = np.c_[t[:,1], -t[:,0]]; ar = (p[:,0]*np.roll(p[:,1],-1) - np.roll(p[:,0],-1)*p[:,1]).sum(); return p + n*d*(1 if ar > 0 else -1)
    o, i = offs(d_out), offs(-d_in); pts = np.concatenate([o, i]); h = B.ray(pts, axis, sign, src); bad = np.isnan(h); g = np.where(~bad)[0]
    if not len(g): return
    for q in np.where(bad)[0]: h[q] = h[g[np.argmin(((pts[g]-pts[q])**2).sum(1))]]
    ax = [q for q in range(3) if q != axis]; V = np.zeros((len(pts), 3)); V[:,ax] = pts; V[:,axis] = h + off*sign; k = len(p); F = []
    for a in range(k): b = (a+1) % k; F += [(a,b,b+k),(a,b+k,a+k)]
    put(m, mat, V, F, axis, sign, mirror)
def put(m, mat, V, F, axis, sign, mirror):
    if mat == "indicator": put(m, "indicator_r", V, F, axis, sign, False); mirror and put(m, "indicator_l", V*[-1,1,1], np.array(F)[:, ::-1], axis, sign, False); return
    F = np.array(F); n = np.cross(V[F[:,1]]-V[F[:,0]], V[F[:,2]]-V[F[:,0]])[:,axis].sum()
    if n*sign < 0: F = F[:, ::-1]
    for f in F: m.tri(mat, *V[f])
    if mirror:
        W = V*[-1,1,1]
        for f in F: m.tri(mat, *W[f[::-1]])
def label(m, B, mat, cx, cy, w, h, sg, off=.016, src=None, nx=10, ny=3):
    """textured rectangle wrapped onto the front (sg -1) or rear (sg 1), uv 0 to 1"""
    X = np.linspace(cx-w/2, cx+w/2, nx+1); Y = np.linspace(cy-h/2, cy+h/2, ny+1); P = np.array([(x, y) for y in Y for x in X]); z = B.ray(P, 2, sg, src); g = z[~np.isnan(z)]
    if not len(g): return
    z = np.where(np.isnan(z), g.min() if sg > 0 else g.max(), z)+off*sg; V = np.c_[P, z]; k = nx+1
    for j in range(ny):
        for i in range(nx):
            a, b, c, d = j*k+i, j*k+i+1, (j+1)*k+i+1, (j+1)*k+i; u = lambda q: ((q % k)/nx if sg > 0 else 1-(q % k)/nx, 1-(q//k)/ny)
            if sg > 0: m.quad(mat, *(tuple(V[q]) for q in (a,b,c,d)), uv=[u(a),u(b),u(c),u(d)])
            else: m.quad(mat, *(tuple(V[q]) for q in (b,a,d,c)), uv=[u(b),u(a),u(d),u(c)])
def flat(m, mat, cx, cy, z, w, h, sg, lean=0):
    a, b = cx-w/2, cx+w/2; y0, y1 = cy-h/2, cy+h/2; z1 = z+lean
    if sg > 0: m.quad(mat, (a,y0,z),(b,y0,z),(b,y1,z1),(a,y1,z1), uv=[(0,1),(1,1),(1,0),(0,0)])
    else: m.quad(mat, (b,y0,z),(a,y0,z),(a,y1,z1),(b,y1,z1), uv=[(0,1),(1,1),(1,0),(0,0)])
def flank(m, mat, x, cy, cz, w, h):
    """readable from the side it faces"""
    y0, y1 = cy-h/2, cy+h/2; a, b = cz-w/2, cz+w/2
    if x > 0: m.quad(mat, (x,y0,b),(x,y0,a),(x,y1,a),(x,y1,b), uv=[(0,1),(1,1),(1,0),(0,0)])
    else: m.quad(mat, (x,y0,a),(x,y0,b),(x,y1,b),(x,y1,a), uv=[(0,1),(1,1),(1,0),(0,0)])
def strip(m, B, mat, line, w, axis, sign, off=.003, src=None, mirror=True):
    p = np.array(line, float); q = [p[0]]
    for a, b in zip(p, p[1:]): n = max(1, int(np.linalg.norm(b-a)/.05)); q += [a+(b-a)*t for t in np.linspace(0, 1, n+1)[1:]]
    q = np.array(q); t = np.gradient(q, axis=0); t /= np.linalg.norm(t, axis=1)[:,None]+1e-9; n = np.c_[-t[:,1], t[:,0]]*w/2; pts = np.concatenate([q+n, q-n]); h = B.ray(pts, axis, sign, src)
    k = len(q); ax = [i for i in range(3) if i != axis]; V = np.zeros((2*k,3)); V[:,ax] = pts; V[:,axis] = h+off*sign
    F = [f for i in range(k-1) for f in ((i,i+1,i+1+k),(i,i+1+k,i+k)) if not np.isnan(V[list(f)]).any()]
    if F: put(m, mat, V, F, axis, sign, mirror)

def wheel(r, w, style=0, bike=False):
    m = Mesh(); rr = r*(.66 if style != 3 else .58) if not bike else r*.74
    with m.push(0, 0, 0, 0, 0, 90):   # lathe axis becomes X
        h = w/2; m.lathe("tyre", [(rr,-h*.86),(r*.86,-h),(r*.95,-h*.93),(r*.99,-h*.7),(r,-h*.3),(r,h*.3),(r*.99,h*.7),(r*.95,h*.93),(r*.86,h),(rr,h*.86)], 40)
        for g in (-.35, 0, .35): m.lathe("dark", [(r+.001,h*g-.006),(r+.001,h*g+.006)], 40)
        for s in (1, -1):
            prof = [(rr*1.02, h*.86),(rr*.95,h*.9),(rr*.92,h*.55),(rr*.9,-h*.2)]
            m.lathe("rim", prof if s > 0 else [(a,-b) for a, b in prof][::-1] , 40) if s > 0 else m.lathe("rim", [(rr*.9,-h*.2),(rr*.92,-h*.55),(rr*.95,-h*.9),(rr*1.02,-h*.86)], 40)
        m.lathe("dark", [(rr*.9,-h*.1),(0,-h*.1)][::1], 32) if not bike else None
        m.lathe("dark", [(0,-h*.12),(rr*.9,-h*.12)], 32) if not bike else None
        for s in ((1,) if not bike else (1,-1)): m.cyl("disc", 0, h*.05 if s > 0 else -h*.2, 0, rr*(.72 if not bike else .5), h*.12, 28)
        n = {0:5, 1:10, 2:7, 3:8, 4:5}[style]
        for sd in (1, -1):
            for k in range(n):
                a = 360*k/n
                for dx in ((-9, 9) if style in (0, 4) else (0,)):
                    with m.push(0, 0, 0, a):
                        wd = {0:.055,1:.05,2:.075,3:.09,4:.12}[style]*r/.33*(.55 if bike else 1); y0 = h*(.62 if not bike else .1)*sd
                        ang = math.radians(dx); x0, x1 = sin(ang*.5)*rr*.12, sin(ang)*rr*.93; zz = rr*.93
                        q = [(x0-wd*.7,y0,.03*r),(x0+wd*.7,y0,.03*r),(x1+wd*.5,y0+h*.2*sd*(not bike),zz),(x1-wd*.5,y0+h*.2*sd*(not bike),zz)]
                        t = -h*.22*sd; lo = [(a_, b_+t, c_) for a_, b_, c_ in q]
                        if sd > 0: m.quad("rim", q[3], q[2], q[1], q[0]) ; m.quad("rim", q[0], q[1], q[2], q[3]); 
                        else: m.quad("rim", *q); m.quad("rim", *q[::-1])
                        m.quad("rim", q[0], q[3], lo[3], lo[0]); m.quad("rim", lo[0], lo[3], q[3], q[0]); m.quad("rim", q[1], q[2], lo[2], lo[1]); m.quad("rim", lo[1], lo[2], q[2], q[1])
            y = h*.55*sd
            if sd > 0: m.cyl("rim", 0, y, 0, rr*.2, h*.16, 20, rr*.15)
            else: 
                with m.push(0, y, 0, 0, 180): m.cyl("rim", 0, 0, 0, rr*.2, h*.16, 20, rr*.15)
    return m
def seat(m, x, y, z, w=.5, mat="seat", rec=14):
    m.lathe(mat, [(w*.5,y),(w*.56,y+.06),(w*.52,y+.15),(0,y+.17)], 20, lambda a, t: min(1.25, 1/max(abs(sin(a)),abs(cos(a)))), cx=x, cz=z)
    with m.push(x, y+.12, z+w*.45, 0, -rec+0): 
        m.push(0,0,0,0,2*rec*0+rec*2-0); m.stack.pop()
        m.box(mat, 0, 0, 0, w*.92, .58, .13); m.box(mat, 0, .6, 0, w*.48, .17, .1); [m.box("trim_dark", sx*w*.42, .02, -.05, w*.14, .5, .1) for sx in (-1,1)]
def swheel(r=.18):
    m = Mesh(); T = np.linspace(0, 2*pi, 29); S = np.linspace(0, 2*pi, 9)
    f = lambda a, b: ((r+.016*cos(b))*sin(a), (r+.016*cos(b))*cos(a), .016*sin(b))
    for a, b in zip(T, T[1:]):
        for c, d in zip(S, S[1:]): m.quad("trim_dark", f(a,c), f(b,c), f(b,d), f(a,d)); m.quad("trim_dark", f(a,d), f(b,d), f(b,c), f(a,c))
    m.box("trim_dark", 0, -.05, 0, .13, .1, .05, bottom=True); m.box("trim_dark", 0, -.012, 0, r*1.9, .024, .02, bottom=True); m.box("trim_dark", 0, -r*.95, 0, .024, r*.9, .02, bottom=True); flat(m, "badge", 0, 0, .027, .1, .02, 1); return m

def car(name, c):
    L, W, H = c["L"], c["W"], c["H"]; r, tw = c["r"], c.get("tw", .22); zf, zr = -L/2 + c["fo"], L/2 - c["ro"]; hw = W/2; sill = c["sill"]
    k_ = c.get("blunt", .62); c = dict(c, plan=[(z, 1-(1-w)*(k_ if abs(z) > .85 else .85)) for z, w in c["plan"]], n=c.get("n", 4.6)+.9)
    top = interp([(z*L/2, y) for z, y in c["top"]]); pl = interp([(z*L/2, w*hw) for z, w in c["plan"]]); lip = min(c["lip"], sill+.03); low = interp([(-L/2, lip+.03), (-L/2+.35, sill+.005), (zf+r+.2, sill), (zr-r-.2, sill), (L/2-.3, sill+.02), (L/2, lip+.07)])
    ar = r + c.get("agap", .055)
    def ylow(z):
        y = float(low(z))
        for wz in (zf, zr):
            d = abs(z-wz)
            if d < ar: y = max(y, r + math.sqrt(ar*ar-d*d))
        return y
    B = Body(); ends = 1-np.cos(np.linspace(0, pi/2, 14)); Zs = sorted(set(np.round(np.concatenate([-L/2+ends*.42, np.arange(-L/2+.42, L/2-.42, .045), L/2-ends*.42] + [wz + ar*np.cos(np.linspace(0, pi, 33)) for wz in (zf, zr)] + [[wz+s*ar*1.0005 for wz in (zf, zr) for s in (-1,1)]]), 5)))
    NP = 30; ph = np.linspace(0, 1, NP); n = c.get("n", 4.6); cr = c.get("crease", .035)*.62; fl = c.get("flare", .03)*.75
    def sect(z):
        yl, T, w = ylow(z), float(top(z)), float(pl(z)); T = max(T, yl+.02); base = float(low(z)); out = []
        for q in ph:
            f = q*pi/2; x = w*max(0, cos(f))**(2/n); y = yl + (T-yl)*max(0, sin(f))**(2/n)
            v = (y-base)/max(.05, T-base); x -= cr*max(0, .42-v)**1.5*2.2*(w/hw) ; x += (.013*max(0, 1-abs(v-.70)/.10)**1.5 - .006*math.exp(-((v-.56)/.07)**2) + .008*max(0, 1-abs(v-.13)/.06))*(w/hw)
            for wz in (zf, zr): d = math.hypot(z-wz, y-r); x += fl*math.exp(-((d-ar)/.105)**2)*(1 if y < T-.05 else 0)*(cos(f) > .2)
            y += c.get("crown", .03)*(1-(x/hw)**2)*(q > .5)*(abs(z) < L/2-.02)
            out.append((x, y, z))
        return out
    G = np.array([sect(z) for z in Zs]); G[:,-1,0] = 0
    B.grid(G, "paint"); B.grid(G[::-1]*[-1,1,1], "paint")
    for g_, fr_ in ((G[0], 1), (G[-1], 0)):   # close the nose and the tail
        X_ = np.stack([g_*[k_,1,1]+[0,0,(.0 if fr_ else 0)] for k_ in np.linspace(-1, 1, 15)]); B.grid(X_ if fr_ else X_[::-1], "grille" if fr_ else "trim")
    bodytris = B.t.copy()
    # cabin
    g0, g1 = c["cab"][0][0]*L/2, c["cab"][-1][0]*L/2; roof = interp([(z*L/2, y) for z, y in c["cab"]]); Zc = np.concatenate([g0+(1-np.cos(np.linspace(0,pi/2,12)))*.25, np.arange(g0+.25, g1-.2, .035), g1-(1-np.cos(np.linspace(pi/2,0,10)))*.2])
    tb, nn = c.get("tumble", .2), c.get("nc", 3.4); wc = c.get("wc", .93); q2 = np.linspace(0, 1, 40); C = []
    bz = lambda z: float(top(z))-.045
    for z in Zc:
        yb = bz(z); R = max(float(roof(z)), yb+.005); wb = float(pl(z))*wc*(1-.05*max(0, (z-g1+.9)/.9)**2); row = []
        for q in q2:
            f = q*pi/2; x = wb*max(0,cos(f))**(2/nn); y = yb+(R-yb)*max(0,sin(f))**(2/nn); x *= 1-tb*(y-yb)/max(.25, H-yb); row.append((x, y+.012*(1-(x/hw)**2)*(q > .6), z))
        C.append(row)
    C = np.array(C); C[:,-1,0] = 0; m1 = len(B.t); rf = c.get("roof", "paint"); B.grid(C, rf); B.grid(C[::-1]*[-1,1,1], rf); cab = B.t[m1:].copy()
    m = Mesh(); win = [rnd([(z*L/2, y) for y, z in [(b, a) for a, b in w]]) for w in c["windows"]]
    door, pdoor = Mesh(), Mesh(); pk = 1 if len(c["doors"]) > 2 and len(win) > 1 else 0
    # note: side polygons are (z,y); ray wants axes (1,2) = (y,z)
    yz = lambda p: np.array(p)[:, ::-1]
    for w in win:
        for sg in (1, -1): B.cut(yz(shrink(w, .034)), 0, sg, rf)
        for sg in (1, -1):   # the driver's window and the left passenger window belong to their doors
            k_ = next(i for i, q in enumerate(win) if q is w); dst = door if (sg > 0 and k_ == 0) else (pdoor if (sg < 0 and k_ == pk) else m)
            decal(dst, B, "glass_car", yz(w), 0, sg, -.002, cab, 8, False); ring(dst, B, "trim", yz(w), .052, .012, 0, sg, .013, cab, False)
    for key, sg in (("ws", -1), ("rw", 1)):
        if key not in c: continue
        (xb, yb), (xt, yt) = c[key]; yt -= .012; w = rnd([(xb, yb), (xt, yt-.045), (xt*.6, yt-.014), (0, yt), (-xt*.6, yt-.014), (-xt, yt-.045), (-xb, yb)]); B.cut(shrink(w, .040), 2, sg, rf); decal(m, B, "glass_car", w, 2, sg, -.002, cab, 8, False); ring(m, B, "trim", w, .066, .014, 2, sg, .024, cab, False)
    if "pano" in c:
        a, b, x = c["pano"]; decal(m, B, "glass_dark", rnd([(x,a*L/2),(x,b*L/2),(-x,b*L/2),(-x,a*L/2)]), 1, 1, .003, cab, 8, False)
    d = c["doors"]; side_ = bodytris[np.abs(np.cross(bodytris[:,1]-bodytris[:,0], bodytris[:,2]-bodytris[:,0])[:,0]) > 0]; hp_ = {}
    for a_, sg in ((0, 1), (pk, -1)):   # real openings behind the two doors that open
        dz0, dz1 = d[a_]*L/2, d[a_+1]*L/2; hp_[sg] = shrink([(sill+.23, dz0+.01), (float(top(dz0))-.05, dz0+.03), (float(top(dz1))-.05, dz1-.01), (sill+.23, dz1-.01)], .035); B.cut(hp_[sg], 0, sg, "paint")
    for t in side_:   # inside of the doors and side walls
        c_ = t.mean(0); nn_ = np.cross(t[1]-t[0], t[2]-t[0])
        if d[0]*L/2-.15 < c_[2] < g1-.1 and c_[1] > sill+.08 and abs(nn_[0]) > .6*np.linalg.norm(nn_) and not inside(hp_[1 if c_[0] > 0 else -1], c_[1:2], c_[2:3])[0]: m.tri("lining", *(t[::-1]*[.945,1,1]))
    for t, k in zip(B.t, B.kind): m.tri(k, *t)
    # lining so the cabin has an inside
    for t in cab[::1]:
        c_ = t.mean(0)
        nn_ = np.cross(t[1]-t[0], t[2]-t[0]); 
        if c_[1] > H-.13 and nn_[1] > .9*np.linalg.norm(nn_): m.tri("lining", *(t[::-1]*[.97,1,.97]-[0,.035,0]))
    # arches, underbody
    for wz in (zf, zr):
        T = np.linspace(-.15, pi+.15, 22)
        for a, b in zip(T, T[1:]):
            for sx in (1, -1):
                p = [(sx*(hw-.02), r+ar*sin(a), wz+ar*cos(a)), (sx*(hw-.02), r+ar*sin(b), wz+ar*cos(b)), (sx*(hw-.42), r+ar*sin(b), wz+ar*cos(b)), (sx*(hw-.42), r+ar*sin(a), wz+ar*cos(a))]; m.quad("under", *p); m.quad("under", *p[::-1])
        if c.get("clad"):
            for sx in (1,-1):
                T = np.linspace(0, pi, 25); xo = float(pl(wz))+fl+.012
                for a, b in zip(T, T[1:]): p = [(sx*xo,r+(ar-.01)*sin(a),wz+(ar-.01)*cos(a)),(sx*xo,r+(ar-.01)*sin(b),wz+(ar-.01)*cos(b)),(sx*xo,r+(ar+.06)*sin(b),wz+(ar+.06)*cos(b)),(sx*xo,r+(ar+.06)*sin(a),wz+(ar+.06)*cos(a))]; m.quad("trim", *(p if sx < 0 else p[::-1]))
        if not c.get("clad"):   # rolled lip round every wheel arch
            T = np.linspace(.02, pi-.02, 30); e = [np.array([(r+(ar+k)*sin(a), wz+(ar+k)*cos(a)) for a in T]) for k in (-.007, .036)]; hs = [B.ray(np.array([(r+(ar+k)*sin(a), wz+(ar+k)*cos(a)) for a in T]), 0, 1, bodytris) for k in (.014, .036)]
            for i in range(len(T)-1):
                q = [(hs[0][i], *e[0][i]), (hs[0][i+1], *e[0][i+1]), (hs[1][i+1], *e[1][i+1]), (hs[1][i], *e[1][i])]
                if np.isnan([v_[0] for v_ in q]).any(): continue
                q[0] = (q[0][0]+.013, *q[0][1:]); q[1] = (q[1][0]+.013, *q[1][1:]); q[2] = (q[2][0]+.003, *q[2][1:]); q[3] = (q[3][0]+.003, *q[3][1:]); inn = [(q[0][0]-.07, *q[0][1:]), (q[1][0]-.07, *q[1][1:])]
                for sx in (1, -1):
                    v4 = [(sx*a_, b_, c_) for a_, b_, c_ in q]; w4 = [(sx*a_, b_, c_) for a_, b_, c_ in (q[0], q[1], inn[1], inn[0])]
                    m.quad("paint", *(v4[::-1] if sx > 0 else v4)); m.quad("trim", *w4); m.quad("trim", *w4[::-1])
    m.box("under", 0, sill-.02, (zf+zr)/2, W*.86, .16, zr-zf-2*ar, bottom=True); m.box("under", 0, sill+.03, 0, W*.52, .2, L*.93, bottom=True); m.box("under", 0, sill+.12, (zf+zr)/2, W*.9, .3, .0+max(.1, zr-zf-2*ar-.02), bottom=True)
    for sx in (1,-1): m.box("trim" if c.get("clad") else "under", sx*(hw-(.075 if c.get("clad") else .15)), sill-(.03 if c.get("clad") else -.01), (zf+zr)/2, .11, .1, zr-zf-2*ar, bottom=True)
    lo_ = G[:,0]
    for a_, b_ in zip(lo_, lo_[1:]):
        arch_ = min(abs((a_[2]+b_[2])/2-w_) for w_ in (zf, zr)) < ar
        for sx in (1, -1):
            A_, B_ = V3(a_, sx), V3(b_, sx); A2, B2 = V3(a_*[.90,1,1]+[0,.0,0], sx), V3(b_*[.90,1,1]+[0,.0,0], sx); q_ = [A_, B_, B2, A2]; m.quad("trim", *q_); m.quad("trim", *q_[::-1])
            if not arch_:
                e_ = [V3(p_*[k1,1,1]+[0,-dy,0], sx) for p_, k1, dy in ((a_,.985,-.012),(b_,.985,-.012),(b_,.955,.050),(a_,.955,.050))]; m.quad("trim", *e_); m.quad("trim", *e_[::-1])
    for i_ in (0, -1):   # across the nose and the tail
        y_, z_, x_ = lo_[i_][1], lo_[i_][2], lo_[i_][0]; s_ = -1 if i_ == 0 else 1; e_ = [(-x_,y_+.012,z_-s_*.004),(x_,y_+.012,z_-s_*.004),(x_*.96,y_-.050,z_-s_*.035),(-x_*.96,y_-.050,z_-s_*.035)]; m.quad("trim", *e_); m.quad("trim", *e_[::-1])
    # lights and trim, drawn in front view (x,y)
    def F(mat, poly, sg, off=.006, mir=True, k=2): decal(m, B, mat, rnd(poly, k, .022), 2, sg, off, bodytris, 7, mir)
    for i_, (mat, p) in enumerate(c["front"]):
        if mat == "lamp_glass": F("grille", (lambda q_: [tuple(q_.mean(0)+(w_-q_.mean(0))*1.07) for w_ in q_])(np.array(p)), -1, .007)
        F(mat, p, -1, .010+.0035*i_)
    for i_, (mat, p) in enumerate(c["rear"]): F(mat, p, 1, .010+.0035*i_)
    # projector lenses inside the lamp housings
    for mat, p in c["front"]:
        if mat != "head": continue
        q_ = np.array(p); cx_, cy_ = q_.mean(0); wd_ = np.ptp(q_[:,0]); ht_ = np.ptp(q_[:,1]); rr_ = min(ht_*.42, wd_*.24); zz_ = B.ray(np.array([(cx_, cy_)]), 2, -1, bodytris)[0]
        if np.isnan(zz_): continue
        for dx_ in ((-.26, .26) if wd_ > ht_*1.5 else (0,)):
            z2_ = B.ray(np.array([(cx_+dx_*wd_, cy_)]), 2, -1, bodytris)[0]
            if np.isnan(z2_): continue
            for sx_ in (1, -1):
                with m.push(sx_*(cx_+dx_*wd_), cy_, z2_-.020, 0, -90): m.lathe("chrome", [(rr_*1.05,-.01),(rr_*1.05,.004),(rr_*.86,.006)], 22); m.dome("lamp_core", 0, .002, 0, rr_*.86, rr_*.35, 20, 5)
    for i_, (mat, p) in enumerate(c.get("frontc", [])): F(mat, p + [(-x, y) for x, y in p[::-1]], -1, .006 + .0035*i_, False)
    for i_, (mat, p) in enumerate(c.get("rearc", [])): F(mat, p + [(-x, y) for x, y in p[::-1]], 1, .006 + .0035*i_, False)
    for sg, y in ((-1, c["plate"][0]), (1, c["plate"][1])): F("trim", [(.275,y-.012),(.275,y+.132),(-.275,y+.132),(-.275,y-.012)], sg, .012, False, 0); label(m, B, "plate_f" if sg < 0 else "plate_r", 0, y+.06, .52, .118, sg, .02, bodytris)
    by = c.get("badge", (c["hl"]+.03, c["plate"][1]+.2)); label(m, B, "badge", 0, by[0], .34, .066, -1, .02, bodytris, 12, 3); label(m, B, "badge", 0, by[1], .40, .077, 1, .02, bodytris, 12, 3)
    # panel gaps
    d = c["doors"]
    for a in d: strip(m, B, "trim", [(sill+.1, a*L/2), (float(top(a*L/2))-.03, a*L/2+.02)], .009, 0, 1, .003, bodytris)
    strip(m, B, "trim", [(sill+.1, d[0]*L/2), (sill+.1, min(d[-1]*L/2, zr-ar-.03))], .009, 0, 1, .003, bodytris)
    hz = c["hood"]; strip(m, B, "trim", [(-hw*.78, hz[1]*L/2), (-hw*.7, hz[0]*L/2), (hw*.7, hz[0]*L/2), (hw*.78, hz[1]*L/2)], .008, 1, 1, .003, bodytris, False)
    for i in range(len(d)-1): zc = d[i+1]*L/2-.17; y = float(top(zc))-.13; [((door if i == 0 and sx > 0 else pdoor if i == pk and sx < 0 else m)).box(c.get("handle", "chrome"), sx*(float(pl(zc))+.014), y, zc, .028, .026, .17, bottom=True) for sx in (1,-1)]
    # mirrors
    mz = c["cab"][0][0]*L/2 + c.get("mz", .62); my = float(top(mz))+.03
    for sx in (1,-1):
        import bikes; c0_ = (sx*(hw+.095), my+.085, mz+.01); bikes.ell(m, "paint", c0_, .118, .070, .068, 22, 12); 
        with m.push(c0_[0]-sx*.004, c0_[1], c0_[2]+.040, 0, 90): m.lathe("trim", [(.098,-.012),(.098,.026)], 26, lambda a, t: 1/math.sqrt(sin(a)**2+(cos(a)/.60)**2)); m.lathe("chrome", [(.094,.024),(0,.026)], 26, lambda a, t: 1/math.sqrt(sin(a)**2+(cos(a)/.60)**2))
        loft(m, "trim", [(mz-.045,sx*(hw-.035),my+.030,.070,.006),(mz-.02,sx*(hw-.02),my+.036,.085,.020),(mz+.03,sx*(hw-.02),my+.036,.085,.020),(mz+.055,sx*(hw-.035),my+.030,.070,.006)], 14, 3)
    # interior
    y0 = c["seat"]; zs = c["sz"]; xs = hw*.41
    m.box("lining", 0, sill+.14, (g0+g1)/2, W*.8, .03, (g1-g0)*.85); dz = zs-.78; m.box("trim_dark", 0, float(top(dz))-.24, dz-.1, W*.82, .2, .36); m.box("screen", 0, float(top(dz))-.16, dz+.085, .3, .16, .01); m.box("trim_dark", 0, sill+.16, zs-.2, .2, .3, 1.0)
    for x in (xs, -xs): seat(m, x, y0, zs, .5, c.get("seatm", "seat"))
    if c.get("back", True): seat(m, 0, y0, zs+.86, .5, c.get("seatm", "seat")); [seat(m, x, y0, zs+.86, .5, c.get("seatm", "seat")) for x in (xs, -xs)]
    if "rails" in c:
        a, b, x = c["rails"]
        for sx in (1,-1): m.box("chrome", sx*x, H+.02, (a+b)*L/4, .03, .03, (b-a)*L/2, bottom=True); [m.box("trim", sx*x, H-.05, z*L/2, .03, .08, .06) for z in (a+.03, b-.03)]
    if "wing" in c:
        z, y, w = c["wing"]; m.box("trim", 0, y, z*L/2, w, .025, .2, bottom=True); [m.box("trim", sx*w*.36, y-.14, z*L/2, .025, .15, .12) for sx in (1,-1)]
    for x in c.get("pipes", []):
        for sx in (1,-1):
            with m.push(sx*x, sill+.1, L/2-.085, 0, 90): m.lathe("chrome", [(.045,0),(.045,.13),(.034,.13),(.03,0)], 16)
    # doors that open: the driver's on the right and one on the kerb side for passengers
    nodes = [("body", m, (0,0,0))]; info_d = {}
    for nm, dm, a_, sg in (("door", door, 0, 1), ("door_p", pdoor, pk, -1)):
        dz0, dz1 = d[a_]*L/2, d[a_+1]*L/2; pts = [(sill+.11, dz0+.01), (float(top(dz0))-.05, dz0+.03), (float(top(dz1))-.05, dz1-.01), (sill+.11, dz1-.01)]
        hole = Mesh(); ring(hole, B, "trim", np.array(rnd(pts, 1)), .075, .004, 0, sg, .006, bodytris, False); decal(dm, B, "paint", np.array(rnd(pts, 1)), 0, sg, .008, bodytris, 8, False)
        A = dm.arrays(); V, N, U, I = A["paint"]; A["lining"] = (V - np.array([.09*sg,0,0], np.float32), -N, U, I[::-1].copy()); hx = float(pl(dz0)); piv = np.array([(hx-.04)*sg, 0, dz0+.02], np.float32)
        nodes += [(nm, {k: (v[0]-piv, *v[1:]) for k, v in A.items()}, piv), (nm+"_hole", hole, (0,0,0))]; zc = dz1-.17; info_d[nm] = [round(sg*(float(pl(zc))+.03), 3), round(float(top(zc))-.12, 3), round(zc, 3)]
    sw = swheel(); swp = (xs, max(float(top(dz))-.09, y0+.16+.24), zs-.47); nodes.append(("steering", sw, swp)); m.box("trim_dark", xs, swp[1]-.05, swp[2]-.17, .09, .09, .3, bottom=True)
    ww = wheel(r, tw, c.get("rim", 0)); xw = hw-tw/2-.035+fl*.6
    A1 = ww.arrays()
    for nme, x, z in (("wheel_fl",-xw,zf),("wheel_fr",xw,zf),("wheel_rl",-xw,zr),("wheel_rr",xw,zr)): nodes.append((nme, A1, (x, r, z)))
    tris = write_glb(f"{OUT}/{name}.glb", nodes); META[name] = dict(kind="car", size=[round(W,2), H, L], wheel_r=r, base=round(zr-zf,2), seat=[round(xs,3), round(y0+.16,3), round(zs,3)], exit=[round(hw+.52,2), 0, round(d[1]*L/2-.32,2)], handle=info_d["door"], phandle=info_d["door_p"], wheel=[round(float(q_),3) for q_ in swp], pseat=[round(-xs,3), round(y0+.16,3), round(zs+(.86 if pk else 0),3)], pexit=[round(-hw-.52,2), 0, round(d[pk+1]*L/2-.32,2)], head=[round(hw*.7,2), round(c["hl"],2), round(-L/2-.02,2)], tail=[round(hw*.7,2), round(c["tl"],2), round(L/2+.02,2)]); print(name, tris)
META = {}
def V3(p, sx): return (p[0]*sx, p[1], p[2])

CARS = {
"mynah": dict(L=3.72,W=1.66,H=1.52,r=.29,tw=.18,fo=.72,ro=.56,sill=.2,lip=.24,top=[(-1,.36),(-.985,.62),(-.95,.76),(-.84,.87),(-.6,.96),(-.42,1.0),(.6,1.02),(.9,1.0),(.965,.93),(.99,.7),(1,.42)],plan=[(-1,.62),(-.97,.76),(-.88,.9),(-.65,.985),(0,1),(.7,.985),(.92,.93),(.985,.84),(1,.76)],
  cab=[(-.56,.96),(-.42,1.13),(-.2,1.4),(.0,1.505),(.3,1.52),(.62,1.47),(.86,1.36),(.93,1.2),(.975,.98)],windows=[[(-.3,1.03),(-.13,1.36),(.12,1.415),(.12,1.04)],[(.16,1.04),(.16,1.415),(.56,1.385),(.6,1.06)],[(.65,1.08),(.63,1.36),(.76,1.3),(.78,1.12)]],ws=[(.6,1.03),(.5,1.41)],rw=[(.56,1.05),(.5,1.36)],
  front=[("lamp_glass",[(.42,.6),(.44,.72),(.6,.8),(.72,.82),(.71,.66)]),("head",[(.5,.65),(.51,.72),(.6,.76),(.6,.67)]),("indicator",[(.63,.68),(.64,.77),(.69,.78),(.685,.7)]),("fog",[(.5,.36),(.5,.43),(.6,.43),(.6,.36)])],frontc=[("grille",[(.38,.62),(.36,.7)]),("grille",[(.44,.33),(.4,.5)]),("chrome",[(.05,.635),(.045,.685)])],
  rear=[("tail",[(.52,.72),(.54,.98),(.7,.96),(.72,.7)]),("reverse",[(.56,.74),(.56,.79),(.68,.785),(.68,.735)])],rearc=[("trim",[(.5,.3),(.5,.42)]),("chrome",[(.06,.86),(.055,.91)])],plate=(.5,.68),doors=[-.4,.14,.62],hood=(-.93,-.52),seat=.42,sz=.12,hl=.72,tl=.85,rim=1),
"kaputa": dict(L=4.62,W=1.8,H=1.45,r=.325,tw=.21,fo=.9,ro=1.02,sill=.19,lip=.22,top=[(-1,.34),(-.99,.56),(-.965,.7),(-.88,.8),(-.6,.92),(-.4,.97),(.3,1.0),(.62,1.03),(.9,1.05),(.97,1.0),(.992,.75),(1,.45)],plan=[(-1,.58),(-.975,.74),(-.9,.88),(-.7,.98),(0,1),(.6,.99),(.88,.93),(.975,.84),(1,.74)],
  cab=[(-.46,.94),(-.32,1.1),(-.12,1.35),(.05,1.435),(.22,1.45),(.42,1.4),(.6,1.24),(.76,1.06),(.8,1.0)],windows=[[(-.24,1.0),(-.08,1.3),(.12,1.365),(.12,1.01)],[(.15,1.01),(.15,1.367),(.36,1.33),(.5,1.2),(.52,1.04)]],ws=[(.64,1.01),(.53,1.345)],rw=[(.58,1.09),(.48,1.33)],
  front=[("lamp_glass",[(.44,.6),(.46,.7),(.68,.76),(.8,.77),(.78,.67)]),("head",[(.52,.63),(.53,.69),(.64,.72),(.64,.655)]),("drl",[(.46,.595),(.46,.612),(.77,.67),(.77,.655)]),("fog",[(.6,.33),(.6,.41),(.72,.43),(.72,.36)])],frontc=[("grille",[(.36,.46),(.42,.68)]),("chrome",[(.38,.565),(.385,.58)]),("chrome",[(.39,.62),(.395,.635)]),("grille",[(.46,.28),(.44,.4)])],
  rear=[("tail",[(.4,.82),(.42,.94),(.78,.96),(.8,.84)]),("reverse",[(.44,.84),(.44,.865),(.6,.87),(.6,.845)])],rearc=[("chrome",[(.4,.9),(.4,.915)]),("trim",[(.6,.28),(.58,.4)])],plate=(.43,.72),doors=[-.33,.135,.55],hood=(-.94,-.46),seat=.36,sz=.2,hl=.68,tl=.89,rim=0,pipes=[.55]),
"yala": dict(L=4.72,W=1.92,H=1.86,r=.4,tw=.27,fo=.86,ro=.96,sill=.34,lip=.4,n=6.5,crown=.02,agap=.075,flare=.045,clad=True,top=[(-1,.55),(-.992,.9),(-.975,1.06),(-.9,1.12),(-.5,1.16),(.5,1.18),(.96,1.18),(.985,1.1),(.997,.8),(1,.6)],plan=[(-1,.78),(-.985,.88),(-.94,.95),(-.8,.99),(0,1),(.9,.99),(.98,.93),(1,.86)],nc=5,tumble=.13,wc=.95,
  cab=[(-.42,1.14),(-.33,1.42),(-.24,1.72),(-.12,1.83),(.2,1.86),(.8,1.84),(.93,1.76),(.965,1.4),(.985,1.16)],windows=[[(-.26,1.2),(-.18,1.66),(.1,1.7),(.1,1.2)],[(.14,1.2),(.14,1.7),(.5,1.7),(.5,1.2)],[(.55,1.22),(.55,1.69),(.86,1.67),(.88,1.24)]],ws=[(.74,1.22),(.66,1.7)],rw=[(.7,1.24),(.63,1.68)],
  front=[("lamp_glass",[(.5,.82),(.5,1.02),(.76,1.02),(.78,.82)]),("head",[(.53,.85),(.53,.99),(.68,.99),(.68,.85)]),("indicator",[(.71,.84),(.71,1.0),(.75,1.0),(.76,.84)]),("fog",[(.62,.55),(.62,.64),(.74,.64),(.74,.55)])],frontc=[("grille",[(.45,.8),(.45,1.03)]),("chrome",[(.42,.85),(.42,.87)]),("chrome",[(.42,.91),(.42,.93)]),("chrome",[(.42,.97),(.42,.99)]),("trim",[(.76,.44),(.78,.68)]),("chrome",[(.38,.46),(.34,.56)])],
  rear=[("tail",[(.76,.82),(.76,1.14),(.88,1.14),(.88,.82)]),("reverse",[(.77,.86),(.77,.92),(.87,.92),(.87,.86)])],rearc=[("trim",[(.86,.5),(.86,.68)])],plate=(.55,.86),doors=[-.33,.12,.52],hood=(-.95,-.44),seat=.62,sz=.18,hl=.92,tl=1.0,rim=3,rails=(-.12,.82,.68),mz=.4),
"horton": dict(L=4.4,W=1.84,H=1.64,r=.35,tw=.235,fo=.86,ro=.86,sill=.25,lip=.3,n=5,flare=.04,clad=True,top=[(-1,.44),(-.99,.7),(-.96,.88),(-.86,.97),(-.55,1.04),(-.35,1.06),(.6,1.1),(.93,1.12),(.975,1.02),(.994,.8),(1,.5)],plan=[(-1,.62),(-.975,.79),(-.9,.92),(-.7,.99),(0,1),(.75,.985),(.94,.92),(.985,.84),(1,.76)],
  cab=[(-.45,1.03),(-.32,1.22),(-.14,1.5),(.04,1.61),(.3,1.64),(.62,1.59),(.86,1.48),(.93,1.3),(.965,1.08)],windows=[[(-.24,1.1),(-.08,1.46),(.12,1.535),(.12,1.11)],[(.155,1.11),(.155,1.535),(.5,1.52),(.54,1.14)],[(.585,1.15),(.56,1.5),(.72,1.43),(.76,1.2)]],ws=[(.66,1.11),(.56,1.52)],rw=[(.58,1.17),(.52,1.48)],roof="roof_black",
  front=[("drl",[(.42,.86),(.42,.885),(.8,.93),(.8,.905)]),("lamp_glass",[(.58,.6),(.58,.76),(.74,.78),(.75,.62)]),("head",[(.61,.63),(.61,.73),(.71,.74),(.71,.64)]),("indicator",[(.6,.57),(.6,.59),(.74,.605),(.74,.585)])],frontc=[("grille",[(.46,.52),(.52,.78)]),("chrome",[(.44,.6),(.455,.612)]),("chrome",[(.475,.68),(.49,.692)]),("trim",[(.62,.32),(.64,.45)])],
  rear=[("tail",[(.36,.93),(.36,.975),(.8,1.0),(.82,.86),(.72,.92)]),("reverse",[(.6,.58),(.6,.62),(.74,.62),(.74,.58)])],rearc=[("tail",[(.4,.94),(.4,.965)]),("trim",[(.74,.36),(.76,.54)])],plate=(.5,.72),doors=[-.33,.137,.57],hood=(-.93,-.45),seat=.5,sz=.18,hl=.69,tl=.94,rim=2,pipes=[.55]),
"royale": dict(L=5.32,W=1.94,H=1.5,r=.37,tw=.25,fo=.9,ro=1.12,sill=.2,lip=.23,top=[(-1,.4),(-.994,.7),(-.975,.84),(-.9,.9),(-.6,.98),(-.36,1.02),(.4,1.05),(.7,1.06),(.93,1.04),(.977,.97),(.994,.72),(1,.45)],plan=[(-1,.7),(-.98,.82),(-.92,.92),(-.74,.985),(0,1),(.65,.985),(.9,.92),(.98,.83),(1,.75)],
  cab=[(-.38,1.0),(-.27,1.14),(-.1,1.39),(.06,1.485),(.24,1.5),(.44,1.45),(.62,1.28),(.76,1.1),(.79,1.03)],windows=[[(-.2,1.06),(-.05,1.36),(.1,1.42),(.1,1.07)],[(.13,1.07),(.13,1.422),(.36,1.4),(.45,1.32),(.46,1.08)],[(.49,1.09),(.48,1.3),(.58,1.2),(.59,1.11)]],ws=[(.68,1.07),(.57,1.4)],rw=[(.6,1.13),(.5,1.38)],
  front=[("lamp_glass",[(.56,.66),(.56,.8),(.84,.83),(.85,.7)]),("head",[(.59,.69),(.59,.77),(.68,.78),(.68,.7)]),("head",[(.71,.705),(.71,.785),(.79,.79),(.79,.715)]),("drl",[(.56,.64),(.56,.655),(.85,.69),(.85,.675)])],frontc=[("chrome",[(.47,.38),(.47,.84)]),("grille",[(.445,.4),(.445,.82)])]+[("chrome",[(.44,y),(.44,y+.012)]) for y in (.47,.54,.61,.68,.75)]+[("trim",[(.8,.26),(.78,.34)])],
  rear=[("tail",[(.5,.8),(.52,.95),(.84,.95),(.86,.78)]),("reverse",[(.55,.82),(.55,.85),(.7,.85),(.7,.82)])],rearc=[("chrome",[(.52,.77),(.52,.79)]),("trim",[(.7,.28),(.68,.38)])],plate=(.27,.62),doors=[-.29,.115,.5],hood=(-.95,-.38),seat=.4,sz=.2,hl=.74,tl=.87,rim=1,seatm="seat_tan",pipes=[.62],pano=(.02,.4,.42)),
"comet": dict(L=4.46,W=1.94,H=1.2,r=.345,tw=.28,fo=.98,ro=.88,sill=.13,lip=.14,n=3.4,flare=.075,crown=.02,crease=.05,top=[(-1,.2),(-.99,.36),(-.95,.5),(-.85,.62),(-.6,.75),(-.38,.82),(0,.84),(.35,.9),(.6,.94),(.88,.94),(.965,.88),(.99,.6),(1,.35)],plan=[(-1,.5),(-.97,.72),(-.88,.88),(-.62,.965),(-.2,.93),(.05,.93),(.5,1),(.8,.98),(.95,.9),(1,.8)],nc=2.7,tumble=.24,wc=.88,
  cab=[(-.42,.79),(-.26,.94),(-.06,1.13),(.08,1.19),(.2,1.2),(.4,1.14),(.62,1.02),(.8,.94),(.84,.9)],windows=[[(-.17,.88),(-.01,1.08),(.16,1.135),(.28,1.1),(.33,.96)]],ws=[(.6,.88),(.46,1.13)],rw=[(.4,1.0),(.36,1.13)],
  front=[("lamp_glass",[(.5,.42),(.52,.5),(.78,.62),(.84,.62),(.8,.5)]),("head",[(.62,.485),(.63,.535),(.73,.57),(.73,.52)]),("drl",[(.5,.4),(.5,.415),(.82,.49),(.82,.475)]),("grille",[(.5,.2),(.54,.33),(.78,.37),(.76,.23)])],frontc=[("grille",[(.42,.2),(.36,.31)])],
  rear=[("tail",[(.50,.60),(.50,.70),(.85,.73),(.85,.62)]),("reverse",[(.56,.505),(.56,.535),(.70,.54),(.70,.51)])],rearc=[("tail",[(.32,.795),(.32,.82)]),("grille",[(.66,.2),(.7,.42)])],plate=(.17,.55),doors=[-.23,.3],hood=(-.88,-.42),seat=.13,sz=.12,hl=.53,tl=.82,rim=1,back=False,seatm="seat_red",pipes=[.2,.32],mz=.5,wing=(.92,1.1,1.5)),
"tharu": dict(L=4.6,W=1.88,H=1.33,r=.345,tw=.26,fo=.88,ro=.98,sill=.16,lip=.17,n=4,flare=.06,top=[(-1,.28),(-.992,.52),(-.965,.68),(-.88,.78),(-.6,.88),(-.3,.92),(.3,.94),(.65,1.0),(.9,1.02),(.965,.98),(.99,.7),(1,.4)],plan=[(-1,.62),(-.975,.78),(-.9,.9),(-.65,.97),(-.1,.95),(.55,1),(.85,.95),(.97,.86),(1,.78)],nc=3,tumble=.22,wc=.9,
  cab=[(-.3,.9),(-.18,1.02),(0,1.24),(.12,1.315),(.24,1.33),(.42,1.27),(.62,1.12),(.8,1.02),(.83,.98)],windows=[[(-.1,.97),(.05,1.21),(.24,1.26),(.24,.98)],[(.27,.99),(.27,1.258),(.4,1.22),(.52,1.08),(.5,1.03)]],ws=[(.64,.96),(.5,1.25)],rw=[(.5,1.06),(.42,1.24)],
  front=[("lamp_glass",[(.48,.56),(.5,.64),(.8,.7),(.82,.6)]),("head",[(.55,.585),(.56,.635),(.7,.66),(.7,.6)]),("drl",[(.48,.54),(.48,.555),(.82,.595),(.82,.58)]),("grille",[(.58,.24),(.6,.4),(.78,.43),(.76,.28)])],frontc=[("grille",[(.5,.24),(.4,.56)])],
  rear=[("tail",[(.36,.84),(.36,.9),(.82,.92),(.84,.8),(.7,.84)])],rearc=[("trim",[(.3,.855),(.3,.89)]),("grille",[(.68,.22),(.7,.4)])],plate=(.44,.62),doors=[-.17,.26],hood=(-.93,-.3),seat=.2,sz=.32,hl=.62,tl=.87,rim=2,pipes=[.55,.67],mz=.45,seatm="seat_red"),
"nelum_e": dict(L=4.76,W=1.88,H=1.44,r=.36,tw=.24,fo=.84,ro=.94,sill=.2,lip=.22,n=3.8,top=[(-1,.36),(-.99,.56),(-.95,.7),(-.82,.8),(-.6,.88),(-.36,.93),(.4,.97),(.7,1.0),(.93,1.02),(.975,.96),(.994,.7),(1,.42)],plan=[(-1,.56),(-.97,.76),(-.88,.9),(-.65,.985),(0,1),(.65,.985),(.9,.91),(.98,.82),(1,.74)],nc=3,tumble=.2,
  cab=[(-.5,.89),(-.34,1.07),(-.12,1.32),(.06,1.42),(.22,1.44),(.45,1.37),(.68,1.19),(.86,1.04),(.89,.99)],windows=[[(-.28,.96),(-.08,1.28),(.12,1.36),(.12,.98)],[(.145,.98),(.145,1.362),(.36,1.33),(.54,1.19),(.56,1.02)]],ws=[(.66,.97),(.54,1.34)],rw=[(.54,1.07),(.46,1.33)],roof="paint",handle="paint",
  front=[("drl",[(.4,.665),(.4,.685),(.8,.735),(.82,.7)]),("lamp_glass",[(.52,.55),(.54,.65),(.8,.69),(.82,.6)]),("head",[(.6,.585),(.61,.635),(.73,.655),(.73,.605)])],frontc=[("drl",[(.42,.665),(.42,.685)]),("grille",[(.6,.27),(.56,.36)])],
  rear=[("tail",[(.4,.9),(.4,.94),(.8,.95),(.82,.86)])],rearc=[("tail",[(.44,.9),(.44,.935)]),("trim",[(.68,.28),(.66,.42)])],plate=(.42,.64),doors=[-.35,.13,.56],hood=(-.9,-.48),seat=.38,sz=.16,hl=.63,tl=.91,rim=4,pano=(-.02,.5,.5),seatm="seat_white"),
"vidhu": dict(L=3.05,W=1.6,H=1.6,r=.28,tw=.17,fo=.5,ro=.46,sill=.2,lip=.26,n=4.2,top=[(-1,.42),(-.985,.68),(-.94,.84),(-.8,.95),(-.6,1.0),(.6,1.02),(.92,1.0),(.975,.88),(1,.5)],plan=[(-1,.66),(-.96,.82),(-.84,.95),(-.6,1),(.6,1),(.9,.93),(.98,.84),(1,.76)],nc=3.8,tumble=.15,
  cab=[(-.78,.95),(-.6,1.18),(-.36,1.45),(-.12,1.58),(.2,1.6),(.6,1.56),(.86,1.43),(.935,1.2),(.965,.98)],windows=[[(-.46,1.03),(-.24,1.42),(.22,1.49),(.22,1.05)],[(.29,1.06),(.29,1.485),(.66,1.45),(.74,1.12)]],ws=[(.6,1.04),(.52,1.47)],rw=[(.56,1.08),(.5,1.44)],roof="roof_white",
  front=[("lamp_glass",[(.44,.62),(.42,.74),(.52,.82),(.64,.8),(.67,.68),(.57,.6)]),("head",[(.49,.67),(.48,.73),(.54,.77),(.6,.75),(.61,.69),(.55,.65)])],frontc=[("trim",[(.36,.66),(.36,.76)]),("drl",[(.34,.7),(.34,.715)]),("trim",[(.5,.34),(.46,.44)])],
  rear=[("tail",[(.48,.72),(.47,.86),(.56,.93),(.68,.9),(.69,.74),(.58,.68)]),("reverse",[(.55,.76),(.55,.82),(.61,.82),(.61,.76)])],plate=(.47,.7),doors=[-.5,.26],hood=(-.9,-.72),seat=.45,sz=.0,hl=.71,tl=.8,rim=2,back=False,mz=.42,handle="trim"),
}

def tube(m, mat, pts, r, n=8):
    P = [np.array(p, float) for p in pts]; prev = None
    for i, p in enumerate(P):
        d = P[min(i+1, len(P)-1)] - P[max(i-1, 0)]; d /= np.linalg.norm(d); u = np.cross(d, [0,1,0] if abs(d[1]) < .9 else [1,0,0]); u /= np.linalg.norm(u); v = np.cross(d, u); ring_ = [p + r*(cos(a)*u + sin(a)*v) for a in np.linspace(0, 2*pi, n+1)]
        if prev is not None and np.dot(ring_[0]-p, pu) < -.5*r*r*0-1e9: ring_ = ring_[::-1]
        if prev is not None:
            for a in range(n): m.quad(mat, prev[a], prev[a+1], ring_[a+1], ring_[a])
        prev, pu = ring_, u
def loft(m, mat, secs, n=20, p=2.6, caps=True):
    """secs: (z, cx, cy, half width, half height). faces always look outwards"""
    G = []
    for z, cx, cy, a, b in secs: G.append([(cx + a*np.sign(cos(t))*abs(cos(t))**(2/p), cy + b*np.sign(sin(t))*abs(sin(t))**(2/p), z) for t in np.linspace(0, 2*pi, n+1)])
    fw = secs[-1][0] > secs[0][0]   # the ring runs anticlockwise seen from +z
    for i in range(len(G)-1):
        for j in range(n): q = (G[i][j], G[i][j+1], G[i+1][j+1], G[i+1][j]); m.quad(mat, *(q if fw else q[::-1]))
    if caps:
        for g, first in ((G[0], True), (G[-1], False)):
            c = tuple(np.mean(g[:-1], 0)); back = first == fw
            for j in range(n): m.tri(mat, c, *((g[j+1], g[j]) if back else (g[j], g[j+1])))

def bike(name, kind):
    import bikes; bikes.bike(name, kind, OUT, META, tube, loft, flat, flank)

def tuk(name, ev):
    m = Mesh(); L, W, H = 2.66, 1.32, 1.72; r = .21
    # lower tub
    def side(z): return .30 + .2*max(0, 1-abs(z+1.33)/.7)
    Zs = np.linspace(-1.28, 1.22, 34); G = []
    pw = interp([(-1.34,.2),(-1.2,.3),(-.95,.44),(-.6,.6),(-.2,.655),(1.0,.66),(1.22,.62)]); pt = interp([(-1.34,.78),(-1.2,.92),(-.86,1.0),(-.72,.98),(-.62,.6),(-.5,.44),(.12,.44),(.2,.6),(.34,.8),(1.1,.82),(1.24,.8)])
    lo = lambda z: max(.27, (r+math.sqrt(max(0, .27**2-(z-.78)**2)) if abs(z-.78) < .27 else 0), .36 if z < -1 else 0)
    for z in Zs: w, t, l = float(pw(z)), float(pt(z)), lo(z); G.append([(w*max(0,cos(f))**.45, l+(t-l)*max(0,sin(f))**.45, z) for f in np.linspace(0, pi/2, 14)])
    G = np.array(G); G[:,-1,0] = 0; B = Body(); B.grid(G, "paint"); B.grid(G[::-1]*[-1,1,1], "paint")
    for t, k in zip(B.t, B.kind): m.tri(k, *t)
    m.box("under", 0, .24, .22, 1.0, .12, 1.8, bottom=True); m.box("paint", 0, .3, 1.2, 1.24, .62, .06); m.box("trim", 0, .4, -.1, 1.18, .05, .95)
    # nose, screen frame, canopy
    nose = [(-.52,.98,-.9),(-.5,1.3,-.78),(-.46,1.6,-.64),(.46,1.6,-.64),(.5,1.3,-.78),(.52,.98,-.9)]; tube(m, "trim_dark", nose, .022); q = [(-.5,1.0,-.895),(.5,1.0,-.895),(.45,1.59,-.645),(-.45,1.59,-.645)]; m.quad("glass_car", *q[::-1]); m.quad("glass_car", *q)
    loft(m, "canopy" if not ev else "roof_white", [(-.74,0,1.6,.44,.02),(-.68,0,1.63,.5,.055),(-.3,0,1.66,.58,.07),(.6,0,1.67,.62,.075),(1.12,0,1.65,.62,.07),(1.2,0,1.62,.58,.03)], 28, 4)
    for sx in (1,-1):
        for z0, z1 in ((.22,.3),(1.14,1.16)): tube(m, "trim_dark", [(sx*.62,.78,z0),(sx*.61,1.62,z1)], .02)
        tube(m, "chrome", [(sx*.64,.8,-.5),(sx*.65,.62,-.2),(sx*.65,.62,.1)], .014) if 0 else None
        g = [(sx*.625,.8,.62),(sx*.625,.8,1.16),(sx*.61,1.6,1.16),(sx*.61,1.6,.62)]; m.quad("canopy" if not ev else "paint", *g); m.quad("canopy" if not ev else "paint", *g[::-1]); tube(m, "chrome", [(sx*.67,.36,-.45),(sx*.69,.36,.45)], .016)
        with m.push(sx*.6, 1.12, -.86): m.box("trim_dark", 0, 0, 0, .1, .17, .03, bottom=True); m.box("chrome", 0, .01, .02, .085, .15, .005)
    g = [(-.58,.82,1.2),(.58,.82,1.2),(.57,1.6,1.18),(-.57,1.6,1.18)]; m.quad("canopy" if not ev else "paint", *g); m.quad("lining", *g[::-1]); g = [(-.3,1.12,1.21),(.3,1.12,1.21),(.3,1.4,1.2),(-.3,1.4,1.2)]; m.quad("glass_dark", *g)
    loft(m, "seat" if not ev else "seat_white", [(-.32,0,.59,.17,.05),(-.2,0,.60,.22,.07),(.04,0,.60,.22,.07),(.12,0,.59,.17,.05)], 20, 4); m.box("trim_dark", 0, .4, -.1, .34, .17, .36); m.box("seat" if not ev else "seat_white", 0, .72, .16, .42, .34, .07)
    loft(m, "seat" if not ev else "seat_white", [(.4,0,.68,.54,.07),(.5,0,.69,.57,.09),(.9,0,.69,.57,.09),(.95,0,.69,.54,.07)], 24, 5); m.box("seat" if not ev else "seat_white", 0, .74, 1.02, 1.12, .5, .14)
    for x in ((0,) if not ev else (-.2,.2)):
        with m.push(x, .72 if not ev else .74, -1.27 if not ev else -1.245, 0, -90): m.lathe("chrome", [(.105,-.06),(.115,.02),(.1,.035)], 24); m.cyl("lamp_glass", 0, 0, 0, .1, .03, 24); m.dome("head", 0, .025, 0, .08, .03, 18, 4)
    for sx in (1,-1): m.dome("indicator_r" if sx > 0 else "indicator_l", sx*.33, .84, -1.14, .04, .05, 12, 5); m.box("tail", sx*.52, .62, 1.235, .13, .16, .02); m.box("indicator_r" if sx > 0 else "indicator_l", sx*.52, .54, 1.235, .13, .06, .02)
    flat(m, "plate_r", 0, .48, 1.242, .42, .12, 1); flat(m, "badge", 0, .74, 1.242, .42, .08, 1); label(m, B, "badge", 0, .93 if not ev else .9, .26, .05, -1, .016); [flank(m, "badge", sx*.668, .62, .72, .34, .066) for sx in (1,-1)]; m.box("light_sign", 0, 1.735, -.42, .4, .13, .1); 
    g = [(-.34,1.08,1.215),(.34,1.08,1.215),(.34,1.44,1.205),(-.34,1.44,1.205)]
    for a_, b_ in zip(g, g[1:]+g[:1]): tube(m, "trim_dark", [a_, b_], .014)
    for y_ in (.42, .60): tube(m, "chrome", [(-.60,y_,1.20),(-.58,y_,1.33),(.58,y_,1.33),(.60,y_,1.20)], .014)
    for x_ in (-.45,.45): tube(m, "chrome", [(x_,.42,1.33),(x_,.60,1.33)], .010)
    if not ev:
        for sx in (1,-1): tube(m, "chrome", [(sx*.52,1.735,-.1),(sx*.52,1.80,-.1),(sx*.52,1.80,1.05),(sx*.52,1.735,1.05)], .012)
        for z_ in (-.1,.28,.66,1.05): tube(m, "chrome", [(-.52,1.80,z_),(.52,1.80,z_)], .009)
    for l_ in m.f.values():   # more headroom under the canopy
        for p_, _ in l_:
            for q_ in p_:
                if q_[1] > 1.0: q_[1] += (q_[1]-1.0)*.17
    head = (0, .98, -.82); fk = Mesh(); tube(fk, "metal", [(0,0,0),(0,-.3,-.08),(0,-.52,-.12)], .025); tube(fk, "metal", [(-.3,.0,.2),(-.18,.05,.06),(0,.05,.02),(.18,.05,.06),(.3,.0,.2)], .015); [tube(fk, "trim_dark", [(sx*.3,0,.2),(sx*.24,.025,.13)], .022) for sx in (1,-1)]; fk.box("trim_dark", 0, .02, -.02, .22, .12, .08, bottom=True); fk.box("screen", 0, .06, .025, .15, .06, .004)
    tube(m, "trim_dark", [(0,.42,-.98),(0,.36,-1.0)], .03)
    T = np.linspace(-.6, 2.4, 14); P = [(0, r+.04+(r+.02)*cos(t-.9)*1, -1.0-(r+.03)*sin(t-.9)) for t in T]
    for a, b in zip(P, P[1:]):
        q = [(-.09,*a[1:]),(.09,*a[1:]),(.09,*b[1:]),(-.09,*b[1:])]; m.quad("paint", *q); m.quad("paint", *q[::-1])
    A = wheel(r, .13, 4, False).arrays(); t = write_glb(f"{OUT}/{name}.glb", [("body", m, (0,0,0)), ("fork", fk, head), ("wheel_f", A, (0,r,-1.0)), ("wheel_rl", A, (-.56,r,.78)), ("wheel_rr", A, (.56,r,.78))])
    META[name] = dict(kind="tuk", size=[1.34,1.93,2.66], wheel_r=r, base=1.78, head_pos=list(head), seat=[0,.64,-.06], hands=[.27,1.0,-.65], feet=[.17,.45,-.46], exit=[1.12,0,-.12], pseat=[-.27,.75,.72], pexit=[-1.12,0,.2], head=[.0,.75,-1.32], tail=[.52,.7,1.26], lean=.05); print(name, t)

def bus(name, coach):
    m = Mesh(); L, W, H = (10.4, 2.46, 3.05) if not coach else (11.6, 2.5, 3.5); r = .48; zf, zr = -L/2+(2.3 if coach else 2.15), L/2-2.9; hw = W/2; fy = .95 if not coach else 1.3; wy0, wy1 = (1.55, 2.5) if not coach else (1.75, 2.85)
    # rounded box shell with real window openings
    Zs = sorted(set(np.round(np.concatenate([np.linspace(-L/2, L/2, 90)] + [wz+.6*np.cos(np.linspace(0,pi,19)) for wz in (zf,zr)]), 4))); G = []
    for z in Zs:
        e = max(0, abs(z)-(L/2-.32))/.32; s = 1-.1*(1-math.sqrt(max(0,1-e*e))) ; w = hw*(1-.09*(1-math.sqrt(max(0,1-e*e)))); lo = .34
        for wz in (zf, zr):
            if abs(z-wz) < .6: lo = max(lo, r+math.sqrt(.36-(z-wz)**2)-.02)
        h = H*(1-.05*(1-math.sqrt(max(0,1-e*e)))); row = [(w-.03, lo, z)] + [(w, y, z) for y in np.linspace(max(lo+.02,.42), h-.36, 26)] + [(w-.36*(1-cos(t))*.9, h-.36+.33*sin(t), z) for t in np.linspace(.15, pi/2, 9)] + [(w*k*.72, h-.03+.03*(1-k), z) for k in (.8,.5,.25,0)]
        G.append(row)
    G = np.array(G); B = Body(); B.grid(G, "paint"); B.grid(G[::-1]*[-1,1,1], "paint"); 
    for g, sg in ((G[0], -1), (G[-1], 1)):   # end caps, subdivided
        n = 12; X = np.stack([g*[1-2*k/n,1,1] for k in range(n+1)]); B.grid(X if sg > 0 else X[::-1], "paint")
    full = B.t.copy(); yz = lambda p: np.array(p)[:, ::-1]; nW = 7 if not coach else 8; z0, z1 = -L/2+(1.5 if not coach else 1.3), L/2-.5; dw = (z1-z0)/nW
    door = (-L/2+.3, -L/2+1.35)
    for i in range(nW):
        w = rnd([(z0+dw*i+.05,wy0),(z0+dw*i+.05,wy1),(z0+dw*(i+1)-.05,wy1),(z0+dw*(i+1)-.05,wy0)], 1)
        for sg in (1,-1): B.cut(yz(shrink(w,.03)), 0, sg)
        decal(m, B, "glass_car", yz(w), 0, 1, -.004, full, 4); ring(m, B, "trim", yz(w), .05, .05, 0, 1, .006, full)
        if not coach: strip(m, B, "chrome", [(wy0+.55, z0+dw*i+.08),(wy0+.55, z0+dw*(i+1)-.08)], .03, 0, 1, .012, full)
    # driver window right, passenger door left
    w = rnd([(door[0],1.5),(door[0],2.45),(door[1],2.45),(door[1],1.5)], 1); B.cut(yz(shrink(w,.03)), 0, 1); decal(m, B, "glass_car", yz(w), 0, 1, -.004, full, 4, False); ring(m, B, "trim", yz(w), .05, .05, 0, 1, .006, full, False)
    w = rnd([(door[0],.45),(door[0],2.5),(door[1],2.5),(door[1],.45)], 1); decal(m, B, "glass_dark", yz(w), 0, -1, .01, full, 4, False); ring(m, B, "chrome", yz(w), .04, .03, 0, -1, .015, full, False)
    ws = rnd([(1.08,1.42),(1.05,H-.55),(-1.05,H-.55),(-1.08,1.42)], 2); B.cut(shrink(ws,.03), 2, -1); decal(m, B, "glass_car", ws, 2, -1, -.004, full, 4, False); ring(m, B, "trim", ws, .06, .05, 2, -1, .008, full, False)
    rw = rnd([(.9,1.7),(.88,H-.75),(-.88,H-.75),(-.9,1.7)], 2); decal(m, B, "glass_dark", rw, 2, 1, .006, full, 4, False)
    for t, k in zip(B.t, B.kind): m.tri(k, *t)
    m.box("light_sign", 0, H-.5, -L/2-.035, 1.5, .28, .03); 
    # livery bands
    for y, h, mt in (((.98,.3,"stripe"),(1.33,.07,"stripe2")) if not coach else ((.75,.55,"stripe"),(1.42,.12,"stripe2"))):
        for a, b in ((-L/2+.36, zf-.66),(zf+.66, zr-.66),(zr+.66, L/2-.36)) if y < 1.1 else ((-L/2+.36,L/2-.36),):
            if b-a > .3: 
                for sg, zz in ((1,a),(-1,a)):
                    if sg < 0 and a < door[1] and True: aa = door[1]+.1
                    else: aa = a
                    if b-aa > .2: decal(m, B, mt, np.array([(y,aa),(y+h,aa),(y+h,b),(y,b)]), 0, sg, .005, full, 3, False)
        decal(m, B, mt, np.array([(-1.05,y),(-1.05,y+h),(1.05,y+h),(1.05,y)]), 2, -1, .005, full, 3, False); decal(m, B, mt, np.array([(-1.05,y),(-1.05,y+h),(1.05,y+h),(1.05,y)]), 2, 1, .005, full, 3, False)
    for sx in (1,-1):
        for x, mt in ((.93,"head"),(.68,"head")):
            with m.push(sx*x, .8, -L/2-.02, 0, -90): m.lathe("chrome", [(.12,0),(.13,.03),(.1,.035)], 20); m.cyl("lamp_glass", 0, 0, 0, .11, .02, 20); m.dome("head", 0, .02, 0, .09, .03, 16, 4)
        m.box("indicator_r" if sx > 0 else "indicator_l", sx*1.0, .56, -L/2-.02, .18, .07, .03); m.box("tail", sx*1.02, .75, L/2+.0, .16, .34, .03); m.box("indicator_r" if sx > 0 else "indicator_l", sx*1.02, 1.12, L/2, .16, .12, .03)
        tube(m, "trim_dark", [(sx*(hw-.1),H-.7,-L/2+.02),(sx*(hw+.12),H-.75,-L/2-.22)], .02); m.box("trim_dark", sx*(hw+.12), H-1.25, -L/2-.22, .22, .5, .08, bottom=True); m.box("chrome", sx*(hw+.12), H-1.22, -L/2-.175, .18, .44, .005)
    m.box("trim", 0, .36, -L/2-.07, 2.3, .22, .1, bottom=True); m.box("trim", 0, .36, L/2+.05, 2.3, .22, .1, bottom=True); m.box("grille", 0, .62, -L/2-.012, .8, .3, .02); flat(m, "plate_f", 0, .47, -L/2-.125, .52, .12, -1); flat(m, "plate_r", 0, .72, L/2+.03, .52, .12, 1); label(m, B, "badge", 0, 1.17, .82, .16, -1, .03, full); label(m, B, "badge", 0, 1.3, 1.0, .19, 1, .03, full)
    m.box("under", 0, .3, 0, W*.8, .3, L*.95, bottom=True); m.box("lining", 0, fy-.06, .4, W*.95, .06, L*.92); 
    for wz in (zf,zr):
        T = np.linspace(-.3,pi+.3,16)
        for a, b in zip(T,T[1:]):
            for sx in (1,-1): p = [(sx*(hw-.03),r+.6*sin(a),wz+.6*cos(a)),(sx*(hw-.03),r+.6*sin(b),wz+.6*cos(b)),(sx*(hw-.5),r+.6*sin(b),wz+.6*cos(b)),(sx*(hw-.5),r+.6*sin(a),wz+.6*cos(a))]; m.quad("under",*p); m.quad("under",*p[::-1])
    for i in range(9 if not coach else 10):
        z = -L/2+2.3+i*.84
        for x in (-.92,-.5,.5,.92): m.box("seat_blue" if not coach else "seat_tan", x, fy, z, .4, .42, .4, bottom=True); m.box("seat_blue" if not coach else "seat_tan", x, fy+.42, z+.2, .4, .62, .1, bottom=True)
    seat(m, .62, fy-.05, -L/2+1.35, .5); m.box("trim_dark", 0, fy, -L/2+.45, 2.1, .5, .45)
    A = wheel(r, .3, 3).arrays(); sw = swheel(.24); nodes = [("body", m, (0,0,0)), ("steering", sw, (.62, fy+.62, -L/2+.88))]
    for nme, x, z in (("wheel_fl",-hw+.22,zf),("wheel_fr",hw-.22,zf),("wheel_rl",-hw+.22,zr),("wheel_rr",hw-.22,zr)): nodes.append((nme, A, (x,r,z)))
    t = write_glb(f"{OUT}/{name}.glb", nodes); META[name] = dict(kind="bus", size=[W,H,L], wheel_r=r, base=round(zr-zf,2), seat=[.62,round(fy+.12,2),round(-L/2+1.35,2)], exit=[-hw-.6,0,round(-L/2+.85,2)], wheel=[.62,round(fy+.62,2),round(-L/2+.88,2)], pseat=[-.5,round(fy+.44,2),round(-L/2+3.1,2)], pexit=[-hw-.6,0,round(-L/2+.85,2)], head=[.93,.8,-L/2-.05], tail=[1.02,.9,L/2+.05]); print(name, t)

if __name__ == "__main__":
    import sys
    J = os.path.join(OUT, "vehicles.json"); only = sys.argv[1:]
    if only: META.update(json.load(open(J)))
    jobs = {k: (car, (k, v)) for k, v in CARS.items()}; jobs.update({"kingfisher": (bike, ("kingfisher", "classic")), "monsoon": (bike, ("monsoon", "sport")), "samanala": (bike, ("samanala", "scooter")), "punchi_tuk": (tuk, ("punchi_tuk", False)), "nil_tuk": (tuk, ("nil_tuk", True)), "cityline": (bus, ("cityline", False)), "lakdiva": (bus, ("lakdiva", True))})
    for k, (f, a) in jobs.items():
        if not only or k in only: f(*a)
    json.dump(META, open(J, "w"), indent=1)
