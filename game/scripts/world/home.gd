class_name HomeIn
extends Node3D
## The inside of one of your homes: walls with real windows, furniture, lights,
## walking about, and the designer that places things.

const DIR := "res://assets/models/home/"
var main: Node
var id := ""
var W := 8.0; var D := 7.0; var H := 2.9
var data := {}
var things: Array[Node3D] = []
var walls: Array = []            ## [node, outward normal]
var ceiling: Node3D
var wall_m: StandardMaterial3D
var floor_mi: MeshInstance3D
var glow: Array[OmniLight3D] = []
var lit := true
var opens := {}   ## window and door openings of each outer wall
var tv_on := true
# designer
var design := false
var ghost: Node3D; var ghost_id := ""; var ghost_rot := 0; var ghost_ok := false; var from_i := -1
var orb := Vector3(0.6, -0.95, 11.0)     ## yaw, pitch, distance
var pan := Vector3.ZERO
static var _m := {}

static func model(k: String) -> Node3D:
	if not _m.has(k): _m[k] = load(DIR + k + ".glb")
	var n: Node3D = _m[k].instantiate(); Mats.apply(n); return n
static func piece(k: String) -> Node3D:
	var n := model(k)
	if k == "ceiling_fan": var b := model("fan_blades"); b.position.y = -0.33; b.name = "blades"; b.set_script(load("res://scripts/world/spin.gd")); n.add_child(b)
	if float(Homes.at(k, 7)) > 0.0:
		var l := OmniLight3D.new(); l.name = "lamp"; l.light_color = Color(1.0, 0.82, 0.58); l.omni_range = 6.5; l.light_energy = 0.8 * float(Homes.at(k, 7)); l.light_specular = 0.2; var bx := Homes.box(k); l.position = Vector3(0, (bx[1] - 0.12) if F(k) == "ceil" else bx[4] - 0.15, 0.2 if F(k) == "wall" else 0.0); l.shadow_enabled = Config.q() >= 2 and F(k) == "floor"; n.add_child(l)
	return n
static func F(k: String) -> String: return Homes.F[k][5]

func setup(m: Node, home: String) -> void:
	main = m; id = home; Homes.sync(); data = Homes.room(id); var s: Array = Homes.SHELL[id]; W = s[0]; D = s[1]; H = s[2]; position = site(home); shell(float(s[4])); _below(); for q in data.items: put(q)
## A home sits on top of a real block close to its address, so the windows look out
## over the streets around it. Blocks with taller neighbours or roof boards are passed over.
static var _site := {}
static func site(home: String) -> Vector3:
	if _site.has(home): return _site[home]
	var s: Array = Homes.SHELL[home]; var pr: Dictionary = Catalog.PROPERTIES[home]; var c := City.ll(pr.lat, pr.lon); var all := []; var CH: float = City.meta.chunk
	for i in range(floori((c.x - 420.0) / CH), floori((c.x + 420.0) / CH) + 1):
		for j in range(floori((c.z - 420.0) / CH), floori((c.z + 420.0) / CH) + 1):
			var k := "%d,%d" % [i, j]; if not City.meta.chunks.has(k) or not City.meta.chunks[k].has("bld"): continue
			var a := City.floats(City.meta.chunks[k].bld); for o in range(0, a.size(), 8): all.append([a[o], a[o + 1], a[o + 2], a[o + 3], a[o + 5], int(a[o + 6]), a[o + 7], roof_top(int(a[o + 6]), a[o + 2], a[o + 3], a[o + 5])])
	var best := Vector3(c.x, 60.0, c.z); var bs := 1e9
	for b in all:
		var st: int = b[5]; var h: float = b[4]; if st == 1 and h > 18.0 or st == 2 and h > 8.0 and b[6] <= 0.72: continue
		var at := Vector2(b[0], b[1]); var d := at.distance_to(Vector2(c.x, c.z)); if d > 380.0: continue
		var y: float = b[7] + 0.75; var v := d * 0.05 + absf(y - float(s[3])) * 0.45 + maxf(0.0, float(s[0]) * float(s[1]) - b[2] * b[3]) * 0.03
		for l in City.meta.landmarks: if Vector2(l.x, l.z).distance_to(at) < maxf(l.w, l.d) * 0.6 + 14.0: v += 60.0
		for q in all:
			var r := Vector2(q[0], q[1]).distance_to(at) - maxf(q[2], q[3]) * 0.5 - maxf(s[0], s[1]) * 0.5; if q == b or r > 26.0: continue
			if q[7] > y - 0.4: v += (q[7] - y + 0.4) * 0.5 * clampf(1.0 - r / 26.0, 0.0, 1.0) + (90.0 if r < 1.5 else 4.0)
			if v > bs: break
		if v < bs: bs = v; best = Vector3(b[0], y, b[1]); _drop[home] = y - h + 0.6
	_site[home] = best; return best
static var _drop := {}
## the highest point of a block with everything that stands on its roof, as the city draws it
static func roof_top(st: int, w: float, d: float, h: float) -> float: return h + 0.1 + ([3.9, 3.8, 2.4, minf(w, d) * 0.3 - 0.6][st] if st < 4 else 0.5 + minf(w, d) * 0.24)
func _below() -> void:   ## the storey that carries the home and hides what stands on the roof
	var PODIUM: float = _drop.get(id, 4.4); var m := Mats.textured("plaster", Color(0.86, 0.83, 0.78), 0.2, 0.9); bx(m, Vector3(0, -0.2 - PODIUM * 0.5, 0), Vector3(W + 0.9, PODIUM, D + 0.9), self); bx(Mats.std(Color(0.55, 0.54, 0.52), 0.8), Vector3(0, -0.32, 0), Vector3(W + 1.7, 0.22, D + 1.7), self)
func bx(mat: Material, c: Vector3, sz: Vector3, par: Node3D, solid := false) -> MeshInstance3D:
	var mi := MeshInstance3D.new(); var b := BoxMesh.new(); b.size = sz; mi.mesh = b; mi.material_override = mat; mi.position = c; par.add_child(mi)
	if solid: var sb := StaticBody3D.new(); sb.collision_layer = 1; sb.collision_mask = 0; var cs := CollisionShape3D.new(); var sh := BoxShape3D.new(); sh.size = sz; cs.shape = sh; sb.add_child(cs); mi.add_child(sb)
	return mi
func finish() -> void:
	wall_m.albedo_color = Color(data.wall); var f: String = data.floor
	var fm := StandardMaterial3D.new(); fm.uv1_triplanar = true; fm.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	match f:
		"tile": fm.albedo_texture = Mats.tex("concrete"); fm.albedo_color = Color(1.35, 1.34, 1.32); fm.uv1_scale = Vector3.ONE * 0.8; fm.roughness = 0.12
		"marble": fm.albedo_texture = Mats.tex("plaster"); fm.albedo_color = Color(1.0, 0.99, 0.97); fm.uv1_scale = Vector3.ONE * 0.5; fm.roughness = 0.06
		_:
			var sm := ShaderMaterial.new(); sm.shader = load("res://shaders/planks.gdshader"); sm.set_shader_parameter("tex", Mats.tex("bark")); sm.set_shader_parameter("tone", Color(1.12, 0.84, 0.60) if f == "wood" else Color(0.46, 0.33, 0.25)); floor_mi.material_override = sm; return
	floor_mi.material_override = fm
func shell(split: float) -> void:
	wall_m = Mats.textured("plaster", Color.WHITE, 0.10, 0.82); wall_m.uv1_world_triplanar = true; var white := Mats.std(Color(0.93, 0.92, 0.90), 0.6); var frame := Mats.std(Color(0.13, 0.13, 0.14), 0.4, 0.4); var out := Mats.get_mat("concrete")
	floor_mi = bx(white, Vector3(0, -0.1, 0), Vector3(W + 0.4, 0.2, D + 0.4), self, true); ceiling = Node3D.new(); add_child(ceiling); bx(white, Vector3(0, H + 0.1, 0), Vector3(W + 0.5, 0.2, D + 0.5), ceiling, true); finish()
	for side in 4:   # 0 north and 1 south run along x, 2 east and 3 west along z
		var L := W if side < 2 else D; var n: Vector3 = [Vector3(0, 0, -1), Vector3(0, 0, 1), Vector3(1, 0, 0), Vector3(-1, 0, 0)][side]; var g := Node3D.new(); add_child(g); g.position = n * ((D if side < 2 else W) * 0.5 + 0.1); g.rotation.y = [0.0, PI, -PI / 2, PI / 2][side]; walls.append([g, n])
		var op := []   # openings [centre, width, bottom, top]
		if side == 1: op = [[-L * 0.5 + 0.95, 0.95, 0.0, 2.15]]   # front door
		else:
			var cnt := maxi(1, int(L / 4.2)); if side == 0: cnt = 1
			if side == 2 and L < 6.0: cnt = 0
			for k in cnt: op.append([(k + 0.5) * L / cnt - L * 0.5 if side != 0 else (W * split * 0.5 if split > 0.0 else -L * 0.22), minf(L / cnt - 1.7, 3.4) if side != 0 else minf(L * 0.32, 3.2), 0.05 if H > 3.3 and side != 3 else 0.85, minf(H - 0.35, 2.75)])
		opens[side] = op
		if op.is_empty(): bx(wall_m, Vector3(0, H * 0.5, 0), Vector3(L + 0.4, H, 0.2), g, true); continue
		var x := -L * 0.5 - 0.2
		for o in op:
			var a: float = o[0] - o[1] * 0.5; var b: float = o[0] + o[1] * 0.5; bx(wall_m, Vector3((x + a) * 0.5, H * 0.5, 0), Vector3(a - x, H, 0.2), g, true); x = b
			bx(wall_m, Vector3(o[0], (H + o[3]) * 0.5, 0), Vector3(o[1], H - o[3], 0.2), g, true)
			if o[2] > 0.3: bx(wall_m, Vector3(o[0], o[2] * 0.5, 0), Vector3(o[1], o[2], 0.2), g, true); bx(white, Vector3(o[0], o[2] + 0.015, 0.06), Vector3(o[1] + 0.1, 0.03, 0.26), g)
			if side == 1: bx(Mats.get_mat("wood_dark"), Vector3(o[0], 1.07, -0.02), Vector3(0.93, 2.14, 0.06), g, true); bx(Mats.get_mat("brass"), Vector3(o[0] - 0.36, 1.02, 0.05), Vector3(0.12, 0.02, 0.03), g); for e in [-0.5, 0.5]: bx(white, Vector3(o[0] + e * 1.0, 1.07, 0.02), Vector3(0.07, 2.18, 0.24), g)
			else:
				var hh: float = o[3] - o[2]; var gl := bx(Mats.get_mat("glass_clear"), Vector3(o[0], (o[2] + o[3]) * 0.5, -0.04), Vector3(o[1], hh, 0.012), g, true); gl.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; var pn := maxi(2, int(o[1] / 1.1))
				for k in pn + 1: bx(frame, Vector3(o[0] - o[1] * 0.5 + o[1] * k / pn, (o[2] + o[3]) * 0.5, -0.04), Vector3(0.05, hh, 0.06), g)
				for y in [o[2] + 0.025, o[3] - 0.025]: bx(frame, Vector3(o[0], y, -0.04), Vector3(o[1], 0.05, 0.06), g)
				_curtain(g, o); bx(frame, Vector3(o[0], o[3] + 0.09, 0.17), Vector3(o[1] + 0.7, 0.025, 0.025), g)
		bx(wall_m, Vector3((x + L * 0.5 + 0.2) * 0.5, H * 0.5, 0), Vector3(L * 0.5 + 0.2 - x, H, 0.2), g, true)
		if side != 1: bx(white, Vector3(0, 0.05, 0.11), Vector3(L, 0.10, 0.02), g).visible = op.is_empty() or op[0][2] > 0.3
		bx(out, Vector3(0, H * 0.5, -0.105), Vector3(L + 0.4, H, 0.004), g).visible = false
	if split > 0.0:   # one inner wall with a wide opening between living and sleeping
		var g := Node3D.new(); add_child(g); g.position.x = W * (split - 0.5); var a := D * 0.5; bx(wall_m, Vector3(0, H * 0.5, -a + a * 0.55), Vector3(0.14, H, a * 1.10), g, true); bx(wall_m, Vector3(0, H * 0.5, a - a * 0.16), Vector3(0.14, H, a * 0.32), g, true); bx(wall_m, Vector3(0, (H + 2.3) * 0.5, a * 0.39), Vector3(0.14, H - 2.3, a * 0.60), g, true)
		walls.append([g, Vector3.ZERO])
	for i in maxi(1, int(W / 3.6)):
		for j in maxi(1, int(D / 3.6)):
			var p := Vector3((i + 0.5) * W / maxi(1, int(W / 3.6)) - W * 0.5, H, (j + 0.5) * D / maxi(1, int(D / 3.6)) - D * 0.5); bx(Mats.get_mat("light"), p - Vector3(0, 0.006, 0), Vector3(0.16, 0.012, 0.16), ceiling); var l := OmniLight3D.new(); l.position = p - Vector3(0, 0.35, 0); l.omni_range = 5.5; l.light_energy = 0.55; l.light_specular = 0.1; l.light_color = Color(1.0, 0.90, 0.76); add_child(l); glow.append(l)
func _curtain(g: Node3D, o: Array) -> void:
	var v := PackedVector3Array(); var n := PackedVector3Array(); var top: float = o[3] + 0.08; var m := Mats.std(Color(0.86, 0.82, 0.74), 0.95); m.cull_mode = BaseMaterial3D.CULL_DISABLED; m.backlight_enabled = true; m.backlight = Color(0.35, 0.32, 0.26)
	for sd in [-1.0, 1.0]:
		var x0: float = o[0] + sd * (o[1] * 0.5 + 0.28)
		for i in 26:
			var a := Vector3(x0 - sd * 0.55 * i / 26.0, 0, 0.17 + 0.035 * sin(i * 1.35)); var b := Vector3(x0 - sd * 0.55 * (i + 1) / 26.0, 0, 0.17 + 0.035 * sin((i + 1) * 1.35)); var nn := (b - a).cross(Vector3.UP).normalized(); nn *= signf(nn.z + 0.0001)
			for q in [Vector3(a.x, 0.02, a.z), Vector3(a.x, top, a.z), Vector3(b.x, top, b.z), Vector3(a.x, 0.02, a.z), Vector3(b.x, top, b.z), Vector3(b.x, 0.02, b.z)]: v.append(q); n.append(nn)
	var ar := []; ar.resize(Mesh.ARRAY_MAX); ar[Mesh.ARRAY_VERTEX] = v; ar[Mesh.ARRAY_NORMAL] = n; var am := ArrayMesh.new(); am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, ar); var mi := MeshInstance3D.new(); mi.mesh = am; mi.material_override = m; g.add_child(mi)

# ---------- things ----------
func put(q: Array) -> void:   ## [id, x, y, z, quarter turns]
	if not Homes.F.has(q[0]): return
	var n := piece(q[0]); add_child(n); n.position = Vector3(q[1], q[2], q[3]); n.rotation.y = int(q[4]) * PI / 2; n.set_meta("id", q[0]); things.append(n)
	if F(q[0]) == "floor": var b := Homes.box(q[0]); var sb := StaticBody3D.new(); sb.collision_layer = 1; sb.collision_mask = 0; var cs := CollisionShape3D.new(); var sh := BoxShape3D.new(); sh.size = Vector3(maxf(0.1, b[3] - b[0]), maxf(0.2, minf(b[4], 1.2)), maxf(0.1, b[5] - b[2])); cs.shape = sh; cs.position = Vector3((b[0] + b[3]) * 0.5, sh.size.y * 0.5, (b[2] + b[5]) * 0.5); sb.add_child(cs); n.add_child(sb)
	if q[0] in ["tv", "tv_wall"]: _tv(n)
func _tv(n: Node3D) -> void:
	for m in n.find_children("*", "MeshInstance3D", true, false):
		for i in m.mesh.get_surface_count():
			if m.mesh.surface_get_material(i).resource_name == "tv_on": m.set_surface_override_material(i, Mats.get_mat("tv_on") if tv_on else Mats.get_mat("glass_dark"))
static func rect(k: String, p: Vector3, r: int) -> Rect2:   ## footprint on the floor
	var b := Homes.box(k); var q := Rect2(b[0], b[2], b[3] - b[0], b[5] - b[2]); if r % 4 == 1: q = Rect2(b[2], -b[3], q.size.y, q.size.x)
	elif r % 4 == 2: q = Rect2(-b[3], -b[5], q.size.x, q.size.y)
	elif r % 4 == 3: q = Rect2(-b[5], b[0], q.size.y, q.size.x)
	q.position += Vector2(p.x, p.z); return q
func split_x() -> float: var s: float = Homes.SHELL[id][4]; return W * (s - 0.5) if s > 0.0 else INF
## moves a wished place to a legal one. returns [position, turn, fits]
func fit(k: String, p: Vector3, r: int, skip := -1) -> Array:
	var lay := F(k); var ok := true
	if lay == "wall":
		var best := 1e9; var o := p; var rr := r
		for w in 3 if split_x() == INF else 4:
			var L: Array = [[Vector3(p.x, 0, -D * 0.5), 0, absf(p.z + D * 0.5)], [Vector3(W * 0.5, 0, p.z), 3, absf(p.x - W * 0.5)], [Vector3(-W * 0.5, 0, p.z), 1, absf(p.x + W * 0.5)], [Vector3(split_x() + (0.07 if p.x > split_x() else -0.07), 0, p.z), 1 if p.x > split_x() else 3, absf(p.x - split_x()) if split_x() != INF and p.z < D * 0.02 else 1e8]][w]
			if L[2] < best: best = L[2]; o = L[0]; rr = L[1]
		p = o; p.y = minf(float(Homes.at(k, 9, 1.2)), H - float(Homes.box(k)[4]) - 0.05); r = rr
	elif lay == "ceil": p.y = H
	elif lay == "flat": p.y = 0.002
	else: p.y = 0.0
	var q := rect(k, p, r); var lim := Rect2(-W * 0.5, -D * 0.5, W, D)
	if lay == "wall":
		var hw := (q.size.x if r % 2 == 0 else q.size.y) * 0.5
		if r % 2 == 0: p.x = clampf(p.x, -W * 0.5 + hw, W * 0.5 - hw)
		else: p.z = clampf(p.z, -D * 0.5 + hw, D * 0.5 - hw)
	else: p.x += maxf(0.0, lim.position.x - q.position.x) - maxf(0.0, q.end.x - lim.end.x); p.z += maxf(0.0, lim.position.y - q.position.y) - maxf(0.0, q.end.y - lim.end.y)
	q = rect(k, p, r).grow(-0.07 if lay == "floor" else -0.02 if lay == "top" else -0.002)
	if lay == "top":
		ok = false
		for i in data.items.size():
			var e: Array = data.items[i]; var t := float(Homes.at(e[0], 8)); if i != skip and t > 0.0 and rect(e[0], Vector3(e[1], 0, e[3]), int(e[4])).grow(0.03).encloses(q): p.y = t; ok = true
	if lay == "wall" and not (split_x() != INF and absf(p.x - split_x()) < 0.1):   # not across a window
		var sd: int = {0: 0, 3: 2, 1: 3}.get(r, 0); var u := p.x if sd == 0 else p.z if sd == 2 else -p.z; var bk := Homes.box(k); var hw2: float = (bk[3] - bk[0]) * 0.5
		for o in opens.get(sd, []): if absf(u - float(o[0])) < hw2 + float(o[1]) * 0.5 + 0.12 and p.y + bk[1] < float(o[3]) + 0.12: ok = false
	if lay in ["floor", "top", "wall"]:
		for i in data.items.size():
			var e: Array = data.items[i]; if i == skip: continue
			var same := F(e[0]) == lay; if not same: continue
			var hit := rect(e[0], Vector3(e[1], 0, e[3]), int(e[4])).grow(0.0 if lay != "wall" else 0.06).intersects(q)
			if lay == "wall" and hit: var a := Homes.box(e[0]); var b := Homes.box(k); hit = float(e[2]) + a[1] < p.y + b[4] and p.y + b[1] < float(e[2]) + a[4]
			if hit: ok = false
		if lay == "floor":
			if q.intersects(Rect2(-W * 0.5, D * 0.5 - 1.0, 1.5, 1.0)): ok = false   # keep the front door free
			var sx := split_x(); if sx != INF and (q.intersects(Rect2(sx - 0.07, -D * 0.5, 0.14, D * 0.55)) or q.intersects(Rect2(sx - 0.07, D * 0.34, 0.14, D * 0.16))): ok = false
	return [p, r, ok]
## the legal place closest to the wished one, looking outward in rings
func fit_near(k: String, p: Vector3, r: int, skip := -1, reach := 1.2) -> Array:
	var f := fit(k, p, r, skip); if f[2]: return f
	var d := 0.1
	while d <= reach:
		for a in 16: var g := fit(k, p + Vector3(cos(a * TAU / 16.0), 0, sin(a * TAU / 16.0)) * d, r, skip); if g[2] and Vector2(g[0].x - p.x, g[0].z - p.z).length() < d + 0.6: return g
		d += 0.1 if d < 1.2 else 0.3
	return f
func save() -> void: Profile.save(); Profile.check()

# ---------- designer ----------
func start_design() -> void: design = true; pan = Vector3.ZERO; orb = Vector3(0.55, -0.92, maxf(W, D) * 1.25 + 2.0); ceiling.visible = false
func end_design() -> void: drop_ghost(true); design = false; ceiling.visible = true; for w in walls: w[0].visible = true
func hold_item(k: String, i := -1) -> void:
	drop_ghost(true); ghost_id = k; from_i = i; ghost = piece(k); add_child(ghost); ghost_rot = 0
	if i >= 0: ghost_rot = int(data.items[i][4]); things[i].visible = false
	move_ghost(main.get_viewport().get_visible_rect().size * Vector2(0.62, 0.55))
func drop_ghost(back := false) -> void:
	if ghost: ghost.queue_free(); ghost = null
	if from_i >= 0 and from_i < things.size(): things[from_i].visible = true
	ghost_id = ""; from_i = -1
func ray_floor(at: Vector2, y := 0.0) -> Vector3:
	var c: Camera3D = main.cam; var o := c.project_ray_origin(at) - global_position; var d := c.project_ray_normal(at); if absf(d.y) < 0.01: return Vector3.ZERO
	return o + d * ((y - o.y) / d.y)
func move_ghost(at: Vector2) -> void:
	if not ghost: return
	var p := ray_floor(at, 1.2 if F(ghost_id) == "wall" else 0.4 if F(ghost_id) == "top" else 0.0); p.x = snappedf(p.x, 0.05); p.z = snappedf(p.z, 0.05); settle(fit_near(ghost_id, p, ghost_rot, from_i))
func settle(f: Array) -> void:
	ghost.position = f[0]; ghost_ok = f[2]; ghost.rotation.y = f[1] * PI / 2; if F(ghost_id) == "wall": ghost_rot = f[1]
	for m in ghost.find_children("*", "MeshInstance3D", true, false): m.transparency = 0.0 if ghost_ok else 0.55
func turn() -> void: if ghost and F(ghost_id) != "wall": ghost_rot = (ghost_rot + 1) % 4; settle(fit_near(ghost_id, ghost.position, ghost_rot, from_i))
## one small step with the keys, along the axis of the room that is closest to the view
func nudge(v: Vector2, step := 0.1) -> void:
	if not ghost: return
	var d := Vector3(v.x, 0, v.y).rotated(Vector3.UP, roundf(orb.x / (PI / 2)) * PI / 2); settle(fit(ghost_id, ghost.position + d * step, ghost_rot, from_i))
func place() -> bool:
	if not ghost: return false
	if not ghost_ok: settle(fit_near(ghost_id, ghost.position, ghost_rot, from_i, 9.0)); if not ghost_ok: return false
	var p := ghost.position; var q := [ghost_id, snappedf(p.x, 0.01), snappedf(p.y, 0.001), snappedf(p.z, 0.01), ghost_rot]; var k := ghost_id
	if from_i >= 0: var i := from_i; from_i = -1; things[i].queue_free(); things.remove_at(i); data.items.remove_at(i)
	else: Homes.add_stock(k, -1)
	ghost.queue_free(); ghost = null; ghost_id = ""; data.items.append(q); put(q); Profile.d.stats["placed"] = maxf(float(Profile.d.stats.get("placed", 0.0)), float(data.items.size())); Profile.d.stats["stars"] = maxf(float(Profile.d.stats.get("stars", 0.0)), float(Homes.stars(id))); save(); return true
func store_ghost() -> void:   ## back into the store room
	if not ghost: return
	if from_i >= 0: var i := from_i; from_i = -1; things[i].queue_free(); things.remove_at(i); data.items.remove_at(i); Homes.add_stock(ghost_id, 1)
	drop_ghost(); save()
func pick(at: Vector2) -> int:
	var c: Camera3D = main.cam; var o := to_local(c.project_ray_origin(at)); var d := c.project_ray_normal(at); var bi := -1; var bd := 1e9
	for i in things.size():
		var b := Homes.box(data.items[i][0]); var inv := things[i].transform.affine_inverse(); var h = AABB(Vector3(b[0], b[1], b[2]), Vector3(b[3] - b[0], maxf(0.03, b[4] - b[1]), b[5] - b[2])).grow(0.02).intersects_ray(inv * o, inv.basis * d); if h == null: continue
		var l: float = (h as Vector3).distance_to(inv * o); if F(data.items[i][0]) == "flat": l += 3.0
		if l < bd: bd = l; bi = i
	return bi

# ---------- living in it ----------
func door() -> Vector3: return global_position + Vector3(-W * 0.5 + 0.95, 0, D * 0.5 - 0.75)
func near(ks: Array, r := 1.7) -> int:
	var p: Vector3 = main.body.global_position - global_position
	for i in data.items.size(): var e: Array = data.items[i]; if e[0] in ks and rect(e[0], Vector3(e[1], 0, e[3]), int(e[4])).grow(r - 0.9 if r > 1.0 else 0.5).has_point(Vector2(p.x, p.z)): return i
	return -1
func prompt() -> Array:
	if main.body.global_position.distance_to(door()) < 1.25: return ["home", "Go outside", "out"]
	if near(["bed_double", "bed_single"]) >= 0: return ["home", "Rest", "rest"]
	if near(["tv", "tv_wall"], 2.6) >= 0: return ["home", "Turn the screen off" if tv_on else "Turn the screen on", "tv"]
	if near(["juice_bar", "fridge"]) >= 0: return ["home", "Have a cold juice", "juice"]
	if near(["desk", "laptop"]) >= 0: return ["home", "Find work online", "work"]
	return ["home", "Design this home", "design"]
func use(k: String) -> void:
	match k:
		"out": main.leave_home()
		"rest": main.ui.open("home_" + id)
		"tv": tv_on = not tv_on; Sfx.ui("click"); for i in things.size(): if data.items[i][0] in ["tv", "tv_wall"]: _tv(things[i])
		"juice": main.boost_t = 90.0; Sfx.ui("reward"); main.ui.toast("Fresh and cold", "You walk and run faster for a while", "juice")
		"work": main.ui.open("menu_careers")
		"design": main.ui.open("design")
func _process(dt: float) -> void:
	var nt: float = main.sky.night if main else 0.0; for l in glow: l.light_energy = (0.42 + 0.40 * nt) if lit else 0.0
	for t in things: var l := t.get_node_or_null("lamp") as OmniLight3D; if l: l.visible = lit
	if ghost: var l2 := ghost.get_node_or_null("lamp") as OmniLight3D; if l2: l2.visible = lit
	if not design: return
	var c: Camera3D = main.cam; var b := Basis.from_euler(Vector3(orb.y, orb.x, 0)); c.global_position = global_position + pan + Vector3(0, 0.6, 0) + b.z * orb.z; c.global_basis = b; c.fov = 45.0
	for w in walls: if w[1] != Vector3.ZERO: w[0].visible = (c.global_position - w[0].global_position).dot(w[1]) < 0.4
