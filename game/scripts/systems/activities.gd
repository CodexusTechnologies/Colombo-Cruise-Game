class_name Activities
extends Node3D
## All the ways to earn: discoveries, time challenges, parking, passenger rides,
## photo spots, sightseeing tours and shared multiplayer events.

signal started(info: Dictionary)
signal ended
var main: Node
var cur := {}
var marks: Array[Dictionary] = []
var gate: Node3D
const TRIALS := [
	["galle_sprint", "Galle Road Sprint", 1, [[6.9205, 79.8468], [6.9000, 79.8532]], 900], ["marine_breeze", "Marine Drive Breeze", 2, [[6.9100, 79.8480], [6.8900, 79.8550]], 1000], ["fort_loop", "Fort Heritage Loop", 3, [[6.9320, 79.8434], [6.9371, 79.8428], [6.9371, 79.8446], [6.9335, 79.8450]], 1300],
	["port_ring", "Port City Ring", 5, [[6.9309, 79.8375], [6.9372, 79.8342], [6.9390, 79.8375], [6.9352, 79.8398]], 1700], ["gardens_run", "Cinnamon Gardens Run", 7, [[6.9180, 79.8640], [6.9110, 79.8671], [6.9018, 79.8733], [6.9010, 79.8692], [6.9062, 79.8682]], 2200], ["grand_tour", "Colombo Grand Tour", 10, [[6.9210, 79.8466], [6.9318, 79.8432], [6.9345, 79.8552], [6.9285, 79.8655], [6.9150, 79.8773], [6.9018, 79.8735], [6.8990, 79.8599], [6.8984, 79.8541]], 4200]]
const PARKS := [["park_gf", "Galle Face Bay", 6.9256, 79.8453, 1], ["park_museum", "Museum Bay", 6.9092, 79.8600, 1], ["park_town", "Town Hall Bay", 6.9150, 79.8640, 2], ["park_marine", "Seaside Bay", 6.9020, 79.8507, 3], ["park_fort", "York Street Bay", 6.9358, 79.8447, 4], ["park_pettah", "Market Street Bay", 6.9372, 79.8497, 5]]
const TOURS := [["tour_heritage", "Heritage Walk", ["old_parliament", "dutch_hospital", "clock_tower", "red_mosque"], 1600, 1], ["tour_lake", "Lake and Lotus", ["lotus_tower", "altair", "seema_malaka", "gangaramaya"], 1600, 2], ["tour_green", "Garden City Tour", ["town_hall", "nelum_pokuna", "national_museum", "independence_hall"], 1800, 3], ["tour_sky", "Skyline Tour", ["wtc", "boc_tower", "one_galle_face", "cinnamon_life"], 2000, 5]]

func setup(m: Node) -> void:
	main = m
	for t in TRIALS: var p := City.ll(t[3][0][0], t[3][0][1]); var l := Roads.lane(p, 9.0); mark("trial", t[0], t[1], l[0], Color("00d5ff"), t[2])
	for t in PARKS: var l := Roads.lane(City.ll(t[2], t[3]), 9.0, 2.6); mark("park", t[0], t[1], l[0], Color("ffc53d"), t[4])
	for t in TOURS: var lm := landmark(t[2][0]); var l := Roads.lane(Vector3(lm.x, 0, lm.z), 9.0, 4.0); mark("tour", t[0], t[1], l[0] + Vector3(4, 0, 4), Color("7ee081"), t[4])
	for s in City.meta.shops: var g: Node3D = main.city.shop_nodes[s.id]; mark("shop", s.id, s.name, g.to_global(Vector3(0, 0, 15.5)), Color(Stores.brand(s.id)[0]).lerp(Color("22e0ff"), 0.15), 1)
## ---------- jobs for the businesses ----------
var folk_done: Array = []
func store_pos(b: String) -> Vector3:
	for m in marks: if m.id == b: return m.pos
	return main.player_pos()
func address(from: Vector3, lo: float, hi: float) -> Array:   ## a kerb side address on a real road
	var r := RandomNumberGenerator.new(); r.randomize()
	for _i in 60:
		var a := r.randf() * TAU; var q := from + Vector3(cos(a), 0, sin(a)) * r.randf_range(lo, hi)
		if City.surface(q.x, q.z) == 0: continue
		var n := Roads.nearest(Vector2(q.x, q.z), 7.5); if n.is_empty() or n.d > 70.0: continue
		var lf := Vector3(n.dir.y, 0, -n.dir.x); var p: Vector3 = Vector3(n.p.x, 0, n.p.y) + lf * (n.w * 0.5 + 1.2); if City.surface(p.x, p.z) < 2: continue
		p.y = City.height(p.x, p.z); return [p, atan2(lf.x, lf.z), (n.n if n.n != "" else City.area_name(p))]
	var l := Roads.lane(from + Vector3(lo, 0, 0), 7.5, 3.0); return [l[0], l[1], City.area_name(l[0])]
func work(b: String, jid: String, k := 1.0) -> String:
	if not cur.is_empty(): return "Finish your current activity first"
	var j := Careers.job(b, jid); if j.is_empty(): return "This job is not available"
	if Careers.rank(b) < int(j.rank): return "Opens at rank %d with %s" % [j.rank, Careers.B[b].name]
	var sp := store_pos(b); var st := []; var near: bool = main.player_pos().distance_to(sp) < 45.0; var nm: String = Careers.B[b].name; var from := sp; var len_ := 0.0
	if j.kind in ["deliver", "desk"] and not near or j.kind == "drive" and not near: st.append({"k": "go", "pos": sp, "txt": {"deliver": "Collect the %s at %s" % [j.get("item", ""), nm], "desk": "Go to %s" % nm}.get(j.kind, "Meet the team at " + nm), "r": 9.0})
	match j.kind:
		"desk": st.append({"k": "play", "pos": sp, "txt": "Start the task at the store", "r": 30.0})
		"deliver", "visit":
			for i in int(j.n):
				var a := address(from, 170.0, 520.0); st.append({"k": "go", "pos": a[0], "yaw": a[1], "who": true, "txt": ("Deliver the %s on %s" % [j.item, a[2]]) if j.kind == "deliver" else "Meet the customer on " + a[2], "r": 7.5}); from = a[0]
				if j.kind == "visit": st.append({"k": "play", "pos": a[0], "txt": "Help the customer", "r": 14.0})
		"photo": for l in j.at: var lm := landmark(l); st.append({"k": "photo", "id": l, "pos": Vector3(lm.x, 0, lm.z), "txt": "Take a photo of " + lm.name, "r": 0.0})
		"drive": var lm := landmark(j.to); var l := Roads.lane(Vector3(lm.x, 0, lm.z), 7.5); st.append({"k": "drive", "pos": l[0], "txt": "Drive smoothly to " + lm.name, "r": 11.0})
		"collect":
			var lm := landmark(j.at); var c := Vector3(lm.x, 0, lm.z); var r := RandomNumberGenerator.new(); r.randomize(); var pts := []; var tries := 0; var rad := maxf(float(lm.w), float(lm.d)) * 0.5
			while pts.size() < int(j.n) and tries < 600: tries += 1; var a := r.randf() * TAU; var q := c + Vector3(cos(a), 0, sin(a)) * r.randf_range(rad + 8.0, rad + 60.0); if City.surface(q.x, q.z) in [2, 3, 4] and not pts.any(func(e): return e.distance_to(q) < 9.0): pts.append(q)
			st.append({"k": "collect", "pos": c, "pts": pts, "txt": "Find the %s" % j.item, "r": 0.0})
	var p0: Vector3 = main.player_pos(); for s in st: len_ += p0.distance_to(s.pos) * 1.35; p0 = s.pos
	cur = {"kind": "job", "id": jid, "biz": b, "job": j, "name": j.name, "steps": st, "i": -1, "t": 0.0, "par": 60.0 + len_ / 8.5 + 40.0 * st.size(), "score": [], "bumps": main.car.bumps if main.car else 0, "k": k, "got": 0, "node": null, "who": null}
	next_step(); started.emit(cur); Sfx.ui("check"); return ""
func next_step() -> void:
	if is_instance_valid(cur.get("who")): var w: Person = cur.who; w.play_emote("ayubowan", 3.0); get_tree().create_timer(9.0).timeout.connect(func(): if is_instance_valid(w): w.queue_free())
	cur.who = null; if is_instance_valid(cur.get("node")): cur.node.queue_free()
	cur.node = null; cur.i += 1
	if cur.i >= cur.steps.size(): job_done(); return
	var s: Dictionary = cur.steps[cur.i]; var at: Vector3 = s.pos; at.y = City.height(at.x, at.z)
	if s.k == "collect":
		cur.node = Node3D.new(); add_child(cur.node)
		for q in s.pts:
			var n := Node3D.new(); cur.node.add_child(n); n.global_position = Vector3(q.x, City.height(q.x, q.z), q.z); n.set_meta("left", true); var m := MeshInstance3D.new(); var bm := BoxMesh.new(); bm.size = Vector3(0.5, 0.38, 0.38); m.mesh = bm; m.position.y = 0.24; m.material_override = Mats.std(Color(Careers.B[cur.biz].a), 0.5); n.add_child(m); var top := MeshInstance3D.new(); var sm := SphereMesh.new(); sm.radius = 0.17; sm.height = 0.3; top.mesh = sm; top.position.y = 0.5; top.material_override = Mats.std(Color(Careers.B[cur.biz].b), 0.4); n.add_child(top); beam(n, Color(Careers.B[cur.biz].b), 0.55)
	elif s.k in ["go", "drive"]: cur.node = Node3D.new(); add_child(cur.node); cur.node.position = at; beam(cur.node, Color(Careers.B[cur.biz].b), 2.4 if s.k == "go" else 5.0)
	if s.get("who", false): var ps := Person.new(); ps.look.merge(main.traffic.random_look(), true); add_child(ps); ps.position = at; ps.rotation.y = s.yaw; ps.play_emote("wave", 900.0); cur.who = ps
	elif s.k == "play" and cur.i > 0 and cur.steps[cur.i - 1].get("who", false): pass
	if s.k != "play": main.set_dest(at, s.txt, false)
func job_prompt() -> String:   ## the use key opens the hands on task
	if cur.get("kind", "") != "job": return ""
	var s: Dictionary = cur.steps[cur.i]; return s.txt if s.k == "play" and main.player_pos().distance_to(s.pos) < s.r + 12.0 else ""
func play_step() -> void:
	var b: String = cur.biz; main.ui.play(cur.job.game, clampi(int(cur.job.rank), 1, 5), b, func(sc: float):
		if cur.get("kind", "") != "job": return
		cur.score.append(sc); main.ui.close_all(); next_step())
func job_done() -> void:
	var c := cur.duplicate(); var j: Dictionary = c.job; var b: String = c.biz; var q := 1.0
	if c.score.size(): q = 0.0; for s in c.score: q += float(s) / c.score.size()
	var late: bool = c.t > c.par; var hits: int = (main.car.bumps - int(c.bumps)) if main.car and j.kind in ["deliver", "drive"] else 0; var st := clampi(3 - int(late) - int(q < 0.72) - int(q < 0.4) - clampi(hits / (1 if j.kind == "drive" else 2), 0, 2), 1, 3); var pay := int(Careers.wage(b, j) * (0.70 + 0.10 * st + 0.10 * q) * float(c.k)); var xp := 70 + 45 * int(j.rank) + 20 * st
	finish(); Profile.bump("jobs"); Profile.bump("job_" + b); Profile.daily("job"); win(j.name, pay, xp, st, Careers.B[b].name); Careers.add(b, Careers.gain(j) + 3 * st); Profile.check(); Profile.save()

static func landmark(id: String) -> Dictionary:
	for l in City.meta.landmarks: if l.id == id: return l
	return {}

func mark(kind: String, id: String, title: String, at: Vector3, col: Color, lvl: int) -> void:
	var n := Node3D.new(); add_child(n); at.y = City.height(at.x, at.z); n.position = at; beam(n, col, 2.0); marks.append({"kind": kind, "id": id, "name": title, "pos": at, "node": n, "col": col, "level": lvl})
func beam(par: Node3D, col: Color, r: float) -> void:
	var m := MeshInstance3D.new(); var c := CylinderMesh.new(); c.top_radius = r; c.bottom_radius = r; c.height = 3.2; c.cap_top = false; c.cap_bottom = false; c.radial_segments = 40; m.mesh = c; m.position.y = 1.6; m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var s := ShaderMaterial.new(); s.shader = load("res://shaders/beam.gdshader"); s.set_shader_parameter("color", col); m.material_override = s; m.visibility_range_end = 260.0; par.add_child(m)
func nearest_mark(p: Vector3) -> Dictionary:
	if not cur.is_empty(): return {}
	var b := {}; var bd := 4.2
	for m in marks: var d := Vector2(m.pos.x - p.x, m.pos.z - p.z).length(); if d < bd: bd = d; b = m
	return b

func begin(m: Dictionary) -> String:
	if not cur.is_empty(): return "Finish your current activity first"
	if Profile.level() < m.level: return "Unlocks at level %d" % m.level
	match m.kind:
		"trial":
			if not main.car or not main.in_car: return "Bring a vehicle to start this challenge"
			for t in TRIALS: if t[0] == m.id: race(t[1], t[3], t[4], m.id, false)
		"park":
			if not main.in_car: return "Bring a vehicle to start this challenge"
			for t in PARKS: if t[0] == m.id: park(t)
		"tour": for t in TOURS: if t[0] == m.id: cur = {"kind": "tour", "id": t[0], "name": t[1], "list": t[2].duplicate(), "i": 0, "pay": t[3], "dwell": 0.0}; aim_tour(); started.emit(cur)
	return ""
func race(title: String, wp: Array, pay: int, id: String, shared: bool) -> void:
	var pts := PackedVector2Array()
	for i in wp.size() - 1:
		var a := City.ll(wp[i][0], wp[i][1]); var b := City.ll(wp[i + 1][0], wp[i + 1][1]); var r := Roads.route(Vector2(a.x, a.z), Vector2(b.x, b.z)); for q in r: if pts.is_empty() or q.distance_to(pts[-1]) > 1.0: pts.append(q)
	var cp := []; var acc := 0.0; var gapm := 170.0
	for i in pts.size() - 1:
		var l := pts[i].distance_to(pts[i + 1]); while acc + l > gapm * (cp.size() + 1): cp.append(pts[i].lerp(pts[i + 1], (gapm * (cp.size() + 1) - acc) / l))
		acc += l
	if cp.is_empty() or cp[-1].distance_to(pts[-1]) > 40.0: cp.append(pts[-1])
	var par := acc / (minf(17.5, float(main.car.stat.top) / 3.6 * 0.55) if main.car else 14.0) + 8.0
	cur = {"kind": "race", "id": id, "name": title, "cp": cp, "i": 0, "t": -3.0, "par": par, "pay": pay, "shared": shared, "len": acc}; show_gate(); main.set_dest(Vector3(cp[0].x, 0, cp[0].y), title, false); started.emit(cur); Sfx.ui("check")
func show_gate() -> void:
	if gate: gate.queue_free()
	gate = Node3D.new(); add_child(gate); var c: Vector2 = cur.cp[cur.i]; gate.position = Vector3(c.x, 0, c.y); beam(gate, Color("ffc53d") if cur.i == cur.cp.size() - 1 else Color("00d5ff"), 6.0)
func park(t: Array) -> void:
	var l := Roads.lane(City.ll(t[2], t[3]), 9.0, 0.0); var nx := Roads.nearest(Vector2(l[0].x, l[0].z), 9.0); var d := Vector3(nx.dir.x, 0, nx.dir.y); var left := Vector3(d.z, 0, -d.x); var sz: Array = main.car.info.size; var at: Vector3 = l[0] + d * 42.0 + left * (nx.w * 0.25 - float(sz[0]) * 0.5 - 0.35); var yaw: float = l[1]
	if gate: gate.queue_free()
	gate = Node3D.new(); add_child(gate); gate.position = at + Vector3.UP * 0.03; gate.rotation.y = yaw; var w := float(sz[0]) + 0.7; var L := float(sz[2]) + 1.3
	for q in [[0, -L / 2, w, 0.14], [0, L / 2, w, 0.14], [-w / 2, 0, 0.14, L], [w / 2, 0, 0.14, L]]: var m := MeshInstance3D.new(); var b := BoxMesh.new(); b.size = Vector3(q[2], 0.02, q[3]); m.mesh = b; m.position = Vector3(q[0], 0, q[1]); m.material_override = Mats.glow(Color("ffc53d"), 2.0); gate.add_child(m)
	cur = {"kind": "park", "id": t[0], "name": t[1], "pos": at, "yaw": yaw, "t": 0.0, "par": 60.0, "hold": 0.0, "bumps": main.car.bumps, "pay": 500 + 120 * int(t[4])}; main.set_dest(at, t[1], false); started.emit(cur); Sfx.ui("check")
func ride() -> String:
	if not cur.is_empty(): return "Finish your current activity first"
	if not main.in_car or main.car.info.kind == "bike": return "Passenger rides need a car, a bus or a three wheeler"
	var r := RandomNumberGenerator.new(); r.randomize(); var p: Vector3 = main.car.global_position; var a := r.randf() * TAU; var pick: Array = []
	for i in 20: a = r.randf() * TAU; var q := p + Vector3(cos(a), 0, sin(a)) * r.randf_range(90, 220); if City.surface(q.x, q.z) > 0: pick = Roads.lane(q, 7.5, 0.0); break
	if pick.is_empty(): return "No passengers nearby right now"
	var L: Array = City.meta.landmarks.filter(func(l): return Vector2(l.x - pick[0].x, l.z - pick[0].z).length() > 500.0 and l.id != "seema_malaka"); var to: Dictionary = L[r.randi() % L.size()]; var ps := Person.new(); ps.look.merge(main.traffic.random_look(), true); add_child(ps); var nx := Roads.nearest(Vector2(pick[0].x, pick[0].z), 7.5); var lf := Vector3(nx.dir.y, 0, -nx.dir.x); ps.position = pick[0] + lf * (nx.w * 0.25 + 1.3); ps.position.y = City.height(ps.position.x, ps.position.z); ps.rotation.y = atan2(lf.x, lf.z); ps.play_emote("wave", 600.0)
	var dl := Roads.lane(Vector3(to.x, 0, to.z), 7.5); cur = {"kind": "ride", "id": "ride", "name": "Passenger Ride", "stage": 0, "pos": pick[0], "drop": dl[0], "to": to.name, "who": ps, "t": 0.0, "par": 0.0, "bumps": 0, "pay": 0}; main.set_dest(pick[0], "Pick up your passenger", false); started.emit(cur); return ""

func cancel(msg := "Activity ended") -> void:
	if cur.is_empty(): return
	finish(); main.ui.toast(msg, "You can try again any time", "info"); Sfx.ui("back")
func finish() -> void:
	if is_instance_valid(cur.get("who")): cur.who.queue_free()
	if is_instance_valid(cur.get("node")): cur.node.queue_free()
	if cur.get("moving", false): main.hold = false
	cur = {}; if gate: gate.queue_free(); gate = null
	main.clear_dest(); ended.emit()
func aim_tour() -> void:
	var l := landmark(cur.list[cur.i]); main.set_dest(Vector3(l.x, 0, l.z), l.name, false)

func text() -> Array:   ## title, detail, timer, progress for the HUD
	match cur.get("kind", ""):
		"race": return [cur.name, "Checkpoint %d of %d" % [cur.i + 1, cur.cp.size()], ("Starts in %d" % int(ceil(-cur.t))) if cur.t < 0 else clock(cur.par - cur.t if not cur.shared else cur.t), float(cur.i) / cur.cp.size()]
		"park": return [cur.name, "Stop inside the golden box and line up", clock(cur.par - cur.t), cur.hold / 1.5]
		"ride": return ["Passenger Ride", "Drive to the waving passenger and stop" if cur.stage == 0 else "Take your guest to " + cur.to, "" if cur.stage == 0 else clock(cur.par - cur.t), 0.0 if cur.stage == 0 else 1.0 - clampf(main.dest_left / maxf(1.0, cur.len), 0.0, 1.0)]
		"tour": return [cur.name, "Visit " + landmark(cur.list[cur.i]).name + " and enjoy the view", "%d of %d" % [cur.i + 1, cur.list.size()], (cur.i + cur.dwell / 3.0) / cur.list.size()]
		"job": var s: Dictionary = cur.steps[mini(cur.i, cur.steps.size() - 1)]; return [cur.name, s.txt + (("   %d of %d" % [cur.got, s.pts.size()]) if s.k == "collect" else ""), clock(cur.par - cur.t), float(cur.i) / cur.steps.size()]
	return []
static func clock(s: float) -> String: s = maxf(0.0, s); return "%d:%04.1f" % [int(s / 60.0), fmod(s, 60.0)]

func tick(dt: float) -> void:
	var p: Vector3 = main.player_pos()
	for l in City.meta.landmarks:
		if not Profile.d.found.has(l.id) and Vector2(l.x - p.x, l.z - p.z).length() < 75.0 + maxf(l.w, l.d) * 0.5:
			Profile.d.found.append(l.id); Profile.earn(350, 80, "", true); Profile.toast.emit("Discovered " + l.name, "%d of %d landmarks found" % [Profile.d.found.size(), City.meta.landmarks.size()], "place"); Sfx.ui("reward"); Profile.daily("visit"); Profile.check(); Profile.save()
	if cur.is_empty(): return
	match cur.kind:
		"race":
			var before: float = cur.t; cur.t += dt
			if cur.t < 0.0:
				main.hold = true
				if int(ceil(-before)) != int(ceil(-cur.t)): Sfx.ui("click")
			elif before < 0.0: main.hold = false; Sfx.ui("reward")
			if not main.in_car: cancel("You left your vehicle"); return
			var c: Vector2 = cur.cp[cur.i]
			if Vector2(p.x, p.z).distance_to(c) < 9.5 and cur.t >= 0.0:
				cur.i += 1; Sfx.ui("check")
				if cur.i >= cur.cp.size(): done_race(); return
				show_gate(); main.set_dest(Vector3(cur.cp[cur.i].x, 0, cur.cp[cur.i].y), cur.name, false)
			if not cur.shared and cur.t > cur.par: cancel("Time is up"); Sfx.ui("fail")
		"park":
			cur.t += dt; var v: Vehicle = main.car
			if not main.in_car: cancel("You left your vehicle"); return
			var off := Vector2(v.global_position.x - cur.pos.x, v.global_position.z - cur.pos.z).length(); var ang := absf(wrapf(v.rotation.y - cur.yaw, -PI, PI)); ang = minf(ang, PI - ang)
			cur.hold = cur.hold + dt if off < 0.75 and ang < 0.16 and absf(v.speed) < 0.25 else 0.0
			if cur.hold > 1.5:
				var stars := 3 - int(off > 0.4) - int(v.bumps > cur.bumps); var id: String = cur.id; var pay: int = int(cur.pay * (0.6 + 0.2 * stars)); if Profile.d.best.has(id): pay = int(pay * 0.5)
				Profile.d.best[id] = maxi(stars, int(Profile.d.best.get(id, 0))); Profile.bump("parks"); Profile.daily("park"); finish(); win("Perfect parking" if stars == 3 else "Nicely parked", pay, 110, stars)
			elif cur.t > cur.par: cancel("Time is up")
		"ride":
			if not main.in_car: cancel("Your passenger found another ride"); return
			var v2: Vehicle = main.car; var tgt: Vector3 = cur.pos if cur.stage == 0 else cur.drop
			if Vector2(p.x - tgt.x, p.z - tgt.z).length() < 9.0 and absf(v2.speed) < 0.8:
				if cur.get("moving", false): pass
				elif cur.stage == 0:
					await board_guest(v2); if cur.get("kind", "") != "ride": return
					cur.stage = 1; cur.bumps = v2.bumps; main.set_dest(cur.drop, cur.to, false); cur.len = main.dest_left; cur.par = cur.len / minf(9.5, float(v2.stat.top) / 3.6 * 0.6) + 25.0; cur.pay = int(280 + cur.len * 0.62); cur.t = 0.0; main.ui.toast("Welcome aboard", "To %s please" % cur.to, "place")
				else:
					var st := 3 - int(cur.t > cur.par) - int(v2.bumps > cur.bumps); var tip := int(cur.pay * 0.25) if st == 3 else 0; var pay2: int = int((cur.pay + tip) * (1.0 + Profile.good_pct("ride") / 100.0)); Profile.bump("rides"); Profile.daily("ride"); drop_guest(v2); finish(); win("Passenger delivered", pay2, 130, st)
			elif cur.stage == 1: cur.t += dt
		"job":
			var s: Dictionary = cur.steps[cur.i]; if not main.ui.blocking(): cur.t += dt
			if s.k in ["go", "drive"]:
				var near: bool = Vector2(p.x - s.pos.x, p.z - s.pos.z).length() < s.r
				if near and (absf(main.car.speed) < 0.9 if main.in_car else s.k == "go"): Sfx.ui("check"); if s.k == "go": main.ui.toast("Done", s.txt, "work")
				if near and (absf(main.car.speed) < 0.9 if main.in_car else s.k == "go"): next_step()
			elif s.k == "collect":
				for n in cur.node.get_children():
					if n.get_meta("left") and Vector2(p.x - n.global_position.x, p.z - n.global_position.z).length() < 1.6 and not main.in_car: n.set_meta("left", false); n.queue_free(); cur.got += 1; Sfx.ui("coin"); me_bend()
				var L: Array = cur.node.get_children().filter(func(n): return n.get_meta("left")); if L.is_empty(): next_step()
				elif Engine.get_process_frames() % 30 == 0: L.sort_custom(func(a, b): return a.global_position.distance_to(p) < b.global_position.distance_to(p)); main.set_dest(L[0].global_position, s.txt, false)
		"tour":
			var l := landmark(cur.list[cur.i])
			if Vector2(l.x - p.x, l.z - p.z).length() < 60.0 + maxf(l.w, l.d) * 0.5: cur.dwell += dt
			if cur.dwell > 3.0:
				cur.dwell = 0.0; cur.i += 1; Sfx.ui("check"); Profile.earn(200, 40, "", true)
				if cur.i >= cur.list.size(): var pz: int = cur.pay if not Profile.d.best.has(cur.id) else int(cur.pay * 0.5); Profile.d.best[cur.id] = 1; Profile.bump("tours"); finish(); win("Tour complete", pz, 180, 3)
				else: aim_tour()
## the passenger walks to the kerb side door, opens it, sits down and closes it
func board_guest(v: Vehicle) -> void:
	var w: Person = cur.who; cur.moving = true; main.hold = true; w.emote_t = 0.0; await Boarding.walk(w, w, Boarding.path(v, w.global_position, true))
	if is_instance_valid(w) and is_instance_valid(v): w.reparent(v.body, true); w.rotation.x = 0.0; w.rotation.z = 0.0; await Boarding.enter(w, v, true)
	main.hold = false; cur.erase("moving")
func drop_guest(v: Vehicle) -> void:
	var w: Person = cur.who; cur.who = null; if not is_instance_valid(w): return
	main.hold = true; await Boarding.leave(w, v, true); main.hold = false
	if not is_instance_valid(w): return
	w.reparent(self, true); w.rotation = Vector3(0, w.global_rotation.y, 0); w.global_position.y = City.height(w.global_position.x, w.global_position.z); w.play_emote("wave", 3.0); await get_tree().create_timer(6.0).timeout; if is_instance_valid(w): w.queue_free()
func me_bend() -> void: main.me.duck = 1.0; main.me.create_tween().tween_property(main.me, "duck", 0.0, 0.7)
func done_race() -> void:
	var secs: float = cur.t; var id: String = cur.id; var k := clampf((cur.par - secs) / cur.par, 0.0, 0.6); var st := 3 if k > 0.22 else (2 if k > 0.1 else 1); var pay := int(cur.pay * (1.0 + k)); var shared: bool = cur.shared
	if shared: Net.finish_event(secs); Profile.bump("events"); st = 3
	else:
		var b := float(Profile.d.best.get(id, 1e9)); if b < 1e8 and secs >= b: pay = int(pay * 0.6)
		Profile.d.best[id] = minf(b, secs); Profile.bump("trials"); Profile.daily("trial")
	finish(); win("Finished in " + clock(secs), pay, 160, st)
func win(t: String, pay: int, xp: int, stars: int, note := "") -> void:
	Profile.memo = t; var got := Profile.earn(pay, xp, "", true); Profile.check(); Sfx.ui("reward"); main.ui.result(t, got, xp, stars)

func photo(cam: Camera3D) -> void:
	var best := {}; var bs := 0.0; var want: String = cur.steps[cur.i].id if cur.get("kind", "") == "job" and cur.steps[cur.i].k == "photo" else ""; var sz := get_viewport().get_visible_rect().size
	for l in City.meta.landmarks:
		var h := 25.0; if l.id in ["lotus_tower", "altair", "wtc", "boc_tower", "one_galle_face", "cinnamon_life"]: h = 110.0
		var c := Vector3(l.x, minf(h * 0.6, 150.0), l.z); if cam.is_position_behind(c): continue
		var d := cam.global_position.distance_to(c); if d > (1400.0 if h > 50.0 else 260.0) or d < 12.0: continue
		var sp := cam.unproject_position(c); var off := ((sp - sz / 2) / sz).length(); if off > 0.42: continue
		var fill := rad_to_deg(2.0 * atan(maxf(h, float(l.w) * 0.6) / d / 2.0)) / cam.fov; if fill < 0.12: continue
		var s := (1.0 - off * 1.5) * clampf(fill * 1.7, 0.2, 1.0) * (3.0 if l.id == want else 1.0); if s > bs: bs = s; best = l
	if best.is_empty(): main.ui.toast("Lovely picture", "Frame a landmark to earn a reward", "info"); return
	if best.id == want:
		cur.score.append(clampf(bs / 3.0 + 0.45, 0.3, 1.0)); main.ui.toast("Perfect for the job", best.name, "work")
		if main.photo: main.do("photo")
		next_step(); return
	var hour: float = main.sky.hour; var golden := hour > 16.8 and hour < 18.6 or hour > 5.7 and hour < 7.2; var key := "%s_%s" % [best.id, "golden" if golden else ("night" if main.sky.night > 0.6 else "day")]; var again: bool = Profile.d.photos_done.has(key)
	var pay2 := int((250 + 450 * bs) * (1.4 if golden else 1.0) * (0.15 if again else 1.0) * (1.0 + Profile.good_pct("photo") / 100.0)); Profile.d.photos_done[key] = maxf(bs, float(Profile.d.photos_done.get(key, 0.0)))
	if not again: Profile.bump("photos"); Profile.daily("photo")
	win(best.name + (" in golden light" if golden else ""), pay2, 15 if again else 90, 1 + int(bs > 0.45) + int(bs > 0.7))
