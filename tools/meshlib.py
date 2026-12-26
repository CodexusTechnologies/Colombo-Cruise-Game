"""Small mesh toolkit: primitives, automatic smoothing and GLB export."""
import json, math, struct
import numpy as np

class Mesh:
    def __init__(s): s.f = {}; s.stack = [np.eye(4)]; s.raw = {}
    def put(s, mat, V, F):
        """adds a smooth indexed surface, used by the sculpted statues"""
        m = s.stack[-1]; V = np.asarray(V, float) @ m[:3,:3].T + m[:3,3]; F = np.asarray(F)
        if np.linalg.det(m[:3,:3]) < 0: F = F[:, ::-1]
        fn = np.cross(V[F[:,1]]-V[F[:,0]], V[F[:,2]]-V[F[:,0]]); N = np.zeros_like(V)
        for j in range(3): np.add.at(N, F[:,j], fn)
        N /= np.maximum(1e-12, np.linalg.norm(N, axis=1))[:,None]; s.raw.setdefault(mat, []).append((V, N, F, V[:, :2]))
    def figure(s, mat, V, F, N, C):
        """adds a sculpted surface with its own fine normals and the shade C of its creases"""
        m = s.stack[-1]; V = np.asarray(V, float) @ m[:3,:3].T + m[:3,3]; N = np.asarray(N, float) @ np.linalg.inv(m[:3,:3]); N /= np.maximum(1e-9, np.linalg.norm(N, axis=1))[:,None]; F = np.asarray(F)
        if np.linalg.det(m[:3,:3]) < 0: F = F[:, ::-1]
        u = np.unique(F); r = np.zeros(len(V), int); r[u] = np.arange(len(u)); s.raw.setdefault(mat, []).append((V[u], N[u], r[F], V[u][:, :2], np.asarray(C)[u]))
    def add(s, mat, V, N, U, I):
        """adds ready made arrays, such as a tree"""
        m = s.stack[-1]; V = np.asarray(V, float) @ m[:3,:3].T + m[:3,3]; N = np.asarray(N, float) @ m[:3,:3].T; N /= np.maximum(1e-9, np.linalg.norm(N, axis=1))[:,None]; s.raw.setdefault(mat, []).append((V, N, np.asarray(I).reshape(-1, 3), np.asarray(U, float)))
    def push(s, x=0, y=0, z=0, ry=0, rx=0, rz=0, sc=1):
        c, n = math.cos, math.sin; ry, rx, rz = map(math.radians, (ry, rx, rz))
        Ry = np.array([[c(ry),0,n(ry)],[0,1,0],[-n(ry),0,c(ry)]]); Rx = np.array([[1,0,0],[0,c(rx),-n(rx)],[0,n(rx),c(rx)]]); Rz = np.array([[c(rz),-n(rz),0],[n(rz),c(rz),0],[0,0,1]])
        m = np.eye(4); m[:3,:3] = Ry @ Rx @ Rz * np.array(sc); m[:3,3] = (x, y, z); s.stack.append(s.stack[-1] @ m); return s
    def __enter__(s): return s
    def __exit__(s, *a): s.stack.pop()
    def tri(s, mat, a, b, c, uv=None):
        m = s.stack[-1]; p = [(m @ np.array([*q, 1.0]))[:3] for q in (a, b, c)]
        if np.linalg.det(m[:3,:3]) < 0: p = [p[0], p[2], p[1]]; uv = uv and [uv[0], uv[2], uv[1]]
        s.f.setdefault(mat, []).append((p, uv))
    def quad(s, mat, a, b, c, d, uv=None):
        s.tri(mat, a, b, c, uv and [uv[0], uv[1], uv[2]]); s.tri(mat, a, c, d, uv and [uv[0], uv[2], uv[3]])
    def box(s, mat, x, y, z, w, h, d, top=None, bottom=False):
        """centre x,z ; base y"""
        a, b, e, f = x - w/2, x + w/2, z - d/2, z + d/2; t = y + h
        s.quad(mat, (a,y,f),(b,y,f),(b,t,f),(a,t,f)); s.quad(mat, (b,y,e),(a,y,e),(a,t,e),(b,t,e))
        s.quad(mat, (b,y,f),(b,y,e),(b,t,e),(b,t,f)); s.quad(mat, (a,y,e),(a,y,f),(a,t,f),(a,t,e))
        s.quad(top or mat, (a,t,f),(b,t,f),(b,t,e),(a,t,e))
        if bottom: s.quad(mat, (a,y,e),(b,y,e),(b,y,f),(a,y,f))
    def lathe(s, mat, prof, n=32, lobes=None, a0=0, a1=360, cx=0, cz=0):
        """prof: list of (radius, y). lobes: function(angle, t) returning radius scale"""
        A = np.radians(np.linspace(a0, a1, n + 1)); L = len(prof) - 1
        def p(i, j):
            r, y = prof[i]; k = lobes(A[j], i / L) if lobes else 1
            return (cx + math.sin(A[j]) * r * k, y, cz + math.cos(A[j]) * r * k)
        for i in range(L):
            for j in range(n):
                q = [p(i, j), p(i, j+1), p(i+1, j+1), p(i+1, j)]; rr = max(prof[i][0], prof[i+1][0])
                uv = [(A[j]*rr, prof[i][1]), (A[j+1]*rr, prof[i][1]), (A[j+1]*rr, prof[i+1][1]), (A[j]*rr, prof[i+1][1])]
                if prof[i+1][0] < 1e-4: s.tri(mat, q[0], q[1], q[2], uv[:3])
                elif prof[i][0] < 1e-4: s.tri(mat, q[0], q[2], q[3], [uv[0], uv[2], uv[3]])
                else: s.quad(mat, *q, uv=uv)
    def cyl(s, mat, x, y, z, r, h, n=16, r2=None, cap=True):
        r2 = r if r2 is None else r2; s.lathe(mat, [(r, y), (r2, y + h)] + ([(0, y + h)] if cap else []), n, cx=x, cz=z)
    def dome(s, mat, x, y, z, r, h=None, n=32, m=10, onion=0):
        h = h or r; s.lathe(mat, [(r * (math.cos(t) + onion * math.sin(2*t)*(1 - t/1.6)), y + h * (math.sin(t) + onion*.9*(t/1.5708)**5)) for t in np.linspace(0, math.pi/2, m+1)][:-1] + [(0, y + h*(1 + onion*.9))], n, cx=x, cz=z)
    def prism(s, mat, poly, y, h, top=None):
        """poly counter clockwise seen from above in (x, z) with z forward"""
        import mapbox_earcut as ec
        ar = sum(a[0]*b[1]-b[0]*a[1] for a, b in zip(poly, poly[1:] + poly[:1])); poly = poly if ar < 0 else poly[::-1]
        u = 0
        for a, b in zip(poly, poly[1:] + poly[:1]):
            l = math.dist(a, b); s.quad(mat, (a[0],y,a[1]),(b[0],y,b[1]),(b[0],y+h,b[1]),(a[0],y+h,a[1]), [(u,y),(u+l,y),(u+l,y+h),(u,y+h)]); u += l
        v = np.array(poly, float); 
        for t in ec.triangulate_float64(v, np.array([len(v)], np.uint32)).reshape(-1, 3):
            p = [(v[i][0], y+h, v[i][1]) for i in t]
            if np.cross(np.subtract(p[1], p[0]), np.subtract(p[2], p[0]))[1] < 0: p = p[::-1]
            s.tri(top or mat, *p)
    def hip(s, mat, x, y, z, w, d, h, ridge=None, over=.6):
        w += over*2; d += over*2; r = max(0, (w - d) if ridge is None else ridge) / 2
        a, b, c, e = (x-w/2,y,z+d/2),(x+w/2,y,z+d/2),(x+w/2,y,z-d/2),(x-w/2,y,z-d/2); p, q = (x-r,y+h,z),(x+r,y+h,z)
        s.quad(mat, a, b, q, p); s.quad(mat, c, e, p, q); s.tri(mat, b, c, q); s.tri(mat, e, a, p); s.quad("trim", e, c, b, a)
    def gable(s, mat, x, y, z, w, d, h, wall="white", over=.5):
        a, b = x - w/2 - over, x + w/2 + over; f, k = z + d/2 + over, z - d/2 - over
        s.quad(mat, (a,y,f),(b,y,f),(b,y+h,z),(a,y+h,z)); s.quad(mat, (b,y,k),(a,y,k),(a,y+h,z),(b,y+h,z))
        s.tri(wall, (b-over,y,z+d/2),(b-over,y,z-d/2),(b-over,y+h*.93,z)); s.tri(wall, (a+over,y,z-d/2),(a+over,y,z+d/2),(a+over,y+h*.93,z)); s.quad("trim", (a,y,k),(b,y,k),(b,y,f),(a,y,f))
    def columns(s, mat, pts, y, h, r, n=14, base=True):
        for x, z in pts:
            s.lathe(mat, [(r*1.05,y),(r,y+h*.1),(r*.86,y+h*.95),(r*1.25,y+h)] , n, cx=x, cz=z)
            if base: s.box(mat, x, y-.02, z, r*2.7, .28, r*2.7); s.box(mat, x, y+h-.3, z, r*2.8, .3, r*2.8)
    def stairs(s, mat, x, y, z, w, h, d, n):
        for i in range(n): s.box(mat, x, y, z - d/2 + d*(n-i)/n/2, w, h*(i+1)/n, d*(n-i)/n)
    def arcade(s, mat, x0, x1, y, z, h, n, dep=.8, rail=False):
        """row of round arches facing +z"""
        w = (x1 - x0) / n; pw = w * .16; r = w/2 - pw; sp = h - r - w*.12
        for i in range(n):
            c = x0 + w*(i+.5)
            for sg in (-1, 1): s.box(mat, c + sg*(w/2 - pw/2), y, z - dep/2, pw, h, dep)
            T = np.linspace(0, math.pi, 13)
            for a, b in zip(T, T[1:]):
                p, q = (c + r*math.cos(a), y+sp+r*math.sin(a)), (c + r*math.cos(b), y+sp+r*math.sin(b))
                s.quad(mat, (q[0],q[1],z),(p[0],p[1],z),(p[0],y+h,z),(q[0],y+h,z)); s.quad(mat, (p[0],p[1],z),(q[0],q[1],z),(q[0],q[1],z-dep),(p[0],p[1],z-dep))
            if rail: s.box(mat, c, y, z-.2, r*2, 1.0, .15)
        s.box(mat, (x0+x1)/2, y+h, z-dep/2, x1-x0+.5, .35, dep+.5)
    def arrays(s, angle=38):
        out = {}
        ct = math.cos(math.radians(angle))
        for mat, F in s.f.items():
            P = np.array([f[0] for f in F]); fn = np.cross(P[:,1]-P[:,0], P[:,2]-P[:,0]); ar = np.linalg.norm(fn, axis=1); ok = ar > 1e-9
            P, fn, ar = P[ok], fn[ok], ar[ok]; un = fn / ar[:,None]; Fk = [f for f, o in zip(F, ok) if o]
            key = {}; ids = np.empty((len(P), 3), int)
            for i, t in enumerate(np.round(P, 4)):
                for j in range(3): k = tuple(t[j] + 0.0); ids[i, j] = key.setdefault(k, len(key))
            inc = [[] for _ in key]
            for i in range(len(P)):
                for j in range(3): inc[ids[i, j]].append(i)
            inc = [np.array(q) for q in inc]
            V, N, U, I, seen = [], [], [], [], {}
            for i in range(len(P)):
                for j in range(3):
                    q = inc[ids[i, j]]; m = q[un[q] @ un[i] > ct]; nn = fn[m].sum(0); nn /= max(1e-12, np.linalg.norm(nn))
                    p = P[i, j]; uv = Fk[i][1][j] if Fk[i][1] else ((p[0]+p[2], p[1]) if abs(un[i][1]) < .5 and abs(abs(un[i][0])-abs(un[i][2])) < 0 else ((p[2] if abs(un[i][0]) > abs(un[i][2]) else p[0], p[1]) if abs(un[i][1]) < .7 else (p[0], p[2])))
                    k = (*np.round(p, 4), *np.round(nn, 2), *np.round(uv, 3))
                    if k not in seen: seen[k] = len(V); V.append(p); N.append(nn); U.append(uv)
                    I.append(seen[k])
            out[mat] = (np.array(V, np.float32), np.array(N, np.float32), np.array(U, np.float32), np.array(I, np.uint32))
        for mat, R in s.raw.items():
            A = [out[mat]] if mat in out else []; o = sum(len(q[0]) for q in A); col = any(len(r) > 4 for r in R)
            for r in R: V, N, F, T = r[:4]; A.append((V.astype(np.float32), N.astype(np.float32), T.astype(np.float32), (F+o).astype(np.uint32).ravel(), (r[4] if len(r) > 4 else np.ones(len(V))).astype(np.float32))); o += len(V)
            out[mat] = tuple(np.concatenate([q[k] for q in A]) for k in range(4))
            if col: out[mat] += (np.concatenate([q[4] if len(q) > 4 else np.ones(len(q[0]), np.float32) for q in A]),)
        return out

def write_glb(path, nodes, colors=None):
    """nodes: list of (name, Mesh or arrays dict, translation)"""
    colors = colors or {}; g = dict(asset=dict(version="2.0"), scene=0, scenes=[dict(nodes=[])], nodes=[], meshes=[], materials=[], accessors=[], bufferViews=[], buffers=[]); buf = bytearray(); mi = {}
    def acc(a, typ, tgt):
        while len(buf) % 4: buf.append(0)
        g["bufferViews"].append(dict(buffer=0, byteOffset=len(buf), byteLength=a.nbytes, target=tgt)); buf.extend(a.tobytes())
        d = dict(bufferView=len(g["bufferViews"])-1, componentType=5125 if a.dtype == np.uint32 else 5126, count=len(a), type=typ)
        if typ == "VEC3": d["min"] = a.min(0).tolist(); d["max"] = a.max(0).tolist()
        g["accessors"].append(d); return len(g["accessors"]) - 1
    for name, mesh, tr in nodes:
        pr = []
        for mat, arr in (mesh.arrays() if isinstance(mesh, Mesh) else mesh).items():
            V, N, U, I = arr[:4]
            if mat not in mi: mi[mat] = len(g["materials"]); c = colors.get(mat, (.8,.8,.8)); g["materials"].append(dict(name=mat, pbrMetallicRoughness=dict(baseColorFactor=[*c, 1], metallicFactor=0, roughnessFactor=.8)))
            if len(arr) > 4: cc = np.concatenate([np.repeat(arr[4][:, None], 3, 1), np.ones((len(V), 1), np.float32)], 1).astype(np.float32)
            pr.append(dict(attributes=dict(**(dict(COLOR_0=acc(cc, "VEC4", 34962)) if len(arr) > 4 else {}), POSITION=acc(V, "VEC3", 34962), NORMAL=acc(N, "VEC3", 34962), TEXCOORD_0=acc(U, "VEC2", 34962)), indices=acc(I, "SCALAR", 34963), material=mi[mat]))
        g["meshes"].append(dict(name=name, primitives=pr)); g["scenes"][0]["nodes"].append(len(g["nodes"])); g["nodes"].append(dict(name=name, mesh=len(g["meshes"])-1, translation=[float(v) for v in tr]))
    while len(buf) % 4: buf.append(0)
    g["buffers"].append(dict(byteLength=len(buf))); j = json.dumps(g, separators=(",", ":")).encode(); j += b" " * (-len(j) % 4)
    with open(path, "wb") as f: f.write(struct.pack("<III", 0x46546C67, 2, 28 + len(j) + len(buf)) + struct.pack("<II", len(j), 0x4E4F534A) + j + struct.pack("<II", len(buf), 0x004E4942) + buf)
    return sum(a["count"] for a in g["accessors"] if a["type"] == "SCALAR") // 3
