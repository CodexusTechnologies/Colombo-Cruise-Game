class_name Grass
extends Node3D
## Blades of grass that grow around the camera on lawns and in the parks.
const CELL := 9.0
var cells := {}
var mat: ShaderMaterial
var mesh: ArrayMesh
var _t := 0.0
func _ready() -> void:
	mat = ShaderMaterial.new(); mat.shader = load("res://shaders/grass.gdshader"); mat.set_shader_parameter("noise_t", Mats.tex("noise")); var rg := RandomNumberGenerator.new(); rg.seed = 3; var v := PackedVector3Array(); var n := PackedVector3Array(); var u := PackedVector2Array()
	for i in 9:
		var a := rg.randf() * TAU; var c := Vector3(rg.randf_range(-0.22, 0.22), 0, rg.randf_range(-0.22, 0.22)); var s := Vector3(cos(a), 0, sin(a)); var f := Vector3(-s.z, 0, s.x); var h := rg.randf_range(0.10, 0.24); var w := rg.randf_range(0.006, 0.011); var bend := rg.randf_range(0.02, 0.10)
		var p := [c - s * w, c + s * w, c - s * w * 0.7 + f * bend * 0.35 + Vector3.UP * h * 0.55, c + s * w * 0.7 + f * bend * 0.35 + Vector3.UP * h * 0.55, c + f * bend + Vector3.UP * h]; var nn := (Vector3.UP * 1.6 + f * 0.4).normalized()
		for q in [0, 2, 1, 1, 2, 3, 2, 4, 3]: v.append(p[q]); n.append(nn); u.append(Vector2(i / 9.0, [0.0, 0.0, 0.55, 0.55, 1.0][q]))
	var a2 := []; a2.resize(Mesh.ARRAY_MAX); a2[Mesh.ARRAY_VERTEX] = v; a2[Mesh.ARRAY_NORMAL] = n; a2[Mesh.ARRAY_TEX_UV] = u; mesh = ArrayMesh.new(); mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a2); mesh.surface_set_material(0, mat)
func tick(focus: Vector3, all := false) -> void:
	var R: float = [0.0, 26.0, 42.0, 62.0][Config.q()]; mat.set_shader_parameter("reach", R)
	if R <= 0.0:
		for k in cells: if cells[k]: cells[k].queue_free()
		cells.clear(); return
	var ci := int(floorf(focus.x / CELL)); var cj := int(floorf(focus.z / CELL)); var m := int(ceilf(R / CELL)); var made := 0
	for k: Vector2i in cells.keys():
		if maxi(absi(k.x - ci), absi(k.y - cj)) > m + 1:
			if cells[k]: cells[k].queue_free()
			cells.erase(k)
	for ring in m + 1:
		for i in range(-ring, ring + 1):
			for j in range(-ring, ring + 1):
				if maxi(absi(i), absi(j)) != ring: continue
				var k := Vector2i(ci + i, cj + j)
				if cells.has(k): continue
				cells[k] = _grow(k); if cells[k]: made += 1
				if made > 7 and not all: return
func _grow(k: Vector2i) -> MultiMeshInstance3D:
	var rg := RandomNumberGenerator.new(); rg.seed = hash(k); var l := []; var n: int = [0, 300, 620, 1000][Config.q()]; var marks: Array = City.meta.landmarks.filter(func(q): return Vector2(q.x - k.x * CELL, q.z - k.y * CELL).length() < maxf(q.w, q.d) + 24.0); var shop: Array = City.meta.shops.filter(func(q): return Vector2(q.x - k.x * CELL, q.z - k.y * CELL).length() < 42.0)
	var pool: Dictionary = City.meta.landmarks.filter(func(q): return q.id == "park_buddha")[0]   ## no blades on the walks round the reflecting pool
	for i in n:
		var x := (k.x + rg.randf()) * CELL; var z := (k.y + rg.randf()) * CELL
		if absf(x - pool.x) < 11.5 and z > pool.z and z < pool.z + 101.0: continue
		if marks.any(func(e): var p := Vector2(x - e.x, z - e.z).rotated(deg_to_rad(e.rot)); return absf(p.x) < e.w * 0.5 + 8.5 and absf(p.y) < e.d * 0.5 + 12.5): continue
		var q := City.surface(x, z)
		if q == 4 or q == 3 and rg.randf() < 0.34 and City.surface(x + 1.2, z) == 3 and City.surface(x - 1.2, z) == 3 and City.surface(x, z + 1.2) == 3 and City.surface(x, z - 1.2) == 3 and not shop.any(func(e): return Vector2(e.x - x, e.z - z).length() < 27.0): l.append(Transform3D(Basis(Vector3.UP, rg.randf() * TAU).scaled(Vector3(1, rg.randf_range(0.65, 1.35), 1)), Vector3(x, 0.09, z)))
	if l.is_empty(): return null
	var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.mesh = mesh; mm.instance_count = l.size()
	for i in l.size(): mm.set_instance_transform(i, l[i])
	var mi := MultiMeshInstance3D.new(); mi.multimesh = mm; mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(mi); return mi
