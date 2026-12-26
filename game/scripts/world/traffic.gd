class_name Traffic
extends Node3D
## Ambient city life: vehicles that follow lanes and give way, and people strolling
## on the pavements who step aside when a vehicle comes close.

var main: Node
var cars: Array[Dictionary] = []
var folk: Array[Dictionary] = []
var rng := RandomNumberGenerator.new()
const MIX := ["mynah", "punchi_tuk", "punchi_tuk", "kaputa", "horton", "vidhu", "cityline", "nil_tuk", "kingfisher", "yala", "samanala", "nelum_e", "punchi_tuk", "royale", "cityline", "mynah"]
const TOPS := [["tshirt", 0], ["polo", 0], ["shirt", 0], ["shirt", 2], ["tshirt", 1], ["shirt", 3], ["tshirt", 3]]
const BOTS := [["jeans", 4], ["trousers", 0], ["shorts", 0], ["sarong", 0], ["sarong", 3], ["trousers", 0]]
var spawn_t := 0.0

func random_look() -> Dictionary:
	var f := rng.randf() < 0.5; var a = TOPS[rng.randi() % TOPS.size()]; var b = BOTS[rng.randi() % BOTS.size()]; var sw := Catalog.SWATCH
	var l := {"sex": "female" if f else "male", "skin": rng.randi_range(2, 4), "hair": 0 if rng.randf() < 0.75 else rng.randi() % 4, "hairstyle": "long" if f and rng.randf() < 0.8 else "short", "top": a[0], "top_p": a[1], "top_c": sw[rng.randi() % sw.size()], "top_c2": sw[rng.randi() % sw.size()], "bot": b[0], "bot_p": b[1], "bot_c": ["24344f", "101114", "5c4433", "c9a27a", "8c9299", "14213d", "8a1f4f"][rng.randi() % 7], "bot_c2": "f2b71c", "shoe": "sneaker" if rng.randf() < 0.6 else "formal", "shoe_c": ["f2f2ef", "101114", "5c4433"][rng.randi() % 3], "bag": "backpack" if rng.randf() < 0.18 else "", "glass": "clear" if rng.randf() < 0.15 else "", "hat": "sun" if rng.randf() < 0.08 else ""}
	if rng.randf() < 0.42:   # a good part of the city wears VAGRONA
		var ks := VAG; var it: Dictionary = Catalog.CLOTHES[ks[rng.randi() % ks.size()]]; l.top = it.base; l.top_p = int(it.get("pattern", 0)); l.top_c = it.c; l.top_w = it.wear
	return l
const VAG := ["v_jersey", "v_jersey_cocoa", "v_college", "v_blush", "v_script", "v_bloom", "v_polo", "v_pinstripe", "v_dark", "v_train"]

## vehicles left at the kerb on the wider roads
var parked: Array[Vehicle] = []
var park_t := 0.0
func park(dt: float) -> void:
	park_t -= dt; if park_t > 0.0: return
	park_t = 0.8; var c: Vector3 = main.focus_pos()
	for i in range(parked.size() - 1, -1, -1): if parked[i].global_position.distance_to(c) > 230.0: parked[i].queue_free(); parked.remove_at(i)
	if parked.size() >= [2, 5, 8, 12][Config.q()]: return
	var q := pick_edge(30.0 if main.sky.speed == 0.0 else 75.0, 190.0, 12.0); if q.is_empty(): return
	var e: Dictionary = Roads.E[q[0]]; if e.len < 60.0: return
	var f := rng.randf() < 0.5; var r := Roads.at(q[0], clampf(q[1], 22.0, e.len - 22.0), f); var d: Vector2 = r[1]; var id: String = ["mynah", "kaputa", "punchi_tuk", "vidhu", "horton", "punchi_tuk", "nelum_e", "yala"][rng.randi() % 8]
	var p: Vector2 = r[0] + Vector2(d.y, -d.x) * (e.w * 0.5 - 1.12); if City.surface(p.x, p.y) != 1: return
	var at := Vector3(p.x, 0, p.y); for v in parked: if v.global_position.distance_to(at) < 7.5: return
	for m in main.acts.marks: if m.pos.distance_to(at) < 14.0: return
	var pk := Catalog.PAINTS.keys(); var v := Vehicle.new().setup(id, {"paint": pk[rng.randi() % pk.size()], "rim": "9ea3aa", "finish": rng.randi() % 2}); v.remote = true; add_child(v); v.global_position = at; v.rotation.y = atan2(-d.x, -d.y); parked.append(v)
func count(b: Array) -> int: return int(b[Config.q()] * float(Config.data.traffic))
func _process(dt: float) -> void:
	if not main or not main.playing: return
	spawn_t -= dt
	if spawn_t <= 0.0:
		spawn_t = 0.35
		if cars.size() < count([5, 9, 14, 20]): spawn_car()
		if folk.size() < count([4, 8, 13, 18]): spawn_person()
	park(dt); var c: Vector3 = main.focus_pos()
	for i in range(cars.size() - 1, -1, -1):
		var a: Dictionary = cars[i]
		if a.v.global_position.distance_to(c) > 300.0 or a.stuck > 18.0 and a.v.global_position.distance_to(c) > 50.0: a.v.queue_free(); cars.remove_at(i)
		else: drive(a, dt)
	for i in range(folk.size() - 1, -1, -1):
		var a: Dictionary = folk[i]
		if a.p.global_position.distance_to(c) > 130.0: a.p.queue_free(); folk.remove_at(i)
		else: stroll(a, dt)

func pick_edge(lo: float, hi: float, w: float) -> Array:
	var c: Vector3 = main.focus_pos()
	for _i in 12:
		var a := rng.randf() * TAU; var r := rng.randf_range(lo, hi); var n := Roads.nearest(Vector2(c.x + cos(a) * r, c.z + sin(a) * r), w)
		if n.is_empty() or n.d > 40.0: continue
		var d: float = n.p.distance_to(Vector2(c.x, c.z))
		if d > lo * 0.8 and d < hi * 1.15 and Roads.E[n.k].len > 14.0: return [n.k, n.s]
	return []
func spawn_car(near := false) -> void:
	var q := pick_edge(40.0 if near else 110.0, 220.0, 7.5)
	if q.is_empty(): return
	var fwd := rng.randf() < 0.5; var id: String = MIX[rng.randi() % MIX.size()]; var e: Dictionary = Roads.E[q[0]]
	if id == "cityline" and e.w < 10.0: id = "mynah"
	var s: float = q[1] if fwd else e.len - q[1]; var ps := pose(q[0], s, fwd, 0.0)
	for a in cars: if a.v.global_position.distance_to(ps[0]) < 16.0: return
	if main.car and main.car.global_position.distance_to(ps[0]) < 20.0: return
	var pk := Catalog.PAINTS.keys(); var v := Vehicle.new().setup(id, {"paint": pk[rng.randi() % pk.size()] if id != "cityline" else ["c8102e", "2f6fd0", "f4f4f0"][rng.randi() % 3], "rim": "9ea3aa", "finish": rng.randi() % 2}); v.remote = true; add_child(v); v.global_position = ps[0]; v.rotation.y = ps[1]
	var p := Person.new(); p.look.merge(random_look(), true); p.look.bag = ""; if v.info.kind == "bike": p.look.hat = "helmet"; if p.look.bot == "sarong": p.look.bot = "jeans"; p.look.bot_p = 4
	v.body.add_child(p); p.position = v.seat_pos(); p.sit = 1.0; v.board(p)
	cars.append({"v": v, "k": q[0], "s": s, "f": fwd, "goal": rng.randf_range(8.5, 13.0) * (0.75 if id in ["punchi_tuk", "cityline"] else 1.0), "stuck": 0.0, "honk": 0.0, "next": -1, "lane": rng.randf_range(0.8, 1.15)})
func pose(k: int, s: float, f: bool, _o: float) -> Array:
	var r := Roads.at(k, s, f); var d: Vector2 = r[1]; var q: Vector2 = r[0] + Vector2(d.y, -d.x) * (Roads.E[k].w * 0.25); return [Vector3(q.x, 0, q.y), atan2(-d.x, -d.y)]
func drive(a: Dictionary, dt: float) -> void:
	var v: Vehicle = a.v; var e: Dictionary = Roads.E[a.k]; var pos := v.global_position; var fwd := -v.global_basis.z
	a.s += v.speed * dt
	if a.next < 0: choose(a)
	if a.s >= e.len: a.s -= e.len; a.k = a.next; a.f = a.nf; a.next = -1; choose(a); e = Roads.E[a.k]
	var look := 5.0 + absf(v.speed) * 0.55 + float(v.info.size[2]) * 0.35; var t: Vector3
	if a.s + look <= e.len: t = pose(a.k, a.s + look, a.f, 0)[0]
	else: t = pose(a.next, minf(a.s + look - e.len, Roads.E[a.next].len), a.nf, 0)[0]
	var to := t - pos; to.y = 0
	var err := wrapf(atan2(-to.x, -to.z) - v.rotation.y, -PI, PI); v.steer = lerpf(v.steer, clampf(-err * 1.2, -0.6, 0.6), dt * 6.0)
	var goal: float = a.goal * (1.0 - clampf(absf(err) * 1.3, 0.0, 0.72)); goal = minf(goal, 6.0 + maxf(0.0, e.len - a.s) * 0.35)
	# watch the way ahead
	var gap := 99.0; var half: float = v.info.size[2] * 0.5; var chk: Array = cars.map(func(q): return q.v)
	for r in main.vehicles(): chk.append(r)
	for o in chk:
		if o == v or not is_instance_valid(o): continue
		var rel: Vector3 = o.global_position - pos; var f := rel.dot(fwd)
		if f > 0.0 and f < 34.0 and absf(rel.dot(v.global_basis.x)) < 1.9 + f * 0.03 + float(o.info.size[0]) * 0.3:
			if fwd.dot(-o.global_basis.z) > -0.35 or f < 12.0: gap = minf(gap, f - half - float(o.info.size[2]) * 0.5)
	for q in main.walkers(): var rel2: Vector3 = q - pos; var f2 := rel2.dot(fwd); if f2 > 0.0 and f2 < 20.0 and absf(rel2.dot(v.global_basis.x)) < 1.9: gap = minf(gap, f2 - half - 1.0)
	if gap < 60.0: goal = minf(goal, maxf(0.0, (gap - 2.2) * 0.75))
	a.stuck = a.stuck + dt if goal < 0.5 else 0.0
	if a.stuck > 9.0 and gap < 5.0: goal = 1.6   # gently creep around a deadlock
	if a.stuck > 4.0 and a.honk <= 0.0 and rng.randf() < 0.25: a.honk = rng.randf_range(9.0, 20.0); v.horn = true
	elif a.honk > 0.0: a.honk -= dt; if a.honk < 8.6: v.horn = false
	var old := v.speed; v.speed = move_toward(v.speed, goal, dt * (6.5 if goal < v.speed else 2.6)); v.brake = 0.6 if goal < v.speed - 0.35 or v.speed < 0.3 and gap < 8.0 else 0.0; v.throttle = 0.3 if v.speed > old else 0.0; v.lights = main.sky.night > 0.35 or main.sky.rain > 0.4
	if a.next >= 0 and e.len - a.s < 32.0: var nd: Vector2 = Roads.at(a.next, 0.0, a.nf)[1]; var od: Vector2 = Roads.at(a.k, e.len, a.f)[1]; var cr := od.x * nd.y - od.y * nd.x; v.blink_r = cr > 0.5; v.blink_l = cr < -0.5
	elif a.s > 7.0: v.blink_l = false; v.blink_r = false
	v.yaw_v = lerpf(v.yaw_v, clampf(-err * 2.6, -1.6, 1.6), dt * 5.0); v.rotation.y += clampf(err * 2.6, -1.6, 1.6) * dt * clampf(v.speed / 4.0, 0.0, 1.0); v.global_position += -v.global_basis.z * v.speed * dt; v.global_position.y = 0.0
	v.roll = lerpf(v.roll, clampf(err * v.speed * 0.05, -0.4, 0.4) if v.info.kind == "bike" else clampf(-err * v.speed * 0.006, -0.05, 0.05), dt * 4.0)
func choose(a: Dictionary) -> void:
	var e: Dictionary = Roads.E[a.k]; var n: int = e.b if a.f else e.a; var d: Vector2 = Roads.at(a.k, e.len, a.f)[1]; var o := []; var tot := 0.0
	for q in Roads.N[n]:
		if q[0] == a.k: continue
		var e2: Dictionary = Roads.E[q[0]]; var w: float = (1.0 if e2.w > 7.0 else 0.02) * (0.15 + maxf(0.0, 1.0 + d.dot(Roads.at(q[0], 0.0, q[1])[1]))) * e2.w; o.append([q, w]); tot += w
	if o.is_empty(): a.next = a.k; a.nf = not a.f; return
	var r := rng.randf() * tot
	for q in o: r -= q[1]; if r <= 0.0: a.next = q[0][0]; a.nf = q[0][1]; return
	a.next = o[0][0][0]; a.nf = o[0][0][1]

func spawn_person(near := false) -> void:
	var q := pick_edge(12.0 if near else 45.0, 95.0, 7.5)
	if q.is_empty(): return
	var p := Person.new(); p.look.merge(random_look(), true); add_child(p); var sd := 1.0 if rng.randf() < 0.5 else -1.0
	folk.append({"p": p, "k": q[0], "s": q[1], "f": rng.randf() < 0.5, "side": sd, "v": rng.randf_range(1.0, 1.55), "pause": 0.0, "off": rng.randf_range(1.0, 2.3), "dodge": 0.0}); stroll(folk[-1], 0.0); p.phase = rng.randf()
func stroll(a: Dictionary, dt: float) -> void:
	var p: Person = a.p; var e: Dictionary = Roads.E[a.k]; a.pause -= dt
	if a.pause <= 0.0 and rng.randf() < dt * 0.02: a.pause = rng.randf_range(2.0, 7.0); p.play_emote(["wave", "ayubowan", ""][rng.randi() % 3], 2.6)
	var v: float = 0.0 if a.pause > 0.0 else a.v
	for o in main.vehicles():
		var d: Vector3 = p.global_position - o.global_position; var ahead := d.dot(-o.global_basis.z * signf(o.speed + 0.001))
		if absf(o.speed) > 1.5 and ahead > -2.5 and ahead < 5.0 + absf(o.speed) * 0.9 and absf(d.dot(o.global_basis.x)) < 2.6: a.dodge = minf(a.dodge + dt * 7.0, 3.6); v = maxf(v, 2.6)
	a.dodge = move_toward(a.dodge, 0.0, dt * 0.8); a.s += v * dt * (1.0 if a.f else -1.0)
	if a.s < 3.0 or a.s > e.len - 3.0: a.f = not a.f; a.s = clampf(a.s, 3.0, maxf(3.1, e.len - 3.0))
	var r := Roads.at(a.k, a.s, true); var d2: Vector2 = r[1]; var q: Vector2 = r[0] + Vector2(-d2.y, d2.x) * a.side * (e.w * 0.5 + a.off + a.dodge); var t := Vector3(q.x, City.height(q.x, q.y), q.y)
	if dt == 0.0: p.global_position = t
	var mv := t - p.global_position; mv.y = 0; p.global_position = p.global_position.lerp(t, clampf(dt * 6.0, 0.0, 1.0)); p.speed = v if v > 0.0 else 0.0
	if mv.length() > 0.003: p.rotation.y = lerp_angle(p.rotation.y, atan2(-mv.x, -mv.z), dt * 7.0)
func clear() -> void:
	for v in parked: v.queue_free()
	parked.clear()
	for a in cars: a.v.queue_free()
	for a in folk: a.p.queue_free()
	cars.clear(); folk.clear()
