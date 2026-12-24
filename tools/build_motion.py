"""Turns motion capture walks and runs into looped cycles for the game skeleton.

usage: build_motion.py <folder with CMU bvh data>
Source: Carnegie Mellon University motion capture database (mocap.cs.cmu.edu),
free for research and commercial use, BVH conversion by B. Hahne.
"""
import sys, os, json, numpy as np
from scipy.spatial.transform import Rotation as R
D = sys.argv[1]; OUT = os.path.join(os.path.dirname(__file__), "..", "game", "assets", "models", "characters", "motion.json")
def load(p):
    J, st, off, par, ch, order = [], [], {}, {}, {}, []
    L = open(p).read().split("\n"); i = 0; cur = None; end = False
    while not L[i].startswith("MOTION"):
        q = L[i].split(); i += 1
        if not q: continue
        if q[0] in ("ROOT", "JOINT"): par[q[1]] = st[-1] if st else None; cur = q[1]; order.append(cur)
        elif q[0] == "End": cur = "END"
        elif q[0] == "{": st.append(cur)
        elif q[0] == "}": st.pop()
        elif q[0] == "OFFSET" and cur != "END": off[cur] = np.array([float(x) for x in q[1:]])
        elif q[0] == "OFFSET": off["end_"+st[-2]] = np.array([float(x) for x in q[1:]])
        elif q[0] == "CHANNELS": ch[cur] = q[2:]
    n = int(L[i+1].split()[1]); dt = float(L[i+2].split()[2]); M = np.array([[float(x) for x in l.split()] for l in L[i+3:i+3+n]])
    G, pos, k = {}, None, 0
    for j in order:
        c = ch[j]; v = M[:, k:k+len(c)]; k += len(c)
        if len(c) == 6: pos = v[:, :3]; v = v[:, 3:]; c = c[3:]
        l = R.from_euler("".join(x[0] for x in c).upper(), v, degrees=True); G[j] = l if par[j] is None else G[par[j]]*l
    return G, pos, off, par, order, dt
S = {"L": "Left", "R": "Right"}; UNIT = .0564   # CMU units to metres
def arc(a, b): a = a/np.linalg.norm(a); b = b/np.linalg.norm(b); c = np.cross(a, b); s = np.linalg.norm(c); return R.from_rotvec(c/s*np.arctan2(s, a@b)) if s > 1e-8 else R.identity()
def cycle(f, n=32, want=None):
    G, pos, off, par, order, dt = load(f"{D}/{f}"); P = {}
    for j in order: P[j] = pos if par[j] is None else P[par[j]]+G[par[j]].apply(off[j])
    # heading from smoothed travel
    a, b = 6, len(pos)-4; d = pos[b]-pos[a]; head = np.arctan2(d[0], d[2]); H = R.from_euler("Y", -head)
    fwd = np.array([np.sin(head), 0, np.cos(head)]); foot = (P["LeftFoot"]-pos)@fwd
    # left heel strikes are the furthest forward positions of the left foot
    pk = [i for i in range(a, b) if foot[i] == foot[max(0, i-25):i+26].max() and i > a+2 and i < b-3]; per = np.diff(pk); print(f, "frames", len(pos), "strikes", pk, "period", per*dt)
    best = None
    if len(pk) < 2: raise ValueError("no full stride")
    for i, j in zip(pk, pk[1:]):
        e = sum(np.linalg.norm((G[q][i].inv()*G[q][j]).as_rotvec()) for q in ("LeftUpLeg","RightUpLeg","LeftArm","RightArm","Spine1","LeftLeg","RightLeg"))
        if best is None or e < best[0]: best = (e, i, j)
    _, i, j = best; T = np.linspace(i, j, n, endpoint=False); out = {}; from scipy.spatial.transform import Slerp
    def samp(rot):   # close the loop smoothly
        t = np.arange(len(pos)); s = Slerp(t, rot); q = s(T); e = (q[0].inv()*s(j)).as_rotvec(); return R.concatenate([q[k]*R.from_rotvec(-e*k/n) for k in range(n)])
    A = {}; dn = np.array([0, -1., 0])
    A["hips"] = H*samp(G["Hips"]); A["spine"] = H*samp(G["Spine"]); A["chest"] = H*samp(G["Spine1"]); A["neck"] = H*samp(G["Neck1"] if "Neck1" in G else G["Neck"]); A["head"] = H*samp(G["Head"])
    for s, N in S.items():
        for bone, jn, ch_ in (("thigh","UpLeg","Leg"),("shin","Leg","Foot"),("upperarm","Arm","ForeArm"),("forearm","ForeArm","Hand")):
            rest = off[N+ch_]; A[f"{bone}.{s}"] = H*samp(G[N+jn])*arc(dn, rest)
        A[f"foot.{s}"] = H*samp(G[N+"Foot"]); A[f"shoulder.{s}"] = H*samp(G[N+"Shoulder"])
    # remove constant side lean so both directions look balanced
    dist = np.linalg.norm((pos[j]-pos[i])[[0, 2]])*UNIT; leg = (np.linalg.norm(off["LeftLeg"])+np.linalg.norm(off["LeftFoot"]))*UNIT
    par2 = {"hips":None,"spine":"hips","chest":"spine","neck":"chest","head":"neck"}
    for s in "LR": par2.update({f"shoulder.{s}":"chest",f"upperarm.{s}":f"shoulder.{s}",f"forearm.{s}":f"upperarm.{s}",f"thigh.{s}":"hips",f"shin.{s}":f"thigh.{s}",f"foot.{s}":f"shin.{s}"})
    loc = {b: (A[b] if p is None else A[p].inv()*A[b]) for b, p in par2.items()}
    side = (P["Hips"]-pos)*0; y = pos[:, 1]; bob = np.interp(T, np.arange(len(pos)), y); bob = (bob-bob.mean())*UNIT; lat = (pos@np.array([np.cos(head), 0, -np.sin(head)])); lt = np.interp(T, np.arange(len(pos)), lat); lt = lt-np.linspace(lt[0], np.interp(j, np.arange(len(pos)), lat), n, endpoint=False); lt = (lt-lt.mean())*UNIT
    print("   stride m", round(dist, 2), "period", round((j-i)*dt, 2), "speed", round(dist/((j-i)*dt), 2), "leg", round(leg, 2), "loop error", round(best[0], 2))
    return dict(n=n, stride=round(float(dist), 3), period=round((j-i)*dt, 3), speed=round(float(dist/((j-i)*dt)), 3), leg=round(float(leg), 3), bob=[round(float(v), 4) for v in bob], lat=[round(float(v), 4) for v in lt], bones={b: [[round(float(x), 4) for x in q] for q in r.as_quat()] for b, r in loc.items()})
if __name__ == "__main__":
    out = {"walk": cycle("035/35_01.bvh"), "brisk": cycle("002/02_02.bvh"), "run": cycle("009/09_08.bvh")}
    json.dump(out, open(OUT, "w"), separators=(",", ":")); print(os.path.getsize(OUT)//1024, "KB")
