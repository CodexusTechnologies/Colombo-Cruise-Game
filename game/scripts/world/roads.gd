class_name Roads
## Road graph helpers: nearest road, driving routes and lanes. Traffic keeps left.

static var E := []            ## {a,b,w,n,p:PackedVector2Array,len}
static var N := []            ## node: list of [edge, forward]
static var P: PackedVector2Array
static var astar: AStar2D
static var grid := {}

static func init() -> void:
	if astar: return
	City.load_data(); astar = AStar2D.new()
	for n in City.meta.nodes: astar.add_point(P.size(), Vector2(n[0], n[1])); P.append(Vector2(n[0], n[1])); N.append([])
	for e in City.meta.edges:
		var pts := PackedVector2Array(); var l := 0.0
		for i in range(0, e.p.size(), 2): pts.append(Vector2(e.p[i], e.p[i + 1]))
		for i in pts.size() - 1: l += pts[i].distance_to(pts[i + 1])
		if l < 0.5: continue
		var k := E.size(); E.append({"a": int(e.a), "b": int(e.b), "w": float(e.w), "n": e.n, "p": pts, "len": l}); N[int(e.a)].append([k, true]); N[int(e.b)].append([k, false])
		if int(e.a) != int(e.b): astar.connect_points(int(e.a), int(e.b))
		for i in pts.size() - 1:
			var n2 := maxi(1, int(pts[i].distance_to(pts[i + 1]) / 30.0))
			for j in n2 + 1: var q := pts[i].lerp(pts[i + 1], float(j) / n2); var g := Vector2i((q / 60.0).floor()); var c: Array = grid.get_or_add(g, []); if not c.has(k): c.append(k)

static func at(k: int, s: float, fwd := true) -> Array:   ## position and direction along an edge
	var e: Dictionary = E[k]; var pts: PackedVector2Array = e.p
	if not fwd: s = e.len - s
	s = clampf(s, 0.0, e.len); var i := 0
	while i < pts.size() - 2 and s > pts[i].distance_to(pts[i + 1]): s -= pts[i].distance_to(pts[i + 1]); i += 1
	var d := (pts[i + 1] - pts[i]).normalized(); return [pts[i] + d * s, d if fwd else -d]

static func nearest(p: Vector2, minw := 0.0) -> Dictionary:
	var g := Vector2i((p / 60.0).floor()); var bd := 1e9; var o := {}
	for r in [1, 3, 8]:
		for x in range(-r, r + 1):
			for y in range(-r, r + 1):
				for k in grid.get(g + Vector2i(x, y), []):
					var e: Dictionary = E[k]
					if e.w < minw: continue
					var acc := 0.0
					for i in e.p.size() - 1:
						var q := Geometry2D.get_closest_point_to_segment(p, e.p[i], e.p[i + 1]); var d := q.distance_to(p)
						if d < bd: bd = d; o = {"k": k, "p": q, "d": d, "dir": (e.p[i + 1] - e.p[i]).normalized(), "s": acc + e.p[i].distance_to(q), "n": e.n, "w": e.w}
						acc += e.p[i].distance_to(e.p[i + 1])
		if not o.is_empty(): return o
	return o

static func route(a: Vector2, b: Vector2) -> PackedVector2Array:
	var na := nearest(a); var nb := nearest(b); var o := PackedVector2Array([a])
	if na.is_empty() or nb.is_empty(): o.append(b); return o
	if na.k != nb.k:
		var best := 1e9; var bp := PackedInt64Array()
		for s in [E[na.k].a, E[na.k].b]:
			for t in [E[nb.k].a, E[nb.k].b]:
				var ids := astar.get_id_path(s, t)
				if ids.is_empty(): continue
				var l := a.distance_to(P[s]) + P[t].distance_to(b)
				for i in ids.size() - 1: l += P[ids[i]].distance_to(P[ids[i + 1]])
				if l < best: best = l; bp = ids
		o.append(na.p)
		for i in bp.size():
			if i == 0: o.append(P[bp[0]]); continue
			for q in N[bp[i - 1]]:
				var e: Dictionary = E[q[0]]
				if (e.b if q[1] else e.a) == bp[i]:
					var pts: PackedVector2Array = e.p.duplicate(); if not q[1]: pts.reverse()
					for j in range(1, pts.size()): o.append(pts[j])
					break
	else: o.append(na.p)
	o.append(nb.p); return o
static func length(r: PackedVector2Array) -> float:
	var l := 0.0
	for i in r.size() - 1: l += r[i].distance_to(r[i + 1])
	return l
## a spot on the left lane near p: position and yaw
static func lane(p: Vector3, minw := 7.5, out := 0.0) -> Array:
	var n := nearest(Vector2(p.x, p.z), minw); var d: Vector2 = n.dir; var left := Vector2(d.y, -d.x); var q: Vector2 = n.p + left * (n.w * 0.25 + out); return [Vector3(q.x, 0, q.y), atan2(-d.x, -d.y)]
