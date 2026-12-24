class_name Person
extends Node3D
## A realistic rigged human. All motion is computed live from joint angles,
## with inverse kinematics for steering wheels, handlebars and pedals.

const DIR := "res://assets/models/characters/"
const SKINS := [Color(1.12, 0.94, 0.82), Color(1.05, 0.84, 0.69), Color(0.96, 0.73, 0.57), Color(0.84, 0.61, 0.45), Color(0.70, 0.48, 0.34), Color(0.53, 0.35, 0.25)]
const HAIRS := [Color(0.022, 0.018, 0.017), Color(0.06, 0.035, 0.022), Color(0.16, 0.08, 0.04), Color(0.30, 0.30, 0.31), Color(0.42, 0.24, 0.09)]
## what each garment covers
const COVER := {"tshirt": ["torso"], "shirt": ["torso", "upperarm"], "polo": ["torso"], "hoodie": ["torso", "upperarm"], "trousers": ["torso", "thigh", "shin"], "jeans": ["torso", "thigh", "shin"], "shorts": ["torso"], "sarong": ["torso", "thigh"], "sneaker": ["foot"], "formal": ["foot"]}
static var _res := {}
static var _info := {}

var look := {"sex": "male", "skin": 3, "hair": 0, "hairstyle": "short", "top": "tshirt", "top_c": "f2f2ef", "top_c2": "1c3f7a", "top_p": 0, "bot": "jeans", "bot_c": "24344f", "bot_c2": "111111", "bot_p": 4, "shoe": "sneaker", "shoe_c": "e8e8e8", "hat": "", "hat_c": "14213d", "glass": "", "bag": "", "bag_c": "22313f"}
var skel: Skeleton3D
var B := {}           ## bone rest positions in model space
var P := {}           ## parents
var G := {}           ## model space rotations of this frame
var meshes := {}
var C := {}           ## rest correction so limbs hang straight
var A := {}
var speed := 0.0      ## metres per second along the ground
var turn := 0.0
var phase := 0.0
var t := 0.0
var sit := 0.0        ## 0 standing, 1 seated
var seat_cfg := {}    ## hands, feet, lean from the vehicle
var steer := 0.0
var wave := 0.0
var talk := 0.0
var head_yaw := 0.0
var emote := ""
var emote_t := 0.0
var _v := 0.0
var _order: Array[String] = []
var lod_skip := 0
var _model: Node3D

func _ready() -> void:
	if not skel: build()

func build() -> void:
	if _model: _model.free()
	meshes.clear(); B.clear(); P.clear(); _order.clear()
	var sex: String = look.sex
	if not _res.has(sex): _res[sex] = load(DIR + sex + ".glb")
	if _info.is_empty(): _info = JSON.parse_string(FileAccess.get_file_as_string(DIR + "characters.json"))
	_model = _res[sex].instantiate(); _model.rotation.y = PI; add_child(_model)
	skel = _model.find_children("*", "Skeleton3D", true, false)[0]
	for i in skel.get_bone_count():
		var n := skel.get_bone_name(i); var par := skel.get_bone_parent(i)
		P[n] = skel.get_bone_name(par) if par >= 0 else ""; B[n] = skel.get_bone_global_rest(i).origin; _order.append(n)
	for m in _model.find_children("*", "MeshInstance3D", true, false): meshes[String(m.name)] = m; m.extra_cull_margin = 0.6; m.layers = 1 | 4
	for q in [["thigh", "shin"], ["shin", "foot"], ["upperarm", "forearm"], ["forearm", "hand"], ["hand", "fingers"], ["fingers", "tips"]]:
		for sd in [".L", ".R"]: C[q[0] + sd] = Quaternion((B[q[1] + sd] - B[q[0] + sd]).normalized(), Vector3.DOWN)
	for sd in [".L", ".R"]: C["tips" + sd] = C["fingers" + sd]; C["thumb" + sd] = C["hand" + sd]
	dress(); _pose(0.0)

func cloth(c: String, c2: String, p: int) -> ShaderMaterial:
	var m := ShaderMaterial.new(); m.shader = load("res://shaders/cloth.gdshader")
	m.set_shader_parameter("color", Color(c)); m.set_shader_parameter("color2", Color(c2)); m.set_shader_parameter("pattern", p); m.set_shader_parameter("noise_t", Mats.tex("noise"))
	return m

func dress() -> void:
	var hide := []
	for k in [look.top, look.bot, look.shoe]: hide.append_array(COVER.get(k, []))
	var skin := StandardMaterial3D.new()
	skin.albedo_texture = load(DIR + "skin_%s.png" % look.sex); skin.albedo_color = SKINS[int(look.skin)]; skin.roughness = 0.52; skin.metallic_specular = 0.42
	skin.backlight_enabled = true; skin.backlight = Color(0.10, 0.03, 0.02)
	skin.rim_enabled = true; skin.rim = 0.06; skin.rim_tint = 0.8
	var e := StandardMaterial3D.new(); e.albedo_texture = load(DIR + "eye_brown.png"); e.roughness = 0.08; e.metallic_specular = 0.7; e.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	for n: String in meshes:
		var show := true
		var mat: Material = skin
		if n.begins_with("skin_"):
			show = not hide.has(n.substr(5))
		elif n == "eyes":
			mat = e
		elif n.begins_with("top_"):
			show = n == "top_" + String(look.top); mat = cloth(look.top_c, look.top_c2, int(look.top_p))
		elif n.begins_with("bot_"):
			show = n == "bot_" + String(look.bot); mat = cloth(look.bot_c, look.bot_c2, int(look.bot_p))
		elif n.begins_with("shoe_"):
			show = n == "shoe_" + String(look.shoe); mat = Mats.std(Color(look.shoe_c), 0.35 if look.shoe == "formal" else 0.7)
		elif n.begins_with("hair_"):
			show = n == "hair_short" or look.hairstyle == "long"
			var h := ShaderMaterial.new(); h.shader = load("res://shaders/hair.gdshader"); h.set_shader_parameter("color", HAIRS[int(look.hair)]); h.set_shader_parameter("solid", n == "hair_long"); mat = h
		meshes[n].visible = show; meshes[n].material_override = mat
	for a in _att: a.queue_free()
	_att.clear(); _props()

var _att: Array[Node] = []
func _attach(bone: String) -> BoneAttachment3D:
	var a := BoneAttachment3D.new(); skel.add_child(a); a.bone_name = bone; _att.append(a); return a

func _mesh(par: Node3D, mesh: Mesh, mat: Material, at: Vector3, rot := Vector3.ZERO, sc := Vector3.ONE) -> MeshInstance3D:
	var m := MeshInstance3D.new(); m.mesh = mesh; m.material_override = mat; m.position = at; m.rotation = rot; m.scale = sc; par.add_child(m); return m

func _props() -> void:
	var inf: Dictionary = _info[look.sex]; var h0: Vector3 = B["head"]; var eye := Vector3(inf.eye[0], inf.eye[1], inf.eye[2]) - h0; var hc := Vector3(inf.hc[0], inf.hc[1], inf.hc[2]) - h0; var top: float = inf.top - h0.y
	var hd := _attach("head")
	if look.hat != "":
		var mat := cloth(look.hat_c, "ffffff", 0); var dome := SphereMesh.new(); dome.radius = 0.098; dome.height = 0.196; dome.is_hemisphere = false
		if look.hat == "cap" or look.hat == "helmet":
			var r := 1.02 if look.hat == "cap" else 1.32; var hm: Material = mat if look.hat == "cap" else Mats.paint(Color(look.hat_c), 1)
			var hemi := SphereMesh.new(); hemi.radius = 0.1 * r; hemi.height = 0.1 * r; hemi.is_hemisphere = true
			_mesh(hd, hemi, hm, Vector3(0, top - 0.088 if look.hat == "cap" else top - 0.1, hc.z - 0.004), Vector3(-0.12, 0, 0), Vector3(0.86, 1.02, 1.08))
			if look.hat == "cap":
				var br := CylinderMesh.new(); br.top_radius = 0.075; br.bottom_radius = 0.08; br.height = 0.007; _mesh(hd, br, mat, Vector3(0, top - 0.08, hc.z + 0.122), Vector3(0.2, 0, 0), Vector3(0.95, 1, 0.95))
		elif look.hat == "sun":
			var br2 := CylinderMesh.new(); br2.top_radius = 0.17; br2.bottom_radius = 0.19; br2.height = 0.012; _mesh(hd, br2, mat, Vector3(0, top - 0.075, hc.z), Vector3(-0.08, 0, 0)); var cr := CylinderMesh.new(); cr.top_radius = 0.078; cr.bottom_radius = 0.096; cr.height = 0.1; _mesh(hd, cr, mat, Vector3(0, top - 0.02, hc.z), Vector3(-0.08, 0, 0), Vector3(0.86, 1, 1.08))
	if look.glass != "":
		var gm: Material = Mats.get_mat("glass_dark") if look.glass == "sun" else Mats.glass(Color(0.8, 0.9, 1.0, 0.12)); var fr := Mats.get_mat("trim")
		for s in [-1.0, 1.0]:
			var ln := CylinderMesh.new(); ln.top_radius = 0.0235; ln.bottom_radius = 0.0235; ln.height = 0.002; _mesh(hd, ln, gm, Vector3(s * eye.x * 1.04, eye.y - 0.004, eye.z + 0.024), Vector3(PI / 2, 0, 0), Vector3(1.05, 1, 0.84))
			var rg := TorusMesh.new(); rg.inner_radius = 0.0225; rg.outer_radius = 0.0262; _mesh(hd, rg, fr, Vector3(s * eye.x * 1.04, eye.y - 0.004, eye.z + 0.024), Vector3(PI / 2, 0, 0), Vector3(1.05, 1, 0.84))
			var ar := BoxMesh.new(); ar.size = Vector3(0.003, 0.005, 0.115); _mesh(hd, ar, fr, Vector3(s * 0.0725, eye.y + 0.002, eye.z - 0.035), Vector3(0, -s * 0.14, 0))
		var bg := BoxMesh.new(); bg.size = Vector3(0.014, 0.004, 0.003); _mesh(hd, bg, fr, Vector3(0, eye.y, eye.z + 0.026))
	if look.bag == "backpack":
		var ch := _attach("chest"); var c := CapsuleMesh.new(); c.radius = 0.13; c.height = 0.42; var bm := cloth(look.bag_c, "111111", 0); _mesh(ch, c, bm, Vector3(0, 0.05, -0.19), Vector3.ZERO, Vector3(1.05, 1, 0.62)); var pk := CapsuleMesh.new(); pk.radius = 0.09; pk.height = 0.22; _mesh(ch, pk, bm, Vector3(0, -0.03, -0.262), Vector3.ZERO, Vector3(1, 1, 0.45))
		for s in [-1.0, 1.0]: var st := TorusMesh.new(); st.inner_radius = 0.108; st.outer_radius = 0.124; _mesh(ch, st, bm, Vector3(s * 0.112, 0.11, -0.03), Vector3(0, 0, PI / 2), Vector3(1.0, 1.7, 1.0))

func _process(dt: float) -> void:
	if not skel: return
	lod_skip += 1
	var cam := get_viewport().get_camera_3d()
	if cam and not Config.shot:
		var d := cam.global_position.distance_squared_to(global_position)
		if d > 14400.0 and lod_skip % 6 or d > 2500.0 and lod_skip % 2: t += dt; phase += dt * speed / (0.85 + 0.42 * speed); return
	_pose(dt)

static func bump(p: float, c: float, w: float) -> float:
	var d := fposmod(p - c + 0.5, 1.0) - 0.5
	return exp(-d * d / (2.0 * w * w))

func rx(a: float) -> Quaternion: return Quaternion(Vector3.RIGHT, deg_to_rad(a))
func ry(a: float) -> Quaternion: return Quaternion(Vector3.UP, deg_to_rad(a))
func rz(a: float) -> Quaternion: return Quaternion(Vector3.BACK, deg_to_rad(a))

func _pose(dt: float) -> void:
	t += dt; _v = lerpf(_v, speed, clampf(dt * 9.0, 0.0, 1.0)) if dt > 0.0 else speed
	var v := absf(_v); var walk := clampf(v / 1.2, 0.0, 1.0); var run := smoothstep(2.2, 4.2, v)
	phase = fposmod(phase + dt * _v / (0.85 + 0.42 * v), 1.0)
	var L := {}                     # local joint rotations
	var breathe := sin(t * 1.55)
	var sway := sin(phase * TAU)
	var lean := lerpf(2.0 * walk, 11.0, run)
	L["hips"] = ry(-sway * lerpf(5.0, 8.0, run) * walk) * rz(sway * 2.6 * walk * (1.0 - run * 0.4)) * rx(lean * 0.35)
	L["spine"] = rx(lean * 0.35 + breathe * 0.4) * rz(-sway * 1.4 * walk) * ry(sway * 4.0 * walk)
	L["chest"] = rx(lean * 0.3 - breathe * 0.9 - 1.0) * rz(-sway * 1.3 * walk) * ry(sway * lerpf(6.0, 11.0, run) * walk)
	L["neck"] = rx(-lean * 0.4 + 1.0) * ry(-sway * 2.5 * walk)
	L["head"] = rx(-lean * 0.35 + sin(t * 0.7) * 0.9 + sin(t * 9.0) * talk * 2.5) * ry(-sway * 2.5 * walk + head_yaw + sin(t * 0.37) * 5.0 * (1.0 - walk)) * rz(sin(t * 0.53) * 1.2 * (1.0 - walk))
	for s in ["L", "R"]:
		var sg := 1.0 if s == "L" else -1.0; var ph := fposmod(phase + (0.0 if s == "L" else 0.5), 1.0)
		# hip, knee and ankle angles through one stride, heel strike at zero
		var hipw := 11.0 + 20.0 * cos((ph + 0.04) * TAU) + 3.0 * cos(ph * TAU * 2.0 + 1.0); var kneew := 5.0 + 14.0 * bump(ph, 0.14, 0.06) + 56.0 * bump(ph, 0.72, 0.085); var ankw := -5.0 * bump(ph, 0.07, 0.04) + 11.0 * bump(ph, 0.44, 0.08) - 19.0 * bump(ph, 0.62, 0.05)
		var hipr := 20.0 + 36.0 * cos((ph + 0.10) * TAU); var kneer := 18.0 + 24.0 * bump(ph, 0.14, 0.08) + 84.0 * bump(ph, 0.62, 0.12); var ankr := 16.0 * bump(ph, 0.18, 0.09) - 24.0 * bump(ph, 0.38, 0.07)
		var hip := lerpf(hipw, hipr, run) * walk; var knee := lerpf(kneew, kneer, run) * walk; var ank := lerpf(ankw, ankr, run) * walk
		var idl := 1.0 - walk
		L["thigh." + s] = rx(-hip - 1.5 * idl) * rz(sg * (1.8 * idl - 1.0 * walk)) * ry(sg * 5.0 * idl)
		L["shin." + s] = rx(knee + 3.0 * idl); L["foot." + s] = rx(-ank - 1.5 * idl - (knee - hip) * 0.0); L["toes." + s] = rx(-24.0 * bump(ph, 0.56, 0.055) * walk)
		var arm := -cos((ph + 0.02) * TAU) * lerpf(21.0, 38.0, run) * walk
		var abd := lerpf(8.0, 12.0, run) + breathe * 0.5
		L["shoulder." + s] = rz(sg * -1.0) * rx(-arm * 0.1)
		L["upperarm." + s] = rx(-arm + 3.0) * rz(sg * abd) * ry(sg * -18.0)
		L["forearm." + s] = rx(-lerpf(11.0 + 5.0 * idl + maxf(0.0, arm) * 0.6, 84.0 + arm * 0.4, run)) * rz(sg * -5.0); L["hand." + s] = rx(-3.0)
		L["fingers." + s] = rz(-sg * lerpf(16.0, 50.0, run)); L["tips." + s] = rz(-sg * lerpf(24.0, 58.0, run)); L["thumb." + s] = rz(-sg * 10.0)
	if emote_t > 0.0:
		emote_t -= dt; var k := clampf(minf(emote_t, 0.35) / 0.35, 0.0, 1.0)
		match emote:
			"wave":
				L["upperarm.R"] = L["upperarm.R"].slerp(rz(-78.0) * rx(-18.0), k); L["forearm.R"] = L["forearm.R"].slerp(rz(-82.0 + sin(t * 9.0) * 20.0), k); L["fingers.R"] = Quaternion.IDENTITY; L["tips.R"] = Quaternion.IDENTITY
			"ayubowan":
				L["head"] = L["head"] * rx(13.0 * k); L["chest"] = L["chest"] * rx(5.0 * k)
			"dance":
				var q := t * 7.0; L["hips"] = L["hips"] * rz(sin(q) * 7.0 * k) * ry(sin(q * 0.5) * 14.0 * k); L["chest"] = L["chest"] * rz(-sin(q) * 9.0 * k)
				for s in ["L", "R"]:
					var sg3 := 1.0 if s == "L" else -1.0
					L["upperarm." + s] = L["upperarm." + s].slerp(rx(-40.0 + 25.0 * sin(q + sg3)) * rz(sg3 * 24.0), k); L["forearm." + s] = L["forearm." + s].slerp(rx(-95.0 + 25.0 * sin(q + sg3 * 2.0)), k)
					L["thigh." + s] = rx(-14.0 - 10.0 * sin(q + sg3 * 1.57)); L["shin." + s] = rx(26.0 + 18.0 * sin(q + sg3 * 1.57)); L["foot." + s] = rx(-12.0)
	for n in _order:
		A[n] = (A[P[n]] if P[n] != "" else Quaternion.IDENTITY) * L.get(n, Quaternion.IDENTITY); G[n] = A[n] * C.get(n, Quaternion.IDENTITY)
	var hp: Vector3 = B["hips"]
	if emote_t > 0.0 and emote == "ayubowan":
		var k2 := clampf(minf(emote_t, 0.35) / 0.35, 0.0, 1.0); var ps := _fk(hp)
		for s in ["L", "R"]:
			var sg4 := 1.0 if s == "L" else -1.0
			_limb("upperarm." + s, "forearm." + s, "hand." + s, ps["upperarm." + s], ps["chest"] + Vector3(sg4 * 0.022, 0.09, 0.27), Vector3(sg4, -0.9, -0.1), k2)
			for f in ["hand.", "fingers.", "tips.", "thumb."]: G[f + s] = G[f + s].slerp(rx(-168.0) * C[f + s], k2)
	# keep the lowest foot exactly on the ground
	var low := 9.0; var pos := _fk(hp)
	for s in ["L", "R"]:
		var a: Vector3 = pos["foot." + s]; var q2: Quaternion = G["foot." + s]; low = minf(low, minf((a + q2 * Vector3(0, -B["foot." + s].y, -0.05)).y, (a + q2 * Vector3(0, -B["foot." + s].y, 0.125)).y))
	hp.y -= low - 0.03 * run * absf(sin(phase * TAU * 2.0 + 0.6)); hp.x += sway * 0.018 * walk
	if sit > 0.001: hp = _sit_pose(hp)
	for i in _order.size():
		var n := _order[i]; var par: String = P[n]
		skel.set_bone_pose_rotation(i, ((G[par].inverse() if par != "" else Quaternion.IDENTITY) * G[n]).normalized())
	skel.set_bone_pose_position(0, hp)

func _fk(hp: Vector3) -> Dictionary:
	var o := {}
	for n in _order: o[n] = hp if P[n] == "" else o[P[n]] + G[P[n]] * (B[n] - B[P[n]])
	return o

func _limb(up: String, lo: String, end: String, from: Vector3, to: Vector3, pole: Vector3, k: float) -> void:
	var r1: Vector3 = B[lo] - B[up]; var r2: Vector3 = B[end] - B[lo]; var l1 := r1.length(); var l2 := r2.length(); var d := to - from; var dl := clampf(d.length(), 0.05, (l1 + l2) * 0.998); var dir := d.normalized()
	var a := acos(clampf((l1 * l1 + dl * dl - l2 * l2) / (2.0 * l1 * dl), -1.0, 1.0)); var side := (pole - dir * pole.dot(dir)).normalized(); var u := dir * cos(a) + side * sin(a); var w := (dir * dl - u * l1).normalized()
	G[up] = G[up].slerp(Quaternion(r1.normalized(), u), k); G[lo] = G[lo].slerp(Quaternion(r2.normalized(), w), k)

func _sit_pose(stand: Vector3) -> Vector3:
	# the node origin sits at the hip point when seated
	var k := smoothstep(0.0, 1.0, sit); var ln: float = seat_cfg.get("lean", -0.22); var bike: bool = seat_cfg.get("astride", false)
	var hp := stand.lerp(Vector3(0, 0.09, 0), k)
	var tr := {"hips": rx(rad_to_deg(ln) * 0.5 - (12.0 if not bike else 0.0)), "spine": rx(rad_to_deg(ln) * 0.8), "chest": rx(rad_to_deg(ln)), "neck": rx(rad_to_deg(ln) * 0.4), "head": rx(2.0) * ry(head_yaw + steer * -14.0)}
	for n in tr: G[n] = G[n].slerp(tr[n], k)
	var pos := _fk(hp)
	for s in ["L", "R"]:
		var sg := 1.0 if s == "L" else -1.0; G["shoulder." + s] = G["chest"]
		var f: Vector3 = seat_cfg.get("feet", Vector3(0.13, -0.32, 0.74)); f.x *= sg
		_limb("thigh." + s, "shin." + s, "foot." + s, pos["thigh." + s], hp + f, Vector3(sg * (0.35 if not bike else 0.55), 1.0, 0.6), k)
		G["foot." + s] = G["foot." + s].slerp(rx(-22.0 if not bike else 8.0), k); G["toes." + s] = G["foot." + s]
		pos = _fk(hp)
		var h: Vector3 = seat_cfg.get("hands", Vector3(0.17, 0.42, 0.46)); var c := Vector3(0, h.y, h.z); var off := Vector3(h.x * sg, 0, 0)
		if seat_cfg.get("wheel", true): off = Quaternion(Vector3(0, 0.35, 1).normalized(), -steer * 1.5) * off
		else: off = Quaternion(Vector3.UP, -steer * 0.45) * off
		_limb("upperarm." + s, "forearm." + s, "hand." + s, pos["upperarm." + s], hp + c + off, Vector3(sg * 0.7, -1.0, -0.25), k)
		var fr: Quaternion = G["forearm." + s] * C["forearm." + s].inverse(); G["hand." + s] = fr * rx(-8.0) * C["hand." + s]; G["fingers." + s] = fr * rz(-sg * 62.0) * C["fingers." + s]; G["tips." + s] = fr * rz(-sg * 128.0) * C["tips." + s]; G["thumb." + s] = G["hand." + s]
	return hp

func play_emote(n: String, secs := 3.0) -> void: emote = n; emote_t = secs
