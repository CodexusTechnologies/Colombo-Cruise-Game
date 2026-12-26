class_name Stores
## Dresses each flagship store: brand colours, logo signs, digital walls, posters,
## products, mannequins, staff and display vehicles.

## accent, logo, sign colour behind the logo, wide artwork range, portrait artwork list
const B := {
	"vehicle_center": ["5a52ff", "motors", [0, 5], [17, 18, 19]], "customization_center": ["8a7bff", "motors", [0, 5], [17, 18, 19]],
	"clothing_center": ["f4f4f4", "vagrona", [5, 7], [0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10]], "property_center": ["4a5cff", "estates", [31, 1], []], "codexus": ["00c8ff", "codexus", [30, 1], [23]],
	"electronics": ["ffe600", "electronics", [20, 2], [20]], "ewowe": ["9fd8ff", "ewowe", [17, 3], [20]], "flaventia": ["d8ff00", "flaventia", [12, 5], [12, 13, 14, 15, 16]],
	"agro": ["f2e200", "agro", [22, 2], []], "publications": ["ffd400", "publications", [24, 2], []], "xivix": ["9a4dff", "xivix", [28, 2], [21]], "adlab": ["ff2a22", "adlab", [26, 2], [22]]}
const SIZE := {"vehicle_center": [40.0, 24.0], "property_center": [34.0, 22.0], "codexus": [34.0, 22.0], "clothing_center": [34.0, 22.0], "customization_center": [38.0, 24.0], "electronics": [32.0, 22.0], "ewowe": [34.0, 22.0], "flaventia": [32.0, 22.0], "agro": [32.0, 22.0], "publications": [32.0, 22.0], "xivix": [36.0, 24.0], "adlab": [32.0, 22.0]}
static var live := {}   # node, people and vehicles by store

static func brand(id: String) -> Array: return B.get(id, B.codexus)
static func over(id: String) -> Dictionary:
	var c := Color(brand(id)[0]); return {"accent": Mats.std(c * 0.8, 0.35), "accent_glow": Mats.glow(c, 1.7)}

## flat picture facing +Z. art: material, uv rectangle and playlist data
static func pane(par: Node3D, at: Vector3, yaw: float, w: float, h: float, mat: Material, uv := Rect2(0, 0, 1, 1), list := Vector2.ZERO, far := 0.0) -> MeshInstance3D:
	var a := []; a.resize(Mesh.ARRAY_MAX); a[Mesh.ARRAY_VERTEX] = PackedVector3Array([Vector3(-w / 2, -h / 2, 0), Vector3(-w / 2, h / 2, 0), Vector3(w / 2, h / 2, 0), Vector3(w / 2, -h / 2, 0)]); a[Mesh.ARRAY_NORMAL] = PackedVector3Array([Vector3.BACK, Vector3.BACK, Vector3.BACK, Vector3.BACK])
	a[Mesh.ARRAY_TEX_UV] = PackedVector2Array([Vector2(uv.position.x, uv.end.y), uv.position, Vector2(uv.end.x, uv.position.y), uv.end]); a[Mesh.ARRAY_TEX_UV2] = PackedVector2Array([list, list, list, list]); a[Mesh.ARRAY_INDEX] = PackedInt32Array([0, 1, 2, 0, 2, 3])
	var m := ArrayMesh.new(); m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a); var mi := MeshInstance3D.new(); mi.mesh = m; mi.material_override = mat; mi.position = at; mi.rotation.y = yaw; mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; par.add_child(mi); if far > 0.0: mi.visibility_range_end = far
	return mi
static func frame(par: Node3D, at: Vector3, yaw: float, w: float, h: float) -> void:
	var m := MeshInstance3D.new(); var b := BoxMesh.new(); b.size = Vector3(w + 0.16, h + 0.16, 0.12); m.mesh = b; m.material_override = Mats.get_mat("panel_dark"); par.add_child(m); m.rotation.y = yaw; m.position = at - Vector3(sin(yaw), 0, cos(yaw)) * 0.075; m.visibility_range_end = 260.0
static func screen(par: Node3D, at: Vector3, yaw: float, w: float, list: Array, seed_v := 0.0, tall := false, far := 260.0) -> void:
	var h := w * (1.5 if tall else 0.5); frame(par, at, yaw, w, h); pane(par, at, yaw, w, h, Mats.ads(tall), Rect2(0, 0, 1, 1), Vector2(list[0], list[1] + fposmod(seed_v, 0.98)), far)
static func poster(par: Node3D, at: Vector3, yaw: float, w: float, cell: int) -> void: screen(par, at, yaw, w, [cell, 1], 0.1, true, 90.0)

static func dress(g: Node3D, id: String) -> void:
	var b := brand(id); var w: float = SIZE[id][0]; var d: float = SIZE[id][1]; var f := d / 2; var zf := f + 1.84; var ym := 7.55
	Mats.apply(g, over(id))
	# the digital wall and the logo
	screen(g, Vector3(w * 0.225, ym, zf + 0.06), 0.0, minf(w * 0.46, 9.6), b[2], 0.31, false, 900.0)
	var t: Texture2D = load("res://assets/brands/logo_%s.png" % b[1]); var r := t.get_size(); var lw := minf(w * 0.40, 4.3 * r.x / r.y); var lh := lw * r.y / r.x
	if b[1] in ["codexus", "motors", "agro", "publications", "estates"]: var bk := MeshInstance3D.new(); var bm := BoxMesh.new(); bm.size = Vector3(lw + 0.9, lh + 0.7, 0.1); bk.mesh = bm; bk.material_override = Mats.std(Color("3f5fa8"), 0.4) if b[1] == "codexus" else Mats.get_mat("panel_dark"); bk.position = Vector3(-w * 0.25, ym, zf + 0.02); g.add_child(bk)
	if b[1] == "codexus": pass
	pane(g, Vector3(-w * 0.25, ym, zf + 0.12), 0.0, lw, lh, Mats.art("logo_%s.png" % b[1], 0.55, true), Rect2(0, 0, 1, 1), Vector2.ZERO, 900.0)
	# back wall, side walls
	screen(g, Vector3(0, 3.02, -f + 0.36), 0.0, 5.6, b[2], 0.72, false, 110.0)
	var tl: Array = b[3]; var n := 0
	for sx: float in [-1.0, 1.0]:
		var yaw := -sx * PI / 2; var x: float = sx * (w / 2 - 0.36)
		if id in ["electronics", "ewowe"]:
			for z in [-5.6, -2.2, 1.2]: screen(g, Vector3(x, 2.5, z), yaw, 2.8, [17, 3], z * 0.07 + sx * 0.2 + 0.5, false, 90.0)
		elif id == "clothing_center":
			for z in [-7.6, -4.7, -1.8, 1.1]: poster(g, Vector3(x, 2.75, z), yaw, 1.9, tl[n % tl.size()]); n += 1
		elif id not in ["flaventia", "agro"]: screen(g, Vector3(x, 2.6, -2.5), yaw, 5.0, b[2], 0.2 + sx * 0.1, false, 90.0)
		# light box posters on the back wall
		for k in 2:
			if tl.size(): poster(g, Vector3(sx * (5.0 + k * 3.0), 2.75, -f + 0.36), 0.0, 1.9, tl[n % tl.size()]); n += 1
	# double sided digital totem by the pavement
	var tx := w / 2 + 1.6; var tz := f + 5.2; frame(g, Vector3(tx, 1.9, tz + 0.075), 0.0, 1.5, 3.2)
	for q in [0.0, PI]:
		if tl.size(): pane(g, Vector3(tx, 2.1, tz + 0.075 * (1 if q == 0.0 else -1)), q, 1.44, 2.16, Mats.ads(true), Rect2(0, 0, 1, 1), Vector2(tl[0], mini(tl.size(), 11) + 0.4), 160.0)
		else: pane(g, Vector3(tx, 2.1, tz + 0.075 * (1 if q == 0.0 else -1)), q, 1.44, 0.72, Mats.ads(false), Rect2(0, 0, 1, 1), Vector2(b[2][0], b[2][1] + 0.4), 160.0)
	if id == "flaventia": _juice(g, w, f)
	for i in 3:
		var ol := OmniLight3D.new(); ol.position = Vector3((i - 1) * w * 0.3, 3.7, 1.0); ol.omni_range = 13.0; ol.light_energy = 1.0; ol.light_specular = 0.05; ol.omni_attenuation = 0.8; ol.light_color = Color(1.0, 0.96, 0.9); ol.distance_fade_enabled = true; ol.distance_fade_begin = 90.0; ol.distance_fade_length = 20.0; g.add_child(ol)
	var fr := OmniLight3D.new(); fr.position = Vector3(0, 6.0, zf + 5.0); fr.omni_range = 16.0; fr.light_energy = 0.9; fr.light_specular = 0.05; fr.light_color = Color(b[0]).lerp(Color.WHITE, 0.5); fr.distance_fade_enabled = true; fr.distance_fade_begin = 90.0; g.add_child(fr); fr.add_to_group("night_light")

## real product pictures on the shelves and two big standees outside
static func _juice(g: Node3D, w: float, f: float) -> void:
	for p in range(1, 13):
		var t: Texture2D = load("res://assets/brands/product_%d.png" % p); var r := t.get_size(); var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; var q := QuadMesh.new(); var can := p > 6; var hh := 0.42 if can else 0.40; q.size = Vector2(hh * r.x / r.y, hh); mm.mesh = q; var l := []
		for sx: float in [-1.0, 1.0]:
			for lv in 4:
				var n := 50 if can else 32
				if can == (lv == 0): continue
				for slot in n: if (slot / 2 + lv * 2) % 6 == (p - 1) % 6: l.append(Transform3D(Basis(Vector3.UP, -sx * PI / 2), Vector3(sx * (w / 2 - 1.66 + 0.012 * (slot % 2)), [0.53, 1.18, 1.83, 2.38][lv] + hh / 2, -5.3 + (slot + 0.5) * 8.6 / n)))
			if can: for i in 2: l.append(Transform3D(Basis.IDENTITY, Vector3(sx * 6.0 - 1.35 + ((p - 7) * 0.5) + 0.05, 1.42 if i else 1.12, 2.0 + (0.25 if i else 0.55))))
		mm.instance_count = l.size(); for i in l.size(): mm.set_instance_transform(i, l[i])
		var mi := MultiMeshInstance3D.new(); mi.multimesh = mm; mi.material_override = Mats.art("product_%d.png" % p, 0.18, true); mi.visibility_range_end = 70.0; g.add_child(mi)
	for q in [[7, -w / 2 - 1.5], [9, -w / 2 - 0.1]]:
		var st := pane(g, Vector3(q[1], 1.5, f + 5.0), 0.18, 1.12, 2.7, Mats.art("product_%d.png" % q[0], 0.25, true), Rect2(0, 0, 1, 1), Vector2.ZERO, 260.0); st.rotation.y = 0.18
		var bk := pane(g, st.position, PI + 0.18, 1.12, 2.7, st.material_override, Rect2(0, 0, 1, 1), Vector2.ZERO, 260.0); bk.name = "back"

## people and vehicles appear only while someone is near
static func tick(nodes: Dictionary, focus: Vector3, root: Node3D) -> void:
	for id in B:
		if not nodes.has(id): continue
		var g: Node3D = nodes[id]; var d := Vector2(g.global_position.x - focus.x, g.global_position.z - focus.z).length(); var on := live.has(id) and is_instance_valid(live[id])
		if d < 75.0 and not on: live[id] = _crew(g, id); return
		if d > 120.0 and on: live[id].queue_free(); live.erase(id)
static func _crew(g: Node3D, id: String) -> Node3D:
	var r := Node3D.new(); g.add_child(r); var w: float = SIZE[id][0]; var f: float = SIZE[id][1] / 2
	var man := func(top: String, bot: String, sex: String, at: Vector3, yaw: float, still: bool, k: int):
		var p := Person.new(); var l := Profile.look(); l.merge({"sex": sex, "hairstyle": "long" if sex == "female" else "short", "skin": 2 + k % 3, "hair": 0, "top": top, "bot": bot, "hat": "none_hat", "glass": "none_glass", "bag": "none_bag", "bot_c": "14213d", "top_c": "14213d"}, true); p.look = Profile.resolve(l); r.add_child(p); p.position = at; p.rotation.y = yaw
		if still: p._pose(0.0); p.set_process(false)
	match id:
		"clothing_center":
			var k := 0; for q in [["v_jersey", "v_wash", "female"], ["v_dark", "trousers", "male"], ["v_script", "jeans", "female"], ["v_pinstripe", "v_linen", "male"], ["v_college", "v_wash", "female"], ["v_polo", "v_linen", "male"]]: man.call(q[0], q[1], q[2], Vector3([-13.2, -9.4, -5.6, 5.6, 9.4, 13.2][k], 0.36, f - 2.2), PI + [0.3, 0.1, -0.1, 0.1, -0.1, -0.3][k], true, k); k += 1
		"vehicle_center":
			var k := 0; for q in [["comet", {"paint": "c8102e", "finish": 0, "rim": "151619"}, 0.6], ["nelum_e", {"paint": "f4f4f0", "finish": 3, "rim": "9ea3aa"}, -0.4], ["royale", {"paint": "0b0c0f", "finish": 1, "rim": "f0f0f0"}, 0.5]]: _car(r, q[0], q[1], Vector3([-12.5, 0.0, 12.5][k], 0.33, 0.5), PI + q[2]); k += 1
		"customization_center": _car(r, "tharu", {"paint": "f2a900", "finish": 0, "rim": "151619"}, Vector3(-12, 0.28, 1), PI); _car(r, "yala", {"paint": "0e5e4a", "finish": 2, "rim": "b08a3e"}, Vector3(12, 0.28, 1), PI)
	man.call("v_polo" if id != "clothing_center" else "v_bloom", "trousers", "female" if id.length() % 2 else "male", Vector3(0.9, 0.19, -f + 1.9), PI, false, id.length()); return r
static func _car(r: Node3D, id: String, spec: Dictionary, at: Vector3, yaw: float) -> void:
	var v := Vehicle.new().setup(id, spec); v.remote = true; r.add_child(v); v.position = at; v.rotation.y = yaw; v.set_process(false); v.set_physics_process(false); v.reset_physics_interpolation()
	if "vis" in v and v.vis: v.vis.transform = Transform3D()
