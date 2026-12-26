class_name City
extends Node3D
## Streams true scale Colombo around the camera. Detailed blocks are built on
## worker threads, distant blocks use light instanced boxes.

const W := "res://assets/world/"
static var meta := {}
static var bin: PackedByteArray
static var surf: PackedByteArray
static var sx := 0.0; static var sz := 0.0; static var sw := 0; static var sh := 0
const HEIGHT := [-1.3, 0.0, 0.13, 0.10, 0.10, 0.05, 0.10]
var near := {}
var pending := {}
var focus := Vector3.ZERO
var hint := Vector3.INF   ## a second place to prepare, used by the start screen film
var gm := {}
var far_mat: ShaderMaterial
var lamps: PackedVector3Array = []
var lamp_nodes: Array[OmniLight3D] = []
var tree_mesh := {}
var lamp_mesh: Mesh
var bench_mesh: Mesh
var bush_mesh: Mesh
var poles := {}   ## chunk: list of [position, next position or null, along]
var train: Node3D
var rail := PackedVector2Array(); var rail_len := 0.0; var train_s := 200.0; var train_v := 14.0
var shop_nodes := {}
var grass: Grass
var sea: MeshInstance3D; var sea_far: MeshInstance3D
var _t := 0.0

static func load_data() -> void:
	if not meta.is_empty(): return
	meta = JSON.parse_string(FileAccess.get_file_as_string(W + "city.json")); bin = FileAccess.get_file_as_bytes(W + "city.bin")
	var s: Dictionary = meta.surface; sx = s.x; sz = s.z; sw = int(s.w); sh = int(s.h); surf = FileAccess.get_file_as_bytes(W + "surface.bin").decompress(sw * sh, FileAccess.COMPRESSION_DEFLATE)

static func floats(a: Array) -> PackedFloat32Array: return bin.slice(int(a[0]), int(a[0]) + int(a[1]) * 4).to_float32_array()
static func surface(x: float, z: float) -> int:
	var i := int((x - sx) * 0.5); var j := int((z - sz) * 0.5)
	return 0 if i < 0 or j < 0 or i >= sw or j >= sh else surf[j * sw + i]
static func height(x: float, z: float) -> float:
	var fx := (x - sx) * 0.5 - 0.5; var fz := (z - sz) * 0.5 - 0.5; var i := floorf(fx); var j := floorf(fz); fx -= i; fz -= j; var o := 0.0
	for k in 4:
		var q := surface(sx + (i + (k & 1) + 0.5) * 2.0, sz + (j + (k >> 1) + 0.5) * 2.0); o += (HEIGHT[q] if q else 0.05) * (fx if k & 1 else 1.0 - fx) * (fz if k >> 1 else 1.0 - fz)
	return o
static func ll(lat: float, lon: float) -> Vector3: return Vector3((lon - float(meta.lon0)) * float(meta.kx), 0.0, -(lat - float(meta.lat0)) * float(meta.kz))
static func area_name(p: Vector3) -> String:
	var la := float(meta.lat0) - p.z / float(meta.kz); var lo := float(meta.lon0) + p.x / float(meta.kx)
	if lo < 79.8412 and la > 6.9285: return "Port City"
	if la > 6.9345 and lo > 79.849: return "Pettah" if lo < 79.859 else ("Maradana" if la < 6.9365 else "Kotahena")
	if la > 6.9295 and lo < 79.849: return "Colombo Fort"
	if la > 6.9195 and lo < 79.8478: return "Galle Face"
	if la > 6.924 and lo > 79.859: return "Maradana"
	if la > 6.9175 and lo < 79.8625: return "Slave Island"
	if la > 6.9028 and lo < 79.8555: return "Kollupitiya"
	if lo < 79.8585: return "Bambalapitiya"
	if la < 6.8985: return "Havelock Town"
	if lo > 79.8755: return "Borella"
	return "Cinnamon Gardens"

func _ready() -> void:
	load_data()
	gm = {"asphalt": Mats.ground("asphalt", "asphalt_n", 0.36, 0.88, Color(1.42, 1.38, 1.32), 1.0, 0.30, 1.0), "walk": Mats.ground("paving", "paving_n", 0.33, 0.85, Color(0.92, 0.89, 0.85), 0.5, 0.2, 0.0, 1.0), "green": Mats.ground("grass", "grass_n", 0.30, 0.95, Color(0.90, 0.88, 0.74), 0.0, 0.5), "ground": Mats.ground("grass", "grass_n", 0.24, 0.95, Color(0.88, 0.84, 0.66), 0.2, 0.7), "beach": Mats.ground("sand", "sand_n", 0.2, 0.95, Color.WHITE, 0.0, 0.3), "rail": Mats.ground("ground", "asphalt_n", 0.5, 0.95, Color(0.55, 0.5, 0.48), 0.0, 0.3)}
	gm.ground.set_shader_parameter("tex2", Mats.tex("ground")); gm.ground.set_shader_parameter("mix2", 0.72); gm.green.set_shader_parameter("tex2", Mats.tex("ground")); gm.green.set_shader_parameter("mix2", 0.16)
	Roads.init(); _poles(); bush_mesh = _bush()
	far_mat = Mats.facade(-1); far_mat.set_shader_parameter("fixed_style", -1)
	for k in ["rain", "palm", "flower"]: tree_mesh[k] = [_prop("tree_" + k), _prop("tree_" + k + "_far")]
	lamp_mesh = _prop("lamp"); bench_mesh = _prop("bench")
	_mat("window"); Mats.ads(false); Mats.ads(true); _water(); _landmarks(); _floor(); grass = Grass.new(); add_child(grass)
	for k in meta.chunks:
		var c: Dictionary = meta.chunks[k]
		if c.has("lamp"):
			var a := floats(c.lamp)
			for i in range(0, a.size(), 3): lamps.append(Vector3(a[i] + cos(a[i + 2]) * 2.1, 7.7, a[i + 1] + sin(a[i + 2]) * 2.1))
	for i in ([4, 8, 14, 22][Config.q()]):
		var l := OmniLight3D.new(); l.light_color = Color(1.0, 0.74, 0.44); l.omni_range = 24.0; l.omni_attenuation = 1.1; l.light_energy = 0.0; l.light_specular = 0.12; add_child(l); lamp_nodes.append(l)
	for q in meta.rail: rail.append(Vector2(q[0], q[1]))
	for i in rail.size() - 1: rail_len += rail[i].distance_to(rail[i + 1])
	train = Node3D.new(); add_child(train)
	for i in 5:
		var c2: Node3D = load("res://assets/models/props/train.glb").instantiate(); Mats.apply(c2, {"train_body": Mats.std(Color(0.10, 0.22, 0.55), 0.35), "train_band": Mats.std(Color(0.92, 0.90, 0.82), 0.35), "lamp_light": Mats.glow(Color(1, 0.95, 0.8), 2.0)}); train.add_child(c2)

## concrete posts and sagging wires along the smaller streets
func _poles() -> void:
	var CH: float = meta.chunk
	for ek in Roads.E.size():
		var e: Dictionary = Roads.E[ek]
		if e.w > 11.5 or e.w < 6.0 or e.len < 45.0: continue
		var n := int(e.len / 30.0); var prev = null; var sd := 1.0 if int(e.p[0].x * 7.0) & 1 else -1.0
		for i in n + 1:
			var q := Roads.at(ek, clampf(float(i) / n * e.len, 7.0, e.len - 7.0)); var d: Vector2 = q[1]; var p: Vector2 = q[0] + Vector2(-d.y, d.x) * sd * (e.w * 0.5 + 0.55)
			if surface(p.x, p.y) < 2: prev = null; continue
			var w := Vector3(p.x, 0.1, p.y); poles.get_or_add("%d,%d" % [int(floorf(p.x / CH)), int(floorf(p.y / CH))], []).append([w, prev, atan2(-d.x, -d.y)]); prev = w
func _bush() -> Mesh:
	var rg := RandomNumberGenerator.new(); rg.seed = 5; var v := PackedVector3Array(); var n := PackedVector3Array(); var u := PackedVector2Array()
	for i in 34:
		var a := rg.randf() * TAU; var e := rg.randf_range(0.0, 1.35); var o := Vector3(cos(a) * cos(e), sin(e) * 0.95 + 0.12, sin(a) * cos(e)); var c := o * 0.36; var s := rg.randf_range(0.26, 0.40); var b := Basis(Vector3.UP, rg.randf() * TAU) * Basis(Vector3.RIGHT, rg.randf_range(-0.9, 0.9))
		var q := [c + b * Vector3(-s, -s, 0), c + b * Vector3(-s, s, 0), c + b * Vector3(s, s, 0), c + b * Vector3(s, -s, 0)]
		for j in [0, 1, 2, 0, 2, 3]: v.append(q[j]); n.append(o.normalized()); u.append([Vector2(0, 1), Vector2(0, 0), Vector2(1, 0), Vector2(1, 1)][j])
	var m := _arr([v, n, u]); var mt := Mats.foliage("leaf_rain", 0.4); mt.set_shader_parameter("crown", 0.75); m.surface_set_material(0, mt); return m

func _prop(n: String) -> Mesh:
	var s: Node3D = load("res://assets/models/props/%s.glb" % n).instantiate(); var m: Mesh = s.find_children("*", "MeshInstance3D", true, false)[0].mesh.duplicate()
	for i in m.get_surface_count():
		var nm: String = m.surface_get_material(i).resource_name; var mt: Material
		match nm:
			"bark": mt = Mats.textured("bark", Color(1.25, 1.22, 1.15), 0.6, 0.95)
			"coconut": mt = Mats.std(Color(0.80, 0.48, 0.10), 0.45)
			"leaf_card":
				var kind := "rain" if n.contains("rain") else ("palm" if n.contains("palm") else "flower"); mt = Mats.foliage("leaf_" + kind, 1.0 if kind != "palm" else 1.5); mt.set_shader_parameter("crown", {"rain": 11.0, "palm": 10.0, "flower": 6.0}[kind])
			"lamp_pole": mt = Mats.std(Color(0.46, 0.48, 0.49), 0.5, 0.55)
			"lamp_light": mt = lamp_glow()
			_: mt = Mats.get_mat(nm)
		m.surface_set_material(i, mt)
	s.free(); return m

var _lg: StandardMaterial3D
func lamp_glow() -> StandardMaterial3D:
	if not _lg: _lg = Mats.glow(Color(1.0, 0.80, 0.52), 0.1)
	return _lg

func _water() -> void:
	var shore: Texture2D = load(W + "shore.png"); var r := Vector4(meta.map[0], meta.map[1], meta.map[2], meta.map[3])
	for i in 2:
		var m := MeshInstance3D.new(); var p := PlaneMesh.new(); p.size = Vector2.ONE * (1400.0 if i == 0 else 16000.0); p.subdivide_width = [140, 90, 60][clampi(2 - Config.q(), 0, 2)] if i == 0 else 0; p.subdivide_depth = p.subdivide_width; m.mesh = p
		var w := Mats.water(Color(0.008, 0.085, 0.125), Color(0.045, 0.30, 0.32), 0.9 if i == 0 else 0.0, 1.0); w.set_shader_parameter("shore_map", shore); w.set_shader_parameter("map_rect", r); w.set_shader_parameter("has_shore", 1.0); w.set_shader_parameter("inner", 0.0 if i == 0 else 640.0); w.set_shader_parameter("outer", 650.0 if i == 0 else 1e6)
		m.material_override = w; m.position.y = -1.45; m.extra_cull_margin = 20.0; m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(m)
		if i == 0: sea = m
		else: sea_far = m
	# land continues to the east and south beyond the playable map
	var b: Array = meta.bounds; var gmat := Mats.ground("grass", "grass_n", 0.1, 1.0, Color(0.55, 0.62, 0.45))
	for q in [[Vector2(6000, 12000), Vector3(b[2] + 3000.0 - 6.0, -0.2, 0)], [Vector2(9000, 5000), Vector3(b[2] + 4500.0 - 2900.0, -0.2, b[3] + 2500.0 - 6.0)]]:
		var g := MeshInstance3D.new(); var pp := PlaneMesh.new(); pp.size = q[0]; g.mesh = pp; g.position = q[1]; g.material_override = gmat; add_child(g)
	# a soft skyline on the horizon to the east
	var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_colors = true; mm.mesh = _box_mesh(); mm.instance_count = 700; var rg := RandomNumberGenerator.new(); rg.seed = 9
	for i in 700:
		var e := rg.randf() < 0.6; var pos := Vector3(b[2] + 40.0 + rg.randf() * 900.0, 0, rg.randf_range(b[1], b[3] + 800.0)) if e else Vector3(rg.randf_range(320.0, b[2]), 0, b[3] + 40.0 + rg.randf() * 800.0); var hh := rg.randf_range(6, 14) if rg.randf() < 0.86 else rg.randf_range(20, 52)
		mm.set_instance_transform(i, Transform3D(Basis(Vector3.UP, rg.randf() * TAU) * Basis.from_scale(Vector3(rg.randf_range(10, 24), hh, rg.randf_range(10, 20))), pos)); mm.set_instance_color(i, Color.from_hsv(rg.randf_range(0.05, 0.13), rg.randf_range(0.03, 0.2), rg.randf_range(0.6, 0.85), 0.125 if hh > 18 else 0.375))
	var mi := MultiMeshInstance3D.new(); mi.multimesh = mm; mi.material_override = far_mat; mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(mi)

static var _bm: ArrayMesh
func _box_mesh() -> ArrayMesh:
	if _bm: return _bm
	var v := PackedVector3Array(); var n := PackedVector3Array(); var u := PackedVector2Array(); var c := PackedColorArray(); var u2 := PackedVector2Array()
	for f in 4:
		var a := f * PI / 2; var nn := Vector3(roundf(sin(a)), 0, roundf(cos(a))); var t := Vector3.UP.cross(nn)
		for q in [[-1, 0], [-1, 1], [1, 1], [-1, 0], [1, 1], [1, 0]]: v.append(nn * 0.5 + t * 0.5 * q[0] + Vector3.UP * q[1]); n.append(nn); u.append(Vector2((q[0] * 0.5 + 0.5) * 15.0, q[1] * 24.0)); c.append(Color.WHITE); u2.append(Vector2(f * 0.21, 0))
	for q in [[-1, -1], [1, -1], [1, 1], [-1, -1], [1, 1], [-1, 1]]: v.append(Vector3(q[0] * 0.5, 1, q[1] * 0.5)); n.append(Vector3.UP); u.append(Vector2(0.02, 0.02)); c.append(Color(0.7, 0.7, 0.7)); u2.append(Vector2.ZERO)
	_bm = _arr([v, n, u, c, u2]); return _bm

func _arr(d: Array, m: ArrayMesh = null, mat: Material = null) -> ArrayMesh:
	if not m: m = ArrayMesh.new()
	var a := []; a.resize(Mesh.ARRAY_MAX); a[Mesh.ARRAY_VERTEX] = d[0]; a[Mesh.ARRAY_NORMAL] = d[1]
	if d.size() > 2 and d[2] != null: a[Mesh.ARRAY_TEX_UV] = d[2]
	if d.size() > 3 and d[3] != null: a[Mesh.ARRAY_COLOR] = d[3]
	if d.size() > 4 and d[4] != null: a[Mesh.ARRAY_TEX_UV2] = d[4]
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	if mat: m.surface_set_material(m.get_surface_count() - 1, mat)
	return m

func _floor() -> void:
	for k in meta.chunks:   # distant boxes for every block
		var c: Dictionary = meta.chunks[k]
		if not c.has("bld"): continue
		var a := floats(c.bld); var n := a.size() / 8; var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_colors = true; mm.mesh = _box_mesh(); mm.instance_count = n
		for i in n:
			var o := i * 8; mm.set_instance_transform(i, Transform3D(Basis(Vector3.UP, -a[o + 4]) * Basis.from_scale(Vector3(a[o + 2], a[o + 5], a[o + 3])), Vector3(a[o], 0, a[o + 1]))); var col := tint(int(a[o + 6]), a[o + 7]); mm.set_instance_color(i, Color(col.r, col.g, col.b, a[o + 6] / 8.0))
		var mi := MultiMeshInstance3D.new(); mi.multimesh = mm; mi.material_override = far_mat; mi.name = "far_" + String(k).replace(",", "_").replace("-", "m"); mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(mi); far_nodes[k] = mi
	for k in meta.chunks: _ground(k)
var far_nodes := {}

static func tint(st: int, r: float) -> Color:
	var j := fmod(r * 131.0, 1.0) * 0.06 - 0.03
	var P := [[Color(0.80, 0.82, 0.84), Color(0.62, 0.65, 0.68), Color(0.88, 0.86, 0.82)], [Color(0.93, 0.90, 0.84), Color(0.86, 0.80, 0.70), Color(0.80, 0.84, 0.86), Color(0.90, 0.78, 0.66)], [Color(0.93, 0.84, 0.62), Color(0.72, 0.83, 0.80), Color(0.92, 0.72, 0.62), Color(0.90, 0.89, 0.85), Color(0.70, 0.78, 0.90), Color(0.86, 0.80, 0.68), Color(0.80, 0.86, 0.68)], [Color(0.95, 0.93, 0.88), Color(0.92, 0.86, 0.74), Color(0.86, 0.80, 0.72), Color(0.94, 0.90, 0.80)], [Color(0.94, 0.92, 0.87), Color(0.90, 0.80, 0.62), Color(0.80, 0.42, 0.34)]]
	var l: Array = P[st]; var q: Color = l[int(r * 997.0) % l.size()]; return Color(q.r + j, q.g + j * 0.6, q.b + fmod(r * 57.0, 1.0) * 0.05 - 0.025)

func _ground(k: String) -> void:
	var c: Dictionary = meta.chunks[k]; var m := ArrayMesh.new()
	for n in ["ground", "asphalt", "walk", "green", "beach", "rail"]:
		if not c.has(n): continue
		var a := floats(c[n]); var v := PackedVector3Array(); var nn := PackedVector3Array(); var y: float = {"ground": 0.10, "asphalt": 0.0, "walk": 0.13, "green": 0.10, "beach": 0.05, "rail": 0.10}[n]; v.resize(a.size() / 2); nn.resize(v.size()); nn.fill(Vector3.UP)
		for i in v.size(): v[i] = Vector3(a[i * 2], y, a[i * 2 + 1])
		_arr([v, nn], m, gm[n])
	var q := []
	if c.has("curb"): _wall(floats(c.curb), 0.13, -0.02, m, Mats.get_mat("kerb"), false)
	if c.has("shore"): _wall(floats(c.shore), 0.42, -4.0, m, Mats.get_mat("stone"), true)
	if m.get_surface_count():
		var mi := MeshInstance3D.new(); mi.mesh = m; mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(mi)

func _wall(a: PackedFloat32Array, top: float, bot: float, m: ArrayMesh, mat: Material, thick: bool) -> void:
	var v := PackedVector3Array(); var n := PackedVector3Array(); var u := PackedVector2Array()
	for i in range(0, a.size(), 4):
		var p := Vector3(a[i], 0, a[i + 1]); var q := Vector3(a[i + 2], 0, a[i + 3]); var d := q - p; var l := d.length()
		if l < 0.01: continue
		var s := Vector3(-d.z, 0, d.x) / l; var w := 0.24 if thick else 0.0
		for sd in ([1.0, -1.0] if thick else [1.0, -1.0]):
			var o: Vector3 = s * sd * w; var A := p + o; var Bq := q + o; var nn: Vector3 = s * sd
			var t := [A + Vector3.UP * bot, A + Vector3.UP * top, Bq + Vector3.UP * top, Bq + Vector3.UP * bot]; var idx := [0, 1, 2, 0, 2, 3] if sd < 0 else [0, 2, 1, 0, 3, 2]
			for j in idx: v.append(t[j]); n.append(nn); u.append(Vector2(l if j > 1 else 0.0, t[j].y))
		if thick:
			var t2 := [p - s * w, p + s * w, q + s * w, q - s * w]
			for j in [0, 2, 1, 0, 3, 2]: v.append(t2[j] + Vector3.UP * top); n.append(Vector3.UP); u.append(Vector2(t2[j].x, t2[j].z))
	if v.size(): _arr([v, n, u], m, mat)

func _landmarks() -> void:
	for l in meta.landmarks + meta.shops:
		var shop: bool = l.has("area"); var g: Node3D = load("res://assets/models/landmarks/%s.glb" % (("shop_" if shop else "") + l.id)).instantiate(); Mats.apply(g); add_child(g)
		g.position = Vector3(l.x, 0.1 if l.id != "galle_face_pier" and l.id != "seema_malaka" else 0.0, l.z); g.rotation.y = deg_to_rad(l.rot); shop_nodes[l.id] = g
		for mi in g.find_children("*", "MeshInstance3D", true, false):
			var b := StaticBody3D.new(); b.collision_layer = 1; b.collision_mask = 0; var cs := CollisionShape3D.new(); var sp := ConcavePolygonShape3D.new(); sp.set_faces(mi.mesh.get_faces()); sp.backface_collision = true; b.name = "solid"; cs.shape = sp; b.add_child(cs); mi.add_child(b)
		if shop: Stores.dress(g, l.id)
	_grounds(); _lotus_lights()
## paved grounds round every landmark, kept off roads and pavements
func _grounds() -> void:
	var v := PackedVector3Array(); var n := PackedVector3Array()
	for l in meta.landmarks:
		if l.id in ["galle_face_pier", "seema_malaka"]: continue
		var b := Basis(Vector3.UP, deg_to_rad(l.rot)); var hw := ceilf(float(l.w) * 0.25 + 4.0); var hd := ceilf(float(l.d) * 0.25 + 6.0)
		for i in range(-hw, hw):
			for j in range(-hd, hd):
				var c := Vector3(l.x, 0, l.z) + b * Vector3(i * 2.0 + 1.0, 0, j * 2.0 + 1.0); var s := surface(c.x, c.z)
				if s != 3 and s != 4: continue
				if absf(i + 0.5) / hw > 0.6 and absf(j + 0.5) / hd > 0.6 and (absf(i + 0.5) / hw - 0.6) + (absf(j + 0.5) / hd - 0.6) > 0.55: continue
				for q in [[-1, -1], [1, -1], [1, 1], [-1, -1], [1, 1], [-1, 1]]: v.append(c + b * Vector3(q[0], 0, q[1]) + Vector3.UP * 0.112); n.append(Vector3.UP)
	var mi := MeshInstance3D.new(); mi.mesh = _arr([v, n], null, Mats.ground("paving", "paving_n", 0.33, 0.8, Color(1.02, 0.98, 0.92), 0.4, 0.2, 0.0, 0.6)); mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(mi)

var lotus_l: Array[Light3D] = []
func _lotus_lights() -> void:
	var g: Node3D = shop_nodes["lotus_tower"]
	for i in 6:
		var s := SpotLight3D.new(); var a := i * TAU / 6.0; s.position = Vector3(sin(a) * 52, 1, cos(a) * 52); g.add_child(s); s.look_at_from_position(g.to_global(s.position), g.to_global(Vector3(0, 230, 0))); s.spot_range = 330.0; s.spot_angle = 16.0; s.spot_attenuation = 0.35; s.light_energy = 0.0; lotus_l.append(s)

# ---------- streaming ----------
func _process(dt: float) -> void:
	_t -= dt; _train(dt)
	var cam := get_viewport().get_camera_3d()
	if cam: focus = cam.global_position
	sea.position.x = snappedf(focus.x, 10.0); sea.position.z = snappedf(focus.z, 10.0)
	if _t <= 0.0: _t = 0.25; stream(); Stores.tick(shop_nodes, focus, self); grass.tick(focus)

func stream(all := false) -> void:
	var R := Config.view_dist(); var CH: float = meta.chunk; var want := []
	for k in meta.chunks:
		var p: PackedStringArray = k.split(","); var cx := (int(p[0]) + 0.5) * CH; var cz := (int(p[1]) + 0.5) * CH; var d := Vector2(maxf(0.0, absf(cx - focus.x) - CH / 2), maxf(0.0, absf(cz - focus.z) - CH / 2)).length()
		if hint != Vector3.INF: d = minf(d, Vector2(maxf(0.0, absf(cx - hint.x) - CH / 2), maxf(0.0, absf(cz - hint.z) - CH / 2)).length() + 200.0)
		if d < R: want.append([d, k])
		elif d > R + 160.0 and near.has(k): near[k].queue_free(); near.erase(k); if far_nodes.has(k): far_nodes[k].visible = true
	want.sort_custom(func(a, b): return a[0] < b[0])
	for w in want:
		var k: String = w[1]
		if near.has(k) or pending.has(k): continue
		if all: _attach(k, _build(k)); continue
		if pending.size() >= 2: break
		pending[k] = WorkerThreadPool.add_task(func(): var r := _build(k); _attach.call_deferred(k, r))
	_lamps()

func ready_around(r := 260.0) -> bool:
	var CH: float = meta.chunk
	for k in meta.chunks:
		var p: PackedStringArray = k.split(","); var d := Vector2(maxf(0.0, absf((int(p[0]) + 0.5) * CH - focus.x) - CH / 2), maxf(0.0, absf((int(p[1]) + 0.5) * CH - focus.z) - CH / 2)).length()
		if d < r and not near.has(k): return false
	return true

func _exit_tree() -> void:
	for t in pending.values(): WorkerThreadPool.wait_for_task_completion(t)
	pending.clear()
func _attach(k: String, r: Dictionary) -> void:
	if pending.has(k): WorkerThreadPool.wait_for_task_completion(pending[k]); pending.erase(k)
	if near.has(k): return
	var n := Node3D.new(); add_child(n); near[k] = n
	if r.mesh: var mi := MeshInstance3D.new(); mi.mesh = r.mesh; n.add_child(mi)
	if r.mark: var mk := MeshInstance3D.new(); mk.mesh = r.mark; mk.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; mk.visibility_range_end = 420.0; n.add_child(mk)
	if r.body.size():
		var b := StaticBody3D.new(); b.collision_layer = 1; b.collision_mask = 0; n.add_child(b)
		for s in r.body: var cs := CollisionShape3D.new(); cs.shape = s[0]; cs.transform = s[1]; b.add_child(cs)
	for m in r.multi:
		var mi2 := MultiMeshInstance3D.new(); mi2.multimesh = m[0]; mi2.visibility_range_begin = m[1]; mi2.visibility_range_end = m[2]; mi2.visibility_range_begin_margin = 8.0 if m[1] > 0.0 else 0.0; mi2.visibility_range_end_margin = 8.0
		if m[1] > 0.0: mi2.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		n.add_child(mi2)
	if far_nodes.has(k): far_nodes[k].visible = false

class Surf:
	var v := PackedVector3Array(); var n := PackedVector3Array(); var u := PackedVector2Array(); var c := PackedColorArray(); var u2 := PackedVector2Array()
	var b := Transform3D(); var col := Color.WHITE; var seed := 0.0
	func quad(p0: Vector3, p1: Vector3, p2: Vector3, p3: Vector3, w: float, y0: float, h: float) -> void:
		# corners run bottom left, top left, top right, bottom right seen from outside
		var P := [b * p0, b * p1, b * p2, b * p3]; var nn: Vector3 = (P[3] - P[0]).cross(P[1] - P[0]).normalized(); var U := [Vector2(0, y0), Vector2(0, y0 + h), Vector2(w, y0 + h), Vector2(w, y0)]
		for i in [0, 1, 2, 0, 2, 3]: v.append(P[i]); n.append(nn); u.append(U[i]); c.append(col); u2.append(Vector2(seed, 0))
	func box(x: float, y: float, z: float, w: float, h: float, d: float, y0 := 0.0, sides := 31) -> void:
		var a := x - w / 2; var e := x + w / 2; var f := z + d / 2; var k := z - d / 2; var t := y + h
		if sides & 1: quad(Vector3(a, y, f), Vector3(a, t, f), Vector3(e, t, f), Vector3(e, y, f), w, y0, h)
		if sides & 2: quad(Vector3(e, y, k), Vector3(e, t, k), Vector3(a, t, k), Vector3(a, y, k), w, y0, h)
		if sides & 4: quad(Vector3(e, y, f), Vector3(e, t, f), Vector3(e, t, k), Vector3(e, y, k), d, y0, h)
		if sides & 8: quad(Vector3(a, y, k), Vector3(a, t, k), Vector3(a, t, f), Vector3(a, y, f), d, y0, h)
		if sides & 16: quad(Vector3(a, t, f), Vector3(a, t, k), Vector3(e, t, k), Vector3(e, t, f), w, 0, d)
	func hip(y: float, w: float, d: float, h: float, o: float) -> void:
		w += o * 2; d += o * 2; var lx := w >= d; var r := absf(w - d) / 2 + 0.4; var P := Vector3(-r if lx else 0.0, y + h, 0.0 if lx else r); var Q := Vector3(r if lx else 0.0, y + h, 0.0 if lx else -r)
		var A := Vector3(-w / 2, y, d / 2); var Bb := Vector3(w / 2, y, d / 2); var Cc := Vector3(w / 2, y, -d / 2); var D := Vector3(-w / 2, y, -d / 2)
		if lx: quad(A, P, Q, Bb, w, 0, d * 0.55); quad(Cc, Q, P, D, w, 0, d * 0.55); quad(Bb, Q, Q, Cc, d, 0, w * 0.3); quad(D, P, P, A, d, 0, w * 0.3)
		else: quad(A, P, P, Bb, w, 0, d * 0.3); quad(Cc, Q, Q, D, w, 0, d * 0.3); quad(Bb, P, Q, Cc, d, 0, w * 0.55); quad(D, Q, P, A, d, 0, w * 0.55)
	func size() -> int: return v.size()

func _build(k: String) -> Dictionary:
	var c: Dictionary = meta.chunks[k]; var out := {"mesh": null, "mark": null, "body": [], "multi": []}; var F := Surf.new(); var R := Surf.new(); var S := Surf.new(); var P := Surf.new(); var G := Surf.new(); var A := Surf.new(); var T := Surf.new(); var V := Surf.new(); var C := Surf.new(); var Y := Surf.new(); var W2 := Surf.new(); var bush := []
	var hp := []
	if c.has("halt"): var ha := floats(c.halt); for i in range(0, ha.size(), 4): hp.append(Vector2(ha[i], ha[i + 1]))
	if c.has("bld"):
		var a := floats(c.bld)
		for i in range(0, a.size(), 8):
			var w := a[i + 2]; var d := a[i + 3]; var h := a[i + 5]; var st := int(a[i + 6]); var r := a[i + 7]; var b := Transform3D(Basis(Vector3.UP, -a[i + 4]), Vector3(a[i], 0.1, a[i + 1])); var rg := RandomNumberGenerator.new(); rg.seed = int(r * 1e6)
			for q in [F, R, S, P, G, A, T, V]: q.b = b; q.seed = r
			Y.b = b; _yard(Y, P, st, r, w, d, b, rg, bush, t0(st, r))
			var t := tint(st, r); F.col = Color(t.r, t.g, t.b, st / 8.0); P.col = t * 0.9; R.col = Color.WHITE
			var bs := BoxShape3D.new(); bs.size = Vector3(w, maxf(h, 4.0), d); out.body.append([bs, b.translated_local(Vector3(0, h / 2, 0))])
			match st:
				0:
					var ph := 7.2; F.col.a = 0.0; F.box(0, ph, 0, w, h - ph, d, 0.0, 15); F.box(0, 0, 0, w + 1.6, ph, d + 1.6, 3.6, 15); P.col = Color(0.55, 0.55, 0.54); P.box(0, ph, 0, w + 2.0, 0.35, d + 2.0); P.box(0, h, 0, w + 0.3, 0.9, d + 0.3); P.box(rg.randf_range(-0.2, 0.2) * w, h + 0.9, 0, w * 0.42, 3.0, d * 0.4)
					P.col = t * 0.85; P.box(0, 4.0, d / 2 + 2.4, w * 0.36, 0.3, 3.4)
					if r > 0.5:
						for s in 5: P.box((s / 4.0 - 0.5) * (w - 0.5), ph, d / 2 + 0.1, 0.45, h - ph, 0.5, 0, 13)
					elif r > 0.25:
						var y := ph + 3.6 * 2
						while y < h - 3: P.box(0, y, 0, w + 0.7, 0.4, d + 0.7); y += 3.6 * 3
					if h > 24.0 and rg.randf() < 0.5:   # a giant digital wall, or tall banners beside the windows
						var bw2 := minf(w * 0.74, 17.0); var by := ph + 3.0 + bw2 * 0.25 + rg.randf() * maxf(0.0, minf(h - ph - bw2 * 0.5 - 6.0, 16.0)); _screen(P, A, Vector3(0, by, d / 2 + 0.75), 0.0, bw2, false, rg)
					elif h > 24.0 and rg.randf() < 0.45:
						var bh := minf(h - ph - 4.0, 15.0); for sx_ in [-1.0, 1.0]: _screen(P, T, Vector3(sx_ * (w * 0.5 - bh / 3.0 - 0.8), ph + 2.0 + bh / 2, d / 2 + 0.6), 0.0, bh / 1.5, true, rg)
				1:
					F.box(0, 0, 0, w, h, d, 0.0, 15); var y1 := 3.1; var bw := w * (0.86 if r > 0.4 else 0.42); var two := r <= 0.4
					while y1 < h - 1.0:
						for sx_ in ([-0.26, 0.26] if two else [0.0]):
							P.col = Color(0.90, 0.88, 0.84); P.box(sx_ * w, y1 - 0.02, d / 2 + 0.7, bw, 0.18, 1.4); G.box(sx_ * w, y1 + 0.16, d / 2 + 1.36, bw, 0.92, 0.04, 0, 3); P.col = Color(0.32, 0.33, 0.35); P.box(sx_ * w, y1 + 1.06, d / 2 + 1.36, bw, 0.05, 0.07); for e_ in [-0.5, 0.0, 0.5]: P.box(sx_ * w + e_ * (bw - 0.1), y1 + 0.16, d / 2 + 1.36, 0.05, 0.92, 0.05, 0, 13)
							if rg.randf() < 0.35: _laundry(P, sx_ * w, y1, d / 2 + 1.0, bw, rg)
							for sd_ in [-1.0, 1.0]: P.col = Color(0.32, 0.33, 0.35); P.box(sx_ * w + sd_ * bw * 0.5, y1 + 1.06, d / 2 + 0.7, 0.05, 0.05, 1.35)
						y1 += 3.1
					P.col = t * 0.95; P.box(0, h, 0, w + 0.4, 1.0, d + 0.4); P.box(w * 0.2, h + 1.0, -d * 0.15, 4.5, 2.8, 4.5); P.col = Color(0.03, 0.03, 0.035); P.box(-w * 0.2, h + 1.0, 0, 1.6, 1.7, 1.6); P.box(-w * 0.2 + 2.0, h + 1.0, 0, 1.6, 1.7, 1.6)
					if h > 18.0 and rg.randf() < 0.28:   # roof board on a steel frame
						var bw3 := minf(w * 0.8, 13.0); P.col = Color(0.16, 0.17, 0.18); for sx_ in [-0.36, 0.0, 0.36]: P.box(sx_ * bw3, h + 1.0, d / 2 - 1.0, 0.22, 2.2, 0.22); P.box(sx_ * bw3, h + 1.0, d / 2 - 2.6, 0.16, 3.6, 0.16)
						_screen(P, A, Vector3(0, h + 2.4 + bw3 * 0.25, d / 2 - 0.8), 0.0, bw3, false, rg)
				2:
					F.box(0, 0, 0, w, h, d, 0.0, 15); P.col = t * 0.95; P.box(0, h, 0, w, 0.85, d)
					# open shop front, shutter and bilingual sign
					var n := maxi(1, int(w / 4.2)); var si := rg.randi() % 32; var bc := Color(BRAND_C[BRAND_OF[si]])
					for s in n:
						var x := (s + 0.5) / n * w - w / 2; var sw_ := w / n - 0.7; var open := rg.randf() < 0.7
						if open:   # glazed shop window showing the brand inside
							var o2 := V.v.size(); V.box(x, 0.35, d / 2 + 0.04, sw_, 2.35, 0.06, 0, 1); var cx := Vector2((si % 4) * 0.25, (si / 4) * 0.125); var a0 := (s + 0.04) / n; var a1 := (s + 0.96) / n
							for q in [Vector2(a0, 0.98), Vector2(a0, 0.02), Vector2(a1, 0.02), Vector2(a0, 0.98), Vector2(a1, 0.02), Vector2(a1, 0.98)]: V.u[o2] = cx + q * Vector2(0.25, 0.125); o2 += 1
							P.col = Color(0.09, 0.09, 0.10); P.box(x, 0, d / 2 + 0.05, sw_, 0.35, 0.14, 0, 17); for e in [-0.5, 0.0, 0.5]: P.box(x + e * sw_, 0.35, d / 2 + 0.07, 0.07, 2.35, 0.08, 0, 13)
							G.box(x, 2.66, d / 2 + 0.12, sw_, 0.06, 0.06, 5.0, 1)
						else: P.col = Color(0.42, 0.46, 0.48) * rg.randf_range(0.6, 1.1); P.box(x, 0, d / 2 + 0.03, sw_, 2.65, 0.06, 0, 1); P.col *= 0.8; for e in 6: P.box(x, 0.3 + e * 0.4, d / 2 + 0.07, sw_, 0.05, 0.04, 0, 1)
					var u0 := Vector2((si % 2) * 0.5, (si / 2) / 16.0); var sgw := minf(w * 0.86, 6.0); var o := S.v.size(); S.box(0, 2.95, d / 2 + 0.12, sgw, sgw / 4.0 if sgw / 4.0 < 1.5 else 1.5, 0.16, 0, 1)
					for q in [Vector2(0, 1), Vector2(0, 0), Vector2(1, 0), Vector2(0, 1), Vector2(1, 0), Vector2(1, 1)]: S.u[o] = u0 + q * Vector2(0.5, 0.0625); o += 1
					P.col = bc; var ax := w * 0.5 - 0.1
					if r > 0.35: P.quad(Vector3(-ax, 2.62, d / 2 + 1.7), Vector3(-ax, 2.9, d / 2 + 0.1), Vector3(ax, 2.9, d / 2 + 0.1), Vector3(ax, 2.62, d / 2 + 1.7), w, 0, 1.6); P.quad(Vector3(ax, 2.6, d / 2 + 1.7), Vector3(ax, 2.88, d / 2 + 0.1), Vector3(-ax, 2.88, d / 2 + 0.1), Vector3(-ax, 2.6, d / 2 + 1.7), w, 0, 1.6)
					P.col = Color(0.03, 0.03, 0.035); P.box(w * 0.22, h + 0.85, -d * 0.2, 1.3, 1.5, 1.3); P.col = Color(0.82, 0.82, 0.80); P.box(-w * 0.28, h * 0.72, d / 2 + 0.25, 0.9, 0.6, 0.45)
					if r > 0.72: R.hip(h + 0.1, w, d, 2.1, 0.5)
					elif h > 8.0 and rg.randf() < 0.13: P.col = Color(0.16, 0.17, 0.18); for sx_ in [-0.36, 0.36]: P.box(sx_ * w * 0.8, h + 0.85, d / 2 - 0.9, 0.14, 1.2, 0.14); _screen(P, A, Vector3(0, h + 1.5 + w * 0.2, d / 2 - 0.7), 0.0, w * 0.8, false, rg)
					elif h > 9.5 and rg.randf() < 0.45: _screen(P, T, Vector3((w * 0.5 - 0.9) * (1 if r > 0.4 else -1), 6.2, d / 2 + 0.75), 0.0, 1.5, true, rg)
				3:
					F.box(0, 0, 0, w, h - 0.6, d, 0.0, 15); R.hip(h - 0.6, w, d, minf(w, d) * 0.3, 0.9); P.col = t * 0.96; P.box(0, h - 0.8, 0, w + 1.6, 0.2, d + 1.6)
					P.col = Color(0.94, 0.93, 0.90); P.box(-w * 0.2, 2.7, d / 2 + 1.6, w * 0.45, 0.25, 3.2)
					for s in [-0.38, -0.02]: P.box(w * s, 0, d / 2 + 2.9, 0.32, 2.7, 0.32, 0, 15)
					P.col = Color(0.30, 0.18, 0.10); P.box(-w * 0.2, 0, d / 2 + 0.05, 1.3, 2.3, 0.1, 0, 1); P.col = t * 0.82
					for s in [-0.34, 0.30]: P.box(w * s, 0, d / 2 + 5.0, w * 0.36, 1.7, 0.22)
				_:
					F.box(0, 0, 0, w, h, d, 0.0, 15); P.col = Color(0.95, 0.94, 0.90); P.box(0, h, 0, w + 0.9, 0.5, d + 0.9); P.box(0, 4.5, 0, w + 0.4, 0.3, d + 0.4, 0, 15); R.hip(h + 0.5, w, d, minf(w, d) * 0.24, 0.2); var nc := maxi(3, int(w / 3.6)); var fp := b * Vector3(0, 0, d / 2 + 2.0); if hp.any(func(q): return q.distance_to(Vector2(fp.x, fp.z)) < w / 2 + 4.5): continue
					for s in nc + 1: P.box((float(s) / nc - 0.5) * (w - 0.6), 0, d / 2 + 2.0, 0.5, 4.5, 0.5, 0, 15)
					P.box(0, 4.5, d / 2 + 1.2, w, 0.4, 2.4)
	for q in poles.get(k, []): _pole(P, W2, q)
	var kq := k.split(","); var rb := RandomNumberGenerator.new(); rb.seed = hash(k); var bl := floats(c.bld) if c.has("bld") else PackedFloat32Array()
	for i in 90:   # wild shrubs on open ground
		var x := (int(kq[0]) + rb.randf()) * float(meta.chunk); var z := (int(kq[1]) + rb.randf()) * float(meta.chunk); var ok := surface(x, z) == 3 and surface(x + 2, z) == 3 and surface(x - 2, z) == 3 and surface(x, z + 2) == 3 and surface(x, z - 2) == 3
		for j in range(0, bl.size(), 8):
			if not ok: break
			if Vector2(bl[j] - x, bl[j + 1] - z).length() < maxf(bl[j + 2], bl[j + 3]) * 0.62 + 1.0: ok = false
		if ok and not meta.landmarks.any(func(q): return Vector2(q.x - x, q.z - z).length() < 60.0) and not meta.shops.any(func(q): return Vector2(q.x - x, q.z - z).length() < 34.0): var sc := rb.randf_range(0.6, 2.2); bush.append(Transform3D(Basis(Vector3.UP, rb.randf() * TAU).scaled(Vector3(sc, sc * rb.randf_range(0.6, 1.2), sc)), Vector3(x, 0.08, z)))
	if bush.size(): out.multi.append([_multi(bush_mesh, bush), 0.0, 130.0])
	_street(c, P, A, T, G, C, S, out)
	if F.size() or P.size():
		var m := ArrayMesh.new(); if F.size(): _arr([F.v, F.n, F.u, F.c, F.u2], m, _mat("facade"))
		if P.size(): _arr([P.v, P.n, P.u, P.c], m, _mat("plain"))
		if R.size(): _arr([R.v, R.n, R.u], m, _mat("roof"))
		if S.size(): _arr([S.v, S.n, S.u], m, _mat("sign"))
		if G.size(): _arr([G.v, G.n, G.u], m, _mat("rail"))
		if A.size(): _arr([A.v, A.n, A.u, null, A.u2], m, Mats.ads(false))
		if T.size(): _arr([T.v, T.n, T.u, null, T.u2], m, Mats.ads(true))
		if V.size(): _arr([V.v, V.n, V.u], m, _mat("window"))
		if C.size(): _arr([C.v, C.n, C.u], m, Mats.get_mat("glass_clear"))
		if Y.size(): _arr([Y.v, Y.n], m, _mat("yard"))
		if W2.size(): _arr([W2.v, W2.n], m, _mat("wire"))
		out.mesh = m
	if c.has("mark"):
		var a := floats(c.mark); var v := PackedVector3Array(); var n := PackedVector3Array(); var cc := PackedColorArray()
		for i in range(0, a.size(), 7):
			var p := Vector3(a[i], 0.012, a[i + 1]); var u := Vector3(a[i + 2], 0, a[i + 3]) * a[i + 4]; var s := Vector3(-a[i + 3], 0, a[i + 2]) * a[i + 5]; var col := Color(0.86, 0.86, 0.84) if a[i + 6] < 0.5 else Color(0.88, 0.70, 0.22)
			for q in [p - u - s, p + u - s, p + u + s, p - u - s, p + u + s, p - u + s]: v.append(q); n.append(Vector3.UP); cc.append(col)
		out.mark = _arr([v, n, null, cc], null, _mat("mark"))
	if c.has("tree"):
		var a := floats(c.tree); var kd := {0: [], 1: [], 2: []}
		for i in range(0, a.size(), 5):
			if meta.shops.any(func(q): return Vector2(q.x - a[i], q.z - a[i + 1]).length() < 33.0): continue
			kd[int(a[i + 4])].append(Transform3D(Basis(Vector3.UP, a[i + 3]).scaled(Vector3.ONE * a[i + 2]), Vector3(a[i], 0.05, a[i + 1])))
			var cy := CylinderShape3D.new(); cy.radius = 0.32; cy.height = 4.0; out.body.append([cy, Transform3D(Basis(), Vector3(a[i], 2, a[i + 1]))])
		var L := [110.0, 160.0, 220.0, 320.0][Config.q()] as float
		for q in 3:
			if kd[q].size(): var nm: String = ["rain", "palm", "flower"][q]; out.multi.append([_multi(tree_mesh[nm][0], kd[q]), 0.0, L]); out.multi.append([_multi(tree_mesh[nm][1], kd[q]), L, 1500.0])
	for e in [["lamp", lamp_mesh, 420.0], ["bench", bench_mesh, 160.0]]:
		if c.has(e[0]):
			var a := floats(c[e[0]]); var l := []
			for i in range(0, a.size(), 3): l.append(Transform3D(Basis(Vector3.UP, -a[i + 2]), Vector3(a[i], 0.1, a[i + 1])))
			out.multi.append([_multi(e[1], l), 0.0, e[2]])
	if c.has("shore"):
		var a := floats(c.shore); var pier_at := Vector3.ZERO; for e in meta.landmarks: if e.id == "galle_face_pier": pier_at = Vector3(e.x, 0, e.z)
		for i in range(0, a.size(), 4):
			var p := Vector3(a[i], 0, a[i + 1]); var q := Vector3(a[i + 2], 0, a[i + 3]); var l := p.distance_to(q)
			if l < 0.4: continue
			var parts := 1 if Geometry3D.get_closest_point_to_segment(pier_at, p, q).distance_to(pier_at) > 60.0 else ceili(l / 3.0)
			for w in parts:
				var a1 := p.lerp(q, float(w) / parts); var b1 := p.lerp(q, float(w + 1) / parts)
				if not _pier_gate((a1 + b1) / 2): var bx := BoxShape3D.new(); bx.size = Vector3(0.5, 4, l / parts); out.body.append([bx, Transform3D(Basis.looking_at(q - p), (a1 + b1) / 2 + Vector3.UP * 2)])
	return out

static func t0(st: int, r: float) -> Color: return tint(st, r)
## paved forecourt up to the pavement, planting, air conditioners, pipes and vents
func _yard(Y: Surf, P: Surf, st: int, r: float, w: float, d: float, b: Transform3D, rg: RandomNumberGenerator, bush: Array, t: Color) -> void:
	var reach := 9.0
	for i in 5:
		var x := (i / 4.0 - 0.5) * (w - 0.6); var z := 0.0
		while z < reach:
			var q := b * Vector3(x, 0, d / 2 + z); var s := surface(q.x, q.z)
			if s != 3 and s != 4: break
			z += 0.5
		reach = minf(reach, z)
	reach += 0.6; var o := Y.v.size(); Y.quad(Vector3(-w / 2 - 0.9, 0.018, d / 2 + reach), Vector3(-w / 2 - 0.9, 0.018, -d / 2 - 0.9), Vector3(w / 2 + 0.9, 0.018, -d / 2 - 0.9), Vector3(w / 2 + 0.9, 0.018, d / 2 + reach), w, 0, d)
	if reach > 2.2 and st != 2:
		for i in int(w / 1.1):
			if rg.randf() < 0.55 and absf((i + 0.5) * 1.1 - w * 0.5) > 1.6: var sc := rg.randf_range(0.7, 1.35); bush.append(b * Transform3D(Basis(Vector3.UP, rg.randf() * TAU).scaled(Vector3(sc, sc * rg.randf_range(0.8, 1.3), sc)), Vector3((i + 0.5) * 1.1 - w * 0.5, 0.05, d / 2 + (0.75 if st != 1 else 0.6))))
	if reach > 3.4 and (st == 1 or st == 4 and reach > 5.0 or st == 0 and r > 0.7):   # boundary wall with piers, a gate and greenery behind it
		var wz := d / 2 + reach - 1.0; var gx := w * (0.26 if r > 0.5 else -0.26); var gw := 3.6; var wc := t.lerp(Color(0.80, 0.78, 0.72), 0.55); var hh := 1.35 + 0.7 * fmod(r * 7.0, 1.0)
		for e in [[-w / 2 - 0.6, gx - gw / 2], [gx + gw / 2, w / 2 + 0.6]]:
			var l: float = e[1] - e[0]
			if l < 0.8: continue
			P.col = wc; P.box((e[0] + e[1]) / 2, 0, wz, l, hh, 0.18); P.col = wc * 0.86; P.box((e[0] + e[1]) / 2, hh, wz, l + 0.1, 0.09, 0.28)
			for i in int(l / 3.2) + 2: P.col = wc * 1.04; P.box(lerpf(e[0], e[1], i / float(int(l / 3.2) + 1)), 0, wz, 0.34, hh + 0.22, 0.34)
			for i in int(l / 1.5):
				if rg.randf() < 0.7: var sc := rg.randf_range(1.2, 2.5); bush.append(b * Transform3D(Basis(Vector3.UP, rg.randf() * TAU).scaled(Vector3(sc, sc * rg.randf_range(0.9, 1.5), sc)), Vector3(e[0] + 0.8 + i * 1.5, 0.1, wz - 0.9)))
		P.col = [Color(0.10, 0.22, 0.30), Color(0.16, 0.17, 0.18), Color(0.30, 0.13, 0.08)][int(r * 97.0) % 3]; for i in 15: P.box(gx - gw / 2 + 0.2 + i * (gw - 0.4) / 14.0, 0.12, wz, 0.05, hh - 0.15, 0.05, 0, 15)
		for y in [0.25, hh - 0.2]: P.box(gx, y, wz, gw - 0.3, 0.07, 0.06)
	if st == 0: return
	var h := 3.1 if st == 1 else 3.3; var fl := int((3 if st == 3 else 6)); P.col = Color(0.74, 0.74, 0.71)
	for s in 2:   # outdoor units on brackets along the side walls
		var sx_ := 1.0 if s else -1.0
		for i in 3:
			if rg.randf() < 0.45: continue
			var y := h * (1 + rg.randi() % 2) - 0.75; var z := rg.randf_range(-0.36, 0.36) * d; P.col = Color(0.76, 0.76, 0.73) * rg.randf_range(0.75, 1.0); P.box(sx_ * (w / 2 + 0.22), y, z, 0.34, 0.58, 0.82); P.col = Color(0.10, 0.10, 0.11); P.box(sx_ * (w / 2 + 0.392), y + 0.06, z - 0.12, 0.012, 0.46, 0.46, 0, 15); P.col = Color(0.55, 0.55, 0.53); P.box(sx_ * (w / 2 + 0.05), 0.2, z + 0.5, 0.05, y + 0.2, 0.05, 0, 15); P.col = Color(0.25, 0.25, 0.26); P.box(sx_ * (w / 2 + 0.2), y - 0.05, z, 0.4, 0.05, 0.6)
	P.col = Color(0.60, 0.60, 0.57); for sx_ in [-1.0, 1.0]: P.box(sx_ * (w / 2 - 0.35), 0.0, d / 2 + 0.07, 0.10, h * (2 if st == 2 else 1.9) - 0.4, 0.10, 0, 15)
	if st == 2 and rg.randf() < 0.6: P.col = Color(0.74, 0.74, 0.71); var y2 := h * 1.0 + 0.55; P.box(rg.randf_range(-0.3, 0.3) * w, y2, d / 2 + 0.24, 0.82, 0.56, 0.32); P.col = Color(0.12, 0.12, 0.13)
func _laundry(P: Surf, x: float, y: float, z: float, bw: float, rg: RandomNumberGenerator) -> void:
	var n := rg.randi_range(2, 5); var x0 := x + rg.randf_range(-0.4, 0.1) * bw; P.col = Color(0.5, 0.5, 0.5); P.box(x0 + n * 0.28, y + 2.02, z, n * 0.6, 0.012, 0.012)
	for i in n: P.col = Color.from_hsv(rg.randf(), rg.randf_range(0.1, 0.7), rg.randf_range(0.45, 0.95)); P.box(x0 + i * 0.56, y + 2.02 - rg.randf_range(0.6, 1.0), z, 0.44, rg.randf_range(0.6, 1.0), 0.015, 0, 3)
func _pole(P: Surf, W2: Surf, q: Array) -> void:
	var b := Transform3D(Basis(Vector3.UP, q[2]), q[0]); P.b = b; P.col = Color(0.52, 0.51, 0.48); P.box(0, 0, 0, 0.26, 4.2, 0.22, 0, 15); P.box(0, 4.2, 0, 0.20, 3.9, 0.17); P.col = Color(0.30, 0.24, 0.19); P.box(0, 7.5, 0, 1.7, 0.10, 0.10); P.box(0, 6.9, 0, 1.1, 0.09, 0.09); P.col = Color(0.72, 0.70, 0.66)
	for x in [-0.75, -0.3, 0.3, 0.75]: P.box(x, 7.6, 0, 0.07, 0.14, 0.07)
	if int(q[0].x) % 5 == 0: P.col = Color(0.42, 0.46, 0.46); P.box(0.0, 5.4, 0.34, 0.62, 0.95, 0.46); P.col = Color(0.3, 0.33, 0.33); for x in [-0.36, 0.36]: P.box(x, 5.5, 0.34, 0.06, 0.75, 0.36)
	if q[1] == null: return
	W2.b = Transform3D(); var a: Vector3 = q[0]; var e: Vector3 = q[1]; var s := (e - a).cross(Vector3.UP).normalized()
	for w in [[-0.75, 7.72, 0.55, 0.012], [-0.3, 7.72, 0.62, 0.012], [0.3, 7.72, 0.5, 0.012], [0.75, 7.72, 0.66, 0.012], [0.12, 6.3, 0.75, 0.024], [0.16, 5.9, 0.95, 0.018]]:
		for i in 8:
			var k0 := i / 8.0; var k1 := (i + 1) / 8.0; var p0: Vector3 = a.lerp(e, k0) + s * w[0] + Vector3.UP * (w[1] - 4.0 * k0 * (1.0 - k0) * w[2]); var p1: Vector3 = a.lerp(e, k1) + s * w[0] + Vector3.UP * (w[1] - 4.0 * k1 * (1.0 - k1) * w[2])
			var up: Vector3 = Vector3.UP * w[3]; var sd: Vector3 = s * w[3]; W2.quad(p0 - up, p0 + up, p1 + up, p1 - up, 1, 0, 1); W2.quad(p1 - up, p1 + up, p0 + up, p0 - up, 1, 0, 1); W2.quad(p0 - sd, p0 + sd, p1 + sd, p1 - sd, 1, 0, 1); W2.quad(p1 - sd, p1 + sd, p0 + sd, p0 - sd, 1, 0, 1)

## which family brand owns each of the 32 sign designs
const BRAND_OF := [1, 2, 0, 3, 4, 5, 1, 3, 2, 7, 4, 8, 1, 5, 0, 3, 9, 1, 2, 4, 3, 10, 5, 0, 1, 6, 2, 3, 8, 4, 1, 5]
const BRAND_C := ["1a1fd8", "b8d400", "0a6fd0", "141416", "202833", "1c6a16", "3a34b8", "0a1f6a", "c00d0a", "4a1a90", "0000d8"]

## a framed digital board at a point of the current building, w metres wide
func _screen(P: Surf, A: Surf, at: Vector3, yaw: float, w: float, tall: bool, rg: RandomNumberGenerator, first := 0, count := 0) -> void:
	var h := w * (1.5 if tall else 0.5); var keep := P.b; var kc := P.col; P.b = keep * Transform3D(Basis(Vector3.UP, yaw), at); P.col = Color(0.035, 0.037, 0.042); P.box(0, -h / 2 - 0.14, -0.2, w + 0.28, h + 0.28, 0.38); var ab := A.b; A.b = P.b; var o := A.v.size(); A.quad(Vector3(-w / 2, -h / 2, 0.01), Vector3(-w / 2, h / 2, 0.01), Vector3(w / 2, h / 2, 0.01), Vector3(w / 2, -h / 2, 0.01), w, 0, h)
	if count == 0: count = 24 if tall else 32
	var u2 := Vector2(first, count + rg.randf() * 0.98)
	for q in [Vector2(0, 1), Vector2(0, 0), Vector2(1, 0), Vector2(0, 1), Vector2(1, 0), Vector2(1, 1)]: A.u[o] = q; A.u2[o] = u2; o += 1
	A.b = ab; P.b = keep; P.col = kc

## bus halts, street totems and roadside billboards of one block
func _street(c: Dictionary, P: Surf, A: Surf, T: Surf, G: Surf, C: Surf, S: Surf, out: Dictionary) -> void:
	var rg := RandomNumberGenerator.new(); var steel := Color(0.14, 0.15, 0.17); var pale := Color(0.86, 0.87, 0.88)
	if c.has("halt"):
		var a := floats(c.halt)
		for i in range(0, a.size(), 4):
			if meta.shops.any(func(q): return Vector2(q.x - a[i], q.z - a[i + 1]).length() < 40.0): continue
			var b := Transform3D(Basis(Vector3.UP, a[i + 2]), Vector3(a[i], 0.13, a[i + 1])); rg.seed = int(a[i + 3] * 1e6); for q in [P, A, T, G, C, S]: q.b = b
			P.col = Color(0.60, 0.60, 0.59); P.box(0, 0, 0, 6.2, 0.06, 1.75); P.col = Color(0.95, 0.72, 0.08); P.box(0, 0.06, 0.80, 6.2, 0.012, 0.12)
			P.col = steel; for x in [-2.5, 2.5]: P.box(x, 0.06, -0.62, 0.10, 2.5, 0.10); P.box(x, 0.06, 0.42, 0.07, 2.5, 0.07)
			P.col = pale; P.box(0, 2.56, -0.05, 6.0, 0.14, 1.85); P.col = Color(0.02, 0.30, 0.55); P.box(0, 2.50, 0.88, 6.0, 0.26, 0.05); G.box(0, 2.53, 0.1, 5.4, 0.02, 0.18, 5.0, 1); P.quad(Vector3(-3, 2.56, -0.97), Vector3(-3, 2.56, 0.87), Vector3(3, 2.56, 0.87), Vector3(3, 2.56, -0.97), 6, 0, 2)
			C.box(-1.55, 0.35, -0.62, 1.7, 2.0, 0.02, 0, 3); P.col = Color(0.50, 0.33, 0.20); P.box(-0.9, 0.50, -0.30, 3.0, 0.07, 0.42); P.box(-0.9, 0.78, -0.52, 3.0, 0.30, 0.05); P.col = steel; for x in [-2.2, 0.4]: P.box(x, 0.06, -0.30, 0.08, 0.45, 0.36)
			_screen(P, A, Vector3(0.88, 1.55, -0.52), 0.0, 2.9, false, rg); for y in [PI / 2, -PI / 2]: _screen(P, T, Vector3(2.62 + (0.2 if y > 0 else -0.2) * 1.0, 1.28, -0.05), y, 1.25, true, rg)
			P.col = steel; P.box(-3.4, 0, 0.35, 0.07, 2.9, 0.07); P.col = Color(0.02, 0.30, 0.62); P.box(-3.4, 2.35, 0.35, 0.55, 0.62, 0.05); P.col = Color(0.95, 0.96, 0.97); P.box(-3.4, 2.50, 0.38, 0.36, 0.26, 0.03); P.col = Color(0.02, 0.30, 0.62); P.box(-3.4, 2.62, 0.40, 0.30, 0.09, 0.02)
			var bs := BoxShape3D.new(); bs.size = Vector3(5.4, 2.6, 0.3); out.body.append([bs, b.translated_local(Vector3(0, 1.3, -0.6))]); var b2 := BoxShape3D.new(); b2.size = Vector3(0.6, 2.4, 1.3); out.body.append([b2, b.translated_local(Vector3(2.62, 1.2, -0.05))])
	if c.has("totem"):
		var a := floats(c.totem)
		for i in range(0, a.size(), 4):
			var b := Transform3D(Basis(Vector3.UP, a[i + 2]), Vector3(a[i], 0.13, a[i + 1])); rg.seed = int(a[i + 3] * 1e6); for q in [P, T, G]: q.b = b
			P.col = steel; P.box(0, 0, 0, 1.0, 0.12, 0.5); P.box(0, 0.1, 0, 0.7, 0.5, 0.2); for y in [0.0, PI]: _screen(P, T, Vector3(0, 1.62, 0.2 if y == 0.0 else -0.2), y, 1.25, true, rg)
			var bs := BoxShape3D.new(); bs.size = Vector3(1.4, 2.6, 0.5); out.body.append([bs, b.translated_local(Vector3(0, 1.3, 0))])
	if c.has("board"):
		var a := floats(c.board)
		for i in range(0, a.size(), 4):
			var b := Transform3D(Basis(Vector3.UP, a[i + 2]), Vector3(a[i], 0.0, a[i + 1])); rg.seed = int(a[i + 3] * 1e6); for q in [P, A, G]: q.b = b
			P.col = steel; P.box(0, 0, 0, 0.9, 6.4, 0.9); P.box(0, 0, 0, 2.0, 0.6, 2.0); P.box(0, 6.1, 0, 9.0, 0.35, 1.6); G.box(0, 6.0, 0.3, 9.0, 0.06, 0.1, 5.0, 1)
			for y in [0.0, PI]: _screen(P, A, Vector3(0, 8.95, 0.42 if y == 0.0 else -0.42), y, 10.4, false, rg)
			var bs := BoxShape3D.new(); bs.size = Vector3(1.2, 7, 1.2); out.body.append([bs, b.translated_local(Vector3(0, 3.5, 0))])

func _pier_gate(p: Vector3) -> bool:   ## the railing of the promenade opens where the pier begins
	for l in meta.landmarks: if l.id == "galle_face_pier": var q := Vector2(p.x - l.x, p.z - l.z).rotated(deg_to_rad(l.rot)); return absf(q.x) < 4.6 and q.y > -40.0 and q.y < 0.0
	return false
func on_pier(p: Vector3) -> bool: return pier_y(p) > 0.0
## height of the Galle Face pier under a point, or below zero beside it. a short ramp leads up from the promenade
func pier_y(p: Vector3) -> float:
	for l in meta.landmarks:
		if l.id != "galle_face_pier": continue
		var q := Vector2(p.x - l.x, p.z - l.z).rotated(deg_to_rad(l.rot)); if absf(q.x) > (2.75 if q.y < 21.0 else 6.65) or q.y < -34.0 or q.y > 29.75: return -1.0
		return lerpf(0.16, 1.2, clampf((q.y + 34.0) / 6.5, 0.0, 1.0))
	return -1.0

func _multi(m: Mesh, l: Array) -> MultiMesh:
	var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.mesh = m; mm.instance_count = l.size()
	for i in l.size(): mm.set_instance_transform(i, l[i])
	return mm

var _mc := {}
var _mx := Mutex.new()
func _mat(n: String) -> Material:
	_mx.lock()
	if not _mc.has(n):
		var m: Material
		match n:
			"facade": m = far_mat
			"plain": m = Mats.textured("plaster", Color(0.92, 0.92, 0.92), 0.2, 0.9); m.vertex_color_use_as_albedo = true; m.vertex_color_is_srgb = true
			"roof": m = Mats.get_mat("roof_tile")
			"sign": m = StandardMaterial3D.new(); m.albedo_texture = Mats.tex("signs"); m.roughness = 0.5; m.emission_enabled = true; m.emission_texture = Mats.tex("signs"); m.emission_energy_multiplier = 0.0; sign_m = m
			"rail": m = Mats.glass(Color(0.20, 0.30, 0.31, 0.45)); m.emission_enabled = true; m.emission = Color(1.0, 0.8, 0.5); m.emission_energy_multiplier = 0.0; rail_m = m
			"window": m = StandardMaterial3D.new(); m.albedo_texture = load("res://assets/brands/windows.jpg"); m.albedo_color = Color(0.75, 0.75, 0.75); m.roughness = 0.08; m.metallic_specular = 0.7; m.emission_enabled = true; m.emission_texture = m.albedo_texture; m.emission_energy_multiplier = 0.30; m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC; win_m = m
			"yard": m = Mats.ground("concrete", "plaster_n", 0.30, 0.9, Color(0.86, 0.85, 0.82), 0.4, 0.3, 0.0, 1.0)
			"wire": m = Mats.std(Color(0.02, 0.02, 0.022), 0.7)
			"mark": m = StandardMaterial3D.new(); m.vertex_color_use_as_albedo = true; m.vertex_color_is_srgb = true; m.roughness = 0.7
		_mc[n] = m
	var r: Material = _mc[n]; _mx.unlock(); return r
var sign_m: StandardMaterial3D
var rail_m: StandardMaterial3D
var win_m: StandardMaterial3D

func set_night(n: float, hue: float) -> void:
	lamp_glow().emission_energy_multiplier = 0.1 + n * 9.0
	if sign_m: sign_m.emission_energy_multiplier = n * 1.5
	if win_m: win_m.emission_energy_multiplier = 0.30 + n * 0.75
	for l in get_tree().get_nodes_in_group("night_light"): l.visible = n > 0.05; l.light_energy = 0.9 * n
	if rail_m: rail_m.emission_energy_multiplier = n * 0.10
	for l in lamp_nodes: l.light_energy = n * 6.5; l.visible = n > 0.02
	for i in lotus_l.size(): lotus_l[i].light_energy = n * 26.0; lotus_l[i].visible = n > 0.02; lotus_l[i].light_color = Color.from_hsv(fposmod(hue + (0.08 if i % 2 else 0.0), 1.0), 0.72, 1.0)
	for x in [["lotus_pink", 0.0], ["lotus_pink2", 0.05], ["lotus_green", 0.4]]:
		var m: StandardMaterial3D = Mats.get_mat(x[0]); m.emission_enabled = n > 0.02; m.emission = Color.from_hsv(fposmod(hue + x[1], 1.0), 0.8, 1.0); m.emission_energy_multiplier = n * 1.1

func _lamps() -> void:
	var best := []; var f := focus
	for p in lamps:
		var d := (p.x - f.x) * (p.x - f.x) + (p.z - f.z) * (p.z - f.z)
		if d < 22500.0: best.append([d, p])
	best.sort_custom(func(a, b): return a[0] < b[0])
	for i in lamp_nodes.size():
		if i < best.size(): lamp_nodes[i].position = best[i][1]

func _train(dt: float) -> void:
	if rail.size() < 2: return
	train_s += train_v * dt
	if train_s > rail_len - 60.0 or train_s < 120.0: train_v = -train_v; train_s = clampf(train_s, 120.0, rail_len - 60.0)
	for i in train.get_child_count():
		var p := rail_at(train_s - i * 18.6); var q := rail_at(train_s - i * 18.6 + 2.0); var c: Node3D = train.get_child(i); c.position = Vector3(p.x, 0.15, p.y); c.rotation.y = atan2(-(q.x - p.x), -(q.y - p.y))
func rail_at(s: float) -> Vector2:
	for i in rail.size() - 1:
		var l := rail[i].distance_to(rail[i + 1])
		if s <= l: return rail[i].lerp(rail[i + 1], s / l)
		s -= l
	return rail[rail.size() - 1]
