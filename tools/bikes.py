"""Motorcycles and the scooter. Every part is a closed, rounded volume that is
bolted to its neighbour, the way the real machines go together. Front is -Z."""
import numpy as np, math
from meshlib import Mesh, write_glb
pi, sin, cos = math.pi, math.sin, math.cos
def V(*a): return np.array(a, float)
def curve(P, n=6):
    """smooth line through the points"""
    P = [np.array(p, float) for p in P]; Q = [2*P[0]-P[1]]+P+[2*P[-1]-P[-2]]; o = []
    for i in range(1, len(Q)-2):
        a, b, c, d = Q[i-1:i+3]
        for t in np.linspace(0, 1, n, endpoint=False): o.append(.5*(2*b+(c-a)*t+(2*a-5*b+4*c-d)*t*t+(3*b-a-3*c+d)*t**3))
    return o+[P[-1]]
def shell(m, mat, f, nu, nv, inner=None, th=.006):
    """a thin curved panel with real thickness. f(u, v) gives a point, both run from 0 to 1"""
    G = np.array([[f(i/nu, j/nv) for j in range(nv+1)] for i in range(nu+1)]); du = np.gradient(G, axis=0); dv = np.gradient(G, axis=1); N = np.cross(du, dv); N /= np.linalg.norm(N, axis=2, keepdims=True)+1e-9; H = G-N*th
    for i in range(nu):
        for j in range(nv): m.quad(mat, G[i,j], G[i+1,j], G[i+1,j+1], G[i,j+1]); m.quad(inner or mat, H[i,j], H[i,j+1], H[i+1,j+1], H[i+1,j])
    for A, B, fl in ((G[0], H[0], 0), (G[-1], H[-1], 1), (G[:,0], H[:,0], 1), (G[:,-1], H[:,-1], 0)):
        for i in range(len(A)-1): q = [A[i], A[i+1], B[i+1], B[i]]; m.quad(mat, *(q[::-1] if fl else q))
def ell(m, mat, c, rx, ry, rz, n=18, k=10):
    T = np.linspace(-pi/2, pi/2, k+1); A = np.linspace(0, 2*pi, n+1); p = lambda t, a: (c[0]+rx*cos(t)*sin(a), c[1]+ry*sin(t), c[2]+rz*cos(t)*cos(a))
    for a, b in zip(T, T[1:]):
        for x, y in zip(A, A[1:]): m.quad(mat, p(a,x), p(a,y), p(b,y), p(b,x))
def bwheel(r, w, spokes=5, disc=.55, drum=False):
    m = Mesh(); rr = r*.72; h = w/2
    with m.push(0, 0, 0, 0, 0, 90):
        prof = [(rr+.004,-h*.74),(r*.86,-h*.98),(r*.93,-h*.96),(r*.975,-h*.72),(r*.995,-h*.36),(r,0),(r*.995,h*.36),(r*.975,h*.72),(r*.93,h*.96),(r*.86,h*.98),(rr+.004,h*.74)]; m.lathe("tyre", prof, 48)
        for g in (-.42, -.14, .14, .42): m.lathe("dark", [(r*1.0015-(abs(g)*.012*r),h*g-.0035),(r*1.0015-(abs(g)*.012*r),h*g+.0035)], 48)
        ro = [(rr*.90,-h*.40),(rr*.93,-h*.70),(rr*1.03,-h*.78),(rr*1.04,-h*.70)]; m.lathe("rim", ro[::-1], 44); m.lathe("rim", [(a,-b) for a, b in ro], 44); m.lathe("rim", [(rr*.90,h*.40),(rr*.90,-h*.40)], 44)
        m.lathe("rim", [(0,-h*.95),(.030,-h*.95),(.044,-h*.7),(.044,h*.7),(.030,h*.95),(0,h*.95)], 24)
        for s in ((1,-1) if not drum else (1,)):
            y = s*h*.72; q = [(r*disc*.62,y-.002),(r*disc,y-.002),(r*disc,y+.002),(r*disc*.62,y+.002),(r*disc*.62,y-.002)]; m.lathe("disc", q, 40); m.lathe("metal", [(.03,y+s*.001),(r*disc*.64,y+s*.001)] if s < 0 else [(r*disc*.64,y+.001),(.03,y+.001)], 10, lambda a, t: 1-.35*abs(sin(a*2.5)))
        if drum: m.lathe("metal", [(0,-h*1.0),(r*.36,-h*.95),(r*.40,-h*.6),(r*.40,h*.4),(0,h*.45)], 28)
        for k in range(spokes):
            for d in (-1, 1):   # pairs of slim cast spokes
                a0 = 2*pi*k/spokes+d*.10; a1 = 2*pi*k/spokes+d*.30; A = V(sin(a0)*.036, 0, cos(a0)*.036); B = V(sin(a1)*rr*.92, 0, cos(a1)*rr*.92); u = (B-A)/np.linalg.norm(B-A); n = V(u[2], 0, -u[0]); S = []
                for t, wd, th in ((0,.013,h*.62),(.5,.0095,h*.42),(1,.014,h*.36)):
                    c = A+(B-A)*t; S.append([c+n*wd*cos(q)*r/.3+V(0,th*sin(q),0) for q in np.linspace(0, 2*pi, 9)])
                for a, b in zip(S, S[1:]):
                    for j in range(8): m.quad("rim", a[j], a[j+1], b[j+1], b[j]); 
    return m
def mirror(fk, tube, base, sx, tall=.17):
    tip = base+V(sx*.07, tall, .02); tube(fk, "trim_dark", curve([base, base+V(sx*.012,tall*.55,-.012), tip]), .0055)
    c = tip+V(sx*.045, .035, -.005); ell(fk, "trim_dark", c, .062, .036, .020, 20, 8)
    with fk.push(c[0], c[1], c[2]+.0135, 0, 90): fk.lathe("chrome", [(.056,0),(0,.0015)], 24, lambda a, t: 1/math.sqrt(sin(a)**2+(cos(a)/.58)**2))
def grips(fk, tube, bar, lev=True):
    """bar: points from the middle to the right hand end"""
    for sx in (1, -1):
        P = [V(p[0]*sx, p[1], p[2]) for p in bar]; e, k = P[-1], P[-2]; u = (e-k)/np.linalg.norm(e-k); tube(fk, "metal", curve(P, 5), .011, 10); g0 = e-u*.125; tube(fk, "seat", [g0, e], .0185, 12); tube(fk, "metal", [e, e+u*.014], .016, 10); tube(fk, "trim_dark", [g0-u*.034, g0], .021, 10); tube(fk, "trim_dark", [g0-u*.004, g0], .030, 12)
        if lev: q = g0-u*.02; tube(fk, "metal", curve([q, q+V(0,-.012,-.045), q+u*.10+V(0,-.014,-.055), q+u*.155+V(0,-.010,-.05)]), .0055)
        mirror(fk, tube, g0-u*.02+V(0,.018,0), sx)
def tail(m, tube, flat, z, y, plate=True, wide=.06, hug=None):
    ell(m, "tail", V(0, y, z), wide, .022, .030); ell(m, "trim_dark", V(0, y, z-.012), wide+.008, .028, .030)
    for sx in (1, -1): tube(m, "trim_dark", [(sx*.03,y-.055,z-.03),(sx*.115,y-.055,z-.03)], .006); ell(m, "indicator_r" if sx > 0 else "indicator_l", V(sx*.135, y-.055, z-.03), .027, .017, .017, 12, 6)
    if plate: 
        a, b = V(0, y-.03, z-.05), V(0, y-.24, z+.045); tube(m, "trim_dark", curve([a, a+V(0,-.08,.05), b+V(0,.05,0)]), .014); m.box("trim_dark", 0, b[1]-.055, b[2]-.004, .205, .118, .006, bottom=True); flat(m, "plate_r", 0, b[1]+.004, b[2]+.0015, .19, .10, 1); ell(m, "red", V(0, b[1]-.075, b[2]), .02, .012, .006)
def shock(m, tube, a, b, col="red"):
    a, b = np.array(a, float), np.array(b, float); tube(m, "chrome", [a, b], .009); u = b-a
    for i in range(9): c = a+u*(.12+.62*i/8); tube(m, col, [c-u*.013, c+u*.013], .023, 12)
    tube(m, "trim_dark", [a+u*.70, b-u*.04], .017, 10); [ell(m, "metal", q, .014, .018, .018, 10, 6) for q in (a, b)]
def engine(m, tube, zc=-.02, big=1.0):
    sup = lambda a, t: min(1.18, 1/max(abs(sin(a)), abs(cos(a))))
    from build_vehicles import loft
    loft(m, "metal", [(zc-.20,0,.40,.055,.06),(zc-.17,0,.395,.105,.10),(zc-.06,0,.39,.125*big,.125),(zc+.10,0,.40,.125*big,.125),(zc+.20,0,.41,.10,.10),(zc+.23,0,.41,.06,.06)], 24, 3.4)
    for sx in (1, -1):
        with m.push(sx*.118*big, .385, zc+.0, 0, 0, -90*sx): m.lathe("metal", [(.112,-.01),(.110,.022),(.098,.038),(.06,.044),(0,.045)], 30); m.lathe("trim_dark", [(.064,.0445),(.058,.050),(0,.051)], 24); [m.cyl("chrome", .098*sin(a), .022, .098*cos(a), .007, .010, 8) for a in np.linspace(0, 2*pi, 8)[:-1]]
        with m.push(sx*.108*big, .42, zc+.155, 0, 0, -90*sx): m.lathe("metal", [(.066,-.01),(.064,.020),(.045,.030),(0,.031)], 24)
    with m.push(0, .49, zc-.10, 0, -17):
        m.lathe("trim_dark", [(.066,0),(.066,.20)], 16, sup)
        for k in range(9): y = .018+k*.019; m.lathe("metal", [(.066,y),(.092-.0006*k*k,y+.001),(.092-.0006*k*k,y+.007),(.066,y+.008)], 28, sup)
        m.lathe("metal", [(.080,.195),(.084,.205),(.082,.245),(.060,.268),(0,.272)], 28, sup)
def fender(m, c, r, a0, a1, w, mat="paint", lift=.0):
    def f(u, v): u = 1-u; a = a0+(a1-a0)*u; x = (v*2-1); k = r-.028*abs(x)**2.4*(1 if abs(x) > .2 else abs(x)/.2); wd = w*(1-.30*abs(u*2-1)**6); return V(c[0]-x*wd, c[1]+k*cos(a)+lift, c[2]+k*sin(a))
    shell(m, mat, f, 20, 8, "trim_dark", .005)
def head_lamp(m, c, r, tilt=0, mat="chrome"):
    with m.push(*c, 0, -90+tilt): m.lathe(mat, [(0,-.10),(r*.45,-.095),(r*.80,-.065),(r*1.0,-.02),(r*1.06,.0),(r*1.04,.012),(r*.96,.016)][::1], 32); m.lathe("chrome", [(r*.95,.012),(r*.55,-.02),(0,-.03)], 32); m.dome("head", 0, -.012, 0, r*.34, r*.22, 16, 5); m.dome("glass_clear", 0, .010, 0, r*.96, .018, 28, 5)

def bike(name, kind, OUT, META, tube, loft, flat, flank):
    m = Mesh(); fk = Mesh(); sport, sc = kind == "sport", kind == "scooter"; r = .305 if sport else .235 if sc else .30; wb = 1.42 if sport else 1.28 if sc else 1.30; zf, zr = -wb/2, wb/2
    head = V(0, .86, zf+.33) if sport else V(0, .86, zf+.25) if sc else V(0, .87, zf+.35); ax = V(0, r, zf); T = lambda *p: V(*p)-head
    up = (head-ax)/np.linalg.norm(head-ax); w_f, w_r = (.12,.18) if sport else (.10,.11) if sc else (.09,.115)
    if not sc:   # telescopic fork with clamps
        for sx in (1, -1):
            o = V(sx*(.098 if sport else .088), 0, 0); a = ax+o-head; b = a+up*(np.linalg.norm(head-ax)+.055); fwd = V(0,0,-.035); a2, b2 = a+fwd*.6, b+fwd; tube(fk, "chrome", [a2+(b2-a2)*.36, b2], .019 if sport else .0165, 14); tube(fk, "trim_dark" if sport else "metal", [a2+V(0,.02,0), a2+(b2-a2)*.40], .026 if sport else .023, 14); tube(fk, "trim_dark", [a2+(b2-a2)*.385, a2+(b2-a2)*.415], .029, 14); ell(fk, "metal", a2+V(0,.012,.012), .026, .034, .030, 12, 8)
        tube(fk, "metal", [ax-head+V(-.115,0,-.0), ax-head+V(.115,0,-.0)], .010)
        for h in (.03, -.13): 
            c = up*h; m_ = "trim_dark"; loft(fk, m_, [(c[2]-.062,0,c[1],.10,.012),(c[2]-.045,0,c[1],.122,.016),(c[2]-.01,0,c[1],.120,.016),(c[2]+.020,0,c[1],.05,.014)], 18, 4)
        fender(fk, ax-head, r+.034, -1.0 if not sport else -.75, 1.25 if not sport else 1.0, w_f*.5+.028)
        for sx in (1, -1): tube(fk, "metal", [ax-head+V(sx*(w_f*.5+.024), r*.98*cos(.55), r*.98*sin(.55)), ax-head+V(sx*(w_f*.5+.028), .05, -.006)], .006); tube(fk, "trim_dark", [ax-head+V(sx*.076,.09,.055), ax-head+V(sx*.076,.15,.045)], .022)
    else:
        for sx in (1, -1): a = ax-head+V(sx*.072,0,0); tube(fk, "trim_dark", curve([a, a+V(0,.09,.045), a+V(-sx*.012,.24,.055), V(sx*.055,-.34,.02)]), .019, 12); ell(fk, "metal", a, .022, .030, .030, 12, 8)
        tube(fk, "metal", [V(0,-.36,.02), V(0,.10,0)], .024, 12); loft(fk, "trim_dark", [(-.02,0,-.345,.05,.018),(.02,0,-.345,.07,.022),(.05,0,-.345,.05,.018)], 14, 3); fender(fk, ax-head, r+.028, -1.05, 1.15, .078)
    if kind == "classic":
        grips(fk, tube, [(0,.115,.045),(.10,.12,.05),(.20,.165,.095),(.36,.150,.17)]); [tube(fk, "metal", [V(sx*.045,.03,.01), V(sx*.045,.115,.045)], .013) for sx in (1, -1)]
        head_lamp(fk, V(0, -.012, -.135), .088); [tube(fk, "trim_dark", [V(sx*.088,-.012,-.105), V(sx*.092,-.012,-.03)], .012) for sx in (1, -1)]
        for sx in (1, -1): 
            with fk.push(sx*.043, .075, -.055, 0, 38): fk.lathe("trim_dark", [(0,-.05),(.030,-.045),(.040,-.01),(.040,.0)], 22); fk.lathe("chrome", [(.040,0),(.0405,.006),(.035,.007)], 22); fk.cyl("dial", 0, .001, 0, .036, .002, 22)
            tube(fk, "trim_dark", [V(sx*.09,-.06,-.075), V(sx*.145,-.06,-.075)], .006); ell(fk, "indicator_r" if sx > 0 else "indicator_l", V(sx*.168,-.06,-.075), .026, .019, .021, 12, 6)
    if sport:
        for sx in (1, -1): P = [V(sx*.10,.012,-.02), V(sx*.19,.005,.02), V(sx*.33,-.018,.10)]
        grips(fk, tube, [(.06,.015,-.015),(.14,.012,.0),(.33,-.018,.095)]); fk.box("trim_dark", 0, .035, -.10, .16, .05, .03, bottom=True); fk.box("dial", 0, .04, -.083, .14, .042, .004)
    if not sc:   # frame, swing arm, engine, exhaust, foot rests
        F = "trim_dark" if not sport else "metal"; tube(m, F, curve([head-up*.05, V(0,.76,-.05), V(0,.70,.26), V(0,.74,.60)]), .024, 12); tube(m, F, curve([head-up*.12, V(0,.52,zf+.40), V(0,.34,zf+.46)]), .021, 12)
        for sx in (1, -1): tube(m, F, curve([V(sx*.02,.36,zf+.45), V(sx*.10,.27,zf+.53), V(sx*.10,.27,.10), V(sx*.10,.36,.24), V(sx*.09,.68,.27)]), .0145, 10); tube(m, F, [V(sx*.09,.40,.24), V(sx*.09,.74,.62)], .012); tube(m, "trim_dark" if not sport else "metal", curve([V(sx*.085,.37,.23), V(sx*.105,.35,.40), V(sx*(w_r*.5+.036),r+.002,zr)]), .021 if sport else .017, 10); ell(m, "metal", V(sx*(w_r*.5+.038), r, zr), .016, .030, .038, 12, 8)
        tube(m, "metal", [V(-.13,r,zr), V(.13,r,zr)], .010); engine(m, tube, -.03 if not sport else -.05, 1.0 if not sport else 1.12)
        x = -(w_r*.5+.028); tube(m, "trim_dark", [V(x,.445,.18), V(x,r+.052,zr)], .008); tube(m, "trim_dark", [V(x,.325,.18), V(x,r-.052,zr)], .008)
        with m.push(x, r, zr, 0, 0, 90): m.lathe("disc", [(.055,-.003),(.058,0),(.055,.003)], 24)
        loft(m, "trim_dark", [(.17,x,.452,.016,.008),(.42,x,.418,.020,.010),(zr-.02,x,r+.070,.020,.010),(zr+.03,x,r+.05,.012,.006)], 12, 3)
        for sx in (1, -1): tube(m, "metal", [V(sx*.10,.30,.13), V(sx*.17,.30,.14)], .010); tube(m, "seat", [V(sx*.165,.30,.14), V(sx*.25,.305,.145)], .0135, 10); tube(m, "metal", [V(sx*.09,.42,.40), V(sx*.16,.40,.45)], .009); tube(m, "seat", [V(sx*.155,.40,.45), V(sx*.225,.405,.455)], .012, 10)
        tube(m, "metal", curve([V(-.13,.31,.10), V(-.155,.30,0), V(-.155,.315,-.05), V(-.19,.315,-.055)]), .007); tube(m, "trim_dark", curve([V(-.10,.27,.10), V(-.155,.17,.14), V(-.19,.12,.19)]), .010)
        e0 = V(.03,.63,-.21 if not sport else -.24); tube(m, "chrome", curve([e0, V(.05,.60,-.30), V(.075,.44,-.335), V(.10,.29,-.27), V(.115,.235,-.10), V(.125,.25,.14), V(.145,.31,.32)], 8), .0185, 14)
        if sport: loft(m, "metal", [(.30,.150,.31,.022,.024),(.36,.165,.345,.046,.058),(.55,.180,.44,.052,.066),(.72,.190,.53,.050,.062),(.76,.192,.55,.036,.046)], 22, 2.4); loft(m, "trim_dark", [(.755,.192,.548,.037,.047),(.80,.194,.57,.030,.038),(.775,.193,.558,.022,.028)], 18, 2.4)
        else: loft(m, "chrome", [(.30,.148,.30,.022,.022),(.36,.155,.315,.040,.040),(.70,.165,.365,.043,.043),(.80,.168,.38,.034,.034),(.815,.168,.382,.020,.020)], 22, 2.0); loft(m, "trim_dark", [(.44,.198,.335,.010,.026),(.50,.203,.342,.012,.030),(.64,.206,.362,.011,.028),(.70,.203,.37,.006,.018)], 12, 3)
    if kind == "classic":
        loft(m, "paint", [(-.315,0,.835,.035,.035),(-.295,0,.840,.075,.066),(-.23,0,.856,.118,.092),(-.12,0,.868,.142,.105),(.0,0,.858,.132,.098),(.09,0,.836,.100,.080),(.15,0,.818,.070,.055)], 32, 2.5)
        for sx in (1, -1): loft(m, "trim_dark", [(-.14,sx*.128,.838,.010,.020),(-.08,sx*.134,.835,.014,.052),(.02,sx*.118,.822,.014,.052),(.08,sx*.090,.812,.008,.026)], 14, 2.6); flank(m, "badge", sx*.1505, .884, -.13, .115, .024)
        with m.push(0, .962, -.13, 0, 0): m.lathe("chrome", [(.036,0),(.036,.010),(.026,.016),(0,.017)], 24)
        loft(m, "seat", [(.085,0,.824,.075,.022),(.12,0,.830,.108,.040),(.28,0,.824,.130,.046),(.42,0,.836,.128,.046),(.62,0,.852,.118,.044),(.76,0,.856,.092,.034),(.79,0,.856,.055,.020)], 26, 3.2)
        loft(m, "paint", [(.12,0,.760,.055,.035),(.18,0,.735,.115,.075),(.34,0,.720,.122,.082),(.52,0,.768,.105,.050),(.74,0,.806,.080,.032),(.86,0,.822,.048,.018)], 26, 2.9)
        for sx in (1, -1): shock(m, tube, V(sx*.128,.72,.50), V(sx*(w_r*.5+.040),r+.03,zr-.02), "chrome"); tube(m, "chrome", curve([V(sx*.10,.80,.52), V(sx*.125,.835,.66), V(sx*.105,.855,.84), V(sx*.03,.862,.90)]), .010, 10)
        fender(m, V(0,r,zr), r+.05, -1.0, 1.15, .078, "trim_dark"); tail(m, tube, flat, .885, .792)
    if sport:
        loft(m, "paint", [(-.36,0,.855,.045,.032),(-.33,0,.868,.105,.075),(-.22,0,.885,.150,.105),(-.08,0,.878,.152,.108),(.05,0,.848,.112,.088),(.14,0,.815,.070,.055)], 32, 2.7)
        loft(m, "seat", [(.09,0,.805,.075,.022),(.14,0,.812,.125,.036),(.30,0,.818,.138,.038),(.40,0,.834,.110,.036),(.43,0,.842,.070,.022)], 26, 3.2); loft(m, "seat", [(.43,0,.880,.07,.018),(.48,0,.894,.095,.026),(.64,0,.918,.088,.024),(.72,0,.930,.05,.014)], 22, 3.2)
        loft(m, "paint", [(.10,0,.745,.060,.040),(.20,0,.752,.125,.055),(.40,0,.800,.135,.056),(.60,0,.858,.115,.050),(.78,0,.912,.075,.030),(.86,0,.930,.035,.014)], 28, 2.8)
        # nose with two slim lamps, belly fairing with an air intake, screen
        loft(m, "paint", [(-.885,0,.760,.020,.012),(-.865,0,.768,.075,.034),(-.79,0,.792,.135,.064),(-.68,0,.822,.178,.090),(-.55,0,.845,.200,.104),(-.42,0,.850,.186,.092),(-.36,0,.848,.150,.070)], 34, 2.5)
        for sx in (1, -1):
            def lamp(u, v, sx=sx): x = .030+.105*u; z = -.868+.52*x*x*4.2+.012*v; return V(sx*x*(1 if 1 else 0), .772+.030*u+.020*(v-.5)*(1+.6*u)+.010, z-.004-.006*sin(pi*v))
            shell(m, "head", (lambda u, v: lamp(1-u, v)) if sx > 0 else lamp, 10, 4, None, .004)
            def pan(u, v, sx=sx):   # side panel: sweeps from the nose down round the engine to the belly
                zf0 = -.60+.27*u**1.15; zb = -.12+.20*u-.05*sin(pi*u); z = zf0+(zb-zf0)*v; y = .835-.60*u+.05*(v-.5)*(1-u); x = .196+.028*sin(pi*min(1,u*1.15))-.150*max(0,u-.72)**1.35/.28**1.35*.72-.050*(v**2.2)*(1-u*.4); return V(sx*x, y, z)
            fu = (lambda u, v: pan(u, 1-v)) if sx > 0 else pan
            shell(m, "paint", fu, 24, 16, "trim_dark", .006)
            loft(m, "grille", [(-.33,sx*.212,.60,.012,.020),(-.29,sx*.216,.605,.014,.046),(-.20,sx*.206,.612,.014,.050),(-.15,sx*.195,.616,.008,.022)], 14, 2.8); flank(m, "badge", sx*.232, .50, -.17, .17, .034)
            tube(m, "trim_dark", [V(sx*.15,.86,-.63), V(sx*.23,.905,-.60)], .008); ell(m, "indicator_r" if sx > 0 else "indicator_l", V(sx*.224,.735,-.50), .020, .012, .026, 12, 6)
        loft(m, "paint", [(-.33,0,.250,.035,.025),(-.27,0,.232,.085,.040),(-.08,0,.222,.100,.042),(.10,0,.236,.078,.034),(.15,0,.246,.035,.015)], 24, 2.8); m.box("trim_dark", 0, .40, -.335, .27, .28, .035, bottom=True); [m.box("metal", 0, .415+i*.022, -.355, .25, .004, .006, bottom=True) for i in range(12)]
        shell(m, "glass_dark", lambda u, v: V((.5-v)*2*(.150-.045*u), .878+.150*u-.060*(2*v-1)**2, -.70+.27*u+.085*(2*v-1)**2), 10, 14, None, .003)
        shock(m, tube, V(0,.66,.27), V(0,.42,.38), "red"); fender(m, V(0,r,zr), r+.026, -1.05, .35, .10, "trim_dark"); tail(m, tube, flat, .865, .905, True, .05)
    if sc:
        # handlebar cowl with lamp and dash, leg shield, floor, body shells
        loft(fk, "paint", [(-.150,0,.105,.045,.030),(-.135,0,.108,.090,.055),(-.085,0,.116,.128,.070),(-.02,0,.124,.130,.060),(.045,0,.130,.095,.040),(.065,0,.130,.050,.022)], 28, 2.5); head_lamp(fk, V(0, .100, -.148), .066, 6, "chrome")
        fk.push(0, .166, .012, 0, 32); fk.box("trim_dark", 0, 0, 0, .15, .012, .080, bottom=True); fk.box("dial", 0, .0125, 0, .135, .002, .068); fk.stack.pop()
        grips(fk, tube, [(.05,.130,.03),(.16,.130,.055),(.335,.118,.125)])
        def apron(u, v): x = (v*2-1); w = .115+.105*sin(pi*min(1, u*.62+.12))**1.1; return V(-x*w, .875-.60*u, zf+.165+.050*u+.10*u*u+.20*x*x*(.55+.45*u)*w/.2)
        shell(m, "paint", apron, 22, 18, "trim_dark", .022); loft(m, "paint", [(zf+.085,0,.63,.030,.070),(zf+.10,0,.63,.055,.120),(zf+.16,0,.64,.062,.150),(zf+.22,0,.64,.045,.140)], 20, 2.4); flank(m, "badge", 0, 0, 0, 0, 0) if 0 else flat(m, "badge", 0, .66, zf+.083, .085, .017, -1)
        for sx in (1, -1): ell(m, "indicator_r" if sx > 0 else "indicator_l", V(sx*.142, .70, zf+.262), .030, .018, .016, 14, 6)
        loft(m, "paint", [(-.31,0,.262,.120,.030),(-.24,0,.250,.165,.040),(.02,0,.250,.170,.042),(.12,0,.268,.150,.050),(.17,0,.30,.10,.05)], 26, 4); loft(m, "seat", [(-.30,0,.297,.10,.006),(-.27,0,.298,.145,.009),(.01,0,.298,.150,.009),(.05,0,.30,.12,.006)], 20, 5); [tube(m, "metal", [V(x_,.309,-.26), V(x_,.309,.0)], .004) for x_ in (-.10,-.05,0,.05,.10)]
        loft(m, "paint", [(.035,0,.500,.060,.150),(.06,0,.505,.112,.205),(.14,0,.525,.152,.215),(.28,0,.565,.176,.190),(.44,0,.610,.180,.152),(.62,0,.655,.160,.115),(.80,0,.698,.118,.078),(.90,0,.722,.070,.042),(.925,0,.726,.035,.020)], 34, 2.7)
        for sx in (1, -1): loft(m, "trim_dark", [(.20,sx*.165,.475,.012,.02),(.26,sx*.172,.468,.016,.045),(.42,sx*.172,.500,.016,.040),(.52,sx*.160,.535,.008,.014)], 14, 2.8); flank(m, "badge", sx*.1835, .615, .40, .15, .030); tube(m, "chrome", curve([V(sx*.10,.775,.66), V(sx*.105,.825,.84), V(sx*.06,.845,.935), V(0,.848,.95)]), .010, 10)
        loft(m, "seat", [(.045,0,.752,.065,.018),(.08,0,.760,.118,.034),(.24,0,.762,.148,.040),(.44,0,.776,.150,.042),(.64,0,.798,.130,.040),(.78,0,.812,.090,.028),(.81,0,.814,.05,.014)], 28, 3.1)
        loft(m, "metal", [(.30,-.075,.330,.03,.04),(.36,-.090,.315,.045,.070),(.56,-.095,.262,.045,.075),(.70,-.092,.240,.035,.060),(.74,-.090,.238,.018,.035)], 20, 2.8); loft(m, "trim_dark", [(.44,.095,.27,.03,.03),(.50,.105,.275,.042,.045),(.74,.110,.300,.044,.048),(.80,.110,.305,.03,.034)], 18, 2.6); tube(m, "metal", curve([V(.03,.33,.28), V(.07,.24,.36), V(.10,.265,.47)]), .014, 10); shock(m, tube, V(.10,.56,.56), V(.092,.275,zr+.02), "trim_dark"); shock(m, tube, V(-.10,.56,.56), V(-.092,.275,zr+.02), "trim_dark")
        fender(m, V(0,r,zr), r+.03, -.8, 1.35, .070, "trim_dark"); tail(m, tube, flat, .925, .700, True, .06); tube(m, "trim_dark", curve([V(-.09,.24,-.02), V(-.16,.13,.02), V(-.20,.05,.07)]), .010)
    Af = bwheel(r, w_f, 5 if not sc else 6, .50 if not sc else .48, False).arrays(); Ar = bwheel(r, w_r, 5 if not sc else 6, .42, not sport).arrays()
    t = write_glb(f"{OUT}/{name}.glb", [("body", m, (0,0,0)), ("fork", fk, head), ("wheel_f", Af, ax), ("wheel_r", Ar, (0,r,zr))])
    hx, hy, hz = (.27,-.012,.075) if sport else (.275,.123,.105) if sc else (.30,.153,.143)
    META[name] = dict(kind="bike", size=[.75, 1.2, round(wb+2*r,2)], wheel_r=r, base=wb, head_pos=[float(v) for v in head], seat=[0, .845 if not sc else .795, .27 if not sc else .30], hands=[hx, float(head[1])+hy, float(head[2])+hz], feet=[.2, .315 if not sc else .31, .14 if not sc else -.10], exit=[-.8, 0, .25], head=[0, .80 if sport else .85 if not sc else .96, -.88 if sport else zf+.2], tail=[0, .905 if sport else .79 if not sc else .70, .92], lean=.42 if sport else .1); print(name, t)
