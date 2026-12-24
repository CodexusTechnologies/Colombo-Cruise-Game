class_name Preview
extends SubViewportContainer
## A small studio with its own light that shows a vehicle or character.
var vp: SubViewport
var pivot: Node3D
var cam: Camera3D
var item: Node3D
var spin := 0.35
var ring: MeshInstance3D
var auto := true
func _init() -> void:
	stretch = true; vp = SubViewport.new(); vp.own_world_3d = true; vp.msaa_3d = Viewport.MSAA_4X; vp.render_target_update_mode = SubViewport.UPDATE_WHEN_VISIBLE; add_child(vp); var we := WorldEnvironment.new(); var e := Environment.new(); e.background_mode = Environment.BG_COLOR; e.background_color = Color(0.022, 0.045, 0.115); var sk := Sky.new(); var pm := ProceduralSkyMaterial.new(); pm.sky_top_color = Color(0.55, 0.7, 0.95); pm.sky_horizon_color = Color(0.95, 0.75, 0.6); pm.ground_horizon_color = Color(0.3, 0.3, 0.4); pm.ground_bottom_color = Color(0.1, 0.12, 0.2); sk.sky_material = pm; e.sky = sk; e.ambient_light_source = Environment.AMBIENT_SOURCE_SKY; e.ambient_light_energy = 0.75; e.reflected_light_source = Environment.REFLECTION_SOURCE_SKY; e.tonemap_mode = Environment.TONE_MAPPER_AGX; e.tonemap_exposure = 1.1; we.environment = e; vp.add_child(we)
	var k := DirectionalLight3D.new(); k.rotation_degrees = Vector3(-38, -35, 0); k.light_energy = 1.3; k.shadow_enabled = true; k.directional_shadow_max_distance = 30.0; vp.add_child(k); var r := DirectionalLight3D.new(); r.rotation_degrees = Vector3(-15, 150, 0); r.light_color = Color(0.35, 0.8, 1.0); r.light_energy = 0.8; vp.add_child(r)
	var f := MeshInstance3D.new(); var pl := PlaneMesh.new(); pl.size = Vector2(22, 22); f.mesh = pl; var fm := Mats.std(Color(0.05, 0.08, 0.17), 0.22, 0.35); fm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; var gt := GradientTexture2D.new(); var gr := Gradient.new(); gr.colors = PackedColorArray([Color.WHITE, Color(1, 1, 1, 0.85), Color(1, 1, 1, 0)]); gr.offsets = PackedFloat32Array([0, 0.35, 0.95]); gt.gradient = gr; gt.fill = GradientTexture2D.FILL_RADIAL; gt.fill_from = Vector2(0.5, 0.5); gt.fill_to = Vector2(1.0, 0.5); fm.albedo_texture = gt; f.material_override = fm; vp.add_child(f)
	ring = MeshInstance3D.new(); var tm := TorusMesh.new(); tm.inner_radius = 0.985; tm.outer_radius = 1.0; tm.rings = 96; ring.mesh = tm; ring.position.y = 0.01; ring.material_override = Mats.glow(Color(0.13, 0.80, 1.0), 2.4); vp.add_child(ring); e.glow_enabled = true; e.glow_intensity = 0.5; e.ssr_enabled = false
	pivot = Node3D.new(); vp.add_child(pivot); cam = Camera3D.new(); vp.add_child(cam); gui_input.connect(func(ev): if ev is InputEventMouseMotion and ev.button_mask & 1: pivot.rotation.y += ev.relative.x * 0.01; auto = false)
func show_vehicle(id: String, spec := {}) -> void: _put(Vehicle.new().setup(id, spec)); item.remote = true; var s: Array = item.info.size; var d := maxf(s[2] * 1.22, 3.6); cam.fov = 40; cam.position = Vector3(0, s[1] * 0.95 + d * 0.12, d); cam.look_at_from_position(cam.position, Vector3(0, s[1] * 0.42, 0)); pivot.rotation.y = 2.5; ring.scale = Vector3.ONE * maxf(2.0, s[2] * 0.62); ring.scale.y = 1.0
func show_person(look: Dictionary) -> void:
	if item is Person and item.look.sex == look.sex: item.look = look; item.dress(); return
	var p := Person.new(); p.look = look; _put(p); cam.fov = 30; cam.position = Vector3(0, 1.15, 3.9); cam.look_at_from_position(cam.position, Vector3(0, 0.92, 0)); pivot.rotation.y = PI; ring.scale = Vector3(0.62, 1.0, 0.62)
func _put(n: Node3D) -> void:
	if item: item.queue_free()
	item = n; pivot.add_child(n)
func _process(dt: float) -> void: if auto and is_visible_in_tree(): pivot.rotation.y += dt * spin
