"""Builds the Colombo city data used by the game.

Every road and landmark below is entered as latitude and longitude, then
projected to metres at true 1:1 scale. Minor lanes and ordinary buildings are
generated to fill the real street blocks.
Output: game/assets/world/city.bin plus city.json
"""
import json, math, random, struct, sys, os
import numpy as np
from shapely.geometry import LineString, Polygon, Point, MultiPolygon, box, MultiLineString
from shapely.ops import unary_union, linemerge, substring, split
from shapely.strtree import STRtree
from shapely import affinity
import mapbox_earcut as earcut

LAT0, LON0 = 6.918, 79.855
KX = 111320 * math.cos(math.radians(LAT0)); KZ = 110574
OUT = os.path.join(os.path.dirname(__file__), "..", "game", "assets", "world")
random.seed(1505)

def P(lat, lon): return ((lon - LON0) * KX, -(lat - LAT0) * KZ)
def L(*pts): return [P(6 + a / 10000, 79 + b / 10000) for a, b in pts]   # 9318,8432 means 6.9318, 79.8432

A, B, C = 15.0, 11.0, 8.0
R = [
 ("Galle Face Centre Road", A, L((9318,8432),(9285,8445),(9245,8456),(9210,8466))),
 ("Galle Road", A, L((9210,8466),(9165,8480),(9115,8495),(9060,8512),(9000,8532),(8935,8554),(8865,8577))),
 ("R. A. de Mel Mawatha", A, L((9155,8504),(9115,8517),(9060,8532),(9000,8551),(8935,8572),(8865,8594))),
 ("Marine Drive", B, L((9108,8478),(9060,8493),(9000,8513),(8935,8535),(8865,8558))),
 ("Kollupitiya Station Road", C, L((9108,8478),(9115,8495))),
 ("Kollupitiya Road", B, L((9115,8495),(9115,8517),(9118,8527))),
 ("Ananda Coomaraswamy Mawatha", A, L((9118,8527),(9112,8570),(9118,8605))),
 ("Green Path East", B, L((9118,8605),(9122,8630),(9127,8650))),
 ("Horton Place", B, L((9127,8650),(9128,8715),(9130,8778))),
 ("Dharmapala Mawatha", A, L((9118,8527),(9141,8559),(9163,8600),(9180,8645))),
 ("Union Place", A, L((9228,8505),(9205,8560),(9187,8605),(9180,8645))),
 ("Ward Place", B, L((9180,8645),(9165,8703),(9150,8775))),
 ("F. R. Senanayake Mawatha", B, L((9180,8645),(9150,8653),(9127,8650))),
 ("C. W. W. Kannangara Mawatha", B, L((9163,8600),(9147,8612),(9150,8653))),
 ("Sir Marcus Fernando Mawatha", B, L((9147,8612),(9118,8605),(9100,8593))),
 ("Albert Crescent", B, L((9118,8605),(9100,8593),(9084,8606),(9092,8638),(9127,8650))),
 ("Thurstan Road", B, L((9100,8593),(9050,8588),(8990,8597))),
 ("Reid Avenue", B, L((9084,8606),(9030,8610),(8990,8597))),
 ("Independence Avenue", A, L((9092,8638),(9066,8657))),
 ("Independence Square", B, L((9066,8657),(9062,8682),(9044,8692),(9028,8684),(9026,8663),(9042,8652),(9066,8657))),
 ("Independence Avenue South", B, L((9028,8684),(9016,8692))),
 ("Maitland Crescent", B, L((9127,8650),(9085,8696),(9064,8716),(9038,8735))),
 ("Bauddhaloka Mawatha", A, L((8978,8539),(8984,8575),(8990,8597),(9002,8650),(9016,8692),(9038,8735),(9068,8778),(9110,8785),(9130,8778))),
 ("Havelock Road", A, L((8990,8597),(8940,8625),(8865,8660))),
 ("Lester James Peries Mawatha", B, L((8900,8566),(8908,8600),(8925,8632))),
 ("Baseline Road", A, L((9385,8800),(9290,8795),(9146,8803),(9060,8812),(8940,8805))),
 ("Borella Junction Road", B, L((9150,8775),(9146,8803))),
 ("D. S. Senanayake Mawatha", B, L((9150,8775),(9130,8778))),
 ("Maradana Road", A, L((9150,8775),(9190,8745),(9240,8702),(9285,8655),(9305,8612))),
 ("Deans Road", B, L((9180,8645),(9230,8655),(9285,8655))),
 ("Olcott Mawatha", A, L((9305,8612),(9345,8552),(9349,8505),(9345,8470))),
 ("D. R. Wijewardena Mawatha", A, L((9305,8612),(9293,8582),(9311,8540),(9320,8495),(9322,8463))),
 ("Sir Chittampalam A. Gardiner Mawatha", A, L((9322,8463),(9288,8477),(9255,8489),(9228,8505))),
 ("Justice Akbar Mawatha", B, L((9245,8456),(9255,8489))),
 ("Lotus Road", A, L((9318,8432),(9322,8463))),
 ("Janadhipathi Mawatha", B, L((9318,8432),(9333,8427),(9347,8428),(9371,8428))),
 ("York Street", B, L((9322,8463),(9333,8450),(9346,8447),(9371,8446),(9386,8445))),
 ("Chatham Street", C, L((9347,8412),(9347,8428),(9346,8447),(9345,8470))),
 ("Hospital Street", C, L((9333,8427),(9333,8450))),
 ("Church Street", B, L((9371,8428),(9386,8432),(9386,8445),(9382,8480),(9372,8492))),
 ("Main Street", B, L((9371,8446),(9372,8492),(9379,8520),(9391,8562))),
 ("Leyden Bastian Road", B, L((9345,8470),(9372,8492))),
 ("First Cross Street", C, L((9349,8505),(9375,8505))),
 ("Second Cross Street", C, L((9348.5,8516),(9378,8515),(9396,8513))),
 ("Third Cross Street", C, L((9347.6,8527),(9381,8527))),
 ("Fourth Cross Street", C, L((9346.5,8538),(9384,8538))),
 ("Fifth Cross Street", C, L((9345.4,8549),(9387,8549))),
 ("Keyzer Street", C, L((9365,8505),(9368,8549))),
 ("Prince Street", C, L((9357,8505),(9358,8549))),
 ("Messenger Street", B, L((9391,8562),(9362,8600),(9305,8612))),
 ("Panchikawatte Road", B, L((9362,8600),(9320,8690),(9290,8795))),
 ("Port City Link", A, L((9318,8432),(9308,8400),(9309,8372))),
 ("Marina Boulevard", A, L((9309,8372),(9335,8345),(9372,8342),(9392,8360),(9386,8392),(9352,8398),(9308,8400))),
 ("Central Boulevard", B, L((9335,8345),(9352,8398))),
 ("Marina Avenue", B, L((9372,8342),(9365,8396))),
 ("Sir James Peiris Mawatha", B, L((9228,8505),(9190,8514),(9155,8517),(9118,8527))),
 ("Nawam Mawatha", B, L((9200,8574),(9184,8558),(9160,8554),(9141,8559))),
 ("Vauxhall Street", B, L((9205,8560),(9222,8597),(9230,8655))),
 ("Darley Road", B, L((9187,8605),(9222,8597),(9262,8612),(9305,8612))),
 ("Flower Road", C, L((9085,8525),(9088,8560),(9100,8593))),
 ("Queens Road", C, L((9045,8537),(9050,8588))),
 ("Bagatalle Road", C, L((9030,8522),(9022,8544),(9024,8590))),
 ("Gregorys Road", C, L((9108,8671),(9112,8781))),
 ("Rosmead Place", C, L((9150,8653),(9141,8776))),
 ("Kynsey Road", B, L((9060,8718),(9128,8715),(9165,8703),(9240,8702))),
 ("Vajira Road", C, L((8935,8554),(8948,8621))),
 ("Glen Aber Place", C, L((9088,8484),(9088,8525))),
 ("Schofield Place", C, L((9060,8493),(9060,8532))),
 ("Palm Grove", C, L((9034,8502),(9030,8522))),
 ("Clifford Avenue", C, L((9000,8513),(9000,8551))),
 ("Bullers Lane", C, L((8978,8520),(8978,8558))),
 ("Milagiriya Avenue", C, L((8955,8528),(8955,8566))),
 ("Station Road", C, L((8935,8535),(8935,8572))),
 ("Lauries Road", C, L((8900,8547),(8900,8583))),
]
LAND = [  # coastline, clockwise from the north west of Fort
 (9398,8428),(9402,8480),(9400,8530),(9412,8580),(9430,8620),(9440,8690),(9440,8840),(8850,8840),(8850,8556),
 (8865,8551),(8935,8528),(9000,8506),(9060,8486),(9108,8470),(9165,8468),(9210,8454),(9245,8439),(9285,8427),
 (9298,8418),(9293,8385),(9296,8362),(9330,8334),(9375,8330),(9403,8350),(9400,8392),(9372,8403),(9330,8408),(9322,8416),(9350,8418),(9380,8418)]
BEIRA_E = [(9310,8481),(9303,8535),(9283,8566),(9262,8570),(9236,8562),(9232,8537),(9250,8508),(9268,8492),(9290,8486)]
BEIRA_W = [(9216,8520),(9198,8558),(9182,8549),(9160,8546),(9146,8553),(9128,8537),(9150,8524),(9190,8521)]
GREENS = {
 "Galle Face Green": [(9290,8430),(9287,8440),(9246,8451),(9213,8461),(9212,8456),(9246,8441)],
 "Viharamahadevi Park": [(9144,8614),(9146,8650),(9130,8646),(9124,8628),(9121,8608)],
 "Independence Square": [(9063,8659),(9060,8679),(9044,8689),(9030,8681),(9028,8665),(9042,8655)],
 "Racecourse Ground": [(9080,8615),(9086,8636),(9064,8652),(9044,8648),(9040,8618)],
 "Port City Park": [(9365,8350),(9382,8364),(9378,8390),(9367,8392)],
 "Tower Gardens": [(9288,8574),(9290,8583),(9268,8598),(9254,8592),(9254,8575),(9266,8574)],
}
# id, name, lat, lon, rotation (deg), footprint w, d, photo distance
LM = [
 ("lotus_tower","Lotus Tower",6.92703,79.85828,0,92,92),
 ("town_hall","Colombo Town Hall",6.9159,79.8631,0,112,42),
 ("independence_hall","Independence Memorial Hall",6.90455,79.86728,205,36,64),
 ("old_parliament","Old Parliament Building",6.9306,79.8425,250,84,36),
 ("fort_station","Fort Railway Station",6.9336,79.8508,180,118,24),
 ("red_mosque","Jami Ul Alfar Mosque",6.93855,79.85172,274,27,31),
 ("clock_tower","Fort Clock Tower Lighthouse",6.9350,79.84315,0,12,12),
 ("wtc","World Trade Center",6.9326,79.8440,0,84,44),
 ("boc_tower","Bank of Ceylon Tower",6.9311,79.8446,0,40,40),
 ("dutch_hospital","Old Dutch Hospital",6.9340,79.8438,0,60,46),
 ("galle_face_hotel","Galle Face Hotel",6.92030,79.84626,194,88,44),
 ("one_galle_face","One Galle Face",6.9272,79.8463,255,110,56),
 ("cinnamon_life","Cinnamon Life",6.9222,79.8488,255,100,60),
 ("altair","Altair Towers",6.9219,79.8535,0,70,46),
 ("seema_malaka","Seema Malaka",6.9166,79.8543,90,66,30),
 ("gangaramaya","Gangaramaya Temple",6.9168,79.8566,270,46,46),
 ("nelum_pokuna","Nelum Pokuna Theatre",6.9108,79.8621,190,74,74),
 ("national_museum","National Museum",6.9102,79.8605,200,96,34),
 ("galle_face_pier","Galle Face Pier",6.92426,79.84374,292,14,60),
 ("york_arcade","York Street Arcade",6.9361,79.8442,90,64,38),
 ("harbour_light","Colombo Lighthouse",6.9363,79.84085,250,24,24),
 ("conference_hall","Bandaranaike Conference Hall",6.9020,79.8727,190,100,120),
 ("dewatagaha","Dewatagaha Mosque",6.9172,79.8653,300,50,28),
 ("victoria_memorial","Victoria Memorial Eye Hospital",6.9191,79.8655,205,54,34),
 ("park_buddha","Viharamahadevi Park Buddha",6.91428,79.8631,180,24,26),
 ("captains_kovil","Sri Kailasanathar Kovil",6.9308,79.8593,26,26,34),
 ("murugan_kovil","Sivasubramania Kovil",6.9246,79.8502,301,27,34),
 ("bamba_kovil","Bambalapitiya Kathiresan Kovil",6.89313,79.85583,288,34,40),
 ("christ_church","Christ Church Galle Face",6.92205,79.8481,270,38,48),
 ("scots_kirk","St Andrews Scots Kirk",6.9189,79.84765,287,34,50),
 ("sambodhi_chaithya","Sambodhi Chaithya",6.9391,79.8437,0,44,40),
 ("khan_clock","Khan Clock Tower",6.9368,79.8494,0,14,14),
 ("cenotaph","War Memorial Cenotaph",6.9130,79.8620,0,24,24),
 ("racecourse","Colombo Racecourse",6.9075,79.8621,95,84,40),
 ("planetarium","Colombo Planetarium",6.9016,79.8599,90,46,46),
]
SHOPS = [
 ("vehicle_center","CT Motors","Union Place",6.9198,79.8583),
 ("property_center","CT Estates","Fort",6.9296,79.8453),
 ("clothing_center","VAGRONA","Kollupitiya",6.9094,79.8508),
 ("customization_center","CT Motors Studio","Bambalapitiya",6.8958,79.8553),
 ("electronics","CT Electronics","Kollupitiya",6.9035,79.8527),
 ("ewowe","EWOWE","Galle Face",6.9152,79.8482),
 ("flaventia","Flaventia","Slave Island",6.9238,79.8500),
 ("agro","CT Agro","Cinnamon Gardens",6.9072,79.8640),
 ("publications","CT Publications","Maradana",6.9262,79.8640),
 ("xivix","XIVIX","Port City",6.9350,79.8372),
 ("codexus","Codexus Technologies","Fort",6.9290,79.8478),
 ("adlab","AdLab","Slave Island",6.9213,79.8565),
]

_a, _b = P(6.9418, 79.80), P(6.8858, 79.8826)
land = Polygon(L(*LAND)).buffer(0).intersection(box(_a[0], _a[1], _b[0], _b[1]))
be, bw = Polygon(L(*BEIRA_E)).buffer(18).buffer(-18), Polygon(L(*BEIRA_W)).buffer(14).buffer(-14)
lakes = unary_union([be, bw])
greens = {k: Polygon(L(*v)).buffer(0) for k, v in GREENS.items()}

def smooth(pts, closed=False):
    """Catmull Rom through the surveyed points."""
    if len(pts) < 3: 
        l = LineString(pts); n = max(1, int(l.length // 30)); return [l.interpolate(i / n, True).coords[0] for i in range(n + 1)]
    out = []; n = len(pts)
    for i in range(n - 1):
        p1, p2 = np.array(pts[i]), np.array(pts[i + 1])
        p0 = np.array(pts[i - 1] if i else (pts[-2] if closed else 2 * p1 - p2)); p3 = np.array(pts[i + 2] if i + 2 < n else (pts[1] if closed else 2 * p2 - p1))
        k = max(2, int(np.linalg.norm(p2 - p1) // 14)); d = np.linalg.norm(p2 - p1)
        m1 = (p2 - p0) / max(1e-6, np.linalg.norm(p2 - p0)) * d * .75; m2 = (p3 - p1) / max(1e-6, np.linalg.norm(p3 - p1)) * d * .75
        for j in range(k):
            t = j / k; t2, t3 = t * t, t ** 3
            out.append(tuple((2*t3-3*t2+1)*p1 + (t3-2*t2+t)*m1 + (-2*t3+3*t2)*p2 + (t3-t2)*m2))
    return out + [tuple(pts[-1])]

rail_line = lambda: LineString(smooth(L((9172,8473),(9108,8473.5),(9060,8488.5),(9000,8508.5),(8935,8530.5),(8865,8553.5))))
roads = [dict(name=n, w=w, line=LineString(smooth(p, p[0] == p[-1])), minor=False) for n, w, p in R]

# minor lanes: cut large blocks along their own axis
lmpoly, plazas = [], []
FRONT = {'town_hall': 105, 'national_museum': 60, 'old_parliament': 90, 'red_mosque': 12, 'park_buddha': 34, 'christ_church': 34, 'galle_face_hotel': 46, 'murugan_kovil': 40, 'captains_kovil': 26, 'bamba_kovil': 24, 'scots_kirk': 26, 'sambodhi_chaithya': 26, 'gangaramaya': 26, 'dewatagaha': 24, 'fort_station': 40, 'nelum_pokuna': 45, 'independence_hall': 45}
for i, n, la, lo, rot, w, d in LM:
    lmpoly.append(affinity.translate(affinity.rotate(box(-w/2-7, -d/2-7, w/2+7, d/2+7), -rot, origin=(0, 0)), *P(la, lo)))
    fr = FRONT.get(i)   # keep the view open in front of grand buildings
    if fr: plazas.append(affinity.translate(affinity.rotate(box(-w/2, d/2, w/2, d/2+fr), -rot, origin=(0, 0)), *P(la, lo)))
shoppos, shoppoly = [], []
mainroad = [r for r in roads if r["w"] > 9]; tar = unary_union([r["line"].buffer(r["w"]/2+3.4) for r in roads]); wet = unary_union([lakes, rail_line().buffer(9)]+lmpoly)
def store_box(c, v, w=42, back=26, front=9):   # v points from the road to the store
    t = np.array([-v[1], v[0]]); return Polygon([c+t*w/2-v*front, c-t*w/2-v*front, c-t*w/2+v*back, c+t*w/2+v*back])
for i, n, ar, la, lo in SHOPS:   # beside the closest main road, facing it, on the first clear plot
    q = Point(P(la, lo)); done = False; rs = sorted(mainroad, key=lambda r: r["line"].distance(q))[:4]
    for off in sorted([k*8 for k in range(-45, 46)], key=abs):
        for rd in rs:
            ln = rd["line"]; s0 = ln.project(q)+off
            if s0 < 25 or s0 > ln.length-25: continue
            p, p2 = ln.interpolate(s0), ln.interpolate(s0+1); u = np.array([p2.x-p.x, p2.y-p.y]); u /= np.linalg.norm(u)
            for v in (np.array([-u[1], u[0]]), np.array([u[1], -u[0]])):
                c = np.array([p.x, p.y])+v*(rd["w"]/2+3.4+21); b = store_box(c, v, back=15, front=20)
                if tar.intersects(b.buffer(-.4)) or wet.intersects(b) or any(g.intersects(b) for g in greens.values()) or any(o.intersects(b) for o in shoppoly+plazas) or not land.buffer(-16).contains(b): continue
                shoppos.append((i, n, ar, c[0], c[1], math.degrees(math.atan2(-v[0], -v[1])))); shoppoly.append(b); done = True; break
            if done: break
        if done: break
    print("store", i, "moved", off if done else "NOT PLACED", rd["name"])
nobuild = unary_union([lakes] + [g for g in greens.values()] + lmpoly + plazas + shoppoly)
def lanes(poly, depth=0):
    if poly.area < 34000 or depth > 9: return []
    mr = poly.minimum_rotated_rectangle; c = list(mr.exterior.coords)
    e1, e2 = np.subtract(c[1], c[0]), np.subtract(c[2], c[1])
    if np.linalg.norm(e1) < np.linalg.norm(e2): e1, e2 = e2, e1; s = c[1]
    else: s = c[0]
    if np.linalg.norm(e1) < 170: return []
    t = random.uniform(.42, .58)
    mid = np.array(mr.centroid.coords[0]) + e1 * (t - .5)
    cut = LineString([mid - e2, mid + e2]).intersection(poly)
    if cut.is_empty: return []
    if cut.geom_type != "LineString": cut = max(cut.geoms, key=lambda g: g.length)
    out = [cut] if not cut.intersects(nobuild.buffer(3)) else []
    for part in split(poly, LineString([mid - e2 * 2, mid + e2 * 2])).geoms: out += lanes(part, depth + 1)
    return out
major = unary_union([r["line"].buffer(r["w"] / 2) for r in roads])
blocks = land.buffer(-25).difference(major).difference(lakes.buffer(20))
k = 0
for b in blocks.geoms:
    for ln in lanes(b):
        a, z = map(np.array, (ln.coords[0], ln.coords[-1])); u = (z - a) / max(1e-6, np.linalg.norm(z - a))
        ext = LineString([a - u * 9, z + u * 9])
        if ln.length > 45: k += 1; roads.append(dict(name="", w=6.5, line=ext, minor=True))
print("roads", len(roads), "lanes", k)

# road graph
net = unary_union([r["line"] for r in roads])
nodes, edges = [], []
def node(p):
    for i, q in enumerate(nodes):
        if (q[0]-p[0])**2 + (q[1]-p[1])**2 < 14**2: return i
    nodes.append(p); return len(nodes) - 1
tree = STRtree([r["line"] for r in roads])
for seg in net.geoms:
    if seg.length < 2: continue
    a, b = node(seg.coords[0]), node(seg.coords[-1])
    if a == b and seg.length < 40: continue
    m = seg.interpolate(.5, True); r = roads[int(tree.nearest(m))]
    pts = list(seg.simplify(.25).coords); pts[0], pts[-1] = nodes[a], nodes[b]
    edges.append(dict(a=a, b=b, w=r["w"], name=r["name"], pts=pts, len=seg.length))
# keep the largest connected part
adj = {}
for e in edges: adj.setdefault(e["a"], []).append(e["b"]); adj.setdefault(e["b"], []).append(e["a"])
seen, best = set(), set()
for s in adj:
    if s in seen: continue
    st, comp = [s], {s}
    while st:
        for n in adj[st.pop()]:
            if n not in comp: comp.add(n); st.append(n)
    seen |= comp
    if len(comp) > len(best): best = comp
drop = [e for e in edges if e["a"] not in best]
edges = [e for e in edges if e["a"] in best]
print("nodes", len(nodes), "edges", len(edges), "dropped", len(drop), "km", round(sum(e["len"] for e in edges) / 1000, 1))

asphalt = unary_union([LineString(e["pts"]).buffer(e["w"] / 2, cap_style="round") for e in edges]).buffer(4).buffer(-4)
walk = unary_union([LineString(e["pts"]).buffer(e["w"] / 2 + (3.2 if e["w"] > 7 else 1.4)) for e in edges]).buffer(2).buffer(-2)
lake2 = lakes.difference(walk.buffer(1))
land2 = land.union(walk.buffer(4)).difference(lake2)
green = unary_union(list(greens.values())).intersection(land2).difference(walk)
walk = walk.difference(asphalt)
rail = LineString(smooth(L((9172,8473),(9108,8473.5),(9060,8488.5),(9000,8508.5),(8935,8530.5),(8865,8553.5))))
beach = land2.difference(land2.buffer(-13)).difference(asphalt.buffer(4)).intersection(box(-3000, -1500, 1200, 4000)).difference(Polygon(L((9290,8300),(9290,8425),(9420,8425),(9420,8300))))
railbed = rail.buffer(3.4)
ground = land2.difference(unary_union([asphalt, walk, green, beach, railbed]))

# buildings
def zone(x, z):
    la, lo = LAT0 - z / KZ, LON0 + x / KX
    if lo < 79.8412 and la > 6.9285: return "port"
    if la > 6.9345 and lo > 79.849: return "pettah"
    if la > 6.9295 and lo < 79.849: return "fort"
    if lo < 79.8545 and la < 6.9225: return "galle"
    if la > 6.917 and lo < 79.859: return "slave"
    if la < 6.9185 and lo > 79.858 : return "gardens"
    return "mixed"
ZT = {  # chance of style: 0 glass office, 1 apartment, 2 shop house, 3 villa, 4 colonial ; heights
 "port":[(0,.55,(30,95)),(1,.45,(28,80))], "fort":[(0,.45,(22,85)),(4,.4,(12,20)),(1,.15,(20,45))],
 "pettah":[(2,.85,(7,14)),(4,.15,(9,14))], "galle":[(0,.28,(14,62)),(1,.27,(16,58)),(2,.35,(7,15)),(3,.10,(6,9))],
 "slave":[(0,.25,(16,70)),(1,.25,(15,60)),(2,.5,(7,14))], "gardens":[(3,.68,(5.5,9)),(1,.2,(11,26)),(4,.12,(7,11))],
 "mixed":[(2,.5,(6,13)),(3,.25,(5.5,8.5)),(1,.2,(11,30)),(0,.05,(14,30))]}
blocked = unary_union([asphalt.union(walk).buffer(.8), nobuild, railbed.buffer(4), beach.buffer(3)])
from shapely.prepared import prep
bp = prep(blocked); lp = prep(land2.buffer(-6))
blds, cells = [], {}
def fits(poly):
    if not lp.contains(poly) or bp.intersects(poly): return False
    x0, y0, x1, y1 = poly.bounds
    ks = [(i, j) for i in range(int(x0 // 60), int(x1 // 60) + 1) for j in range(int(y0 // 60), int(y1 // 60) + 1)]
    for c in ks:
        for q in cells.get(c, ()):
            if q.intersects(poly): return False
    for c in ks: cells.setdefault(c, []).append(poly)
    return True
def place(e, side, row):
    line = LineString(e["pts"]); s = 6.0
    base = e["w"] / 2 + (3.2 if e["w"] > 7 else 1.4)
    while s < line.length - 4:
        p = np.array(line.interpolate(s).coords[0]); q = np.array(line.interpolate(min(line.length, s + 1)).coords[0]); u = q - p
        if np.linalg.norm(u) < 1e-6: break
        u /= np.linalg.norm(u); n = np.array([-u[1], u[0]]) * side
        zt = zone(*p); r = random.random(); acc = 0
        for st, ch, hr in ZT[zt]:
            acc += ch
            if r <= acc: break
        h = random.uniform(*hr) if st > 1 else hr[0] + (hr[1] - hr[0]) * random.random() ** 1.9
        if e["w"] < 7 and st == 0: st, h = 1, min(h, 24)
        w = {0: random.uniform(20, 34), 1: random.uniform(16, 27), 2: random.uniform(7, 13), 3: random.uniform(11, 17), 4: random.uniform(18, 34)}[st]
        d = {0: random.uniform(18, 28), 1: random.uniform(14, 20), 2: random.uniform(11, 17), 3: random.uniform(10, 15), 4: random.uniform(13, 18)}[st]
        gap = {0: 5, 1: 3, 2: .8, 3: 5, 4: 1.5}[st]; back = {0: 5, 1: 3.5, 2: 1.2, 3: 5.5, 4: 1.5}[st]
        ok = False
        for f in (1, .72):
            ww, dd = w * f, d * f
            c = p + u * (ww / 2) + n * (base + back + dd / 2 + row)
            ang = math.atan2(u[1], u[0]) + (math.pi if side > 0 else 0)
            if fits(affinity.translate(affinity.rotate(box(-ww/2-gap/2, -dd/2-.5, ww/2+gap/2, dd/2+.5), ang, origin=(0, 0), use_radians=True), *c)):
                blds.append((c[0], c[1], ww, dd, ang, h, st, random.random())); ok = True; s += ww + gap; break
        if not ok: s += 6
for e in sorted(edges, key=lambda e: -e["w"]):
    for side in (1, -1): place(e, side, 0)
n1 = len(blds)
for e in edges:
    for side in (1, -1): place(e, side, 26)
print("buildings", n1, len(blds))
occ = STRtree([affinity.translate(affinity.rotate(box(-b[2]/2-1, -b[3]/2-1, b[2]/2+1, b[3]/2+1), b[4], origin=(0, 0), use_radians=True), b[0], b[1]) for b in blds])
geo = occ.geometries

# bus halts with digital panels, street totems and roadside billboards
halts, totems, boards, haltpoly = [], [], [], []
allw = unary_union([asphalt]); nodepts = STRtree([Point(p) for p in nodes]); dry = prep(land2.buffer(-4)); keep = unary_union(lmpoly+plazas+shoppoly+[lake2.buffer(2), railbed.buffer(3)])
def spots(step, start):
    for e in edges:
        if e["w"] < 9 or e["len"] < 90: continue
        line = LineString(e["pts"])
        for sd in (1, -1):
            s = start if sd > 0 else start+step/2
            s = s % max(1, line.length)
            while s < line.length-32:
                if s > 32:
                    a, b = line.interpolate(s-1), line.interpolate(s+1); u = np.array([b.x-a.x, b.y-a.y]); u /= np.linalg.norm(u); yield e, np.array(line.interpolate(s).coords[0]), u, np.array([-u[1], u[0]])*sd
                s += step
def bay(c, u, n, w, d): return Polygon([c+u*w/2+n*d/2, c-u*w/2+n*d/2, c-u*w/2-n*d/2, c+u*w/2-n*d/2])
seenh = []
for e, p, u, n in spots(400, 70):
    c = p+n*(e["w"]/2+2.15); b = bay(c, u, n, 6.4, 1.7)
    if not dry.contains(b) or asphalt.intersects(b) or keep.intersects(b) or any(math.dist(c, q) < 170 for q in seenh): continue
    seenh.append(c); halts.append((c[0], c[1], math.atan2(-n[0], -n[1]), random.random())); haltpoly.append(b.buffer(3.5))
for e, p, u, n in spots(230, 160):
    c = p+n*(e["w"]/2+2.6); b = bay(c, u, n, 1.6, .8)
    if not dry.contains(b) or asphalt.buffer(.6).intersects(b) or any(q.intersects(b) for q in haltpoly) or keep.intersects(b): continue
    totems.append((c[0], c[1], math.atan2(u[0], u[1])+.35*(1 if n@np.array([-u[1],u[0]]) > 0 else -1), random.random())); haltpoly.append(b.buffer(2))
seenb = []
for e, p, u, n in spots(120, 60):
    c = p+n*(e["w"]/2+3.2+5.2); b = Point(c).buffer(5.6)
    if any(math.dist(c, q) < 330 for q in seenb) or not dry.contains(b) or asphalt.intersects(b) or keep.intersects(b) or any(geo[i].intersects(b) for i in occ.query(b)): continue
    seenb.append(c); boards.append((c[0], c[1], math.atan2(u[0], u[1]), random.random())); haltpoly.append(Point(c).buffer(8))
print("halts", len(halts), "totems", len(totems), "billboards", len(boards))
# trees (kind 0 rain tree, 1 coconut palm, 2 flowering), lamps, props
trees, lamps, benches = [], [], []
def freept(x, y, r=1.0):
    c = Point(x, y).buffer(r); return not any(geo[i].intersects(c) for i in occ.query(c))
# nothing grows between the street and the gate of a place of worship
holy = [affinity.translate(affinity.rotate(box(-w*.36, 0, w*.36, d/2+34), -rot, origin=(0, 0)), *P(la, lo)) for i, n, la, lo, rot, w, d in LM if i in ('red_mosque','dewatagaha','gangaramaya','murugan_kovil','captains_kovil','bamba_kovil','christ_church','scots_kirk','sambodhi_chaithya')]
holy += [affinity.translate(box(-13, 8, 13, 101), *P(la, lo)) for i, n, la, lo, rot, w, d in LM if i == 'park_buddha']   # the pool behind the statue
hard = prep(unary_union(holy + [asphalt.buffer(.6), lake2.buffer(1), railbed.buffer(1)] + [q.buffer(-6) for q in lmpoly] + plazas + [q.buffer(-1) for q in shoppoly]+[q for q in haltpoly])); lpp = prep(land2.buffer(-2))
def tree(x, y, k, s): 
    pt = Point(x, y)
    if lpp.contains(pt) and not hard.contains(pt) and freept(x, y, 1.2): trees.append((x, y, s, random.random() * 6.28, k))
for e in edges:
    line = LineString(e["pts"]); s = 8
    while s < line.length - 8:
        p = np.array(line.interpolate(s).coords[0]); q = np.array(line.interpolate(s + 1).coords[0]); u = (q - p); u /= np.linalg.norm(u); n = np.array([-u[1], u[0]])
        zt = zone(*p)
        if e["w"] > 7:
            for sd in (1, -1):
                if int(s / 32 + (sd > 0) * .5) != int((s - 16) / 32 + (sd > 0) * .5):
                    q = p + n * sd * (e["w"] / 2 + .7); 
                    if not hard.contains(Point(*(p + n * sd * (e["w"] / 2 + 1.2)))): lamps.append((q[0], q[1], math.atan2(-n[1] * sd, -n[0] * sd)))
                dens = {"gardens": .8, "galle": .42, "fort": .35, "port": .7, "pettah": .1, "slave": .4, "mixed": .45}[zt]
                if random.random() < dens:
                    k = 1 if zt in ("port",) or e["name"] in ("Marine Drive", "Galle Face Centre Road") else random.choices([0, 1, 2], [.66, .12, .22])[0]
                    o = n * sd * (e["w"] / 2 + 2.5); tree(p[0] + o[0] + u[0] * 7, p[1] + o[1] + u[1] * 7, k, random.uniform(.8, 1.25) * (.8 if k == 0 else 1))
        s += 16
for nme, g in greens.items():
    x0, y0, x1, y1 = g.bounds; per = {"Galle Face Green": 0, "Viharamahadevi Park": 5.5, "Independence Square": 2.4, "Racecourse Ground": .9, "Port City Park": 4, "Tower Gardens": 4}[nme]
    ring = g.buffer(-6)
    for _ in range(int(g.area / 1000 * per)):
        x, y = random.uniform(x0, x1), random.uniform(y0, y1)
        if ring.contains(Point(x, y)): tree(x, y, random.choices([0, 1, 2], [.5, .25, .25])[0], random.uniform(.85, 1.4))
    b = ring.exterior if ring.geom_type == "Polygon" else max(ring.geoms, key=lambda q: q.area).exterior
    for i in range(int(b.length // 22)):
        p = b.interpolate(i * 22); p2 = b.interpolate(i * 22 + 1); benches.append((p.x, p.y, math.atan2(p2.y - p.y, p2.x - p.x)))
        if nme == "Galle Face Green" and i % 2 == 0: tree(p.x, p.y + 6, 1, random.uniform(.9, 1.2))
x0, y0, x1, y1 = land.bounds
for _ in range(9000):  # garden trees
    x, y = random.uniform(x0, x1), random.uniform(y0, y1)
    if ground.contains(Point(x, y)): 
        if random.random() < {"gardens": .95, "mixed": .7, "galle": .5, "slave": .35, "port": .3, "fort": .2, "pettah": .1}[zone(x, y)]: tree(x, y, random.choices([0, 1, 2], [.45, .4, .15])[0], random.uniform(.6, 1.1))
print("trees", len(trees), "lamps", len(lamps), "benches", len(benches))

# lane markings: list of quads (x,z,dirx,dirz,halflen,halfwidth,kind) ; kind 0 white 1 yellow 
marks = []
deg = {}
for e in edges: deg[e["a"]] = deg.get(e["a"], 0) + 1; deg[e["b"]] = deg.get(e["b"], 0) + 1
wmax = {}
for e in edges:
    for n in (e["a"], e["b"]): wmax[n] = max(wmax.get(n, 0), e["w"])
for e in edges:
    line = LineString(e["pts"]); Ln = line.length
    s0 = wmax[e["a"]] / 2 + 5 if deg[e["a"]] > 2 else 0; s1 = Ln - (wmax[e["b"]] / 2 + 5 if deg[e["b"]] > 2 else 0)
    def quad(s, off, hl, hw, k):
        p = np.array(line.interpolate(s).coords[0]); q = np.array(line.interpolate(min(Ln, s + .5)).coords[0]); r_ = np.array(line.interpolate(max(0, s - .5)).coords[0]); u = q - r_
        if np.linalg.norm(u) < 1e-6: return
        u /= np.linalg.norm(u); marks.append((p[0] - u[1] * off, p[1] + u[0] * off, u[0], u[1], hl, hw, k))
    s = s0 + 2
    while s < s1 - 2:
        if e["w"] >= 14:
            quad(s, .16, 2.05, .06, 0); quad(s, -.16, 2.05, .06, 0)
            if int(s / 4) % 2: quad(s, 3.7, 1.3, .06, 0); quad(s, -3.7, 1.3, .06, 0)
        elif e["w"] > 7 and int(s / 4) % 2: quad(s, 0, 1.4, .06, 0)
        if e["w"] >= 10: quad(s, e["w"]/2 - .35, 2.05, .06, 1); quad(s, -e["w"]/2 + .35, 2.05, .06, 1)
        s += 4
    if e["w"] > 9 and Ln > 50:
        for s, n in ((s0 - 1.5, e["a"]), (s1 + 1.5, e["b"])):
            if deg[n] > 2:
                o = -e["w"] / 2 + .8
                while o < e["w"] / 2 - .4: quad(s, o, 1.4, .25, 1); o += 1.0
print("marks", len(marks))

# write triangulated layers in 400 m chunks
CH = 400
def tri(poly):
    polys = [poly] if poly.geom_type == "Polygon" else [g for g in getattr(poly, "geoms", []) if g.geom_type == "Polygon"]
    out = []
    for p in polys:
        if p.area < .05: continue
        rings = [list(p.exterior.coords)[:-1]] + [list(i.coords)[:-1] for i in p.interiors]
        v = np.array([q for r in rings for q in r]); idx = earcut.triangulate_float64(v, np.cumsum([len(r) for r in rings]).astype(np.uint32)).reshape(-1, 3)
        for t in idx:
            a, b, c = v[t]
            if (b[0]-a[0])*(c[1]-a[1]) - (b[1]-a[1])*(c[0]-a[0]) < 0: b, c = c, b
            out += [a, b, c]
    return np.array(out, dtype=np.float32).reshape(-1, 2)
layers = {"asphalt": asphalt, "walk": walk, "green": green, "beach": beach, "ground": ground, "rail": railbed}
buf = bytearray(); chunks = {}
def add(arr): 
    a = np.asarray(arr, dtype=np.float32); o = len(buf); buf.extend(a.tobytes()); return [o, int(a.size)]
gx0, gz0, gx1, gz1 = [int(math.floor(v / CH)) for v in land2.bounds]
by = lambda arr: {}
def bucket(arr):
    d = {}
    for t in arr: d.setdefault((int(t[0] // CH), int(t[1] // CH)), []).append(t)
    return d
bb, bt, bl, bm, bn, bh, bq, bo = map(bucket, (blds, trees, lamps, marks, benches, halts, totems, boards))
def walls(geom, cell):  # boundary segments inside cell
    g = geom.boundary.intersection(cell); out = []
    for l in ([g] if g.geom_type == "LineString" else [x for x in getattr(g, "geoms", []) if x.geom_type == "LineString"]):
        c = list(l.simplify(.05).coords)
        for a, b in zip(c, c[1:]): out.append((*a, *b))
    return out
shore = land2
for i in range(gx0, gx1 + 1):
    for j in range(gz0, gz1 + 1):
        cell = box(i * CH, j * CH, (i + 1) * CH, (j + 1) * CH); c = {}
        for n, g in layers.items():
            t = tri(g.intersection(cell))
            if len(t): c[n] = add(t)
        for n, g in (("curb", asphalt), ("shore", shore)):
            w = walls(g, cell)
            if n == "shore": w = [s for s in w if not any(abs(s[a] - v) < 1 and abs(s[a+2] - v) < 1 for a, v in ((0, land.bounds[2]), (1, land.bounds[1]), (1, land.bounds[3])))]
            if w: c[n] = add(w)
        for n, d in (("bld", bb), ("tree", bt), ("lamp", bl), ("mark", bm), ("bench", bn), ("halt", bh), ("totem", bq), ("board", bo)):
            if (i, j) in d: c[n] = add(d[(i, j)])
        if c: chunks[f"{i},{j}"] = c
os.makedirs(OUT, exist_ok=True)
open(os.path.join(OUT, "city.bin"), "wb").write(buf)
r2 = lambda p: [round(p[0], 1), round(p[1], 1)]
simp = lambda g, t: [[r2(q) for q in p.exterior.simplify(t).coords] for p in ([g] if g.geom_type == "Polygon" else g.geoms)]
meta = dict(chunk=CH, lat0=LAT0, lon0=LON0, kx=KX, kz=KZ, chunks=chunks, bounds=[round(v) for v in land.bounds],
  nodes=[r2(n) for n in nodes],
  edges=[dict(a=e["a"], b=e["b"], w=e["w"], n=e["name"], p=[c for q in LineString(e["pts"]).simplify(.6).coords for c in r2(q)]) for e in edges],
  landmarks=[dict(id=i, name=n, x=round(P(a, o)[0], 1), z=round(P(a, o)[1], 1), rot=r, w=w, d=d, lat=a, lon=o) for i, n, a, o, r, w, d in LM],
  shops=[dict(id=i, name=n, area=ar, x=round(x, 1), z=round(z, 1), rot=round(r, 1)) for i, n, ar, x, z, r in shoppos],
  greens={k: simp(g, 2)[0] for k, g in greens.items()}, land=simp(land2, 2), lakes=simp(lake2, 2), rail=[r2(p) for p in rail.coords])
json.dump(meta, open(os.path.join(OUT, "city.json"), "w"), separators=(",", ":"))
print("bin MB", len(buf) / 1e6, "chunks", len(chunks))
# surface map (2 m), shoreline map for the water shader and the in game map
import cv2, zlib
MB = [land.bounds[0]-300, land.bounds[1]-300, land.bounds[2]+100, land.bounds[3]+100]
def ras(img, geom, val, s, over=0):
    for p in ([geom] if geom.geom_type == "Polygon" else [g for g in geom.geoms if g.geom_type == "Polygon"]):
        rs = [np.int32((np.array(r.coords)-[MB[0], MB[1]])/s*16) for r in [p.exterior]+list(p.interiors)]; cv2.fillPoly(img, rs, val, cv2.LINE_AA if img.ndim == 3 else cv2.LINE_8, 4)
sz = lambda s: (int((MB[3]-MB[1])/s), int((MB[2]-MB[0])/s))
sm = np.zeros(sz(2), np.uint8)
for g, v in ((land2,3),(green,4),(beach,5),(walk,2),(railbed,6),(asphalt,1)): ras(sm, g, v, 2)
open(os.path.join(OUT, "surface.bin"), "wb").write(zlib.compress(sm.tobytes(), 9)); meta["surface"] = dict(x=MB[0], z=MB[1], w=sm.shape[1], h=sm.shape[0], s=2)
d = cv2.distanceTransform((sm == 0).astype(np.uint8), cv2.DIST_L2, 5)*2; cv2.imwrite(os.path.join(OUT, "shore.png"), cv2.resize((np.clip(1-d/70, 0, 1)*255).astype(np.uint8), (1024, 1024), interpolation=cv2.INTER_AREA)); meta["map"] = MB
im = np.zeros((*sz(3), 3), np.uint8); bgr = lambda h: tuple(int(h[i:i+2], 16) for i in (4, 2, 0)); im[:] = bgr("0b2f4a")
ras(im, land2, bgr("1b2740"), 3); ras(im, beach, bgr("5b5540"), 3); ras(im, green, bgr("1f5a43"), 3)
for g in geo: ras(im, g, bgr("26344f"), 3)
for r in sorted(roads, key=lambda r: r["w"]):
    c = bgr({True: "8fb4d8", False: "4e6f98"}[r["w"] > 14]) if r["w"] > 7 else bgr("37496b"); q = np.int32((np.array(r["line"].coords)-[MB[0], MB[1]])/3*16); cv2.polylines(im, [q], False, c, max(1, int(r["w"]/3*(1.1 if r["w"] > 7 else .8))), cv2.LINE_AA, 4)
for p in lmpoly: ras(im, p.buffer(-7), bgr("f2b71c"), 3)
cv2.imwrite(os.path.join(OUT, "map.png"), im)
json.dump(meta, open(os.path.join(OUT, "city.json"), "w"), separators=(",", ":")); print("surface", sm.shape, "map", im.shape)
if "--map" in sys.argv:
    from PIL import Image, ImageDraw
    S = .28; W = int((land.bounds[2] - land.bounds[0] + 400) * S); H = int((land.bounds[3] - land.bounds[1] + 400) * S)
    f = lambda q: ((q[0] - land.bounds[0] + 200) * S, (q[1] - land.bounds[1] + 200) * S)
    im = Image.new("RGB", (W, H), "#7fb8d6"); d = ImageDraw.Draw(im)
    def pl(g, col):
        for p in ([g] if g.geom_type == "Polygon" else [x for x in g.geoms if x.geom_type == "Polygon"]):
            d.polygon([f(q) for q in p.exterior.coords], fill=col)
    pl(land2, "#e8e4da"); [pl(g, "#9cc78a") for g in greens.values()]; pl(lakes, "#7fb8d6")
    for b in geo: d.polygon([f(q) for q in b.exterior.coords], fill="#c9bfb0")
    for e in edges: d.line([f(q) for q in e["pts"]], fill="#555" if e["w"] > 7 else "#999", width=max(1, int(e["w"] * S)))
    for p in lmpoly: pl(p, "#d0342c")
    for p in shoppoly: pl(p, "#1769d1")
    im.save("/tmp/map.png")
