class_name Person
extends Node3D
## A realistic rigged human. All motion is computed live from joint angles,
## with inverse kinematics for steering wheels, handlebars and pedals.

const DIR := "res://assets/models/characters/"
const SKINS := [Color(1.04, 0.85, 0.70), Color(0.97, 0.75, 0.58), Color(0.87, 0.64, 0.47), Color(0.75, 0.53, 0.38), Color(0.60, 0.41, 0.29), Color(0.46, 0.31, 0.22)]
const HAIRS := [Color(0.034, 0.027, 0.024), Color(0.06, 0.035, 0.022), Color(0.16, 0.08, 0.04), Color(0.30, 0.30, 0.31), Color(0.42, 0.24, 0.09)]
## what each garment covers
const COVER := {"tshirt": ["torso"], "shirt": ["torso", "upperarm"], "polo": ["torso"], "hoodie": ["torso", "upperarm"], "sweat": ["torso", "upperarm"], "tank": [], "trousers": ["torso", "thigh", "shin"], "jeans": ["torso", "thigh", "shin"], "shorts": ["torso"], "sarong": ["torso", "thigh"], "sneaker": ["foot"], "formal": ["foot"]}
static var _res := {}
static var _info := {}
static var MO := {}       ## looped motion capture cycles
var roll := 0.0
var _yaw0 := 0.0
var _lean := 0.0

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
var fit := 1.0        ## a little smaller in low vehicles so that the head clears the roof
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
var reach := {}       ## hands and feet that hold on to something: "hand.R": [place in the parent's space, weight]
var duck := 0.0       ## bends the back forward to clear a door frame
var clip := ""        ## a captured move that plays once, jump or leap
var clip_t := 0.0
var _model: Node3D

var foot_shadow: MeshInstance3D
func _ready() -> void:
	if not skel: build()

func build() -> void:
	if _model: _model.free()
	meshes.clear(); B.clear(); P.clear(); _order.clear()
	var sex: String = look.sex
	if not _res.has(sex): _res[sex] = load(DIR + sex + ".glb")
	if MO.is_empty():
		var src: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(DIR + "motion.json"))
		for k in src:
			var c: Dictionary = src[k]; var bones := {}
			for b in c.bones:
				var l: Array[Quaternion] = []
				for q in c.bones[b]: l.append(Quaternion(q[0], q[1], q[2], q[3]).normalized())
				bones[b] = l
			c.bones = bones; MO[k] = c
	if _info.is_empty(): _info = JSON.parse_string(FileAccess.get_file_as_string(DIR + "characters.json"))
	_model = _res[sex].instantiate(); _model.rotation.y = PI; add_child(_model)
	skel = _model.find_children("*", "Skeleton3D", true, false)[0]
	if not foot_shadow: foot_shadow = MeshInstance3D.new(); var sq := PlaneMesh.new(); sq.size = Vector2(0.75, 0.75); foot_shadow.mesh = sq; foot_shadow.material_override = Mats.contact(); foot_shadow.position.y = 0.012; foot_shadow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; foot_shadow.transparency = 0.35; add_child(foot_shadow)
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
	if look.top == "tank": hide = hide.filter(func(x): return x != "torso")
	var skin := ShaderMaterial.new(); skin.shader = load("res://shaders/skin.gdshader"); skin.set_shader_parameter("tex", load(DIR + "skin_%s.png" % look.sex)); skin.set_shader_parameter("noise_t", Mats.tex("noise")); skin.set_shader_parameter("tone", SKINS[int(look.skin)])
	var e := StandardMaterial3D.new(); e.albedo_texture = load(DIR + "eye_brown.png"); e.roughness = 0.12; e.metallic_specular = 0.45; e.albedo_color = Color(0.92, 0.88, 0.86); e.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	for n: String in meshes:
		var show := true
		var mat: Material = skin
		if n.begins_with("skin_"):
			show = not hide.has(n.substr(5))
		elif n == "eyes":
			mat = e
		elif n.begins_with("top_"):
			show = n == "top_" + String(look.top); mat = cloth(look.top_c, look.top_c2, int(look.top_p)); _wear(mat, look.get("top_w", {})); mat.set_shader_parameter("tank", 1.0 if n == "top_tank" else 0.0)
		elif n.begins_with("bot_"):
			show = n == "bot_" + String(look.bot); mat = cloth(look.bot_c, look.bot_c2, int(look.bot_p)); _wear(mat, look.get("bot_w", {}))
		elif n.begins_with("shoe_"):
			show = n == "shoe_" + String(look.shoe); mat = Mats.std(Color(look.shoe_c), 0.35 if look.shoe == "formal" else 0.7)
		elif n.begins_with("hair_"):
			show = n == "hair_short" or look.hairstyle == "long"
			var h := ShaderMaterial.new(); h.shader = load("res://shaders/hair.gdshader"); h.set_shader_parameter("color", HAIRS[int(look.hair)]); h.set_shader_parameter("solid", n == "hair_long"); mat = h
		meshes[n].visible = show; meshes[n].material_override = mat
	for a in _att: a.queue_free()
	_att.clear(); _props()

## artwork, trims and stripes of a branded garment
func _wear(m: ShaderMaterial, w: Dictionary) -> void:
	if w.is_empty(): return
	m.set_shader_parameter("trim_c", Color(w.get("trim", "ffffff")))
	for k in ["cuffs", "hem", "sleeve", "leg"]: m.set_shader_parameter(k, float(w.get(k, 0.0)))
	for k in ["f", "b"]:
		if w.has(k): m.set_shader_parameter("print_" + k, load("res://assets/brands/wear_%s.png" % w[k])); m.set_shader_parameter("has_" + k, 1.0)
	if w.has("w"): m.set_shader_parameter("print_w", float(w.w))
	if w.has("y"): m.set_shader_parameter("print_y", float(w.y))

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
	foot_shadow.visible = sit < 0.3 and is_inside_tree()
	if not skel: return
	lod_skip += 1
	var cam := get_viewport().get_camera_3d()
	if cam and not Config.shot:
		var d := cam.global_position.distance_squared_to(global_position)
		if d > 14400.0 and lod_skip % 6 or d > 2500.0 and lod_skip % 2: t += dt; phase += dt * speed / stride(speed); return
	_pose(dt)

var _stand := 0.0
const CYCLES := ["walk", "brisk", "jog", "run"]
## how much of standing, walk, brisk walk, jog and run is mixed at this speed
static func weights(v: float) -> Array:
	var o := [0.0, 0.0, 0.0, 0.0, 0.0]; var sp := [0.0, 1.36, 1.59, 2.68, 3.42]
	if v >= 3.42: o[4] = 1.0; return o
	for i in 4:
		if v < sp[i + 1]:
			var k: float = (v - sp[i]) / (sp[i + 1] - sp[i])
			if i != 1: k = k * k * (3.0 - 2.0 * k)
			o[i] = 1.0 - k; o[i + 1] = k; return o
	return o
static func stride(v: float) -> float:
	if MO.is_empty(): return 1.4
	var W := weights(v); var o: float = W[0] * 0.8
	for i in 4: o += W[i + 1] * float(MO[CYCLES[i]].stride)
	return maxf(0.55, o * (maxf(1.0, pow(v / 3.42, 0.6)) if v > 3.42 else 1.0))
static func bump(p: float, c: float, w: float) -> float:
	var d := fposmod(p - c + 0.5, 1.0) - 0.5
	return exp(-d * d / (2.0 * w * w))

func rx(a: float) -> Quaternion: return Quaternion(Vector3.RIGHT, deg_to_rad(a))
func ry(a: float) -> Quaternion: return Quaternion(Vector3.UP, deg_to_rad(a))
func rz(a: float) -> Quaternion: return Quaternion(Vector3.BACK, deg_to_rad(a))

func _pose(dt: float) -> void:
	_model.scale = Vector3.ONE * lerpf(1.0, fit, sit)
	if clip != "" and dt > 0.0: clip_t += dt; if clip_t >= float(MO[clip].dur): clip = ""
	t += dt; _v = lerpf(_v, speed, clampf(dt * 11.0, 0.0, 1.0)) if dt > 0.0 else speed
	var v := absf(_v); var W := weights(v); var walk: float = 1.0 - W[0]; var run: float = W[4] + W[3] * 0.55
	phase = fposmod(phase + dt * _v / stride(v), 1.0)
	var L := {}; var idl: float = W[0]; var breathe := sin(t * 1.5); var shift := sin(t * 0.31) * 0.7 + sin(t * 0.13 + 1.0) * 0.5
	# lean into turns like a real runner
	if dt > 0.0:
		var yr := wrapf(global_rotation.y - _yaw0, -PI, PI) / dt; _yaw0 = global_rotation.y; _lean = lerpf(_lean, clampf(yr * v * 1.5, -9.0, 9.0), clampf(dt * 5.0, 0.0, 1.0))
	# relaxed standing pose with weight moving from foot to foot
	L["hips"] = rz(shift * 1.6) * ry(shift * 2.0); L["spine"] = rz(-shift * 1.4) * rx(1.0 + breathe * 0.35); L["chest"] = rx(-1.5 - breathe * 0.9) * rz(-shift * 0.8); L["neck"] = rx(2.0); L["head"] = rx(-1.0 + sin(t * 0.7) * 1.0) * ry(sin(t * 0.37) * 6.0) * rz(shift * 0.8)
	for s in ["L", "R"]:
		var sg := 1.0 if s == "L" else -1.0; var load_ := clampf(sg * shift, 0.0, 1.0)
		L["thigh." + s] = rx(-1.5 - 5.0 * load_) * rz(sg * 2.2 - shift * 1.6) * ry(sg * 7.0); L["shin." + s] = rx(3.0 + 9.0 * load_); L["foot." + s] = rx(-1.5 - 4.0 * load_)
		L["shoulder." + s] = rz(sg * (-1.0 + breathe * 0.5)); L["upperarm." + s] = rx(2.0 + breathe * 0.6) * rz(sg * 7.0) * ry(sg * -16.0); L["forearm." + s] = rx(-15.0 + breathe * 0.8) * rz(sg * -4.0)
	# blend the captured cycles on top, all of them start on the left heel strike
	if walk > 0.002:
		for b in MO.walk.bones:
			var q := Quaternion.IDENTITY; var acc := 0.0
			for i in 4:
				var w: float = W[i + 1]
				if w <= 0.001: continue
				var c: Array = MO[CYCLES[i]].bones[b]; var n: int = c.size(); var f := phase * n; var k := int(f) % n; var r: Quaternion = c[k].slerp(c[(k + 1) % n], f - floorf(f))
				acc += w; q = r if acc == w else q.slerp(r, w / acc)
			L[b] = L.get(b, Quaternion.IDENTITY).slerp(q, walk)
		L["hips"] = rz(-_lean) * L["hips"]
	L["neck"] = L["neck"] * ry(head_yaw * 0.4); L["head"] = L["head"] * ry(head_yaw * 0.6) * rx(sin(t * 9.0) * talk * 2.5)
	for s in ["L", "R"]:
		var sg2 := 1.0 if s == "L" else -1.0
		L["hand." + s] = rx(-3.0); L["fingers." + s] = rz(-sg2 * lerpf(26.0, 58.0, run)); L["tips." + s] = rz(-sg2 * lerpf(34.0, 66.0, run)); L["thumb." + s] = rz(-sg2 * lerpf(12.0, 24.0, run))
		L["toes." + s] = rx(-22.0 * bump(fposmod(phase + (0.0 if s == "L" else 0.5), 1.0), 0.55 if run < 0.5 else 0.36, 0.06) * walk)
	var ck := 0.0
	if clip != "":   # jumps are captured from a real jump, eased in and out
		var c: Dictionary = MO[clip]; ck = smoothstep(0.0, 0.10, clip_t) * (1.0 - smoothstep(float(c.dur) - 0.24, float(c.dur), clip_t)); var f := clampf(clip_t / float(c.dur), 0.0, 0.9999) * (int(c.n) - 1); var i := int(f)
		for b in c.bones: L[b] = L.get(b, Quaternion.IDENTITY).slerp(c.bones[b][i].slerp(c.bones[b][i + 1], f - i), ck)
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
	hp.y -= low; var planted := hp.y
	if run > 0.01:   # the flight phase of a run comes from the captured hip height
		var bb: Array = MO.run.bob; var bf := phase * bb.size(); var bi := int(bf) % bb.size(); var lo_: float = bb.min(); hp.y = lerpf(hp.y, maxf(hp.y, _stand + (lerpf(bb[bi], bb[(bi + 1) % bb.size()], bf - floorf(bf)) - lo_) - 0.055), run)
	elif clip == "": _stand = lerpf(_stand, hp.y, 0.1) if _stand > 0.0 else hp.y
	if clip != "":
		var c2: Dictionary = MO[clip]; var u := clip_t / float(c2.dur); var f2 := clampf(u, 0.0, 0.9999) * (int(c2.n) - 1); var i2 := int(f2); var up: float = c2.up; var dn: float = c2.down
		var air := smoothstep(up - 0.05, up + 0.05, u) * (1.0 - smoothstep(dn - 0.05, dn + 0.05, u)); hp.y = lerpf(planted, maxf(planted, _stand + lerpf(c2.hip[i2], c2.hip[i2 + 1], f2 - i2)), air)
	var la: Array = MO.walk.lat; var lf := phase * la.size(); var li := int(lf) % la.size(); hp.x += lerpf(la[li], la[(li + 1) % la.size()], lf - floorf(lf)) * walk * (1.0 - run * 0.6) + shift * 0.012 * idl
	if duck > 0.001 and sit < 0.999: for q in ["spine", "chest", "neck", "head", "shoulder.L", "shoulder.R", "upperarm.L", "upperarm.R", "forearm.L", "forearm.R", "hand.L", "hand.R"]: G[q] = rx(duck * (14.0 if q == "spine" else 26.0)) * G[q]
	if sit > 0.001: hp = _sit_pose(hp)
	if not reach.is_empty(): _reach(hp)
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
	ln += duck * 0.55; var hp := stand.lerp(Vector3(0, 0.09, 0), k)
	var tr := {"hips": rx(rad_to_deg(ln) * 0.5 - (12.0 if not bike else 0.0)), "spine": rx(rad_to_deg(ln) * 0.8), "chest": rx(rad_to_deg(ln)), "neck": rx(rad_to_deg(ln) * 0.4), "head": rx(2.0) * ry(head_yaw + steer * -16.0)}
	for n in tr: G[n] = G[n].slerp(tr[n], k)
	var pos := _fk(hp)
	for s in ["L", "R"]:
		var sg := 1.0 if s == "L" else -1.0; G["shoulder." + s] = G["chest"]
		var f: Vector3 = seat_cfg.get("feet", Vector3(0.13, -0.32, 0.74)); f.x *= sg
		_limb("thigh." + s, "shin." + s, "foot." + s, pos["thigh." + s], hp + f, Vector3(sg * (0.35 if not bike else 0.55), 1.0, 0.6), k)
		G["foot." + s] = G["foot." + s].slerp(rx(-22.0 if not bike else 8.0), k); G["toes." + s] = G["foot." + s]
		pos = _fk(hp)
		var h: Vector3 = seat_cfg.get("hands", Vector3(0.17, 0.42, 0.46)); var c := Vector3(0, h.y, h.z); var off := Vector3(h.x * sg, 0, 0)
		if seat_cfg.get("idle", false): pass
		elif seat_cfg.get("wheel", true): off = Quaternion(Vector3(0, 0.45, 1).normalized(), -steer * 1.32) * off
		else: off = Quaternion(Vector3.UP, -steer * 0.45) * off
		_limb("upperarm." + s, "forearm." + s, "hand." + s, pos["upperarm." + s], hp + c + off, Vector3(sg * 0.7, -1.0, -0.25), k)
		var fr: Quaternion = G["forearm." + s] * C["forearm." + s].inverse(); G["hand." + s] = fr * rx(-8.0) * C["hand." + s]; G["fingers." + s] = fr * rz(-sg * 62.0) * C["fingers." + s]; G["tips." + s] = fr * rz(-sg * 128.0) * C["tips." + s]; G["thumb." + s] = G["hand." + s]
	return hp

## places hands and feet on real points: door handles, the ground, the floor of a vehicle
func _reach(hp: Vector3) -> void:
	var inv := transform.affine_inverse(); var sc := _model.scale.x
	for k: String in reach:
		var w: float = clampf(reach[k][1], 0.0, 1.0)
		if w <= 0.001: continue
		var p: Vector3 = inv * (reach[k][0] as Vector3); p = Vector3(-p.x, p.y, -p.z) / sc; var s := k.right(1); var sg := 1.0 if s == "L" else -1.0; var pos := _fk(hp)
		if k.begins_with("foot"):
			p.y += float(B["foot." + s].y); _limb("thigh." + s, "shin." + s, "foot." + s, pos["thigh." + s], p, Vector3(sg * 0.18, 0.35, 1.0), w); G["foot." + s] = G["foot." + s].slerp(ry(sg * 6.0), w); G["toes." + s] = G["foot." + s]
		else:
			_limb("upperarm." + s, "forearm." + s, "hand." + s, pos["upperarm." + s], p, Vector3(sg * 0.6, -1.0, -0.4), w); var fr: Quaternion = G["forearm." + s] * C["forearm." + s].inverse()
			G["hand." + s] = G["hand." + s].slerp(fr * C["hand." + s], w); G["fingers." + s] = G["fingers." + s].slerp(fr * rz(-sg * 40.0) * C["fingers." + s], w); G["tips." + s] = G["tips." + s].slerp(fr * rz(-sg * 85.0) * C["tips." + s], w); G["thumb." + s] = G["thumb." + s].slerp(G["hand." + s], w)
func jump(running := false) -> bool:
	if clip != "" or sit > 0.01: return false
	clip = "leap" if running else "jump"; clip_t = 0.0; return true
func play_emote(n: String, secs := 3.0) -> void: emote = n; emote_t = secs
