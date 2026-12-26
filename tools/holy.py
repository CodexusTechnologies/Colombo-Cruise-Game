"""Places of worship, modelled from photographs of the real buildings. Front faces +z, metres."""
import math, numpy as np
from meshlib import Mesh
import sculpt as S
sin, cos, pi = math.sin, math.cos, math.pi
HOLY = {}
def holy(f): HOLY[f.__name__] = f; return f

def hair_lying(c):   # hair of the reclining image, tested in the upright frame of its head
    a = math.radians(82); u = c-[-.98,.33,.02]; q = np.stack([u@[cos(a), sin(a), 0], u@[-sin(a), cos(a), 0], u[:,2]], -1); return S.hairmask((0,0,0))(q)
# ---------------------------------------------------------------- shared parts
def outline(kind, w, h, n=8):   # window outlines from the sill up, anticlockwise from bottom left as seen from the front
    a = w/2
    if kind == "round": s = h-a; return [(-a,0),(a,0)]+[(a*cos(t), s+a*sin(t)) for t in np.linspace(0, pi, 2*n+1)]
    r = w*(1.0 if kind == "gothic" else .80); rise = math.sqrt(r*r-(r-a)**2); s = h-rise; T = math.acos((r-a)/r)
    R = [(a-r+r*cos(t), s+r*sin(t)) for t in np.linspace(0, T, n+1)]; return [(-a,0),(a,0)]+R+[(-x,y) for x, y in R[::-1][1:]]
def panel(m, mat, x, y, z, pts, d=0.):
    c = (x, y+max(p[1] for p in pts)*.45, z+d)
    for a, b in zip(pts, pts[1:]+pts[:1]): m.tri(mat, c, (x+a[0],y+a[1],z+d), (x+b[0],y+b[1],z+d))
def frame(m, mat, x, y, z, pts, t, d):   # moulding of thickness t that stands d proud of the wall
    P = np.array(pts, float); c = np.array([0, P[:,1].max()*.5]); w, h = np.ptp(P[:,0]), np.ptp(P[:,1]); Q = (P-c)*[(w+2*t)/w, (h+2*t)/h]+c; Q[:,1] = np.maximum(Q[:,1], 0); n = len(P)
    for i in range(n):
        j = (i+1) % n
        if i == 0: continue
        a, b, e, f = P[i], P[j], Q[j], Q[i]; m.quad(mat, (x+a[0],y+a[1],z+d), (x+f[0],y+f[1],z+d), (x+e[0],y+e[1],z+d), (x+b[0],y+b[1],z+d)); m.quad(mat, (x+f[0],y+f[1],z+d), (x+f[0],y+f[1],z), (x+e[0],y+e[1],z), (x+e[0],y+e[1],z+d)); m.quad(mat, (x+a[0],y+a[1],z), (x+a[0],y+a[1],z+d), (x+b[0],y+b[1],z+d), (x+b[0],y+b[1],z))
def window(m, x, y, z, w, h, kind="islam", glass="glass_teal", trim="white", t=.16, d=.14, bars=True, sill=True, ry=None):
    if ry is not None:
        with m.push(x, y, z, ry): window(m, 0, 0, 0, w, h, kind, glass, trim, t, d, bars, sill); return
    o = outline(kind, w, h); panel(m, glass, x, y, z, o, .02); frame(m, trim, x, y, z, o, t, d)
    if bars: m.box(trim, x, y, z+.04, .06, h*.96, .05); [m.box(trim, x, y+k*h, z+.04, w*.97, .05, .05) for k in ((.30,.58) if h > 1.6 else (.45,))]
    if sill: m.box(trim, x, y-.14, z+.08, w+t*2.6, .14, .30, bottom=True)
def balusters(m, mat, x0, x1, y, z, h=.9, rail=None, step=.42, ry=None):
    n = max(2, int(abs(x1-x0)/step)); rail = rail or mat; m.box(rail, (x0+x1)/2, y, z, abs(x1-x0), .12, .26); m.box(rail, (x0+x1)/2, y+h-.14, z, abs(x1-x0), .14, .30, bottom=True)
    for i in range(n): m.lathe(mat, [(.06,y+.12),(.115,y+.12+(h-.26)*.32),(.05,y+.12+(h-.26)*.72),(.08,y+h-.14)], 6, cx=x0+(i+.5)*(x1-x0)/n, cz=z)
def ringpoly(n, r, ph=0): return [(r*sin(2*pi*(i+ph)/n), r*cos(2*pi*(i+ph)/n)) for i in range(n)]
def oct(m, mat, x, z, r, y, h, r2=None, n=8, top=None): r2 = r2 or r; k = 1/cos(pi/n); m.lathe(mat, [(r*k,y),(r2*k,y+h)]+([(0,y+h)] if top is None else []), n, a0=180/n, a1=360+180/n, cx=x, cz=z)
def gilt(m, x, y, z, s=1, mat="gold"): m.lathe(mat, [(.10*s,y),(.24*s,y+.22*s),(.07*s,y+.46*s),(.16*s,y+.68*s),(.05*s,y+.90*s),(0,y+1.7*s)], 10, cx=x, cz=z)
def swell(r, h, n=12, pull=.10): return [(r*(cos(t)**.82)*(1+pull*sin(2*t)*1.6), h*(sin(t)*.90+.10*(t/1.5708)**4)) for t in np.linspace(0, pi/2, n+1)][:-1]+[(0,h)]
def spire(m, mat, x, y, z, r, h, rings=9, tip="gold"):   # koth kerella of a stupa
    P = []
    for i in range(rings): a, b = i/rings, (i+1)/rings; q = r*(1-a*.80); P += [(q*.80, y+h*(a+.02)), (q, y+h*(a+.45/rings)), (q*.80, y+h*(b-.02))]
    m.lathe(mat, P+[(0,y+h)], 20, cx=x, cz=z); m.lathe(tip, [(r*.16,y+h),(r*.26,y+h+r*.4),(r*.08,y+h+r*.7),(r*.17,y+h+r*1.0),(0,y+h+r*1.9)], 10, cx=x, cz=z)
def roofc(m, mat, x, y, z, w, d, h, over, trim="trim", lift=.35, steps=7, fascia="white", drip=True):   # hipped roof with the gentle curve of a Kandyan roof
    A = []
    for i in range(steps+1): t = i/steps; k = 1-t; rr = t**1.32; A.append((max(.05, (w/2+over)*k), y+h*rr, max(.05, (d/2+over)*k)))
    for (a, y0, b), (c, y1, e) in zip(A, A[1:]):
        m.quad(mat, (x-a,y0,z+b),(x+a,y0,z+b),(x+c,y1,z+e),(x-c,y1,z+e)); m.quad(mat, (x+a,y0,z-b),(x-a,y0,z-b),(x-c,y1,z-e),(x+c,y1,z-e)); m.quad(mat, (x+a,y0,z+b),(x+a,y0,z-b),(x+c,y1,z-e),(x+c,y1,z+e)); m.quad(mat, (x-a,y0,z-b),(x-a,y0,z+b),(x-c,y1,z+e),(x-c,y1,z-e))
        for sx in (-1,1):
            for sz in (-1,1): bar(m, "tile_ridge", (x+sx*a,y0+.05,z+sz*b), (x+sx*c,y1+.05,z+sz*e), .11)
    a, y0, b = A[0]; m.quad(trim, (x-a,y0-.02,z-b),(x+a,y0-.02,z-b),(x+a,y0-.02,z+b),(x-a,y0-.02,z+b))
    for sz in (-1,1): m.box(fascia, x, y0-.24, z+sz*b, 2*a, .24, .06, bottom=True); m.box(fascia, x+sz*a, y0-.24, z, .06, .24, 2*b, bottom=True)
    if drip:   # scalloped fringe under the eaves
        for sz in (-1,1):
            for q in np.arange(-a+.15, a, .30): m.tri(fascia, (x+q-.13,y0-.24,z+sz*b),(x+q,y0-.42,z+sz*b),(x+q+.13,y0-.24,z+sz*b)); m.tri(fascia, (x+q+.13,y0-.24,z+sz*b),(x+q,y0-.42,z+sz*b),(x+q-.13,y0-.24,z+sz*b))
            for q in np.arange(-b+.15, b, .30): m.tri(fascia, (x+sz*a,y0-.24,z+q-.13),(x+sz*a,y0-.42,z+q),(x+sz*a,y0-.24,z+q+.13)); m.tri(fascia, (x+sz*a,y0-.24,z+q+.13),(x+sz*a,y0-.42,z+q),(x+sz*a,y0-.24,z+q-.13))
    m.lathe("statue_dark", [(.30,y+h-.15),(.36,y+h+.1),(.14,y+h+.3),(.26,y+h+.55),(.10,y+h+.8),(.17,y+h+1.0),(0,y+h+1.7)], 12, cx=x, cz=z)
def bar(m, mat, a, b, r=.08, n=4):
    a, b = np.array(a, float), np.array(b, float); d = b-a; d = d/np.linalg.norm(d); u = np.cross(d, [0,1,0] if abs(d[1]) < .9 else [1,0,0]); u /= np.linalg.norm(u); v = np.cross(d, u); q = [r*(cos(t)*u+sin(t)*v) for t in [2*pi*(i+.5)/n for i in range(n)]]
    for k in range(n): m.quad(mat, tuple(a+q[k]), tuple(a+q[(k+1)%n]), tuple(b+q[(k+1)%n]), tuple(b+q[k]))
def leaves(m, c, r, n, size, seed=1, mat="leaves_bo"):   # cards of real leaves around a soft volume
    g = np.random.default_rng(seed); V, N, U, I = [], [], [], []
    for i in range(n):
        d = g.normal(size=3); d /= np.linalg.norm(d); d[1] = abs(d[1])*.9-.12*(g.random() < .5); o = np.array(c)+d*np.array(r)*g.uniform(.72, 1.0); a, e, t = g.uniform(0, 2*pi), g.uniform(-.9, .9), g.uniform(0, 2*pi); u = np.array([cos(a), 0, sin(a)]); v = np.array([-sin(a)*sin(e), cos(e), cos(a)*sin(e)]); u, v = u*cos(t)+v*sin(t), v*cos(t)-u*sin(t); k = size*g.uniform(.75, 1.2)/2; b = len(V)
        V += [o-u*k-v*k, o+u*k-v*k, o+u*k+v*k, o-u*k+v*k]; N += [d*.8+[0,.45,0]]*4; U += [(0,1),(1,1),(1,0),(0,0)]; I += [b, b+1, b+2, b, b+2, b+3]
    m.add(mat, V, N, U, I)
def bo_tree(m, x, y, z, r=7, h=11, seed=1):   # spreading Bodhi tree
    g = np.random.default_rng(seed); m.lathe("bark", [(1.05,y),(.66,y+1.2),(.52,y+h*.42),(.40,y+h*.55)], 14, lambda a, t: 1+.16*sin(a*5), cx=x, cz=z)
    for i in range(12):
        a = 2.4*i; q = r*(.40+.45*g.random()); t = (x+sin(a)*q, y+h*(.58+.26*g.random()), z+cos(a)*q); b = (x+sin(a)*q*.4, y+h*.50, z+cos(a)*q*.4); bar(m, "bark", (x, y+h*(.30+.012*i), z), b, .19, 6); bar(m, "bark", b, t, .11, 5); leaves(m, (t[0], t[1]+.3, t[2]), (r*.33, h*.13, r*.33), 26, 2.3, seed*50+i)
    leaves(m, (x, y+h*.80, z), (r*.6, h*.17, r*.6), 60, 2.4, seed+7)
_ico = None
def blob(g):   # leafy clump with a broken surface
    global _ico
    if _ico is None:
        n, k = 14, 8; V = [(sin(pi*j/k)*sin(2*pi*i/n), cos(pi*j/k), sin(pi*j/k)*cos(2*pi*i/n)) for j in range(k+1) for i in range(n)]; F = [t for j in range(k) for i in range(n) for t in ((j*n+i,(j+1)*n+i,(j+1)*n+(i+1)%n),(j*n+i,(j+1)*n+(i+1)%n,j*n+(i+1)%n))]; _ico = (np.array(V), np.array(F))
    V, F = _ico; w = g.uniform(3, 7, 3); return V*(1+.16*np.sin(V[:,[0]]*w[0]*2+1)*np.cos(V[:,[2]]*w[1]*2)+.10*np.sin(V[:,[1]]*w[2]*3)), F
def lamp_post(m, x, z, h=5): m.lathe("ochre", [(.22,0),(.16,.5),(.09,h)], 10, cx=x, cz=z); m.lathe("statue_dark", [(.34,h-.9),(.28,h-.45),(.05,h-.25)], 10, cx=x, cz=z+.4); bar(m, "ochre", (x,h,z), (x,h-.2,z+.42), .04)
def cross(m, mat, x, y, z, h, t=.16, ry=0):
    with m.push(x, y, z, ry): m.box(mat, 0, 0, 0, t, h, t); m.box(mat, 0, h*.60, 0, h*.62, t, t, bottom=True)

# ---------------------------------------------------------------- Jami Ul Alfar, the Red Mosque of 1909
@holy
def red_mosque(m):
    R, W, ST, CK = "rm_red", "white", "rm_stripe", "rm_check"
    def course(x, z, w, d, y, h=.34, out=.28, mat=R): m.box(mat, x, y, z, w+out*2, h, d+out*2, bottom=True); m.box(W, x, y+h, z, w+out*1.3, .12, d+out*1.3)
    def cdome(x, y, z, r, h, n=20, k=11, spike=1.):   # dome laid in red and white squares, with ribs and a horned crown
        P = swell(r, h, k); 
        for i in range(k):
            (r0, y0), (r1, y1) = P[i], P[i+1]
            for j in range(n):
                a0, a1 = 2*pi*j/n, 2*pi*(j+1)/n; mt = W if (i+j) % 2 else R; q = [(x+sin(a0)*r0,y+y0,z+cos(a0)*r0),(x+sin(a1)*r0,y+y0,z+cos(a1)*r0),(x+sin(a1)*r1,y+y1,z+cos(a1)*r1),(x+sin(a0)*r1,y+y1,z+cos(a0)*r1)]
                m.quad(mt, *q) if r1 > 1e-6 else m.tri(mt, *q[:3])
        yy = y+h*.93; m.lathe(R, [(r*.30,yy),(r*.38,yy+.12*r),(r*.22,yy+.24*r),(r*.12,yy+.46*r),(r*.20,yy+.58*r),(r*.06,yy+.74*r),(0,yy+1.25*r*spike)], 10, cx=x, cz=z)
        for j in range(6): a = 2*pi*j/6; bar(m, W, (x+sin(a)*r*.30,yy+.10*r,z+cos(a)*r*.30), (x+sin(a)*r*.46,yy+.40*r,z+cos(a)*r*.46), .035*r)
    def banded(x, z, r, y, h, n=10):   # engaged column in red and white rings
        c = .34; k = int(h/c)
        for i in range(k): m.lathe(W if i % 2 else R, [(r,y+i*h/k),(r,y+(i+1)*h/k)], n, cx=x, cz=z)
        m.box(R, x, y-.02, z, r*2.7, .3, r*2.7); m.lathe(W, [(r*1.05,y+h-.45),(r*1.5,y+h-.1),(r*1.5,y+h)], n, cx=x, cz=z)
    def win(x, y, z, w, h, ry=0, gl="glass_stain"):
        with m.push(x, y, z, ry): m.box(CK, 0, -.55, -.02, w+1.3, h+1.5, .14); window(m, 0, 0, .06, w, h, "islam", gl, R, .20, .20); m.box(R, 0, h+.62, .1, w+1.1, .22, .34, bottom=True)
    def turret(x, z, y, H, r=1.0, dome=1.35, clock=False):
        oct(m, ST, x, z, r, y, H, top=1); course(x, z, r*1.75, r*1.75, y, .3, .22); k = y+H
        m.lathe(R, [(r*1.05,k-.6),(r*1.55,k-.15),(r*1.55,k+.12),(0,k+.12)], 8, a0=22.5, a1=382.5, cx=x, cz=z)
        for a in range(8): q = 2*pi*(a+.5)/8; banded(x+sin(q)*r*1.02, z+cos(q)*r*1.02, .10*r, k+.12, 1.5*r, 6)
        oct(m, "dark", x, z, r*.72, k+.12, 1.5*r, top=1); m.lathe(R, [(r*1.2,k+.1+1.5*r),(r*1.6,k+.3+1.5*r),(r*1.1,k+.5+1.5*r),(0,k+.5+1.5*r)], 16, cx=x, cz=z); cdome(x, k+.45+1.5*r, z, dome, dome*1.35, 16, 9)
    m.box("stone", 0, 0, 0, 27, .35, 31)
    # prayer hall
    m.box(ST, 0, .35, -1.5, 21, 13.2, 22, top="roof"); [course(0, -1.5, 21, 22, y) for y in (4.9, 9.3, 13.4)]
    for z in np.linspace(-10, 7, 5): [win(sx*10.52, y, z, 1.35, 2.6, sx*90) for sx in (-1,1) for y in (1.5, 6.3)]
    for sx in (-1, 1):
        for z in np.linspace(-12.2, 9.2, 6): banded(sx*10.75, z, .34, .35, 13); m.lathe(R, [(.42,13.9),(.52,14.2),(.30,14.6)], 10, cx=sx*10.6, cz=z); cdome(sx*10.6, 14.6, z, .52, .75, 10, 5)
        for a, b in zip(np.linspace(-12.2, 9.2, 6), np.linspace(-12.2, 9.2, 6)[1:]):
            with m.push(sx*10.6, 13.9, (a+b)/2, 90): balusters(m, W, -(b-a)/2+.5, (b-a)/2-.5, 0, 0, .95, R)
    # street front: corner pavilions on clustered columns, clock tower and the tall main tower
    zf = 9.5
    for sx in (-1, 1):
        x = sx*10; m.box(CK, x, .35, zf+.6, 4.4, 9.2, 3.4); course(x, zf+.6, 4.4, 3.4, 4.9); course(x, zf+.6, 4.4, 3.4, 9.4, .5, .4)
        for q in (-1.75, -.95, .95, 1.75): banded(x+q, zf+2.55, .30, .35, 4.5); banded(x+q, zf+2.55, .30, 5.3, 4.1)
        win(x, 1.4, zf+2.32, 1.3, 2.7, 0, "door_wood"); win(x, 6.0, zf+2.32, 1.2, 2.5); m.box(ST, x, 10.0, zf+.6, 4.0, 1.5, 3.2); course(x, zf+.6, 4.0, 3.2, 11.4, .3, .3)
        P = [(2.3*cos(t), 1.5*sin(t)) for t in np.linspace(0, pi, 13)]; [m.quad(R, (x+a[0],11.7+a[1],zf+2.4),(x+a[0],11.7+a[1],zf+.8),(x+b[0],11.7+b[1],zf+.8),(x+b[0],11.7+b[1],zf+2.4)) for a, b in zip(P, P[1:])]; [m.tri(CK, (x,11.7,zf+2.4),(x+a[0],11.7+a[1],zf+2.4),(x+b[0],11.7+b[1],zf+2.4)) for a, b in zip(P, P[1:])]
        turret(x, zf+.4, 12.6, 4.6, 1.05, 1.42)
        for q in (-1.9, 1.9): m.lathe(ST, [(.42,11.7),(.42,13.4)], 8, cx=x+q, cz=zf+2.0); cdome(x+q, 13.4, zf+2.0, .58, .85, 10, 5)
    x = -3.6; m.box(CK, x, .35, zf+.4, 6.2, 14.4, 5.4); [course(x, zf+.4, 6.2, 5.4, y) for y in (4.9, 9.4)]; course(x, zf+.4, 6.2, 5.4, 14.6, .5, .45)
    for q in (-2.7, 2.7): [banded(x+q, zf+3.35, .36, y, h) for y, h in ((.35,4.5),(5.3,4.1),(9.9,4.6))]
    win(x, .9, zf+3.12, 2.1, 3.5, 0, "door_wood"); [win(x+q, 6.0, zf+3.12, 1.15, 2.6) for q in (-1.15,1.15)]; win(x, 10.7, zf+3.12, 1.5, 2.8)
    oct(m, ST, x, zf+.4, 2.75, 15.1, 5.2, top=1)
    for a in range(0, 360, 45):
        with m.push(x, 17.2, zf+.4, a): m.cyl("clock_face", 0, 0, 0, .01, .01, 4) if a % 90 else None
        with m.push(x+sin(math.radians(a))*2.77, 17.4, zf+.4+cos(math.radians(a))*2.77, a):
            if a % 90 == 0:
                with m.push(0, .4, 0, 0, 90): m.cyl("clock_face", 0, 0, 0, .95, .12, 24); m.lathe(R, [(.95,0),(1.18,.10),(.95,.2)], 24)
                m.box("dark", 0, .4, .15, .08, .72, .03); m.box("dark", .24, .36, .15, .52, .08, .03)
            else: window(m, 0, -.7, 0, .8, 2.0, "islam", "glass_teal", W, .12, .10, False)
    m.lathe(R, [(2.9,20.1),(3.5,20.5),(3.5,20.8),(2.9,21.0),(0,21.0)], 24, cx=x, cz=zf+.4); cdome(x, 21.0, zf+.4, 3.05, 4.1, 28, 14)
    [(m.lathe(ST, [(.40,15.1),(.40,17)], 8, cx=x+sx*2.8, cz=zf+.4+sz*2.4), cdome(x+sx*2.8, 17, zf+.4+sz*2.4, .56, .85, 10, 5)) for sx in (-1,1) for sz in (-1,1)]
    x = 3.8; m.box(ST, x, .35, zf+.9, 5.6, 21.6, 5.4)
    for y in (4.9, 9.4, 14.2, 18.0): course(x, zf+.9, 5.6, 5.4, y, .4, .42)
    for y in (14.7, 18.5):
        balusters(m, W, x-2.9, x+2.9, y, zf+3.95, .8, R)
        for sx in (-1,1):
            with m.push(x+sx*3.1, y, zf+.9, 90): balusters(m, W, -2.8, 2.8, 0, 0, .8, R)
    for q in (-2.55, 2.55): [banded(x+q, zf+3.75, .34, y, h) for y, h in ((.35,4.5),(5.4,4.0),(9.9,4.2))]
    win(x, .9, zf+3.62, 1.9, 3.4, 0, "door_wood"); win(x, 6.1, zf+3.62, 1.5, 2.6); win(x, 10.7, zf+3.62, 1.5, 2.8)
    for a in (0, 90, 180, 270):
        with m.push(x, 0, zf+.9, a): [window(m, q, y, 2.82, .85, 2.0, "islam", "dark", W, .13, .12, False) for q in (-1.3,0,1.3) for y in (15.3, 19.2)] if a != 180 else None
    course(x, zf+.9, 5.6, 5.4, 21.9, .5, .55); oct(m, ST, x, zf+.9, 2.5, 22.4, 3.0, top=1)
    for a in range(0, 360, 45):
        with m.push(x+sin(math.radians(a))*2.52, 23.1, zf+.9+cos(math.radians(a))*2.52, a): m.lathe(W, [(.0,0)]+[(0,0)], 3) if False else window(m, 0, 0, 0, .6, 1.5, "islam", "dark", W, .10, .09, False)
    m.lathe(R, [(2.7,25.2),(3.4,25.7),(3.4,26.0),(2.7,26.2),(0,26.2)], 24, cx=x, cz=zf+.9); cdome(x, 26.2, zf+.9, 2.85, 4.0, 26, 13, 1.25)
    [(m.lathe(ST, [(.36,22.4),(.36,24.2)], 8, cx=x+sx*2.6, cz=zf+.9+sz*2.5), cdome(x+sx*2.6, 24.2, zf+.9+sz*2.5, .52, .8, 10, 5)) for sx in (-1,1) for sz in (-1,1)]
    # domes over the hall, and the taller wing behind with its galleries
    for q, z, r in ((0,2.5,2.4),(6.4,-3,1.7)): oct(m, ST, q, z, r, 13.6, 2.4, top=1); m.lathe(R, [(r*1.05,15.8),(r*1.3,16.2),(r*1.05,16.5)], 24, cx=q, cz=z); cdome(q, 16.4, z, r*1.05, r*1.45, 22, 11)
    X0, Z0 = -5.2, -9.6; m.box(ST, X0, .35, Z0, 14.4, 21.4, 11.6, top="roof")
    for y in (13.6, 17.4): course(X0, Z0, 14.4, 11.6, y, .4, .7)
    course(X0, Z0, 14.4, 11.6, 21.4, .6, 1.1)
    for y in (14.4, 18.2):
        for q in np.linspace(-5.6, 5.6, 5): window(m, X0+q, y, Z0+5.82, 1.7, 2.4, "round", "glass_teal", W, .22, .16); m.box(W, X0+q, y-.5, Z0+6.2, 2.2, .5, .12)
        for q in np.linspace(-4, 4, 4): [window(m, X0+sx*7.22, y, Z0+q, 1.6, 2.4, "round", "glass_teal", W, .22, .16, ry=sx*90) for sx in (-1,1)]
    balusters(m, W, X0-8, X0+8, 22.0, Z0+6.6, .9, R)
    for sx in (-1,1):
        with m.push(X0+sx*8, 22, Z0, 90): balusters(m, W, -6.6, 6.6, 0, 0, .9, R)
        for z in (-6.6, 0, 6.6): m.box(ST, X0+sx*8, 22, Z0+z, .8, 1.1, .8); m.lathe(R, [(.3,23.1),(.5,23.5),(.2,23.9),(.32,24.2),(0,25.0)], 10, cx=X0+sx*8, cz=Z0+z)

# ---------------------------------------------------------------- Dewatagaha Mosque at the Town Hall
@holy
def dewatagaha(m):
    W = "mosque_white"
    def band(x, z, w, d, y): m.box(W, x, y, z, w+.7, .28, d+.7, bottom=True); m.box(W, x, y+.28, z, w+.36, .2, d+.36)
    def balcony(x, y, z, r): m.lathe(W, [(r*.95,y-.5),(r*1.45,y),(r*1.45,y+.12)], 8, a0=22.5, a1=382.5, cx=x, cz=z); [m.box(W, x+sin(a)*r*1.32, y+.12, z+cos(a)*r*1.32, .10, .6, .10) for a in np.linspace(0, 2*pi, 17)[:-1]]; m.lathe(W, [(r*1.46,y+.70),(r*1.46,y+.84),(r*1.18,y+.84),(r*1.18,y+.70),(r*1.46,y+.70)], 16, cx=x, cz=z)
    def minaret(x, z, H, r=.85, base=0, levels=(5.3,9.3), cup=1.0):
        oct(m, W, x, z, r, base, H-base, top=1); [balcony(x, y, z, r) for y in levels]; k = H; m.lathe(W, [(r*1.0,k-.6),(r*1.5,k-.1),(r*1.5,k+.1),(0,k+.1)], 16, cx=x, cz=z)
        for a in range(8): q = 2*pi*a/8; m.lathe(W, [(.09,k+.1),(.09,k+1.15)], 6, cx=x+sin(q)*r*.98, cz=z+cos(q)*r*.98)
        m.lathe("glass_teal", [(r*.62,k+.1),(r*.62,k+1.15)], 10, cx=x, cz=z); m.lathe(W, [(r*1.1,k+1.15),(r*1.4,k+1.35),(r*1.0,k+1.5),(0,k+1.5)], 16, cx=x, cz=z); P = swell(r*.80, r*1.05, 7); m.lathe("dome_gold", [(a, k+1.5+b) for a, b in P], 14, cx=x, cz=z); gilt(m, x, k+1.45+r*1.05, z, .55*cup, "statue_bronze")
    def gold_dome(x, y, z, r, drum=1.4, mat="dome_gold", ribs=16):
        m.lathe(W, [(r*1.06,y),(r*1.06,y+drum),(r*1.16,y+drum+.14),(r*1.16,y+drum+.3),(r*.98,y+drum+.42)], 32, cx=x, cz=z); [m.box(W, x+sin(a)*r*1.10, y+drum*.15, z+cos(a)*r*1.10, .14, drum*.7, .14) for a in np.linspace(0, 2*pi, 25)[:-1]]
        P = swell(r, r*1.12, 14, .06); m.lathe(mat, [(a, y+drum+.4+b) for a, b in P], 48, lambda a, t: 1+.012*abs(cos(a*ribs/2)), cx=x, cz=z); k = y+drum+.35+r*1.12; m.lathe(W, [(r*.22,k-.1),(r*.26,k+.1),(r*.12,k+.35)], 12, cx=x, cz=z); gilt(m, x, k+.3, z, .5+r*.16, "statue_bronze")
    m.box("stone", 0, 0, 0, 50, .3, 28)
    # the large prayer hall on the right with its rows of blue pointed windows
    X, w, d, Zc = 13, 22, 22, -2; H = 14.2; m.box(W, X, .3, Zc, w, H-.3, d, top="roof"); [band(X, Zc, w, d, y) for y in (4.7, 8.9, 13.6)]
    zf = Zc+d/2
    for ry, L, o, cx, cz in ((0,w,d/2,X,Zc),(90,d,w/2,X,Zc),(-90,d,w/2,X,Zc),(180,w,d/2,X,Zc)):
        with m.push(cx, 0, cz, ry):
            for g in (-1, 0, 1):
                for q in (-1.75, 0, 1.75):
                    x = g*L/3+q; window(m, x, 1.0, o, 1.25, 2.9, "islam", "door_wood" if g else "glass_teal", W, .16, .16); window(m, x, 5.9, o, 1.25, 2.4, "islam", "glass_teal", W, .18, .16); window(m, x, 10.2, o, 1.25, 2.5, "islam", "glass_teal", W, .18, .16)
                m.box(W, g*L/3, 4.55, o+.5, 5.4, .14, 1.0, bottom=True); [m.box(W, g*L/3+q, 5.55, o+.2, 1.7, .16, .4, bottom=True) for q in (-1.75,0,1.75)]
            balusters(m, W, -L/2+.6, L/2-.6, H, o-.1, .95)
    for x, z in ((X-11,zf),(X-3.7,zf+.2),(X+3.7,zf+.2),(X+11,zf),(X-11,Zc-11),(X+11,Zc-11)): minaret(x, z, 22.6 if abs(x-X) < 5 else 20.6, .95, .3)
    m.box(W, X, H, Zc-1, 9, 1.0, 9); gold_dome(X, H+1.0, Zc-1, 3.9, 1.5); [minaret(X-7.5, z, 17.4, .5, H, (), .7) for z in (Zc-7,)]
    # the shrine beside it: white dome, square tower with a gold dome, gateway
    m.box(W, -4, .3, -5.4, 12, 5.0, 13.2, top="roof"); m.box("glass_teal", -4, .3, 1.23, 11.4, 4.0, .06); m.box(W, -4, 5.0, -3.4, 12, .3, 16, bottom=True); band(-4, -4, 12, 16, 5.0); balusters(m, W, -9.8, 1.8, 5.5, 4.2, .85); m.arcade(W, -10, 2, .3, 5.2, 4.4, 5, .9); m.box("roof_metal", -4, 4.75, 6.0, 12.4, .10, 2.4, bottom=True)
    gold_dome(-1.8, 5.5, -3.5, 2.7, 2.2, W, 18); [window(m, -1.8+sin(a)*2.9, 6.1, -3.5+cos(a)*2.9, .7, 1.3, "islam", "glass_teal", W, .1, .08, False, False, ry=math.degrees(a)) for a in np.linspace(0, 2*pi, 13)[:-1]]
    tx, tz = -7.4, 1.2; m.box(W, tx, .3, tz, 4.8, 11.4, 4.8); [band(tx, tz, 4.8, 4.8, y) for y in (5.0, 8.2, 11.3)]
    for a in (0, 90, 180, 270):
        with m.push(tx, 0, tz, a): [window(m, 0, y, 2.4, 1.1, 1.7, "islam", "glass_teal", W, .16, .14) for y in (5.9, 9.1)]; balusters(m, W, -2.2, 2.2, 11.8, 2.4, .7, step=.36)
    gold_dome(tx, 11.8, tz, 1.75, .7); [(m.lathe(W, [(.26,11.8),(.26,13.1),(.4,13.25),(.24,13.4)], 8, cx=tx+sx*2.3, cz=tz+sz*2.3), m.lathe("dome_gold", [(a, 13.4+b) for a, b in swell(.30, .42, 5)], 10, cx=tx+sx*2.3, cz=tz+sz*2.3)) for sx in (-1,1) for sz in (-1,1)]
    gx = -13; m.box(W, gx, .3, 4.2, 6.2, 5.4, 1.4); window(m, gx, .3, 4.92, 2.5, 3.8, "islam", "dark", W, .35, .25, False, False); band(gx, 4.2, 6.2, 1.4, 5.6); m.box("green_paint", gx, 4.75, 4.94, 4.2, .5, .05); [(m.lathe(W, [(.45,.3),(.40,6.6),(.62,6.8)], 10, cx=gx+q, cz=4.6), m.lathe(W, [(a, 6.8+b) for a, b in swell(.55, .8, 6)], 14, cx=gx+q, cz=4.6)) for q in (-3.1,3.1)]
    m.lathe(W, [(1.0,6.1),(1.0,6.5)]+[(a, 6.5+b) for a, b in swell(1.0, 1.3, 8)], 18, cx=gx, cz=4.2); gilt(m, gx, 7.7, 4.2, .5)
    # the older hall on the left with one gold dome and slim minarets
    X = -20; m.box(W, X, .3, -2, 9, 9.2, 13, top="roof"); [band(X, -2, 9, 13, y) for y in (4.6, 9.2)]; balusters(m, W, X-4.3, X+4.3, 9.7, 4.4, .85)
    for ry, L, o in ((0,9,6.5),(-90,13,4.5),(90,13,4.5)):
        with m.push(X, 0, -2, ry): [window(m, q, y, o, 1.2, 2.5, "islam", "glass_teal", W, .16, .15) for q in np.linspace(-L/2+1.6, L/2-1.6, 3 if L < 10 else 4) for y in (1.2, 5.8)]
    gold_dome(X, 9.7, -2, 2.9, 1.3); [minaret(X+sx*4.5, z, h, .62, .3, (9.3,), .8) for sx, z, h in ((-1,4.5,14.6),(1,4.5,14.6),(-1,-8.5,14.6),(1,-8.5,13))]
    for x in np.arange(-24, 25, 4.0): m.box("chrome", x, .3, 13.2, .08, 1.0, .08) if abs(x+13) > 3 else None

# ---------------------------------------------------------------- Seema Malaka on the Beira Lake
@holy
def seema_malaka(m):
    WD, BL = "wood_dark", "tile_blue"
    def wall(x, z, w, d, y=1.9):   # white retaining wall with a row of small lotus petals
        m.box("church_white", x, -1.6, z, w, y+1.6, d, top="pave_dark"); m.box("concrete", x, -.35, z, w+1.0, .35, d+1.0)
        for sz in (-1,1):
            for q in np.arange(-w/2+.1, w/2+.3, .45): m.lathe("church_white", [(.14,0),(.16,.14),(0,.34)], 6, cx=x+q, cz=z+sz*(d/2+.36))
            for q in np.arange(-d/2+.1, d/2+.3, .45): m.lathe("church_white", [(.14,0),(.16,.14),(0,.34)], 6, cx=x+sz*(w/2+.36), cz=z+q)
    def pavilion(x, z, w, y, h, rh, over, solid=False):
        m.box("stone", x, y, z, w, .35, w); P = [(x+a*w/2*.92, z+b*w/2*.92) for a in (-1,-.34,.34,1) for b in (-1,-.34,.34,1) if max(abs(a),abs(b)) == 1]
        for px, pz in P: m.box(WD, px, y+.35, pz, .34, h-.35, .34); ux, uz = (px-x)/(w/2), (pz-z)/(w/2); bar(m, WD, (px, y+h*.55, pz), (px+ux*over*.75, y+h-.05, pz+uz*over*.75), .09)
        for ry in (0, 90, 180, 270):   # timber lattice walls, open enough to look through
            with m.push(x, 0, z, ry):
                o = w/2*.92; m.box(WD, 0, y+h-.35, o, w*.95, .35, .30, bottom=True)
                if solid: m.box("church_white", 0, y+.35, o, w*.9, 1.0, .2); m.box(WD, 0, y+1.35, o, w*.9, h-1.7, .12)
                for a, b in ((-.92,-.32),(-.30,.30),(.32,.92)):
                    if ry == 0 and a == -.30 and not solid: continue
                    x0, x1 = a*w/2, b*w/2; [m.box(WD, q, y+.35, o, .07, h-.7, .07) for q in np.arange(x0+.1, x1, .24)]; [m.box(WD, (x0+x1)/2, y+t*h, o, x1-x0, .10, .11, bottom=True) for t in (.14,.38,.66)]
        roofc(m, BL, x, y+h, z, w, w, rh, over)
    # main platform
    wall(0, 0, 27, 27); pavilion(0, -1, 15.5, 1.9, 4.5, 5.6, 2.9); m.box("statue_dark", 0, 2.25, -5, 3.2, .8, 2.2)
    with m.push(0, 3.05, -5, sc=1.0): S.place(m, "dhyana_flame", "gold_leaf", 14000)
    # seated images along the edge, looking out over the water
    for ry, skip in ((0, 3.4), (90, -1), (-90, -1), (180, -1)):
        with m.push(0, 0, 0, ry):
            for q in np.arange(-11.6, 11.7, 2.32):
                if abs(q) < skip: continue
                with m.push(q, 1.9, 12.4): m.box("statue_dark", 0, 0, 0, 1.55, .22, 1.0); m.lathe("statue_bronze", [(.80,.22),(.92,.34),(.80,.48),(.0,.48)], 14, lambda a, t: 1+.05*cos(a*12))
                with m.push(q, 2.36, 12.4, sc=.66): S.place(m, "dhyana_flame" if int(round(q*10)) % 3 else "earth", "statue_bronze", 3600)
    # steps with guard stones and lions
    m.stairs("stone", 0, 0, 14.6, 4.2, 1.9, 3.0, 8)
    for sx in (-1, 1):
        m.box("church_white", sx*2.6, -.2, 14.6, .7, 1.6, 3.0); m.box("stone", sx*2.7, 0, 16.3, .85, .9, .85)
        with m.push(sx*2.7, .9, 16.3, sc=.95): S.place(m, "lion", "statue_white", 9000)
        m.lathe("statue_stone", [(.42,1.9),(.42,2.7),(.3,3.0),(0,3.1)], 12, cx=sx*2.4, cz=13.0)
    # timber jetty from the shore with the reclining image
    for x, z, w, d in ((0,19.6,9.5,8.0),(0,29.5,5.2,14.0),(0,38,8,4)):
        m.box("deck_wood", x, -.45, z, w, .42, d, bottom=True); m.box("statue_dark", x, -.75, z, w+.12, .42, d+.12, bottom=True); [m.box("dark", x-w/2+.0+i*.0, -.02, z-d/2+(i+.5)*.36, w, .012, .035) for i in range(int(d/.36))]
    m.box("church_white", 0, 0, 20.2, 5.4, .55, 3.0); m.box("marble", 0, .55, 20.2, 5.0, .12, 2.6)
    for sx in (-1, 1):
        for z in (18.9, 21.5): m.box("brass", sx*2.45, .6, z, .12, .85, .12)
        m.box("brass", sx*2.45, 1.3, 20.2, .10, .10, 2.6, bottom=True)
    for z in (18.9, 21.5): m.box("brass", 0, 1.3, z, 5.0, .10, .10, bottom=True); m.box("brass", 0, .95, z, 5.0, .06, .06, bottom=True)
    with m.push(0, .72, 20.1, sc=.92): S.parts(m, "reclining", 26000, [("hair_dark", hair_lying), ("statue_white", lambda c: (c[:,0]+.35*(c[:,1]-.3) < -.815) | (c[:,0] > 1.93) | ((c[:,0] > .40) & (c[:,1] > .47) & (c[:,0] < .80))), ("robe_yellow", None)])
    # north pavilion standing on piles, and the platform of the Bodhi tree
    x = 25; m.box("deck_wood", x, .55, -2, 12.4, .35, 12.4, bottom=True); [m.box("concrete", x+a, -2, -2+b, .7, 2.6, .7) for a in (-4.6,-1.5,1.5,4.6) for b in (-4.6,-1.5,1.5,4.6)]; pavilion(x, -2, 7.6, .9, 3.9, 3.1, 1.7, True); m.box("deck_wood", 16.5, .85, -2, 6.5, .2, 1.8, bottom=True)
    x = -25; wall(x, -1, 17, 17, 1.5); m.box("deck_wood", -15, 1.4, -1, 5, .2, 2.2, bottom=True); m.box("church_white", x, 1.5, -1, 6.4, 1.1, 6.4); bo_tree(m, x, 2.5, -1, 6.6, 11, 4)
    for a in range(4):
        with m.push(x, 0, -1, a*90):
            with m.push(0, 2.6, 2.75): m.box("statue_stone", 0, 0, 0, 2.2, .3, 1.1)
            with m.push(0, 2.9, 2.75, sc=.62): S.place(m, "dhyana", "statue_stone", 7000)
            pavilion(6.1, 6.1, 2.6, 1.5, 2.5, 1.5, .7, True)
            for q in np.arange(-3.6, 3.7, 2.4):
                with m.push(q, 1.5, 7.6, sc=.5): m.box("statue_dark", 0, 0, 0, 2.1, .4, 1.5)
                with m.push(q, 1.7, 7.6, sc=.5): S.place(m, "dhyana_flame", "statue_bronze", 1500)

# ---------------------------------------------------------------- Gangaramaya Temple, Hunupitiya
@holy
def gangaramaya(m):
    W = "church_white"; m.box("stone", 0, 0, 0, 46, .3, 46)
    # image house on the left: ochre walls with heavy mouldings under a tall blue roof
    x, z = -13, 3; m.box("ochre", x, .3, z, 15.5, 7.2, 17); m.box("ochre_dark", x, .3, z, 16.1, .9, 17.6); m.box("ochre", x, 1.2, z, 15.9, .35, 17.4)
    for k in range(4): m.box("ochre", x, 4.9+k*.52, z, 15.8+k*.55, .30, 17.3+k*.55, bottom=True)
    for ry, L, o in ((0,15.5,8.5),(90,17,7.75),(-90,17,7.75),(180,15.5,8.5)):
        with m.push(x, 0, z, ry):
            for q in np.linspace(-L/2+1.9, L/2-1.9, 5):
                if ry == 0 and abs(q) < .5: window(m, 0, .9, o, 2.0, 3.5, "round", "door_wood", "gold_leaf", .3, .25, True, False); continue
                m.box("ochre_dark", q, 1.8, o, 1.8, 2.5, .14); m.box("gold_leaf", q, 1.8, o+.05, 2.05, .12, .2, bottom=True); m.box("gold_leaf", q, 4.2, o+.05, 2.05, .12, .2, bottom=True); 
                with m.push(q, 1.95, o+.14, sc=.98): m.stack[-1] = m.stack[-1] @ np.diag([1.25,1.55,.55,1]); S.parts(m, "deity%d" % (int(q*7) % 3), 3000, "gold_leaf")
            for q in np.linspace(-L/2, L/2, 6): m.lathe("ochre", [(.34,1.5),(.27,1.9),(.24,4.4),(.40,4.8)], 12, cx=q, cz=o+.15)
            for q in np.linspace(-L/2+.4, L/2-.4, 22): m.lathe("gold_leaf", [(.05,7.1),(.13,7.2),(.0,7.5)], 6, cx=q, cz=o+.9)
    roofc(m, "tile_blue", x, 7.4, z, 15.5, 17, 7.6, 2.6)
    # white entrance hall with a round arch and gilded, stepped gables
    x, z = 3.5, 7; m.box(W, x, .3, z, 13, 8.2, 10, top="roof"); [m.box(W, x, y, z, 13.6, .3, 10.6, bottom=True) for y in (4.4, 8.3)]; o = z+5
    window(m, x, .3, o, 3.2, 3.8, "round", "dark", W, .45, .3, False, False); [m.columns(W, [(x+sx*2.3, o+.5)], .3, 4.0, .28, 14) for sx in (-1,1)]
    for q in (-4.6, 4.6): window(m, x+q, 1.3, o, 1.5, 2.4, "round", "glass_teal", W, .2, .16)
    for q in (-4.4, -1.5, 1.5, 4.4): window(m, x+q, 5.1, o, 1.5, 2.3, "round", "glass_teal", W, .2, .16); balusters(m, W, x+q-.9, x+q+.9, 5.0, o+.3, .8, step=.3)
    m.box("ochre_dark", x, 8.6, z, 13.4, .25, 11)
    for k, (w, y) in enumerate(((13.6,8.8),(9.4,10.4),(5.4,12.0))):   # tiers of gilded gables with flame edges
        a = w/2; hh = 2.5; [m.quad("tile_red", (x+s*a,y,z+5.6),(x+s*a,y,z-5.6),(x,y+hh,z-5.6),(x,y+hh,z+5.6)) if s > 0 else m.quad("tile_red", (x-a,y,z-5.6),(x-a,y,z+5.6),(x,y+hh,z+5.6),(x,y+hh,z-5.6)) for s in (-1,1)]
        for zz, s in ((z+5.5,1),(z-5.5,-1)): q = [(x-a,y,zz),(x+a,y,zz),(x,y+hh,zz)]; m.tri("ochre_dark", *(q if s > 0 else q[::-1]))
        for s in (-1, 1):
            bar(m, "gold_leaf", (x+s*a*1.06,y-.1,z+5.7), (x,y+hh+.1,z+5.7), .17)
            for t in np.linspace(.03, .97, int(w*1.6)): px, py = x+s*a*(1-t), y+hh*t; m.lathe("gold_leaf", [(.10,py+.1),(.13,py+.28),(0,py+.75)], 5, cx=px, cz=z+5.7)
            m.lathe("gold_leaf", [(.12,y-.1),(.16,y+.35),(0,y+1.3)], 6, cx=x+s*a*1.06, cz=z+5.7)
    m.lathe("gold_leaf", [(.4,14.2),(.55,14.7),(.25,15.3),(.38,15.8),(0,17.6)], 12, cx=x, cz=z)
    # stupa with the standing image at its side
    x, z = 13, -11; m.lathe(W, [(7.6,.3),(7.6,1.5),(7.0,1.6),(7.0,2.6),(6.5,2.7),(6.5,3.4),(6.1,3.5),(6.1,4.2),(5.3,4.3)], 64, cx=x, cz=z); P = [(5.3*(1-(1-sin(t))*0-(1-cos(t))*0)*cos(t*.0) if False else 5.3*max(0., 1-(t/1.5708)**3.0)**.62, 4.3+6.4*sin(t)) for t in np.linspace(0, 1.5708*.965, 16)]; m.lathe(W, P+[(0,10.7)], 56, cx=x, cz=z)
    m.box(W, x, 10.4, z, 2.9, 1.7, 2.9); m.box(W, x, 12.1, z, 3.3, .25, 3.3, bottom=True); m.lathe("gold_leaf", [(.55,10.9+.0),(.55,10.9)], 8, cx=x, cz=z+1.5); spire(m, W, x, 12.3, z, 1.15, 5.2)
    m.box("granite", x-2.5, .3, z+8.6, 2.0, 1.2, 2.0)
    with m.push(x-2.5, 1.5, z+8.6, sc=1.0): S.place(m, "standing", "statue_bronze", 24000)
    for a in range(4):
        with m.push(x, 0, z, a*90): m.box(W, 0, 2.6, 6.6, 2.6, 2.8, 1.6); window(m, 0, 2.9, 7.4, 1.3, 1.9, "round", "gold_leaf", W, .2, .15, False)
    # the terrace of images: rising steps with rows of stone Buddhas and bell shaped stupas
    x, z = -11, -14.5
    for k in range(5):
        y0 = .3+k*.95; m.box("statue_stone", x, y0, z-k*1.0, 19, .95, 11-2*k*1.0, bottom=False)
        for i, q in enumerate(np.arange(-8.6, 8.7, 1.72)):
            zz = z+(11-2*k)/2-k*1.0-.55
            if (i+k) % 3 == 1: m.lathe("statue_stone", [(.62,y0+.95),(.62,y0+1.15),(.52,y0+1.2),(.50,y0+1.6),(.34,y0+2.0),(.14,y0+2.15),(.14,y0+2.35),(.05,y0+2.9),(0,y0+3.1)], 12, cx=x+q, cz=zz)
            else:
                m.box("statue_stone", x+q, y0+.95, zz, 1.2, .14, .8)
                with m.push(x+q, y0+1.09, zz, sc=.54): S.place(m, "dhyana_flame" if k else "earth", "statue_stone", 1800)
    # Bodhi tree on its walled terrace, front wall with maroon panels, robed bronze figures and bell lamps
    m.lathe(W, [(4.0,.3),(4.0,1.6),(3.7,1.7),(0,1.7)], 24, cx=17, cz=5); bo_tree(m, 17, 1.6, 5, 6.2, 11.5, 9)
    for a in (0, 90, 270):
        with m.push(17, 0, 5, a): 
            with m.push(0, 1.7, 2.9, sc=.6): S.place(m, "dhyana", "statue_white", 7000)
    for x0, x1 in ((-22.5,-2.2),(9.2,22.5)):
        n = int((x1-x0)/3.2)
        for i in range(n): c = x0+(i+.5)*(x1-x0)/n; m.box(W, c, .3, 21.8, (x1-x0)/n-.8, 1.3, .35); m.box("ochre_dark", c, .55, 21.99, (x1-x0)/n-1.4, .75, .06)
        for i in range(n+1): c = x0+i*(x1-x0)/n; m.box(W, c, .3, 21.8, .95, 1.8, .95); m.box("ochre_dark", c, .8, 21.8, 1.0, .5, 1.0); m.lathe(W, [(.55,2.1),(.62,2.25),(.34,2.4),(.42,2.7),(.30,3.0),(.10,3.15),(0,3.7)], 14, cx=c, cz=21.8)
    for q in (-9.5, -6.8):
        m.box("granite", q, 1.6, 20.9, 1.3, .8, 1.3)
        with m.push(q, 2.4, 20.9, sc=1.1): S.place(m, "robed", "statue_dark", 14000)
    [lamp_post(m, q, 20.4, 5.2) for q in (-12, -3.6, 11)]

# ---------------------------------------------------------------- the Samadhi image of Viharamahadevi Park, cast in brass in 1972, 15 feet tall
def flare(m, mat, z, y0, w0, d0, y1, w1, d1):   # a band of stone whose faces lean in or out
    a = [(-w0/2,y0,z+d0/2),(w0/2,y0,z+d0/2),(w0/2,y0,z-d0/2),(-w0/2,y0,z-d0/2)]; b = [(-w1/2,y1,z+d1/2),(w1/2,y1,z+d1/2),(w1/2,y1,z-d1/2),(-w1/2,y1,z-d1/2)]
    for k in range(4): m.quad(mat, a[k], a[(k+1)%4], b[(k+1)%4], b[k])
    m.quad(mat, *b); m.quad(mat, *a[::-1])
@holy
def park_buddha(m):
    """the brass Samadhi statue opposite the Town Hall. sizes are measured from photographs, scaled by its 15 feet"""
    L, D, z = "park_stone", "park_brown", -3.0; dd = 1.35   # light stone, dark bands, middle, and how much narrower the depth is
    m.box("pave_light", 0, 0, 2.2, 24, .22, 23)
    m.box(L, 0, .2, z, 10.8, .22, 10.8-dd); m.box(L, 0, .42, z, 9.7, .22, 9.7-dd); flare(m, L, z, .64, 8.6, 8.6-dd, 1.06, 7.4, 7.4-dd)
    flare(m, D, z, 1.06, 6.7, 6.7-dd, 1.58, 7.4, 7.4-dd); flare(m, L, z, 1.58, 7.7, 7.7-dd, 1.84, 6.9, 6.9-dd); m.box(L, 0, 1.84, z, 6.7, .14, 6.7-dd)
    y, w, d = 1.98, 5.9, 5.9-dd; m.box(D, 0, y, z, w-.24, .96, d-.24)
    for ry, W, o in ((0,w,d/2),(180,w,d/2),(90,d,w/2),(-90,d,w/2)):   # three courses of stone, dark slots and a golden elephant in the middle
        with m.push(0, y, z, ry):
            gap = .36; e = W/2-.95; P = [(-W/2, -e-.13), (-e+.13, -gap), (gap, e-.13), (e+.13, W/2)]
            for a, b in P:
                for k in range(3): m.box(L, (a+b)/2, k*.32+.012, o-.10, b-a, .296, .20)
            m.box("dark", 0, 0, o-.13, gap*2, .96, .04)
            with m.push(0, .52, o-.05, sc=(.40,.52,.46)): S.parts(m, "elephant", 9000, "brass_gold")
    for sx in (-1, 1):
        for sz in (-1, 1):   # elephants looking out from the four corners
            with m.push(sx*(w/2-.06), y+.52, z+sz*(d/2-.06), sx*(45 if sz > 0 else 135), sc=(.40,.52,.46)): S.parts(m, "elephant", 6000, "brass_gold")
    m.box(L, 0, 2.94, z, 6.2, .22, 6.2-dd, bottom=True); flare(m, L, z, 3.16, 6.05, 6.05-dd, 3.54, 5.2, 5.2-dd)
    m.box(D, 0, 3.54, z, 5.10, .40, 5.10-dd); m.box(D, 0, 3.94, z, 5.42, .09, 5.42-dd, bottom=True); m.box(D, 0, 4.03, z, 5.02, .13, 5.02-dd, bottom=True)
    with m.push(0, 4.16, z-.32, sc=2.225): S.parts(m, "park", 84000, [("hair_dark", S.park_hair), ("brass_gold", None)])
    m.box("altar_stone", 0, .22, 2.55, 4.1, 1.12, .95); m.box(L, 0, 1.34, 2.55, 4.3, .09, 1.10, bottom=True)   # the offering table and its flower stand
    m.box("sandstone", -2.75, .22, 2.45, .9, .62, .7); m.box("sandstone", -2.80, .84, 2.35, .7, .28, .5)
    for i in range(11): m.dome(("flower_pink","statue_white","flower_yellow")[i % 3], -1.75+i*.35, 1.43, 2.55+.18*(-1)**i, .13, .11, 8, 4)
    for sx in (-1.75, 1.75): m.lathe("brass", [(.12,1.43),(.05,1.47),(.035,1.72),(.11,1.76),(.09,1.80),(0,1.79)], 14, cx=sx, cz=2.30)
    def urn(x, y, z, s=1): m.box("sandstone", x, y-.02, z, .95*s, .10, .95*s); m.lathe("sandstone", [(.40*s,y+.08),(.36*s,y+.16*s),(.62*s,y+.22*s),(.90*s,y+.36*s),(.97*s,y+.52*s),(.88*s,y+.68*s),(.66*s,y+.76*s),(.72*s,y+.88*s),(.60*s,y+.90*s),(.54*s,y+.78*s),(0,y+.78*s)], 32, cx=x, cz=z)
    def bowl(x, z): m.box("park_stone", x, .2, z, 1.3, .16, 1.3); m.lathe("bowl_grey", [(.42,.36),(.46,.46),(.70,.62),(1.02,1.02),(1.14,1.36),(1.18,1.50),(1.06,1.50),(.98,1.34),(0,1.30)], 40, cx=x, cz=z)
    for sx in (-1, 1):
        m.box("sandstone", sx*3.3, .2, 8.4, .62, .52, 7.6); m.box("park_stone", sx*3.3, .72, 8.4, .86, .12, 7.8, bottom=True); [urn(sx*3.3, .84, q, .82) for q in (4.9, 11.9)]
        m.box("sandstone", sx*7.6, .2, 13.0, 8.2, .52, .62); m.box("park_stone", sx*7.6, .72, 13.0, 8.4, .12, .86, bottom=True); urn(sx*11.4, .84, 13.0, .82); m.box("lawn", sx*7.7, .2, 8.6, 7.8, .10, 7.9); bowl(sx*8.2, .6)
    # the long reflecting pool behind the statue, with a rounded far end, brick walks and four small fountains
    a, b, h = -12.0, -88.0, 5.2; T = np.linspace(0, pi, 25); arc = [(h*.78*cos(t), b-h*.62*sin(t)) for t in T]
    m.box("pool_floor", 0, .02, (a+b)/2, 2*h, .03, a-b)
    m.quad("pool_water", (-h,.24,a),(h,.24,a),(h,.24,b),(-h,.24,b))
    for p, q in zip(arc, arc[1:]): m.tri("pool_water", (0,.24,b), (p[0],.24,p[1]), (q[0],.24,q[1])); m.tri("pool_floor", (0,.05,b), (p[0],.05,p[1]), (q[0],.05,q[1]))
    for sx in (-1, 1):
        m.box("pool_kerb", sx*(h+.22), 0, (a+b)/2, .44, .40, a-b); m.box("brick_walk", sx*(h+2.5), 0, (a+b)/2-1, 4.1, .16, a-b+8); m.box("park_stone", sx*(h+4.65), 0, (a+b)/2-1, .22, .24, a-b+8); m.box("park_stone", sx*(h*.89+.2), 0, b-.2, h*.22+.5, .46, .7)
    m.box("pool_kerb", 0, 0, a+.22, 2*h+.88, .40, .44)
    for r0, r1, y0, mt in ((1.0,1.16,.46,"park_stone"),(1.16,1.36,.30,"park_stone")):
        for p, q in zip(arc, arc[1:]):
            f = lambda v, r, yy: (v[0]*r, yy, b+(v[1]-b)*r); m.quad(mt, f(p,r0,y0), f(p,r1,y0), f(q,r1,y0), f(q,r0,y0)); m.quad(mt, f(p,r1,0), f(q,r1,0), f(q,r1,y0), f(p,r1,y0)); m.quad(mt, f(p,r0,0), f(p,r0,y0), f(q,r0,y0), f(q,r0,0))
    m.box("brick_walk", 0, 0, b-6.6, 18.4, .14, 6.4)
    for q in (-24, -42, -60, -78): m.lathe("bowl_grey", [(.30,.03),(.22,.30),(.55,.46),(.62,.58),(.52,.58),(0,.50)], 18, cx=0, cz=q); m.lathe("spray", [(.03,.5),(.035,1.5),(.0,1.62)], 8, cx=0, cz=q)

# ---------------------------------------------------------------- kovils
def gopuram(m, x, z, y, w0, w1, d0, d1, tiers, H, pal, seed=3, dens=.92, tris=230):
    """gateway tower. pal: body, ledge, trim, skins, cloths"""
    g = np.random.default_rng(seed); h = H/(tiers+.0); hs = [h*(1.18-.36*k/(tiers-1)) for k in range(tiers)]; f = H/sum(hs); hs = [q*f for q in hs]
    for k in range(tiers):
        t, t2 = k/tiers, (k+1)/tiers; w, d = w0+(w1-w0)*t, d0+(d1-d0)*t; hh = hs[k]; m.box(pal["body"], x, y, z, w-1.0, hh, d-1.0); m.box(pal["ledge"], x, y, z, w, .11, d, bottom=True); m.box(pal["trim"], x, y+.16, z, w-.35, .14, d-.35); m.box(pal["trim"], x, y+hh-.34, z, w-.55, .13, d-.55, bottom=True); m.box(pal["ledge"], x, y+hh-.13, z, w-.30, .13, d-.30, bottom=True); m.box(pal["trim"], x, y+hh-.24, z, w-.42, .11, d-.42, bottom=True)
        for ry, L, o in ((0,w,d/2),(180,w,d/2),(90,d,w/2),(-90,d,w/2)):
            with m.push(x, y, z, ry):
                front = abs(ry) in (0, 180); ow = .55+.10*(w/w0)
                if front: m.box("dark", 0, .35, o-.52, ow*1.7, hh*.60, .06); m.box(pal["trim"], 0, .35+hh*.60, o-.42, ow*2.3, .14, .3, bottom=True); [m.lathe(pal["ledge"], [(.10,.3),(.08,.35+hh*.6)], 6, cx=s*ow, cz=o-.40) for s in (-1,1)]
                n = max(2, int(L*dens/.70)); fh = hh*.62/1.3
                for i in range(n):
                    q = ((i+.5)/n-.5)*(L-.5)
                    if front and abs(q) < ow+.10: continue
                    s = fh*g.uniform(.88, 1.12); n3 = "deity%d" % g.integers(3); q3 = max(tris, 1500) if ry == 0 and k == 0 else max(tris, 800) if ry == 0 and k == 1 else tris if ry == 0 else 150 if ry == 180 else 240; ck = pal["cloth"][g.integers(len(pal["cloth"]))]; sk = pal["skin"][g.integers(len(pal["skin"]))]; cr = pal["crown"]
                    with m.push(q, .30, o-.36+.06*g.random(), g.uniform(-14, 14), sc=(s*1.12, s, s)): S.parts(m, n3, q3, [(ck, lambda c: c[:,1] < .465), (sk, lambda c: c[:,1] < 1.05), (cr, None)])
                if front:
                    for s in (-1, 1):
                        with m.push(s*(ow+.42), .30, o-.22, sc=fh*.66): S.parts(m, "guardian", 4000 if k == 0 and ry == 0 else 1200 if ry == 0 else 500, [(pal["cloth"][0], lambda c: (c[:,1] < 1.16) & (c[:,1] > .62)), (pal["crown"], lambda c: c[:,1] > 2.21), (pal["skin"][0], None)])
                for i in range(max(3, int(L/1.15))):   # little vaulted shrines along each ledge
                    q = ((i+.5)/max(3, int(L/1.15))-.5)*(L-.9); r = .30; T = np.linspace(0, pi, 7); P = [(q+r*cos(a), hh+r*1.15*sin(a)) for a in T]; mt = pal["cloth"][(i+k) % len(pal["cloth"])] if (i+k) % 2 else pal["trim"]
                    for a, b in zip(P, P[1:]): m.quad(pal["ledge"], (a[0],a[1],o-.42),(a[0],a[1],o-.95),(b[0],b[1],o-.95),(b[0],b[1],o-.42)); m.tri(mt, (q,hh,o-.42),(a[0],a[1],o-.42),(b[0],b[1],o-.42))
                    m.lathe(pal["crown"], [(.07,hh+r*1.12),(.09,hh+r*1.4),(0,hh+r*1.9)], 5, cx=q, cz=o-.66)
        y += hh
    # vaulted crown with horseshoe ends, horned heads and a row of pots
    w, d = w1*1.02, d1*.92; r = d*.52; T = np.linspace(-.18, pi+.18, 17); P = [(r*cos(a), y+.25+r*1.12*(sin(a)+.18)) for a in T]; m.box(pal["ledge"], x, y-.02, z, w+.25, .30, d+.25, bottom=True)
    for a, b in zip(P, P[1:]): m.quad(pal["body"], (x+w/2,a[1],z+a[0]),(x+w/2,b[1],z+b[0]),(x-w/2,b[1],z+b[0]),(x-w/2,a[1],z+a[0])); 
    for q in np.linspace(-w/2, w/2, 9): [m.quad(pal["trim"], (x+q+.05,a[1]+.04,z+a[0]*1.03),(x+q+.05,b[1]+.04,z+b[0]*1.03),(x+q-.05,b[1]+.04,z+b[0]*1.03),(x+q-.05,a[1]+.04,z+a[0]*1.03)) for a, b in zip(P, P[1:])]
    top = max(p[1] for p in P); cy = y+.25+r*.5
    for s in (-1, 1):
        e = x+s*(w/2+.02); [m.tri(pal["cloth"][0], (e,cy,z),(e,(a if s < 0 else b)[1],z+(a if s < 0 else b)[0]),(e,(b if s < 0 else a)[1],z+(b if s < 0 else a)[0])) for a, b in zip(P, P[1:])]; bar(m, pal["ledge"], (e,top-.25,z), (e+s*.35,top+.85,z), .13, 6); bar(m, pal["ledge"], (e+s*.35,top+.85,z), (e-s*.10,top+1.25,z), .09, 6); m.push(e, cy-.35*r, z, sc=(.55*r,.62*r,.5)); S.parts(m, "deity1", 500, pal["skin"][0]); m.stack.pop()
    with m.push(x, 0, z):
        for s in (1, -1): m.lathe(pal["trim"], [(.0,cy)]*2, 4) if False else None; q = outline("round", w*.34, r*1.2); 
        with m.push(0, y+.30, d*.52): panel(m, pal["cloth"][0], 0, 0, 0, q, .02); frame(m, pal["ledge"], 0, 0, 0, q, .14, .12)
        with m.push(0, y+.34, d*.52+.14, sc=r*.62): S.parts(m, "deity1", 1500, [(pal["cloth"][-1], lambda c: c[:,1] < .465), (pal["crown"], lambda c: c[:,1] > 1.05), (pal["skin"][0], None)])
    n = 2*tiers-3 if tiers > 5 else 7
    for q in np.linspace(-w/2*.88, w/2*.88, n): m.lathe(pal["kalasa"], [(.10,top-.02),(.21,top+.20),(.07,top+.40),(.12,top+.52),(0,top+.98)], 8, cx=x+q, cz=z)
    return top
def stripes(m, x, z, w, d, y, h, c=.42, a="brick_red", b="white"):
    k = int(round(h/c)); [m.box(a if i % 2 else b, x, y+i*h/k, z, w, h/k, d) for i in range(k)]
def vimana(m, x, z, y, w, H, pal, seed): top = gopuram(m, x, z, y, w, w*.45, w, w*.45, 3, H*.68, pal, seed, .8, 160); return top
@holy
def murugan_kovil(m):
    """Sri Sivasubramania Swami Kovil on Kew Road: blue gate wall, ochre tower of six storeys, clock and bell towers"""
    B, K = "kovil_blue", "kovil_sky"; pal = dict(body="kovil_ochre", ledge=K, trim="kovil_ochre", skin=["skin_fig","skin_fig","kovil_ochre"], cloth=["kovil_ochre","fig_a","skin_fig","kovil_sky","fig_c"], crown="kovil_ochre", kalasa="statue_dark")
    m.box("stone", 0, 0, 0, 27, .35, 34); zf = 11
    m.box(B, 0, .35, zf, 26, 4.6, 5.6); [m.box(K, 0, y, zf, 26.5, .22, 6.1, bottom=True) for y in (1.3, 4.95)]; m.box(B, 0, 5.15, zf, 26.2, .35, 5.8)
    m.box(B, 0, .35, zf+.5, 11.6, 5.4, 6.4); [m.box(q, 0, y, zf+.5, w, h, d, bottom=True) for q, y, w, h, d in ((K,5.1,12.0,.25,6.8),("kovil_ochre",5.4,12.6,.35,7.2),(K,5.75,12.2,.25,6.9),("kovil_ochre",6.0,12.5,.3,7.1))]
    f = zf+3.7; m.box("statue_dark", 0, .35, f+.02, 3.5, 4.5, .08); [m.box("steel", q, .35, f+.12, .06, 4.4, .05) for q in np.arange(-1.6, 1.61, .23)]; [m.box("brick_red", sx*.85, 1.7, f+.18, .75, 2.0, .05) for sx in (-1,1)]; [m.lathe("white", [(.2,0),(.2,.02)], 4) for _ in ()]
    m.box("kovil_ochre", 0, 4.85, f+.1, 4.2, .4, .35, bottom=True)
    for sx in (-1, 1):
        m.box(K, sx*2.75, .35, f+.35, 1.5, .9, 1.0)
        with m.push(sx*2.75, 1.25, f+.45, sc=(sx*1.35, 1.35, 1.35)): S.parts(m, "guardian", 16000, [("fig_a", lambda c: (c[:,1] < 1.13) & (c[:,1] > .62) & (np.abs(c[:,0]) < .42)), ("kovil_yellow", None)])
        for q in (5.0, 8.6, 11.6):
            window(m, sx*q, 1.55, zf+2.82 if q > 6 else f+.02, 1.5, 2.2, "round", B, "fig_b", .16, .10, False, False)
        [m.box("dark", sx*6.9+j*.22, 2.6, zf+2.84, .10, .7, .03) for j in range(-2, 3)]
        # clock tower on the left, bell tower on the right
        X = sx*8.7; y = 5.5
        for k, (hh, w) in enumerate(((3.9,4.3),(4.0,4.1))):
            m.box(B if k == 0 else K, X, y, zf, w, hh, w); m.box(K, X, y+hh-.3, zf, w+.7, .3, w+.7, bottom=True); m.box("kovil_ochre", X, y+hh, zf, w+.35, .2, w+.35)
            for a in (0, 90, 180, 270):
                with m.push(X, y, zf, a):
                    for s in (-1, 1): m.lathe("kovil_ochre" if k else K, [(.26,0),(.20,.3),(.18,hh-.7),(.30,hh-.3)], 10, cx=s*(w/2-.15), cz=w/2+.02)
                    if k == 0: window(m, 0, .7, w/2, 1.2, 2.2, "round", K, "white", .5, .10, False, False); [m.lathe("white", [(.0,0)], 3) for _ in ()]
                    elif sx < 0: window(m, 0, .5, w/2, 2.0, 2.7, "round", B, "kovil_ochre", .22, .16, False, False); (m.stack.append(m.stack[-1]), m.stack.pop())
                    else: window(m, 0, .5, w/2, 2.0, 2.7, "round", "dark", "kovil_ochre", .22, .16, False, False); m.lathe("statue_bronze", [(.52,1.0),(.42,1.3),(.34,1.8),(.10,2.0)], 14, cx=0, cz=w/2+.10)
                    if k and sx < 0:
                        with m.push(0, 1.75, w/2+.04, 0, 90): m.cyl("clock_face", 0, 0, 0, .72, .08, 24)
                        m.box("dark", 0, 1.75, w/2+.14, .06, .52, .03); m.box("dark", .17, 1.72, w/2+.14, .38, .06, .03)
            y += hh+.2
        vp = dict(pal, body="kovil_sky"); top = gopuram(m, X, zf, y, 4.0, 1.9, 4.0, 1.7, 2, 2.9, vp, 9+sx, .95, 180)
    gopuram(m, 0, zf, 6.3, 12.0, 6.0, 6.4, 3.4, 6, 14.6, pal, 5)
    # hall behind in red and white stripes, small tower over the sanctum
    stripes(m, 0, -4, 24, 24, .35, 5.4); m.box("roof_tile2", 0, 5.75, -4, 24.8, .25, 24.8, bottom=True); m.box(B, 0, 6.0, -4, 14, 2.0, 18, top="roof"); vimana(m, 0, -10.5, 8.0, 5.0, 6.0, pal, 12)
    for sx in (-1, 1):
        for z in (-13.5, -4, 5.5):
            with m.push(sx*11.6, 6.0, z, sx*90, sc=1.0): S.parts(m, "deity1", 900, [("fig_a", lambda c: c[:,1] < .465), ("skin_fig", None)])
@holy
def captains_kovil(m):
    """Sri Kailasanathar Swami Kovil at Captains Garden: tall cream tower of eight storeys over a stone gate"""
    pal = dict(body="kovil_cream", ledge="kovil_cream", trim="skin_pale", skin=["skin_pale","skin_pale","kovil_cream"], cloth=["kovil_cream","skin_pale","kovil_yellow","fig_b","kovil_cream","skin_pale"], crown="kovil_yellow", kalasa="statue_dark"); m.box("stone", 0, 0, 0, 25, .35, 34); zf = 11
    m.box("granite", 0, .35, zf, 11.6, 5.8, 6.4); [m.box("kovil_cream", 0, y, zf, w, .3, d, bottom=True) for y, w, d in ((1.2,12.0,6.8),(5.0,12.0,6.8),(6.0,12.6,7.2))]
    for q in np.linspace(-5.4, 5.4, 8):
        if abs(q) > 2: [m.lathe("granite", [(.30,1.5),(.22,1.9),(.20,4.4),(.34,5.0)], 10, cx=q, cz=zf+s*3.3) for s in (-1,1)]
    f = zf+3.2; m.box("statue_dark", 0, .35, f+.03, 3.2, 4.5, .06); [m.box("door_wood", s*.8, .35, f+.08, 1.5, 4.3, .06) for s in (-1,1)]; m.box("brick_red", 0, 4.9, f+.25, 4.4, .55, .5, bottom=True); m.box("kovil_yellow", 0, 5.05, f+.52, 3.6, .25, .04)
    for sx in (-1, 1):
        with m.push(sx*2.5, .9, f+.45, sc=(sx*1.25,1.25,1.25)): S.parts(m, "guardian", 16000, [("fig_b", lambda c: (c[:,1] < 1.13) & (c[:,1] > .62) & (np.abs(c[:,0]) < .42)), ("skin_pale", None)])
        m.box("granite", sx*2.5, .35, f+.45, 1.3, .55, .9); stripes(m, sx*9.2, zf-.6, 6.6, 4.4, .35, 4.2); m.box("kovil_cream", sx*9.2, 4.55, zf-.6, 7.0, .35, 4.8, bottom=True); y = 4.9; vimana(m, sx*10, zf-.6, y, 3.0, 4.4, pal, 20+sx)
    gopuram(m, 0, zf, 6.3, 11.2, 4.6, 6.2, 2.8, 8, 17.4, pal, 8)
    stripes(m, 0, -4, 23, 24, .35, 5.2); m.box("roof_tile2", 0, 5.55, -4, 23.8, .25, 24.8, bottom=True); m.box("kovil_cream", 0, 5.8, -4, 13, 1.8, 18, top="roof"); vimana(m, 0, -10.5, 7.6, 5.4, 7.0, pal, 31); vimana(m, -7, -11, 5.8, 3.2, 4.2, pal, 33); vimana(m, 7, -11, 5.8, 3.2, 4.2, pal, 35)
    for sx in (-1, 1):
        for z in (-14, -7.5, -1, 5.5):
            with m.push(sx*11.2, 5.8, z, sx*90, sc=1.15): S.parts(m, "lion", 1500, "skin_pale")
@holy
def bamba_kovil(m):
    """Kathiresan Kovil of Bambalapitiya: blue gate, yellow tower, sandy yard with coconut palms"""
    B = "kovil_blue"; pal = dict(body="kovil_yellow", ledge="kovil_cream", trim="kovil_yellow", skin=["skin_fig","skin_pale","kovil_yellow"], cloth=["kovil_yellow","fig_b","fig_c","fig_a","skin_fig"], crown="kovil_yellow", kalasa="gold_leaf")
    m.box("sand_yard", 0, 0, 0, 34, .22, 40); zf = 1; m.box(B, 0, .22, zf, 9.4, 5.0, 5.4); m.box("kovil_yellow", 0, 5.0, zf, 10.2, .35, 6.2, bottom=True); m.box(B, 0, 5.35, zf, 9.6, .3, 5.6); f = zf+2.7
    m.box("statue_dark", 0, .22, f+.03, 2.6, 3.9, .06); [m.box("door_wood", s*.65, .22, f+.08, 1.2, 3.8, .06) for s in (-1,1)]; m.box("kovil_yellow", 0, 4.15, f+.1, 3.4, .35, .4, bottom=True)
    for sx in (-1, 1):
        with m.push(sx*2.2, .75, f+.4, sc=(sx*1.05,1.05,1.05)): S.parts(m, "guardian", 16000, [("fig_a", lambda c: (c[:,1] < 1.13) & (c[:,1] > .62) & (np.abs(c[:,0]) < .42)), ("kovil_yellow", None)])
        m.box("kovil_yellow", sx*2.2, .22, f+.4, 1.1, .53, .8); m.box(B, sx*9.5, .22, zf-.6, 10, 3.6, 2.6); m.box("kovil_cream", sx*9.5, 3.8, zf-.6, 10.4, .25, 3.0, bottom=True); balusters(m, "kovil_cream", sx*9.5-4.8, sx*9.5+4.8, 4.05, zf+.6, .7); [window(m, sx*q, 1.2, zf+.72, 1.2, 1.7, "round", "dark", "white", .14, .1) for q in (6.6, 9.4, 12.2)]
        for z in (9, 17): palm(m, sx*13.5, .2, z, 9+z*.1+sx, int(z)+sx)
    gopuram(m, 0, zf, 5.65, 9.4, 4.4, 5.4, 2.8, 5, 10.4, pal, 14); stripes(m, 0, -10.5, 26, 17.5, .22, 4.4); m.box("roof_tile2", 0, 4.6, -10.5, 26.8, .25, 18.3, bottom=True); m.box("kovil_yellow", 0, 4.85, -10.5, 12, 1.5, 13, top="roof"); vimana(m, 0, -15, 6.3, 4.6, 5.4, pal, 41)
    for q in np.arange(-16, 17, 2.0):
        if abs(q) > 2.5: m.box("white", q, .22, 19.5, .5, 1.3, .5); m.box("white", q+.75 if abs(q+1) > 2.5 else q, .5, 19.5, 1.2, .16, .16)
_palm = {}
def palm(m, x, y, z, h, seed):
    from build_props import palm as P
    k = abs(seed) % 3+2; A = _palm.setdefault(k, P(k, 9.5, 20))
    with m.push(x, y, z, seed*67, sc=h/9.5): [m.add({"leaf_card":"leaves_palm","coconut":"lotus_green"}.get(n, n), *q) for n, q in (A.arrays() if isinstance(A, Mesh) else A).items()]

# ---------------------------------------------------------------- churches
def merlons(m, mat, x0, x1, y, z, ry=0, w=.55, h=.7, t=.4):
    n = max(2, int(round(abs(x1-x0)/(w*2)))); L = abs(x1-x0)/n
    for i in range(n): m.box(mat, x0+(i+.5)*L*(1 if x1 > x0 else -1), y, z, L*.52, h, t); m.box(mat, x0+(i+.5)*L*(1 if x1 > x0 else -1), y+h, z, L*.52+.1, .08, t+.12, bottom=True)
def pinnacle(m, mat, x, y, z, w, h):
    m.box(mat, x, y, z, w, h*.42, w); m.box(mat, x, y+h*.42, z, w*1.25, .1, w*1.25, bottom=True); [m.tri(mat, (x+a*w*.62,y+h*.42+.1,z+b*w*.62), (x+c*w*.62,y+h*.42+.1,z+d*w*.62), (x,y+h,z)) for a, b, c, d in ((-1,1,1,1),(1,1,1,-1),(1,-1,-1,-1),(-1,-1,-1,1))]
    for k in (.55,.68,.80,.90): r = w*.62*(1-(k-.42)/.58)+.07; [m.box(mat, x+a*r, y+h*k, z+b*r, .11, .13, .11) for a, b in ((-1,-1),(1,-1),(1,1),(-1,1))]
    m.box(mat, x, y+h-.05, z, .13, .24, .13)
def buttress(m, mat, x, z, y, h, ry, w=.6, d=1.0):
    with m.push(x, y, z, ry):
        for k, (dd, hh) in enumerate(((d,.55),(d*.62,.86),(d*.30,1.0))): m.box(mat, 0, 0, dd/2, w, h*hh-.3, dd); a = h*hh-.3; m.quad(mat, (-w/2,a,dd),(w/2,a,dd),(w/2,a+dd*.75,0),(-w/2,a+dd*.75,0)); m.tri(mat, (w/2,a,dd),(w/2,a,0),(w/2,a+dd*.75,0)); m.tri(mat, (-w/2,a,0),(-w/2,a,dd),(-w/2,a+dd*.75,0))
def gable_end(m, mat, x, y, z, w, h, d, cop=.18): m.prism if False else None; q = [(x-w/2,y,z),(x+w/2,y,z),(x,y+h,z)]; m.tri(mat, *q); m.tri(mat, *[(a,b,c-d) for a, b, c in q[::-1]]); [bar(m, mat, (x+s*(w/2+.1),y-.05,z-d/2), (x,y+h+.1,z-d/2), d*.62) for s in (-1,1)]
def tileroof(m, x, y, z0, z1, w, h, over=.4, mat="roof_tile"): a = w/2+over; e = h*over/(w/2); m.quad(mat, (x+a,y-e,z1),(x+a,y-e,z0),(x,y+h,z0),(x,y+h,z1)); m.quad(mat, (x-a,y-e,z0),(x-a,y-e,z1),(x,y+h,z1),(x,y+h,z0)); m.quad("trim", (x-a,y-e-.05,z0),(x+a,y-e-.05,z0),(x+a,y-e-.05,z1),(x-a,y-e-.05,z1)); m.box("tile_ridge", x, y+h-.08, (z0+z1)/2, .34, .22, z1-z0)
def lean(m, x0, y0, x1, y1, z0, z1, mat="roof_tile"):   # lean to roof from the eave x0 to the wall x1
    q = [(x0,y0,z1),(x0,y0,z0),(x1,y1,z0),(x1,y1,z1)]; m.quad(mat, *(q if x0 > x1 else q[::-1])); q = [(x0,y0-.12,z1),(x0,y0-.12,z0),(x1,y0-.12,z0),(x1,y0-.12,z1)]; m.quad("trim", *(q[::-1] if x0 > x1 else q))
def tracery(m, mat, x, y, z, w, h, lights=2, glass="glass_stain2"):   # gothic window with stone mullions
    o = outline("gothic", w, h); panel(m, glass, x, y, z, o, .02); frame(m, mat, x, y, z, o, .20, .20)
    for i in range(1, lights): m.box(mat, x-w/2+w*i/lights, y, z+.08, .10, h*.62, .12)
    lw = w/lights
    for i in range(lights): frame(m, mat, x-w/2+lw*(i+.5), y, z+.02, outline("gothic", lw*.88, h*.66, 5), .07, .10)
    if w > 1.1: P = [(x+cos(a)*w*.15, y+h*.80+sin(a)*w*.15) for a in np.linspace(0, 2*pi, 13)]; [bar(m, mat, (*a, z+.08), (*b, z+.08), .05) for a, b in zip(P, P[1:])]
def hedge(m, pts, w=1.0, h=.8, seed=1):
    g = np.random.default_rng(seed)
    for a, b in zip(pts, pts[1:]):
        d = math.dist(a, b); n = max(1, int(d/.6))
        for i in range(n): t = (i+.5)/n; x, z = a[0]+(b[0]-a[0])*t, a[1]+(b[1]-a[1])*t; leaves(m, (x, h*.35, z), (.55, h*.62, .55*w), 16, .72, seed*100+i); [m.dome("flower_red", x+g.uniform(-.5,.5), h*g.uniform(.75,1.0), z+g.uniform(-.45,.45)*w, .07, .05, 6, 3) for _ in range(3)]
@holy
def christ_church(m):
    """Christ Church, Galle Face, 1853: white Gothic church with a tall free standing looking tower on the right"""
    W = "church_white"; m.box("paving_dark", 0, 0, 0, 38, .12, 48); T = (9.5, 9.0)
    # nave and aisles
    m.box(W, -3, .1, -5, 10, 9.4, 30); tileroof(m, -3, 9.5, -20, 9.6, 10, 5.6)
    for sx in (-1, 1): X = -3+sx*7.4; m.box(W, X, .1, -5, 4.9, 4.7, 29); lean(m, -3+sx*10.2, 4.7, -3+sx*5.0, 7.6, -19.5, 9.5)
    for z in np.linspace(-17, 6.5, 6):
        for sx in (-1, 1):
            with m.push(-3+sx*9.86, 0, z, sx*90): tracery(m, W, 0, 1.3, 0, 1.3, 2.8)
            buttress(m, W, -3+sx*9.8, z+2.3, .1, 4.3, sx*90)
            with m.push(-3+sx*5.02, 0, z, sx*90): m.cyl("dark", 0, 0, 0, .01, .01, 3); window(m, 0, 7.9, 0, 1.0, 1.1, "gothic", "glass_teal", W, .14, .1, False, False)
    gable_end(m, W, -3, 9.4, 10.1, 10.6, 6.3, .7); m.box(W, -3, .1, 9.75, 10.6, 9.4, .7); gable_end(m, W, -3, 9.4, -19.6, 10.6, 6.3, .7); cross(m, W, -3, 15.6, 9.75, 1.5)
    # rose window
    z = 10.12; P = [(cos(a), sin(a)) for a in np.linspace(0, 2*pi, 33)]; [m.tri("glass_stain2", (-3,9.3,z+.02), (-3+a[0]*1.75,9.3+a[1]*1.75,z+.02), (-3+b[0]*1.75,9.3+b[1]*1.75,z+.02)) for a, b in zip(P, P[1:])]
    for r, t in ((1.85,.16),(.45,.07)): [bar(m, W, (-3+a[0]*r,9.3+a[1]*r,z+.10), (-3+b[0]*r,9.3+b[1]*r,z+.10), t) for a, b in zip(P, P[1:])]
    [bar(m, W, (-3+cos(a)*.45,9.3+sin(a)*.45,z+.08), (-3+cos(a)*1.8,9.3+sin(a)*1.8,z+.08), .055) for a in np.linspace(0, 2*pi, 9)[:-1]]
    for i in range(8): a = 2*pi*(i+.5)/8; q = [(-3+cos(a)*1.42+cos(b)*.40, 9.3+sin(a)*1.42+sin(b)*.40) for b in np.linspace(0, 2*pi, 9)]; [bar(m, W, (*c, z+.08), (*d, z+.08), .035) for c, d in zip(q, q[1:])]
    for sx in (-1, 1):
        x = -3+sx*5.5; m.box(W, x, .1, 9.9, 1.5, 11.2, 1.5); [m.box(W, x, y, 9.9, 1.9, .22, 1.9, bottom=True) for y in (6.5, 11.2)]; m.box(W, x, 11.4, 9.9, 1.4, 1.3, 1.4); merlons(m, W, x-.8, x+.8, 12.7, 10.6, w=.35, h=.45, t=.25); merlons(m, W, x-.8, x+.8, 12.7, 9.2, w=.35, h=.45, t=.25)
        x = -3+sx*7.6; m.box(W, x, .1, 9.75, 4.6, 6.6, .8); window(m, x, 1.0, 10.16, 1.1, 2.6, "gothic", "door_wood", W, .18, .16, False, False); Q4 = [(x+(.30+.34*abs(cos(2*a)))*cos(a), 5.2+(.30+.34*abs(cos(2*a)))*sin(a)) for a in np.linspace(0, 2*pi, 33)]; [m.tri("dark", (x,5.2,10.17), (*c,10.17), (*d,10.17)) for c, d in zip(Q4, Q4[1:])]; [bar(m, W, (*c,10.2), (*d,10.2), .06) for c, d in zip(Q4, Q4[1:])]; C4 = [(x+cos(a)*.80, 5.2+sin(a)*.80) for a in np.linspace(0, 2*pi, 25)]; [bar(m, W, (*c,10.18), (*d,10.18), .09) for c, d in zip(C4, C4[1:])]
        buttress(m, W, -3+sx*9.9, 10.2, .1, 7.2, 0, .8, .9); pinnacle(m, W, -3+sx*9.9, 6.6, 9.8, .7, 3.0)
    # west porch
    m.box(W, -5.2, .1, 14.0, .8, 4.0, 7.2); m.box(W, -.8, .1, 14.0, .8, 4.0, 7.2); tileroof(m, -3, 4.1, 10.2, 17.6, 5.2, 3.6, .35)
    o = outline("gothic", 3.2, 4.4); 
    for zz in (17.7,):
        P = np.array(o[2:]); top = 7.9
        for a, b in zip(o[1:], o[2:]+o[:1]): f = lambda q: (2.9 if q[0] >= 0 else -2.9, q[1]); g = lambda q: min(top-abs(q[0])*1.42, 99); 
        G = [(-2.9,.0),(-2.9,4.0),(0,7.9),(2.9,4.0),(2.9,.0)]; from shapely.geometry import Polygon; import shapely.ops as so
        sh = Polygon(G).difference(Polygon(o)); [m.tri(W, *[(-3+c[0], .1+c[1], zz) for c in (t.exterior.coords[:3] if t.exterior.is_ccw else t.exterior.coords[2::-1])]) for t in so.triangulate(sh) if sh.contains(t.representative_point())]; [m.tri(W, *[(-3+c[0], .1+c[1], zz-.7) for c in (t.exterior.coords[2::-1] if t.exterior.is_ccw else t.exterior.coords[:3])]) for t in so.triangulate(sh) if sh.contains(t.representative_point())]
        [m.quad(W, (-3+a[0],.1+a[1],zz),(-3+b[0],.1+b[1],zz),(-3+b[0],.1+b[1],zz-.7),(-3+a[0],.1+a[1],zz-.7)) for a, b in zip(o[2:], o[3:])]; [bar(m, W, (-3+s*3.1,4.0,zz-.35), (-3,8.05,zz-.35), .30) for s in (-1,1)]; cross(m, W, -3, 8.1, zz-.35, .9, .12)
    [buttress(m, W, -3+sx*3.0, 17.4, .1, 3.4, a, .7, .8) for sx, a in ((-1,-90),(1,90),(-1,0),(1,0))]
    # the tower
    x, z = T; w = 6.6; m.box(W, x, .1, z, w, 26.2, w); m.box(W, x, .1, z, w+.7, 1.0, w+.7)
    for y in (8.0, 13.4, 18.0, 24.6): m.box(W, x, y, z, w+.35, .24, w+.35, bottom=True)
    for sx in (-1, 1):
        for sz in (-1, 1): [m.box(W, x+sx*(w/2-.2), .1, z+sz*(w/2-.2), 1.5-k*.28, h, 1.5-k*.28) for k, h in enumerate((13.2, 19.0, 25.4))]; pinnacle(m, W, x+sx*(w/2-.1), 25.4, z+sz*(w/2-.1), .85, 5.0)
    for a in (0, 90, 180, 270):
        with m.push(x, 0, z, a):
            for q in (-1.05, 1.05): window(m, q, 18.9, w/2, 1.35, 4.2, "gothic", "dark", W, .22, .22, False); [m.box(W, q, 19.1+k*.36, w/2+.10, 1.3, .15, .16) for k in range(9)]
            [m.box(W, q, 24.0, w/2+.12, .28, .45, .28, bottom=True) for q in np.linspace(-2.4, 2.4, 9)]
            for q in np.linspace(-2.2, 2.2, 7): frame(m, W, q, 24.95, w/2, outline("gothic", .5, .85, 4), .06, .10)
            merlons(m, W, -w/2+.6, w/2-.6, 26.3, w/2-.15, w=.5, h=.75, t=.35)
            if a in (0, 90): window(m, 0, .1, w/2+.02, 2.3, 4.9, "gothic", "dark", W, .40, .34, False, False); m.box(W, 0, 6.3, w/2+.25, 4.0, 1.4, .45, bottom=True); [[bar(m, "statue_stone", (q+cos(b)*.26,yy+sin(b)*.26,w/2+.50), (q+cos(c)*.26,yy+sin(c)*.26,w/2+.50), .045) for b, c in zip(np.linspace(0, 2*pi, 9), np.linspace(0, 2*pi, 9)[1:])] for q in np.linspace(-1.5, 1.5, 5) for yy in (6.7, 7.3)]
    cross(m, W, x, 27.0, z, 2.6, .34); oct(m, W, x-w/2-.5, z+w/2-1.2, 1.5, .1, 15.4, top=1); [oct(m, W, x-w/2-.5, z+w/2-1.2, 1.72, y, .26) for y in (3.6, 9.4, 15.2)]
    for i in range(8): a = 2*pi*i/8; [m.box(W, x-w/2-.5+sin(a+q)*1.45, 15.5, z+w/2-1.2+cos(a+q)*1.45, .16, 1.0, .16) for q in (-.3,0,.3)]
    m.lathe(W, [(1.7,16.5),(1.7,16.75),(0,17.2)], 8, a0=22.5, a1=382.5, cx=x-w/2-.5, cz=z+w/2-1.2); [m.box("dark", x-w/2-.5, y, z+w/2-1.2+1.63, .12, .8, .04) for y in (5, 8, 11, 13.4)]
    hedge(m, [(-9,18.5),(-8.5,21),(-6,22.6),(-2,22.8),(2,21.6),(4,19)], 1.0, .9); hedge(m, [(2,12.4),(5,13)], 1.0, .9, 3)
@holy
def scots_kirk(m):
    """St Andrews Scots Kirk, Kollupitiya, 1906: warm stone front with two embattled towers around one great arch"""
    K = "kirk"; m.box("lawn", 0, 0, 0, 34, .10, 50); m.box("paving_dark", 0, 0, 20, 30, .14, 9); zf = 9.5
    m.box(K, 0, .1, -6.6, 10.6, 11.6, 29.8); tileroof(m, 0, 11.7, -21.4, 9.4, 10.6, 5.2, .3); gable_end(m, K, 0, 11.6, -21.3, 11.0, 5.8, .6); m.box(K, 0, 11.4, -6, 11.0, .3, 31.2, bottom=True)
    for sx in (-1, 1):
        X = sx*7.6; m.box(K, X, .1, -5, 4.8, 5.2, 28); lean(m, sx*10.3, 5.3, sx*5.3, 7.0, -19, 9); m.box(K, sx*10.05, 5.0, -5, .25, .5, 28.2, bottom=True)
        for i, z in enumerate(np.linspace(-15.6, 4.6, 5)):
            with m.push(sx*10.02, 0, z, sx*90): tracery(m, K, 0, 1.4, 0, 1.7, 3.0, 2)
            buttress(m, K, sx*10.0, z+2.55, .1, 4.9, sx*90, .7, 1.0)
            with m.push(sx*5.32, 0, z, sx*90): tracery(m, K, 0, 8.0, 0, 1.7, 2.3, 2)
        m.box(K, sx*8.6, .1, -20.5, 7, 7.4, 6.0); 
        with m.push(sx*8.6, 0, -20.5, sx*90): gable_end(m, K, 0, 7.4, 3.6, 6.4, 3.4, .5); tileroof(m, 0, 7.4, -3.6, 3.4, 6.0, 3.0, .2); tracery(m, K, 0, 1.6, 3.52, 2.0, 4.0, 2)
        # octagonal towers
        x = sx*6.4; oct(m, K, x, zf+1.2, 2.55, .1, 15.6, top=1); m.lathe(K, [(3.3,.1),(3.2,6.2),(2.78,7.6)], 8, a0=22.5, a1=382.5, cx=x, cz=zf+1.2)
        [m.lathe(K, [(2.80,y),(2.98,y+.12),(2.98,y+.3),(2.80,y+.42)], 8, a0=22.5, a1=382.5, cx=x, cz=zf+1.2) for y in (12.2, 13.8, 15.4)]
        for a in range(0, 360, 45):
            A = math.radians(a)
            with m.push(x+sin(A)*2.56, 0, zf+1.2+cos(A)*2.56, a): window(m, 0, 8.2, 0, .72, 3.6, "gothic", "glass_teal", K, .16, .12, False); [m.box("sandstone", q, 12.9, .02, .42, .55, .10) for q in (-.55,0,.55)]; m.box(K, 0, 15.7, -.22, 1.05, .95, .42); m.box(K, 0, 16.65, -.22, 1.15, .10, .55, bottom=True)
            with m.push(x+sin(A)*3.22, 0, zf+1.2+cos(A)*3.22, a): window(m, 0, 1.4, 0, 1.0, 2.9, "gothic", "glass_teal", K, .18, .12)
    # the great arch with the main window set deep inside
    o = outline("gothic", 7.0, 12.4, 12); from shapely.geometry import Polygon; import shapely.ops as so
    sh = Polygon([(-4.1,0),(4.1,0),(4.1,14.0),(-4.1,14.0)]).difference(Polygon(o)); z1 = zf+1.6
    [m.tri(K, *[(c[0], .1+c[1], z1) for c in (t.exterior.coords[:3] if t.exterior.is_ccw else t.exterior.coords[2::-1])]) for t in so.triangulate(sh) if sh.contains(t.representative_point())]
    for k in range(3): q = outline("gothic", 7.0-k*.5, 12.4-k*.35, 12); q2 = outline("gothic", 6.5-k*.5, 12.05-k*.35, 12); za, zb = z1-k*.55, z1-(k+1)*.55; [m.quad(K, (a[0],.1+a[1],za),(b[0],.1+b[1],za),(b[0],.1+b[1],zb),(a[0],.1+a[1],zb)) for a, b in zip(q[1:], q[2:]+q[:1])]; [m.quad(K, (a[0],.1+a[1],zb),(b[0],.1+b[1],zb),(d[0],.1+d[1],zb),(c[0],.1+c[1],zb)) for a, b, c, d in zip(q[1:], q[2:]+q[:1], q2[1:], q2[2:]+q2[:1])]
    panel(m, K, 0, .1, z1-1.68, outline("gothic", 5.6, 11.4, 12)); tracery(m, K, 0, 4.6, z1-1.64, 4.4, 6.4, 4, "glass_stain2"); m.box(K, 0, 14.0, zf+.8, 8.2, .3, 2.2, bottom=True); merlons(m, K, -4, 4, 14.3, z1-.05, w=.5, h=.8, t=.4); gable_end(m, K, 0, 14.3, zf+.3, 6.5, 3.0, .5); cross(m, K, 0, 17.2, zf+.05, 1.5, .2)
    # embattled porch
    zp = zf+6.6; m.box(K, 0, 4.6, zf+4.2, 10.8, 1.5, 5.6, bottom=True); [m.box(K, sx*5.0, .1, zf+4.2, .8, 4.6, 5.6) for sx in (-1,1)]; [m.box(K, sx*3.7, .1, zp, 3.2, 4.6, .8) for sx in (-1,1)]
    oo = outline("gothic", 4.2, 4.2, 8); sh = Polygon([(-2.15,0),(2.15,0),(2.15,4.6),(-2.15,4.6)]).difference(Polygon(oo)); [[m.tri(K, *[(c[0], .1+c[1], zz) for c in (t.exterior.coords[:3] if (t.exterior.is_ccw) == (sg > 0) else t.exterior.coords[2::-1])]) for t in so.triangulate(sh) if sh.contains(t.representative_point())] for zz, sg in ((zp+.4,1),(zp-.4,-1))]; [m.quad(K, (a[0],.1+a[1],zp+.4),(b[0],.1+b[1],zp+.4),(b[0],.1+b[1],zp-.4),(a[0],.1+a[1],zp-.4)) for a, b in zip(oo[2:], oo[3:])]; frame(m, K, 0, .1, zp+.4, oo, .22, .14)
    merlons(m, K, -5.4, 5.4, 6.1, zp+.25, w=.5, h=.6, t=.35)
    for sx in (-1, 1):
        with m.push(sx*5.42, 0, zf+4.2, sx*90): tracery(m, K, 0, 1.4, 0, 2.2, 3.0, 3, "glass_teal"); merlons(m, K, -2.7, 2.7, 6.1, -.15, w=.5, h=.6, t=.35)
        buttress(m, K, sx*5.3, zp+.35, .1, 4.4, 0, .8, .8)
    m.box("door_wood", 0, .1, zf+1.2, 3.0, 3.8, .2)
    for x in np.linspace(-16, 16, 12): m.box(K, x, 0, 24.6, .7, 1.5, .7) if abs(x) > 4 else None; m.box(K, x, 1.5, 24.6, .9, .18, .9, bottom=True) if abs(x) > 4 else None
    for sx in (-1, 1): m.box(K, sx*10, 0, 24.6, 11.6, 1.0, .35)

# ---------------------------------------------------------------- Sambodhi Chaithya, the harbour stupa raised on two crossing arches in 1956
@holy
def sambodhi_chaithya(m):
    Y, W = "arch_yellow", "stupa_cream"; m.box("stone", 0, 0, 0, 44, .3, 40); X = -4; hp = 15.2
    for ry in (45, 135):   # crossing arches
        with m.push(X, 0, 0, ry):
            T = np.linspace(-1, 1, 33); f = lambda t: (t*15.6, .3+(hp-1.6)*(1-abs(t)**2.15)); w = 1.95
            for a, b in zip(T, T[1:]):
                th = lambda t: 1.9+1.1*abs(t)**2; nr = lambda t: np.array([(hp-1.6)*2.15*abs(t)**1.15*(1 if t > 0 else -1), 15.6])/math.hypot((hp-1.6)*2.15*abs(t)**1.15, 15.6)
                q = lambda x, y, s, k, t: (f(t)[0]+nr(t)[0]*k*th(t), max(-.2, f(t)[1]+nr(t)[1]*k*th(t)), s*(w+.5*abs(t)**2)); (x0, y0), (x1, y1) = f(a), f(b)
                A = [(q(x0,y0,s,k,a), q(x1,y1,s,k,b)) for s, k in ((1,0),(1,1),(-1,1),(-1,0))]
                for i in range(4): (p0, p1), (r0, r1) = A[i], A[(i+1) % 4]; m.quad(Y, p0, p1, r1, r0)
            for s in (-1, 1): m.box("concrete", s*17.0, 0, 0, 5.0, .7, 6.2)
    for sx in (-1, 1):
        for sz in (-1, 1): m.box(Y, X+sx*7.9, 6.0, sz*7.9, 1.3, hp-6.0+.4, 1.3)
    m.prism(Y, [(X+a, b) for a, b in ((-7,-9),(7,-9),(9,-7),(9,7),(7,9),(-7,9),(-9,7),(-9,-7))], hp, .5); [m.quad(Y, (X-9,hp,9),(X-9,hp,-9),(X+9,hp,-9),(X+9,hp,9)) for _ in (0,)]
    m.lathe(Y, [(2.4,hp-2.0),(8.8,hp)], 8, a0=22.5, a1=382.5, cx=X)   # the underside gathers into the crown of the arches
    m.prism(Y, [(X+a, b) for a, b in ((-7,-9),(7,-9),(9,-7),(9,7),(7,9),(-7,9),(-9,7),(-9,-7))], hp+.4, 4.0, "pave_light")
    for a in (0, 90, 180, 270):
        with m.push(X, 0, 0, a):
            for q in np.linspace(-5.9, 5.9, 8): m.box("glass_teal", q, hp+.9, 9.02, 1.05, 2.0, .06); [m.box(Y, q+s*.62, hp+.8, 9.1, .14, 2.2, .24) for s in (-1,1)]
            m.box(Y, 0, hp+3.2, 9.06, 14.4, .9, .16); [m.cyl("dark", 0,0,0,.001,.001,3) for _ in ()]
            for q in np.linspace(-6.2, 6.2, 10):
                with m.push(q, hp+3.65, 9.14, 0, 90): m.lathe(W, [(.27,0),(.30,.05),(.20,.10),(.0,.10)], 12)
    for a in range(24): t = 2*pi*a/24; m.box(W, X+sin(t)*8.0, hp+4.4, cos(t)*8.0, .4, 1.5, .4)
    m.lathe("glass_teal", [(7.7,hp+4.4),(7.7,hp+5.8)], 40, cx=X)
    y = hp+5.8; P = [(8.0,y),(8.45,y+.1),(8.45,y+.7),(8.1,y+.9),(7.6,y+2.0),(7.35,y+3.4)]
    for k, r in enumerate((7.35, 7.10, 6.85)): b = y+3.4+k*1.15; P += [(r-.2,b),(r+.25,b+.18),(r+.32,b+.48),(r+.05,b+.72),(r-.35,b+.85)]
    b = y+6.85; P += [(6.2,b),(5.75,b+.9),(5.6,b+1.5)]; P += [(5.6*math.sqrt(max(0, 1-t**2.35)) if t < .97 else 1.6, b+1.5+7.6*t) for t in np.linspace(.08, .97, 14)]; m.lathe(W, P+[(0,b+9.0)], 72, cx=X)
    for a in range(48): t = 2*pi*a/48; m.lathe(W, [(.0,b+1.1),(.20,b+1.3),(.0,b+1.75)], 5, cx=X+sin(t)*5.68, cz=cos(t)*5.68)
    y = b+8.5; m.box(W, X, y, 0, 5.0, 2.4, 5.0); m.box(W, X, y+2.4, 0, 5.8, .45, 5.8, bottom=True); m.box(W, X, y+.0, 0, 5.4, .3, 5.4)
    for a in (0, 90, 180, 270):
        with m.push(X, y+1.3, 0, a): 
            with m.push(0, 0, 2.5, 0, 90): m.lathe("gold_leaf", [(.62,0),(.68,.1),(.40,.14),(0,.14)], 16)
            [bar(m, W, (0,0,2.56), (cos(t)*.95, sin(t)*.95, 2.56), .05) for t in np.linspace(0, 2*pi, 13)[:-1]]
    spire(m, W, X, y+2.85, 0, 2.0, 9.0, 11, "brass")
    # stair tower with its open flights and the bridge across
    tx, tz = 13.0, 2.0; C = "arch_shade"
    for sx in (-1, 1):
        for sz in (-1, 1): m.box(C, tx+sx*2.7, .3, tz+sz*2.7, .65, 21, .65)
    m.box(C, tx, .3, tz-.4, 1.3, 20.6, 2.0)
    for k in range(9):
        y0 = 2.0+k*2.1; m.box(C, tx, y0, tz, 6.0, .28, 6.0, bottom=True) if k % 2 == 0 else m.box(C, tx, y0, tz-2.2, 6.0, .28, 1.6, bottom=True)
        for ry in (0, 90, 180, 270):
            with m.push(tx, y0+.28, tz, ry): [m.box("statue_dark", 0, h, 2.95, 5.2, .05, .05, bottom=True) for h in (.45,.95)]; [m.box("statue_dark", q, 0, 2.95, .04, .95, .04) for q in np.linspace(-2.4, 2.4, 9)]
        for s in (-1, 1): bar(m, C, (tx-s*2.2,y0+.1,tz+s*1.6), (tx+s*2.2,y0+1.1 if s > 0 else y0+2.1,tz+s*1.6), .20)
    m.box(C, tx, 21.2, tz, 6.6, .4, 6.6, bottom=True); m.lathe("statue_dark", [(4.7,21.5),(3.0,22.4),(1.6,23.3),(.35,24.6),(0,26.0)], 4, a0=45, a1=405, cx=tx, cz=tz)
    z = tz; m.box("statue_dark", 7.6, hp+1.0, z, 5.6, .22, 1.7, bottom=True); [m.box("statue_dark", 7.6, hp+1.2+h, z+s*.8, 5.6, .06, .06, bottom=True) for s in (-1,1) for h in (.5,1.0)]; [bar(m, "statue_dark", (4.9+i*.9,hp+1.2,z+s*.8), (5.8+i*.9,hp+2.2,z+s*.8), .03) for i in range(6) for s in (-1,1)]
