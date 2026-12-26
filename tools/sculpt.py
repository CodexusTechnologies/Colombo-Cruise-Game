"""Statues sculpted as smooth solid forms, modelled after photographs of the real ones.

Every figure is a blend of soft volumes (a signed distance field). Head, hands and body are cut out of
that field separately, so that eyelids, lips, curls and fingers stay sharp. Normals come straight from
the field and every crease is shaded, which keeps the carving clear from any distance.
Figures face +z, x is the figure's own left hand side. The seat or the feet stand at y = 0."""
import numpy as np, functools
from skimage.measure import marching_cubes
from scipy.spatial import cKDTree
import fast_simplification as fs
A = np.array; pi = np.pi
def smin(a, b, k): h = np.clip(.5+.5*(b-a)/k, 0, 1); return b*(1-h)+a*h-k*h*(1-h)
def smax(a, b, k): return -smin(-a, -b, k)
def ell(p, c, r, rz=0, rx=0, ry=0):
    q = p-A(c)
    for ang, i, j in ((ry,2,0),(rx,1,2),(rz,0,1)):
        if ang: a = np.radians(ang); u, v = q[...,i].copy(), q[...,j].copy(); q = q.copy(); q[...,i] = u*np.cos(a)+v*np.sin(a); q[...,j] = -u*np.sin(a)+v*np.cos(a)
    k0 = np.linalg.norm(q/A(r), axis=-1); k1 = np.linalg.norm(q/A(r)**2, axis=-1); return k0*(k0-1)/np.maximum(k1, 1e-9)
def cap(p, a, b, ra, rb):
    a, b = A(a, float), A(b, float); d = b-a; h = np.clip(((p-a)@d)/(d@d), 0, 1); return np.linalg.norm(p-a-h[...,None]*d, axis=-1)-(ra+(rb-ra)*h)
def path(p, P, R, k=.02):
    d = None
    for a, b, r0, r1 in zip(P, P[1:], R, R[1:]): e = cap(p, a, b, r0, r1); d = e if d is None else smin(d, e, k)
    return d
def curve(P, n=6):   # smooth line through points
    P = [A(q, float) for q in P]; Q = [2*P[0]-P[1]]+P+[2*P[-1]-P[-2]]; out = []
    for i in range(1, len(Q)-2):
        a, b, c, d = Q[i-1:i+3]
        for t in np.linspace(0, 1, n, endpoint=False): out.append(.5*((2*b)+(c-a)*t+(2*a-5*b+4*c-d)*t*t+(3*b-a-3*c+d)*t**3))
    return out+[P[-1]]
def cord(p, P, r, n=5, r1=None): Q = curve(P, n); return path(p, Q, np.linspace(r, r if r1 is None else r1, len(Q)), .004)
def box(p, c, r, e=.02): q = np.abs(p-A(c))-A(r)+e; return np.linalg.norm(np.maximum(q, 0), axis=-1)+np.minimum(q.max(-1), 0)-e
def ring(p, c, R, r, sz=1.0, tilt=0):   # flat ring round the y axis
    q = p-A(c); y = q[...,1]-tilt*q[...,2]; return np.sqrt((np.sqrt(q[...,0]**2+(q[...,2]*sz)**2)-R)**2+y**2)-r
def union(L, k): d = L[0]; [d := smin(d, e, k) for e in L[1:]]; return d
def beads(p, C, r): return cKDTree(np.asarray(C)).query(p.reshape(-1, 3), distance_upper_bound=.3)[0].clip(0, .3).reshape(p.shape[:-1])-r
def pleat(u, w=.55):   # cloth folds: broad rounded ridges parted by narrow grooves
    return 1-w*2*(.5+.5*np.cos(2*u))**2.6
def lines(x, pos, w): return sum(np.exp(-((x-q)/w)**2) for q in pos)

# ------------------------------------------------ building surfaces
def surface(f, lo, hi, h, tris, keep=None):
    lo, hi = A(lo, float), A(hi, float); n = np.ceil((hi-lo)/h).astype(int)+1; ax = [lo[i]+np.arange(n[i])*h for i in range(3)]; D = []
    for i in range(0, n[0], 16): D.append(f(np.stack(np.meshgrid(ax[0][i:i+16], ax[1], ax[2], indexing="ij"), -1)))
    V, F, _, _ = marching_cubes(np.concatenate(D), 0, spacing=(h,)*3); V = V+lo; g = np.cross(V[F[:,1]]-V[F[:,0]], V[F[:,2]]-V[F[:,0]])
    if len(F) > tris: V, F = fs.simplify(V.astype(np.float32), F.astype(np.int32), 1-tris/len(F), agg=5); V = V.astype(float)
    N = normal(f, V, h*.6); g = np.cross(V[F[:,1]]-V[F[:,0]], V[F[:,2]]-V[F[:,0]])
    if np.sum(g*N[F].mean(1)) < 0: F = F[:, ::-1]
    return V, F, N
def normal(f, V, e):
    N = np.stack([f(V+A(d)*e)-f(V-A(d)*e) for d in np.eye(3)], -1); return N/np.maximum(1e-9, np.linalg.norm(N, axis=-1))[:,None]
def shade(f, V, N):   # how much light reaches the bottom of each crease
    c = np.ones(len(V))
    for e, w in ((.012,.55),(.035,.50),(.11,.45)): c *= 1-w*np.clip(1-f(V+N*e)/e, 0, 1)
    return np.clip(c, .16, 1)**1.15

# ------------------------------------------------ the head of a Buddha image. origin at the base of the neck
def _curls():
    P = []; n = 560; ga = pi*(3-5**.5)
    for i in range(n):
        y = 1-2*(i+.5)/n; r = (1-y*y)**.5; q = A([np.cos(i*ga)*r, y, np.sin(i*ga)*r])*[.219,.266,.241]+[0,.44,-.012]; P.append(q)
    for i in range(120):
        y = 1-1.25*(i+.5)/120; r = max(0, 1-y*y)**.5; P.append(A([np.cos(i*ga)*r, y, np.sin(i*ga)*r])*[.108,.098,.103]+[0,.700,-.03])
    P = A(P); return P[P[:,1] > hairline(P[:,2])+.012]
def hairline(z): return .560-.60*np.clip(.13-z, 0, .30)
CURLS = _curls()
def _low_curls():   # small curls and a low, broad crown
    P = []; ga = pi*(3-5**.5)
    for n, r, c in ((1100, (.217,.262,.240), (0,.44,-.012)), (260, (.128,.086,.122), (0,.655,-.028))):
        for i in range(n): y = 1-(2 if n > 500 else 1.3)*(i+.5)/n; q = max(0, 1-y*y)**.5; P.append(A([np.cos(i*ga)*q, y, np.sin(i*ga)*q])*r+c)
    P = A(P); return P[P[:,1] > hairline(P[:,2])+.008]
LOW = None
def head(p, flame=False, low=False):
    x, y, z = p[...,0], p[...,1], p[...,2]; ax = np.abs(x)
    d = union([cap(p, (0,-.12,-.03), (0,.17,-.005), .136, .118), ell(p, (0,.40,.02), (.190,.262,.210)), ell(p, (0,.275,.078), (.140,.125,.132)), ell(p, (0,.205,.140), (.055,.042,.048))], .05)
    d = d+.006*lines(y+z*.35, (.045,.095,.140), .008)*(z > -.03)                     # three lines on the neck
    m = p.copy(); m[...,0] = ax                                                    # features are mirrored
    d = smin(d, ell(m, (.092,.318,.150), (.056,.058,.050)), .04)                       # cheeks
    d = smax(d, -ell(m, (.080,.418,.238), (.060,.026,.022)), .018)                      # eye sockets
    d = smin(d, cap(p, (0,.450,.206), (0,.345,.250), .017, .0215), .016); d = smin(d, ell(p, (0,.329,.255), (.0265,.0215,.0250)), .010); d = smin(d, ell(m, (.0265,.323,.236), (.0150,.0140,.0190)), .007); d = smax(d, -ell(m, (.0130,.3125,.2530), (.0062,.0050,.0090)), .003)
    d = smin(d, cord(m, [(.018,.446,.221),(.060,.472,.212),(.105,.470,.193),(.152,.440,.150)], .0085, 5, .0050), .009)   # arched brows
    ball = ell(m, (.080,.405,.193), (.047,.0265,.0275), rz=-5); d = smin(d, ball, .004)                     # eyeball under a lowered lid
    lid = cord(m, [(.034,.400,.217),(.058,.3965,.2255),(.084,.3965,.2235),(.112,.402,.2055),(.130,.409,.1870)], .0034, 4, .0024); d = smin(d, lid, .003); d = smax(d, -cord(m, [(.034,.3935,.2195),(.058,.3895,.2285),(.084,.3895,.2265),(.112,.3955,.2085)], .0027, 4), .0015); d = smin(d, cord(m, [(.036,.3850,.2150),(.060,.3790,.2230),(.086,.3795,.2215),(.112,.3880,.2040)], .0032, 4), .004)
    d = smax(d, -cord(m, [(.036,.424,.216),(.062,.4335,.2195),(.092,.4330,.2130),(.122,.422,.193)], .0026, 4), .003)                 # crease above the lid
    d = smin(d, union([ell(m, (.0135,.2815,.2215), (.0200,.0095,.0155), rz=-10), cord(m, [(.0,.2785,.2320),(.026,.2790,.2255),(.052,.2745,.2040)], .0070, 4, .0030)], .006), .004)       # upper lip with its bow
    d = smin(d, ell(p, (0,.2595,.2180), (.0360,.0115,.0170)), .005); d = smax(d, -cord(m, [(0,.2700,.2405),(.028,.2705,.2330),(.056,.2745,.2070)], .0028, 4), .0015); d = smax(d, -ell(p, (0,.2985,.2440), (.0060,.0120,.0060)), .004); d = smax(d, -ell(p, (0,.2380,.2150), (.030,.0060,.0080)), .008)
    ear = union([cord(m, [(.182,.455,.006),(.196,.492,-.022),(.202,.480,-.056),(.200,.420,-.058),(.196,.350,-.030),(.192,.270,-.004),(.186,.226,.004)], .0125, 4, .0165), cord(m, [(.184,.415,.012),(.188,.350,.012),(.189,.285,.010),(.186,.226,.006)], .0110, 4, .0160), ell(m, (.188,.425,-.026), (.012,.045,.032))], .004); d = smin(d, ear, .005); d = smax(d, -ell(m, (.202,.290,.002), (.020,.052,.0065)), .002)
    global LOW
    if low and LOW is None: LOW = _low_curls()
    if low: return np.minimum(d, smin(smax(union([ell(p, (0,.44,-.012), (.212,.257,.234)), ell(p, (0,.655,-.028), (.122,.080,.116))], .05), hairline(z)-y, .010), beads(p, LOW, .0098), .003))
    cap_ = smax(union([ell(p, (0,.44,-.012), (.212,.259,.234)), ell(p, (0,.700,-.03), (.100,.090,.095))], .045), hairline(z)-y, .010); hair = smin(cap_, beads(p, CURLS, .0145), .003); d = np.minimum(d, hair)
    if flame:
        t = np.clip((y-.78)/.30, 0, 1); a = np.arctan2(x, z+.03); w = .052*(1-t)**.8*(1+.55*np.sin(t*pi)); fl = np.maximum((np.sqrt(x**2+(z+.03)**2)-w*(1+.16*np.cos(a*6)))*.75, np.maximum(.76-y, y-1.10)); d = np.minimum(d, union([fl, ring(p, (0,.785,-.03), .045, .013)], .006))
    return d
def hairmask(o): return lambda c: ((c[:,1]-o[1]) > hairline(c[:,2]-o[2])+.004) & (np.abs(c[:,0]) < .30) & (c[:,1]-o[1] > .30) & ~((np.abs(c[:,0]) > .176) & (c[:,1]-o[1] < .50) & (c[:,2]-o[2] > -.095))
def robe(p, d, y0=.86, fold=1.0, bare=True):   # thin pleated cloth over the left shoulder
    x, y, z = p[...,0], p[...,1], p[...,2]; q = .50*(x+.40)-.866*(y-y0); m = np.clip(q/.010, 0, 1)*(x > -.50) if bare else 1.
    u = (q-.045)*36+1.6*np.sin(x*2.2+z*1.0); f = .0105*fold*pleat(u)*np.clip((q-.04)/.02, 0, 1); hem = .011*np.clip(1-np.abs(q-.020)/.017, 0, 1)**.5 if bare else 0
    return d-(m*.013+f*m+hem*m)*(y > .30)
def sash(p, y0):   # folded shoulder cloth that falls over the chest, as on the Thai images
    x, y, z = p[...,0], p[...,1], p[...,2]; return box(p-A((.0,y0,0)), (.245,.0,.0), (.082,.34,.60), .01)+0*x

# ------------------------------------------------ seated images
def hand_flat(p, c, s, r=.0205, L=.215):
    """open hand lying palm up. s = +1 fingers point to +x"""
    q = (p-A(c))*[s,1,1]; F = [ell(q, (-.105,.000,.010), (.115,.030,.082)), ell(q, (-.045,.006,.0), (.080,.026,.080))]
    for i, (z, l) in enumerate(((-.060,.86),(-.020,1.0),(.020,.97),(.058,.80))): F.append(path(q, [(-.02,.004,z),(.05+.02*l,.014,z*1.02),(.02+L*l*.62,.012,z*.98),(.02+L*l*.86,.002,z*.92)], [r*1.05,r,r*.92,r*.74], .004))
    return union(F, .006)
def foot(p, c, ry, s, sole=1):
    a = np.radians(ry); q = p-A(c); q = np.stack([(q[...,0]*np.cos(a)-q[...,2]*np.sin(a))*s, q[...,1]*sole, q[...,0]*np.sin(a)+q[...,2]*np.cos(a)], -1); F = [ell(q, (-.03,0,0), (.200,.046,.078)), ell(q, (-.17,0,0), (.070,.052,.060)), ell(q, (.095,.004,.0), (.075,.040,.084))]
    for i in range(5): F.append(path(q, [(.13,.004,-.064+i*.032),(.205-.010*i-.006*(i-2)**2*.3,.006,-.066+i*.033)], [.021,.0185-.0014*i], .004))
    return union(F, .008)
def seated_body(p, mudra, thai):
    x, y, z = p[...,0], p[...,1], p[...,2]; ax = np.abs(x)
    legs = union([ell(p, (0,.24,-.08), (.56,.25,.40)), cap(p, (.26,.22,.02), (.90,.155,.30), .235, .175), cap(p, (-.26,.22,.02), (-.90,.155,.30), .235, .175), cap(p, (.92,.150,.32), (-.22,.150,.60), .150, .095), cap(p, (-.92,.150,.32), (.24,.245,.55), .160, .105)], .07)
    u = ax*10+z*21-y*8; legs = legs-.0090*pleat(u)*np.clip((ax-.12)*6, 0, 1)*np.clip((y-.015)*14, 0, 1); legs = legs-.010*np.clip(1-np.abs(y-.045-.10*np.clip(.5-ax, 0, .5))/.022, 0, 1)*(z > .2)
    body = union([ell(p, (0,.52,-.03), (.355,.36,.250)), ell(p, (0,.98,-.03), (.455,.36,.262)), ell(p, (0,1.20,-.05), (.47,.125,.175)), ell(p, (0,1.30,-.05), (.26,.10,.14)), ell(p, (-.47,1.135,-.045), (.165,.175,.165)), ell(p, (.47,1.135,-.045), (.165,.175,.165)), ell(p, (-.185,1.03,.125), (.21,.15,.10)), ell(p, (.185,1.03,.125), (.21,.15,.10)), cap(p, (0,1.24,-.05), (0,1.44,-.03), .142, .124)], .13)
    body = smin(body, ell(p, (-.21,1.015,.226), (.016,.016,.014)), .008); left = path(p, [(.52,1.10,-.045),(.655,.68,-.02),(.23,.405,.44)], [.152,.124,.070], .06); left = left-.0085*pleat(y*20+z*12-x*6)*np.clip((.36-z)*12, 0, 1)-.008*np.clip(1-np.abs(z-.355)/.016, 0, 1)
    d = robe(p, smin(body, left, .06)); d = smin(d, legs, .035)
    if thai:
        s = np.maximum(d-.024+.004*pleat(x*95), np.maximum(np.abs(x-.265-.10*(y-1.0))-.078, np.maximum(.60-y+.035*np.abs(np.sin(x*62)), y-1.34))); d = np.minimum(d, np.where(z > -.02, s, 9))
    right = path(p, [(-.52,1.10,-.045),(-.655,.68,-.02),(-.23,.450,.44)] if mudra == "dhyana" else [(-.52,1.10,-.045),(-.66,.68,.06),(-.735,.42,.44)], [.142,.112,.060], .06); d = smin(d, right, .05)
    d = smin(d, foot(p, (.42,.345,.44), -12, 1, -1), .012); return smin(d, foot(p, (-.40,.085,.665), 14, -1), .012)
LEFT = lambda p: path(p, [(.52,1.10,-.045),(.655,.68,-.02),(.23,.405,.44)], [.152,.124,.070], .06)
RIGHT = lambda p, m: path(p, [(-.52,1.10,-.045),(-.655,.68,-.02),(-.23,.450,.44)] if m == 'dhyana' else [(-.52,1.10,-.045),(-.66,.68,.06),(-.735,.42,.44)], [.142,.112,.060], .06)
def hands_dhyana(p):
    d = union([LEFT(p), hand_flat(p, (.075,.388,.505), -1)], .02); e = union([RIGHT(p, 'dhyana'), hand_flat(p, (-.075,.444,.505), 1)], .02); d = smin(d, e, .004)
    for s, y in ((1,.0),(-1,.0)): d = smin(d, path(p, [(s*.165,.455,.445),(s*.090,.505,.455),(s*.018,.522,.480)], [.030,.023,.0165], .008), .008)
    return d
def hand_down(p):   # right hand reaching for the earth
    F = [RIGHT(p, 'earth'), ell(p, (-.745,.345,.535), (.074,.090,.038), rx=24)]
    for i, (dx, l) in enumerate(((-.055,.88),(-.018,1.0),(.020,.97),(.056,.80))): F.append(path(p, [(-.745+dx,.315,.555),(-.745+dx*1.05,.235,.600),(-.745+dx,.235-.125*l,.628)], [.0225,.0205,.0150], .004))
    F.append(path(p, [(-.675,.375,.515),(-.652,.305,.560),(-.668,.245,.585)], [.026,.021,.015], .006)); return union(F, .010)
def seated(mudra="dhyana", flame=False, thai=False):
    H = A((0,1.31,-.02)); hd = lambda p: head(p-H, flame); hands = hands_dhyana if mudra == "dhyana" else lambda p: np.minimum(hand_down(p), smin(LEFT(p), hand_flat(p, (.075,.388,.505), -1), .02))
    return [(lambda p: seated_body(p, mudra, thai), (-1.18,-.06,-.62), (1.18,1.50,.86), .0112, .60), (hd, (-.27,1.36,-.30), (.27,2.10+(.36 if flame else 0),.29), .0052, .28), (hands, (-.86,.06,.24) if mudra != "dhyana" else (-.46,.34,.24), (.46,.66,.72), .0070, .12)]

# ------------------------------------------------ the brass Samadhi image of Viharamahadevi Park, measured from photographs
# broad square shoulders, upright arms, a smooth robe without folds, thin flat legs and a wide calm face
PARK_L = lambda p: path(p, [(.545,1.085,-.045),(.592,.535,-.015),(.225,.366,.430)], [.150,.118,.064], .05)
PARK_R = lambda p: path(p, [(-.545,1.085,-.045),(-.592,.535,-.015),(-.225,.420,.430)], [.148,.114,.058], .05)
PARK_S = A((1.22,1.09,1.12)); PARK_H = A((0,1.155,-.02))
def park_parts():
    def body(p):
        x, y, z = p[...,0], p[...,1], p[...,2]; ax = np.abs(x); m = p.copy(); m[...,0] = ax
        torso = union([ell(p, (0,.40,-.03), (.38,.34,.250)), ell(p, (0,.66,-.02), (.318,.36,.205)), ell(p, (0,.90,-.02), (.400,.34,.222)), ell(p, (0,1.035,-.035), (.520,.205,.205)), ell(p, (0,1.115,-.05), (.600,.110,.155)), ell(p, (0,1.190,-.05), (.30,.085,.135)), cap(p, (0,1.12,-.045), (0,1.32,-.03), .176, .150)], .17)
        torso = smin(torso, ell(m, (.548,1.085,-.045), (.152,.146,.152)), .13)
        q = .50*(x+.40)-.866*(y-.73); over = .5+.5*np.tanh(q/.010); over = over*(y > .32); hem = np.exp(-((q-.024)/.017)**2)*(y > .32); left = PARK_L(p); cuff = np.clip(1-np.abs(z-.300)/.012, 0, 1)**.5; left = left-.007*np.clip((.300-z)/.01, 0, 1)-.006*cuff
        d = smin(torso-.006*over-.0055*hem, left, .055); d = smin(d, PARK_R(p), .055)
        legs = union([ell(p, (0,.165,.02), (.72,.165,.46)), cap(p, (.25,.160,.02), (.930,.148,.250), .165, .146), cap(p, (-.25,.160,.02), (-.930,.148,.250), .165, .146)], .08)
        under = path(p, [(.930,.138,.275),(.35,.120,.500),(-.18,.088,.595),(-.36,.070,.620)], [.136,.118,.078,.056], .05); upper = path(p, [(-.930,.148,.275),(-.35,.190,.440),(.17,.232,.496),(.36,.252,.492)], [.140,.120,.080,.056], .05)
        ha = np.clip((x+.22)/.02, 0, 1); hb = np.clip((.22-x)/.02, 0, 1); legs = smin(legs, under-.006*ha, .040); legs = smin(legs, upper-.006*hb, .035)
        d = smin(d, legs, .045); d = smin(d, foot(p, (.47,.262,.487), 8, 1, -1), .016); return smin(d, foot(p, (-.47,.064,.640), -4, -1), .020)
    def hands(p):
        d = union([PARK_L(p), hand_flat(p, (.075,.344,.500), -1)], .02); e = union([PARK_R(p), hand_flat(p, (-.075,.400,.500), 1)], .02); d = smin(d, e, .004)
        for s in (1, -1): d = smin(d, path(p, [(s*.165,.411,.440),(s*.090,.461,.450),(s*.018,.478,.475)], [.030,.023,.0165], .008), .008)
        return d
    hd = lambda p: head((p-PARK_H)/PARK_S, False, True)*1.05
    return [(body, (-1.16,-.05,-.52), (1.16,1.36,.86), .0105, .55), (hd, (-.33,1.225,-.37), (.33,2.05,.34), .0052, .33), (hands, (-.46,.29,.235), (.46,.62,.72), .0068, .12)]
def park_hair(c): return hairmask((0,0,0))((c-PARK_H)/PARK_S)

# ------------------------------------------------ standing image with the hand raised, robe in even folds as at Avukana
def standing_parts():
    def body(p):
        x, y, z = p[...,0], p[...,1], p[...,2]; t = np.clip(y/1.9, 0, 1); a = np.arctan2(x, z); k = np.sqrt((x/(.40-.06*np.sin(t*2.6)))**2+((z+.02)/(.255-.02*t))**2); skirt = np.maximum((k-1)*.22, np.abs(y-1.02)-.94)
        skirt = skirt-.0110*pleat(y*21-np.abs(x)*10+1.2*np.sin(a))*np.clip((1.92-y)*5, 0, 1)*np.clip((y-.13)*14, 0, 1)-.012*np.clip(1-np.abs(y-.115)/.022, 0, 1); b = union([ell(p, (0,2.05,-.02), (.33,.40,.235)), ell(p, (0,2.44,-.03), (.445,.34,.250)), ell(p, (0,2.65,-.05), (.45,.12,.165)), ell(p, (0,2.76,-.05), (.25,.10,.14)), ell(p, (-.45,2.58,-.05), (.155,.17,.155)), ell(p, (.45,2.58,-.05), (.155,.17,.155)), cap(p, (0,2.70,-.05), (0,2.92,-.02), .142, .124)], .13)
        la = path(p, [(.49,2.55,-.05),(.57,2.12,-.04),(.505,2.34,.24)], [.144,.118,.070], .05)-.008*pleat(y*32+z*10); q = p.copy(); q[...,1] -= 1.46; d = smin(skirt, robe(q, smin(b, la, .06)), .05)
        w = .030+.016*np.clip((2.2-y)*.8, 0, 1); fall = np.maximum(np.maximum(np.abs(x-.565+.10*np.clip((2.1-y)*.7, 0, 1))-w, np.abs(z-.02)-.155), np.maximum(y-2.16, .62-y+.045*np.sin(z*26)))-.010*pleat(z*24); d = smin(d, fall, .05); d = smin(d, path(p, [(-.49,2.55,-.05),(-.58,2.12,.0),(-.56,2.46,.25)], [.136,.106,.056], .05), .05)
        for s in (-1, 1): d = smin(d, foot(p-A((s*.155,.052,.13)), (0,0,0), -90, 1), .01)
        return d
    def hands(p):
        F = [path(p, [(-.49,2.55,-.05),(-.58,2.12,.0),(-.56,2.46,.25)], [.136,.106,.056], .05), ell(p, (-.56,2.615,.300), (.074,.092,.032))]; F = [union(F, .045)]
        for dx, l in ((.055,.86),(.018,1.0),(-.020,.97),(-.056,.78)): F.append(path(p, [(-.56+dx,2.66,.302),(-.56+dx*1.04,2.76,.306),(-.56+dx,2.76+.125*l,.300)], [.0225,.0205,.0150], .004))
        F.append(path(p, [(-.495,2.575,.310),(-.462,2.655,.330),(-.468,2.725,.330)], [.026,.021,.015], .006)); G = [path(p, [(.49,2.55,-.05),(.57,2.12,-.04),(.505,2.34,.24)], [.144,.118,.070], .05), ell(p, (.49,2.445,.300), (.045,.078,.052))]
        for i in range(4): G.append(path(p, [(.47+.004*i,2.50-.038*i,.335),(.44,2.485-.038*i,.368),(.475,2.470-.038*i,.385)], [.0205,.0195,.0155], .004))
        return np.minimum(union(F, .010), union(G, .010))
    H = A((0,2.775,-.02)); return [(body, (-.86,-.04,-.42), (.86,2.96,.42), .0125, .62), (lambda p: head(p-H, True), (-.27,2.825,-.30), (.27,3.90,.29), .0056, .26), (hands, (-.70,2.24,.08), (.64,2.94,.44), .0075, .12)]

# ------------------------------------------------ reclining image, right side down, head resting on the hand
def reclining_parts():
    a = np.radians(82); O = A((-.98,.33,.02))
    def turn(p):   # brings a lying point into the upright frame of the head
        u = p-O; up = A((-np.sin(a), np.cos(a), 0)); side = A((np.cos(a), np.sin(a), 0)); return np.stack([u@side, u@up, u[...,2]], -1)
    def body(p):
        x, y, z = p[...,0], p[...,1], p[...,2]; d = path(p, [(-.90,.31,0),(-.45,.36,0),(0,.30,.0),(.45,.33,.0),(1.25,.24,.0),(2.0,.17,.0)], [.21,.27,.235,.265,.19,.12], .16); th = np.arctan2(y-.28, z); on = np.clip((x+.84+.35*(y-.3))*14, 0, 1)
        d = d-(.012+.0085*pleat(th*6.5+x*1.4))*on-.010*np.clip(1-np.abs(x+.80+.35*(y-.3))/.022, 0, 1)-.012*np.clip(1-np.abs(x-1.93)/.02, 0, 1); arm = path(p, [(-.72,.55,.04),(-.20,.635,.08),(.36,.545,.05)], [.120,.088,.054], .05)-.0065*pleat(x*30)*(x < .15); d = smin(d, arm, .04)
        d = smin(d, cap(p, (-.80,.33,0), (-1.12,.35,.02), .145, .122), .05); d = smin(d, path(p, [(-.92,.12,.10),(-1.34,.065,.26),(-1.50,.20,.14)], [.115,.088,.056], .04), .04)
        for k in (0, 1): d = smin(d, foot(np.stack([p[...,2]-.13, p[...,1]-.10-k*.115, p[...,0]-2.06], -1), (0,0,0), 0, 1), .012)
        return d
    def hands(p):
        F = [cap(p, (.24,.575,.06), (.40,.535,.05), .062, .046), ell(p, (.47,.525,.05), (.095,.032,.072))]
        for i, l in enumerate((.85,1.0,.96,.78)): F.append(path(p, [(.52,.530,-.008+i*.038),(.60,.522,-.010+i*.039),(.60+.12*l,.500,-.008+i*.038)], [.0215,.0200,.0145], .004))
        G = [cap(p, (-1.46,.15,.18), (-1.52,.235,.13), .058, .050), ell(p, (-1.545,.305,.10), (.040,.085,.070))]
        for i in range(4): G.append(path(p, [(-1.555,.35,.045+i*.036),(-1.550,.44,.045+i*.036),(-1.520,.52,.050+i*.034)], [.0215,.0200,.0150], .004))
        return np.minimum(union(F, .010), union(G, .010))
    c = O+A((-np.sin(a), np.cos(a), 0))*.42; return [(body, (-1.66,-.12,-.42), (2.30,.92,.42), .0165, .60), (lambda p: head(turn(p), False), (c[0]-.46,c[1]-.30,-.30), (c[0]+.34,c[1]+.30,.30), .0056, .27), (hands, (-1.66,.10,-.06), (.80,.64,.26), .0080, .13)]

# ------------------------------------------------ door guardian of a kovil
def guardian_parts():
    def face(p):
        q = p-A((0,2.08,.03)); m = q.copy(); m[...,0] = np.abs(q[...,0]); x, y, z = q[...,0], q[...,1], q[...,2]; d = union([ell(q, (0,0,0), (.135,.170,.145)), ell(q, (0,-.095,.050), (.090,.070,.090)), cap(q, (0,-.12,-.02), (0,-.30,-.03), .088, .096)], .03); d = smin(d, cap(q, (0,.045,.135), (0,-.018,.165), .012, .019), .010); d = smin(d, ell(m, (.020,-.020,.150), (.012,.011,.015)), .006)
        d = smax(d, -ell(m, (.055,.030,.150), (.040,.022,.020)), .010); d = smin(d, ell(m, (.055,.028,.118), (.032,.021,.024)), .003); d = smin(d, cord(m, [(.022,.030,.140),(.052,.048,.142),(.088,.034,.122)], .0038, 4), .002); d = smin(d, cord(m, [(.022,.026,.142),(.052,.010,.142),(.088,.030,.122)], .0038, 4), .002); d = smax(d, -ell(m, (.055,.029,.144), (.008,.008,.006)), .001); d = smin(d, cord(m, [(.014,.062,.144),(.050,.086,.138),(.098,.064,.106)], .0085, 4, .004), .006)
        d = smin(d, cord(m, [(.0,-.052,.158),(.035,-.050,.150),(.075,-.036,.128),(.100,-.012,.110)], .0095, 4, .0035), .006); d = smin(d, ell(q, (0,-.076,.142), (.034,.010,.016)), .004); d = smax(d, -cord(m, [(0,-.067,.162),(.030,-.066,.152),(.046,-.062,.142)], .0030, 4), .001); d = smin(d, ell(m, (.060,-.030,.110), (.040,.038,.036)), .020); d = smin(d, union([ell(m, (.136,.010,-.005), (.016,.045,.028)), ell(m, (.142,-.085,.0), (.020,.032,.030)), ell(m, (.142,-.128,.0), (.012,.020,.016))], .004), .006)
        c = p-A((0,2.21,0)); r = np.sqrt(c[...,0]**2+c[...,2]**2); an = np.arctan2(c[...,0], c[...,2]); y = c[...,1]; prof = np.interp(y, [-.01,.03,.06,.10,.13,.17,.20,.235,.265,.30,.34,.40,.46], [.150,.176,.150,.160,.122,.132,.098,.108,.074,.080,.050,.030,.0]); crown = np.maximum((r-prof*(1+.045*np.cos(an*14)))*.7, np.abs(y-.225)-.235); d = np.minimum(d, crown); d = smin(d, np.minimum(ell(c, (0,.075,.158), (.040,.055,.018)), ell(c, (0,.075,.168), (.018,.026,.016))), .002)
        return smin(d, ring(c, (0,-.002,0), .150, .012), .002)
    def body(p):
        x, y, z = p[...,0], p[...,1], p[...,2]; ax = np.abs(x); m = p.copy(); m[...,0] = ax
        d = union([cap(p, (.17,1.05,0), (.22,.55,.04), .150, .108), cap(p, (.22,.55,.04), (.205,.36,.0), .102, .098), cap(p, (.205,.36,.0), (.20,.10,0), .098, .056), cap(p, (-.15,1.05,0), (-.30,.62,.14), .150, .108), cap(p, (-.30,.62,.14), (-.27,.42,.10), .102, .098), cap(p, (-.27,.42,.10), (-.22,.10,.10), .098, .056), ell(p, (0,1.10,0), (.29,.19,.19)), ell(p, (0,1.36,0), (.205,.26,.145)), ell(p, (0,1.66,0), (.33,.22,.18)), ell(m, (.33,1.755,-.01), (.13,.115,.12)), ell(m, (.135,1.64,.115), (.135,.095,.065)), cap(p, (0,1.8,0), (0,1.95,.0), .096, .088)], .06)
        d = smax(d, -ell(p, (0,1.285,.148), (.012,.014,.012)), .006); d = d+.004*np.exp(-(x/.010)**2)*((y > 1.30) & (y < 1.60) & (z > 0))
        for s, f, kx in ((1,(.21,.05,.10),0),(-1,(-.25,.06,.20),0)): d = smin(d, foot(p-A((f[0],.050,f[2]+.02)), (0,0,0), -90, 1), .01); d = smin(d, ring(p, (f[0]-.005 if s > 0 else -.222,.150,f[2]-.09), .062, .016), .003); d = smin(d, ring(p, (f[0]-.005 if s > 0 else -.225,.185,f[2]-.09), .062, .010), .003)
        on = (y < 1.14) & (y > .62); d = d-(.010+.0085*pleat(np.where(x > -.02, y*30-x*26, y*30+x*26)))*on*np.clip((1.14-y)*12, 0, 1); d = d-.012*np.clip(1-np.abs(y-.635-.05*np.sin(ax*9))/.018, 0, 1)*(y < .72)
        d = smin(d, ring(p, (0,1.175,0), .262, .030, 1.40), .008); d = smin(d, ring(p, (0,1.120,0), .285, .013, 1.42), .003); t = np.linspace(0, 2*pi, 34)[:-1]; d = smin(d, beads(p, np.stack([.285*np.sin(t), 1.175+0*t, .285/1.42*np.cos(t)], -1), .017), .002); d = smin(d, np.minimum(ell(p, (0,1.172,.222), (.062,.052,.026)), ell(p, (0,1.172,.244), (.028,.024,.018))), .002)
        w = .055+.03*np.clip(1.1-y, 0, 1); tail = np.maximum(np.maximum(np.abs(x+.015)-w, np.abs(z-.222+.02*(1.1-y))-.020), np.maximum(y-1.13, .42-y+.03*np.abs(np.sin(x*60))))-.006*pleat(x*70); d = smin(d, tail, .004); d = smin(d, np.maximum(np.maximum(np.abs(ax-.17-.18*(1.12-y))-.035, np.abs(z-.190)-.018), np.maximum(y-1.13, .74-y))-.005*pleat(x*80), .006)
        d = smin(d, ell(m, (.36,1.40,.0)[:3], (.001,.001,.001)), .001); d = smin(d, path(m, [(.37,1.715,0),(.565,1.46,.06),(.485,1.345,.29)], [.100,.076,.047], .05), .05); d = smin(d, path(m, [(.33,1.77,-.07),(.60,1.885,-.06),(.585,2.20,-.02)], [.086,.066,.042], .04), .04)
        for c, R_, ax_ in (((.468,1.585,.028),.098,0),): d = smin(d, np.minimum(ell(m, (.545,1.585,.055), (.030,.060,.045)), cap(m, (.40,1.60,.10), (.545,1.545,.10), .015, .015)), .006)
        for c in ((.490,1.350,.262),(.493,1.356,.232)): d = smin(d, np.abs(np.linalg.norm(m-A(c), axis=-1)-.056)-.0+np.abs((m-A(c))@A((-.33,-.47,.94)))*1.6-.006, .003)
        for yy in (2.13,2.165): d = smin(d, ring(m, (.585,yy,-.025), .046, .011), .003)
        neck = lambda pts, r, rb, n: np.minimum(cord(p, pts, r), beads(p, [q for q in curve(pts, n)], rb)); d = np.minimum(d, neck([(-.17,1.835,.085),(-.10,1.765,.150),(0,1.735,.170),(.10,1.765,.150),(.17,1.835,.085)], .010, .0145, 5)); d = np.minimum(d, neck([(-.235,1.830,.070),(-.17,1.655,.175),(0,1.545,.180),(.17,1.655,.175),(.235,1.830,.070)], .009, .0165, 6)); d = np.minimum(d, np.minimum(ell(p, (0,1.530,.182), (.038,.045,.020)), ell(p, (0,1.735,.180), (.030,.034,.018))))
        d = np.minimum(d, cord(p, [(-.27,1.79,.06),(-.12,1.55,.172),(.05,1.33,.165),(.19,1.18,.10)], .0085)); return d
    def hands(p):
        m = p.copy(); m[...,0] = np.abs(p[...,0]); q = m-A((.585,2.20,-.02)); F = [path(m, [(.33,1.77,-.07),(.60,1.885,-.06),(.585,2.20,-.02)], [.086,.066,.042], .04), ell(q, (0,.055,.010), (.046,.062,.026))]
        for i, l in enumerate((.85,1.0,.95,.75)): F.append(path(q, [(-.034+i*.023,.095,.010),(-.036+i*.024,.150,.004),(-.034+i*.023,.150+.055*l,.012)], [.0135,.0125,.0095], .003))
        F.append(path(q, [(-.040,.035,.020),(-.070,.080,.030),(-.066,.115,.030)], [.016,.013,.010], .004)); g = m-A((.483,1.350,.315)); G = [path(m, [(.37,1.715,0),(.565,1.46,.06),(.485,1.345,.29)], [.100,.076,.047], .05), ell(g, (0,.004,.026), (.044,.046,.038))]
        for i in range(4): G.append(path(g, [(-.030,.034-.024*i,.052),(0,.036-.024*i,.072),(.030,.034-.024*i,.052)], [.0130,.0130,.0115], .003))
        club = union([path(p, [(.50,1.30,.36),(.50,.52,.345)], [.027,.036]), ell(p, (.50,.30,.345), (.100,.215,.100))], .02); r = p-A((.50,0,.345)); an = np.arctan2(r[...,0], r[...,2]); club = club-.010*np.cos(an*8)*((p[...,1] < .52) & (p[...,1] > .10)); club = smin(club, np.minimum(ring(p, (.50,.525,.345), .046, .015), np.minimum(ring(p, (.50,.090,.345), .040, .016), ring(p, (.50,1.05,.355), .032, .010))), .003); club = smin(club, ell(p, (.50,.055,.345), (.035,.050,.035)), .01)
        return np.minimum(np.minimum(union(F, .008), union(G, .008)), club)
    return [(body, (-.74,-.02,-.30), (.74,2.26,.42), .0118, .52), (face, (-.21,1.78,-.21), (.21,2.70,.25), .0056, .26), (hands, (-.70,-.01,-.09), (.72,2.44,.46), .0100, .22)]

# ------------------------------------------------ guard lion, sitting up, as beside the steps of old shrines
def lion_parts():
    def body(p):
        x, y, z = p[...,0], p[...,1], p[...,2]; m = p.copy(); m[...,0] = np.abs(x); d = union([ell(p, (0,.30,-.16), (.245,.28,.32)), ell(p, (0,.62,.06), (.225,.36,.215)), ell(p, (0,.66,.19), (.150,.20,.12)), path(m, [(.135,.56,.17),(.150,.30,.225),(.150,.09,.24)], [.105,.082,.072]), ell(m, (.150,.060,.325), (.092,.058,.115)), ell(m, (.225,.20,-.03), (.115,.175,.215)), ell(m, (.245,.065,.12), (.085,.060,.140))], .05)
        for i in range(4):
            for c, r in (((.095+i*.037,.045,.425-.012*(i-1.5)**2),.029),((.200+i*.032,.045,.250-.012*(i-1.5)**2),.026)): d = smin(d, ell(m, c, (r*.78,r*1.15,r*1.5)), .006); d = smin(d, ell(m, (c[0],c[1]-.012,c[2]+r*1.35), (.007,.009,.018)), .002)
        d = d-.006*np.sin(y*46)*((y > .40) & (y < .74) & (z > .17) & (np.abs(x) < .10)); C = []
        for r_ in range(6):
            for k in range(-4-r_//2, 5+r_//2): a = k*.30+(r_ % 2)*.15; yy = .90-r_*.058; C.append((np.sin(a)*(.250-.010*r_), yy, .05+np.cos(a)*(.215-.004*r_)))
        d = smin(d, beads(p, C, .036), .012); tail = cord(p, [(.05,.14,-.44),(.26,.10,-.42),(.33,.22,-.26),(.27,.36,-.20),(.30,.46,-.24)], .034, 6, .026); return smin(d, union([tail, ell(p, (.31,.52,-.25), (.055,.085,.055))], .02), .015)
    def face(p):
        x, y, z = p[...,0], p[...,1], p[...,2]; m = p.copy(); m[...,0] = np.abs(x); d = union([ell(p, (0,.98,.16), (.175,.190,.190)), ell(p, (0,.900,.330), (.118,.080,.105)), ell(m, (.052,.905,.385), (.062,.050,.055)), ell(p, (0,1.00,.330), (.060,.055,.090)), ell(p, (0,.822,.315), (.078,.034,.085))], .025)
        d = smax(d, -box(p, (0,.852,.40), (.092,.0155,.085), .008), .006); d = smin(d, ell(p, (0,.838,.385), (.045,.010,.062)), .004); T = [(k*.026,.862,.448-.010*k*k) for k in (-2,-1,0,1,2)]; d = np.minimum(d, beads(p, T, .0125)); d = smin(d, cap(m, (.070,.866,.425), (.070,.832,.428), .013, .005), .002)
        d = smin(d, union([ell(p, (0,.958,.443), (.040,.024,.024)), ell(m, (.026,.948,.436), (.020,.016,.020))], .006), .004); d = smax(d, -ell(m, (.020,.945,.460), (.0085,.0070,.010)), .002); d = smax(d, -ell(m, (.082,1.035,.330), (.046,.030,.030)), .010); d = smin(d, ell(m, (.082,1.033,.300), (.036,.027,.028)), .003); d = smax(d, -ell(m, (.080,1.033,.330), (.010,.010,.008)), .002); d = smin(d, cord(m, [(.026,1.045,.345),(.075,1.080,.335),(.135,1.060,.285)], .014, 4, .008), .008); d = smin(d, cord(m, [(.045,1.010,.340),(.082,1.000,.332),(.122,1.020,.300)], .0065, 4), .003)
        W = [(s*(.050+.028*j), .915-.022*i, .430-.018*j) for s in (-1,1) for i in range(3) for j in range(3)]; d = smax(d, -beads(p, W, .0052), .002); C = []
        for r_ in range(5):
            n = 17+3*r_
            for k in range(n): a = 2*pi*(k+.5*(r_ % 2))/n; R_ = .200+.018*r_; C.append((np.sin(a)*R_*1.02, .985+np.cos(a)*R_*1.08, .19-.058*r_))
        mane = np.minimum(beads(p, C, .036), ell(p, (0,.985,.0), (.255,.285,.21))); mane = np.minimum(mane, beads(p, C, .036)); d = smin(d, mane, .010); q = A(C); d = smin(d, union([ell(m, (.155,1.190,.130), (.050,.060,.030)), ell(m, (.150,1.225,.120), (.030,.045,.022))], .01), .008); return smax(d, -ell(m, (.157,1.190,.160), (.026,.036,.016)), .006)
    return [(body, (-.42,-.02,-.56), (.42,.98,.52), .0105, .48), (face, (-.34,.72,-.24), (.34,1.40,.53), .0070, .52)]

# ------------------------------------------------ East Asian robed figure with joined sleeves
def robed_parts():
    def body(p):
        x, y, z = p[...,0], p[...,1], p[...,2]; m = p.copy(); m[...,0] = np.abs(x); an = np.arctan2(x, z); r = .275+.10*np.clip(1-y/1.2, 0, 1); d = union([np.maximum((np.sqrt(x**2+(z*1.25)**2)-r)*.85, np.abs(y-.78)-.70), ell(p, (0,1.52,0), (.31,.32,.20)), ell(p, (0,1.78,-.01), (.30,.10,.15)), cap(p, (0,1.84,0), (0,2.0,.0), .080, .070)], .06); d = d-.016*pleat(an*9+.5*np.sin(y*3))*np.clip((1.36-y)*6, 0, 1); d = d-.010*np.clip(1-np.abs(y-.13)/.022, 0, 1)
        for s in (-1, 1): d = smin(d, path(p, [(s*.30,1.72,0),(s*.41,1.42,.05),(s*.13,1.355,.27)], [.110,.130,.105], .05)-.009*pleat(y*32+np.abs(x)*20), .04); sl = np.maximum(np.maximum(np.abs(x-s*.215)-.075-.03*(1.35-y), np.abs(z-.215)-.090), np.maximum(y-1.36, .74-y+.05*np.abs(np.sin(z*22))))-.009*pleat(z*62+x*20); d = smin(d, sl, .02)
        for s in (-1, 1): d = smin(d, cord(p, [(s*.17,1.845,.085),(s*.09,1.66,.185),(-s*.05,1.47,.205)], .020, 5), .006); d = smin(d, cord(p, [(s*.215,1.830,.075),(s*.135,1.64,.180),(0,1.42,.205)], .010, 5), .004)
        d = smin(d, ring(p, (0,1.30,0), .265, .026, 1.30), .006); d = smin(d, cord(p, [(.02,1.30,.25),(.035,.95,.275),(.02,.52,.305)], .022, 5), .008); d = smin(d, beads(p, [(.02,.52,.305),(.03,1.02,.285)], .040), .006); [d := smin(d, ell(p, (s*.12,.035,.27), (.075,.045,.125)), .01) for s in (-1,1)]
        B = curve([(-.15,1.84,.10),(-.13,1.58,.20),(0,1.44,.228),(.13,1.58,.20),(.15,1.84,.10)], 6); return np.minimum(d, beads(p, B, .024))
    def face(p):
        q = p-A((0,2.12,.02)); m = q.copy(); m[...,0] = np.abs(q[...,0]); d = union([ell(q, (0,.02,0), (.125,.165,.140)), ell(q, (0,-.075,.050), (.085,.070,.085)), cap(q, (0,-.10,-.02), (0,-.26,-.02), .072, .080)], .03); d = smin(d, cap(q, (0,.050,.128), (0,-.010,.152), .010, .0155), .009); d = smin(d, ell(m, (.016,-.014,.140), (.011,.010,.013)), .005); d = smax(d, -ell(m, (.052,.036,.142), (.036,.017,.016)), .008); d = smin(d, ell(m, (.052,.032,.112), (.030,.017,.021)), .003); d = smax(d, -cord(m, [(.026,.028,.137),(.052,.024,.137),(.080,.032,.120)], .0026, 4), .001); d = smin(d, cord(m, [(.018,.062,.136),(.050,.075,.130),(.088,.060,.104)], .0058, 4, .003), .005)
        d = smin(d, ell(q, (0,-.048,.132), (.027,.008,.014)), .003); d = smin(d, ell(q, (0,-.063,.129), (.022,.008,.013)), .003); d = smax(d, -cord(m, [(0,-.0555,.147),(.026,-.054,.136)], .0024, 4), .001); d = smin(d, cord(m, [(.120,.055,-.005),(.130,.080,-.030),(.130,.020,-.040),(.124,-.060,-.005)], .0100, 4), .004); beard = np.maximum(ell(q, (0,-.155,.108), (.050,.125,.034)), q[...,1]+.078)-.004*np.cos(q[...,0]*170); d = smin(d, beard, .006)
        hair = np.maximum(ell(q, (0,.030,-.012), (.138,.178,.148)), .078-.55*np.clip(.10-q[...,2], 0, .2)-q[...,1])-.003*np.cos(np.arctan2(q[...,0], q[...,2])*30); d = np.minimum(d, hair); knot = union([ell(q, (0,.215,-.02), (.070,.062,.070)), ring(q, (0,.175,-.02), .058, .016)], .006)-.003*np.cos(np.arctan2(q[...,0], q[...,2]+.02)*16); return np.minimum(d, np.minimum(knot, cap(q, (-.11,.200,-.02), (.11,.200,-.02), .009, .009)))
    return [(body, (-.60,-.02,-.44), (.60,1.96,.46), .0118, .66), (face, (-.19,1.83,-.19), (.19,2.46,.23), .0058, .34)]

# ------------------------------------------------ painted figures on the tiers of a gopuram
def deity_parts(kind):
    def f(p):
        x, y, z = p[...,0], p[...,1], p[...,2]; m = p.copy(); m[...,0] = np.abs(x); q = p-A((0,1.005,.012)); mq = q.copy(); mq[...,0] = np.abs(x)
        d = union([ell(p, (0,.60,0), (.135,.20,.095)), ell(p, (0,.785,0), (.185,.105,.10)), ell(m, (.075,.775,.070), (.070,.055,.045)), ell(p, (0,.42,0), (.170,.110,.125)), cap(p, (0,.84,0), (0,.95,0), .050, .048)], .035)
        if kind == 0: legs = union([path(p, [(.085,.42,0),(.115,.22,.045),(.095,.05,.0)], [.105,.072,.042]), path(p, [(-.085,.42,0),(-.095,.22,.015),(-.105,.05,.0)], [.105,.072,.042]), ell(p, (.100,.022,.050), (.040,.024,.080)), ell(p, (-.115,.022,.050), (.040,.024,.080))], .02); H = [(.355,.60,.12),(-.365,.90,.13)]
        elif kind == 1: legs = union([path(p, [(.07,.35,.04),(.365,.245,.13),(.02,.185,.235)], [.112,.080,.045]), path(p, [(-.07,.35,.04),(-.365,.235,.13),(-.10,.150,.235)], [.112,.080,.045]), ell(p, (0,.29,.03), (.20,.10,.15))], .03); H = [(.195,.60,.22),(-.185,.585,.23)]
        else: legs = union([path(p, [(.08,.42,0),(.255,.270,.10),(.085,.07,.075)], [.105,.074,.042]), path(p, [(-.075,.42,0),(-.090,.22,.015),(-.095,.05,.0)], [.105,.072,.042]), ell(p, (.055,.045,.115), (.038,.026,.070), rx=20), ell(p, (-.105,.022,.050), (.040,.024,.080))], .02); H = [(.400,.985,.06),(-.365,.640,.14)]
        legs = legs-(.006+.007*pleat(y*44+np.abs(x)*26))*((y < .47) & (y > .10)); d = smin(d, legs, .025)
        for h, s in zip(H, (1,-1)): h = A(h); d = smin(d, path(p, [(s*.170,.835,0),(s*.315,.700,.035),tuple(h)], [.056,.047,.030], .02), .02); d = smin(d, ell(p, tuple(h+A((s*.012,.030,.012))), (.030,.044,.026)), .008); d = smin(d, path(p, [(s*.155,.845,-.035),(s*.335,.885,-.025),(s*.315,1.100,-.005)], [.052,.044,.027], .02), .02); d = smin(d, ell(p, (s*.315,1.150,.0), (.030,.046,.022)), .006); d = smin(d, ring(p, (s*.316,1.080,-.006), .028, .010), .002); d = smin(d, ell(p, (s*.243,.768,.022), (.050,.022,.056), rz=s*-42), .004)
        d = smin(d, ring(p, (0,.470,0), .152, .020, 1.35), .004); d = smin(d, ell(p, (0,.468,.122), (.036,.032,.018)), .003); d = np.minimum(d, cord(p, [(-.095,.870,.050),(-.055,.800,.105),(0,.775,.115),(.055,.800,.105),(.095,.870,.050)], .0105, 4)); d = np.minimum(d, cord(p, [(-.125,.865,.040),(-.085,.690,.110),(0,.625,.112),(.085,.690,.110),(.125,.865,.040)], .0095, 4))
        hd = union([ell(q, (0,0,0), (.082,.105,.088)), ell(q, (0,-.055,.030), (.055,.042,.055))], .02); hd = smin(hd, cap(q, (0,.020,.084), (0,-.012,.102), .008, .012), .006); hd = smax(hd, -ell(mq, (.034,.014,.094), (.024,.014,.014)), .006); hd = smin(hd, ell(mq, (.034,.012,.070), (.020,.013,.018)), .002); hd = smin(hd, ell(q, (0,-.040,.086), (.022,.010,.012)), .003); hd = smin(hd, ell(mq, (.088,-.020,.0), (.014,.040,.022)), .004); d = smin(d, hd, .006)
        c = q[...,1]-.055; r = np.sqrt(q[...,0]**2+q[...,2]**2); prof = np.interp(c, [-.01,.02,.045,.075,.10,.135,.165,.20,.25], [.092,.108,.088,.094,.070,.072,.046,.034,.0]); return np.minimum(d, np.maximum((r-prof*(1+.05*np.cos(np.arctan2(q[...,0], q[...,2])*10)))*.72, np.abs(c-.115)-.13))
    return [(f, (-.47,-.02,-.20), (.47,1.33,.31), .0085, 1.0)]
def elephant_parts():
    def f(q):
        m = q.copy(); m[...,0] = np.abs(q[...,0]); d = union([ell(q, (0,.55,.05), (.40,.44,.34)), ell(m, (.17,.86,.05), (.20,.17,.20)), path(q, curve([(0,.50,.34),(0,.10,.50),(0,-.30,.46),(.05,-.58,.46),(.16,-.64,.52)], 4), np.linspace(.18, .055, 17), .02)], .05); y = q[...,1]; d = d-.008*np.sin(y*52)*((y < .20) & (np.abs(q[...,0]) < .22)); ear = ell(m, (.56,.55,-.03), (.26,.36,.045), rz=-12)-.010*np.sin(m[...,0]*46+y*8); d = smin(d, ear, .04); d = smin(d, path(m, curve([(.19,.24,.34),(.23,.02,.50),(.21,-.10,.66)], 4), np.linspace(.055, .016, 9), .01), .012); d = smax(d, -ell(m, (.215,.52,.345), (.050,.030,.030)), .010); d = smin(d, ell(m, (.213,.52,.318), (.032,.022,.024)), .003); d = smin(d, cord(m, [(.0,.78,.34),(.12,.74,.34),(.24,.84,.24)], .020, 5), .004); return smin(d, beads(q, [(k*.07,.72-.012*abs(k),.375-.012*k*k) for k in range(-3, 4)], .026), .003)
    return [(f, (-.88,-.76,-.28), (.88,1.12,.80), .0200, 1.0)]
SPEC = {"park": park_parts, "dhyana": lambda: seated("dhyana"), "dhyana_flame": lambda: seated("dhyana", True, True), "earth": lambda: seated("earth", True, True), "standing": standing_parts, "reclining": reclining_parts, "guardian": guardian_parts, "lion": lion_parts, "robed": robed_parts, "deity0": lambda: deity_parts(0), "deity1": lambda: deity_parts(1), "deity2": lambda: deity_parts(2), "elephant": elephant_parts}
@functools.lru_cache(None)
def get(name, tris=6000):
    """(V, F, N, C) of a figure: points, faces, fine normals and crease shade"""
    P = SPEC[name](); al = lambda p: functools.reduce(np.minimum, [f(p) for f, *_ in P]); out = []; o = 0
    coarse = 1.0 if tris > 9000 else 1.5 if tris > 1200 else 2.2
    for f, lo, hi, h, share in P: V, F, N = surface(f, lo, hi, h*coarse, max(60, int(tris*share))); out.append((V, F+o, N, shade(al, V, N))); o += len(V)
    return tuple(np.concatenate([q[k] for q in out]) for k in range(4))
def parts(m, name, tris, rules):
    """adds a figure. rules: list of (material, test of the face centres) or one material name"""
    V, F, N, C = get(name, tris)
    if isinstance(rules, str): m.figure(rules, V, F, N, C); return
    left = np.ones(len(F), bool); c = V[F].mean(1)
    for mat, test in rules:
        k = left & (test(c) if test else True); left &= ~k
        if k.any(): m.figure(mat, V, F[k], N, C)
def place(m, name, mat, tris=6000, hair=None):
    if hair: parts(m, name, tris, [(hair, hairmask((0,1.31,-.02) if name[:3] in ("dhy","ear") else (0,2.775,-.02))), (mat, None)])
    else: parts(m, name, tris, mat)
