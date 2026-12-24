class_name Preview
extends SubViewportContainer
## A small studio with its own light that shows a vehicle or character.
var vp: SubViewport
var pivot: Node3D
var cam: Camera3D
var item: Node3D
var spin := 0.35
var auto := true
func _init() -> void:
	stretch = true; vp = SubViewport.new(); vp.own_world_3d = true; vp.msaa_3d = Viewport.MSAA_4X; vp.render_target_update_mode = SubViewport.UPDATE_WHEN_VISIBLE; add_child(vp); var we := WorldEnvironment.new(); var e := Environment.new(); e.background_mode = Environment.BG_COLOR; e.background_color = Color(0.022, 0.045, 0.115); var sk := Sky.new(); var pm := ProceduralSkyMaterial.new(); pm.sky_top_color = Color(0.55, 0.7, 0.95); pm.sky_horizon_color = Color(0.95, 0.75, 0.6); pm.ground_horizon_color = Color(0.3, 0.3, 0.4); pm.ground_bottom_color = Color(0.1, 0.12, 0.2); sk.sky_material = pm; e.sky = sk; e.ambient_light_source = Environment.AMBIENT_SOURCE_SKY; e.ambient_light_energy = 0.75; e.reflected_light_source = Environment.REFLECTION_SOURCE_SKY; e.tonemap_mode = Environment.TONE_MAPPER_AGX; e.tonemap_exposure = 1.1; we.environment = e; vp.add_child(we)
	var k := DirectionalLight3D.new(); k.rotation_degrees = Vector3(-38, -35, 0); k.light_energy = 1.3; k.shadow_enabled = true; k.directional_shadow_max_distance = 30.0; vp.add_child(k); var r := DirectionalLight3D.new(); r.rotation_degrees = Vector3(-15, 150, 0); r.light_color = Color(0.35, 0.8, 1.0); r.light_energy = 0.8; vp.add_child(r)
	var f := MeshInstance3D.new(); var cy := CylinderMesh.new(); cy.top_radius = 3.6; cy.bottom_radius = 3.6; cy.height = 0.1; cy.radial_segments = 80; f.mesh = cy; f.position.y = -0.05; f.material_override = Mats.std(Color(0.03, 0.05, 0.12), 0.3, 0.2); vp.add_child(f)
	pivot = Node3D.new(); vp.add_child(pivot); cam = Camera3D.new(); vp.add_child(cam); gui_input.connect(func(ev): if ev is InputEventMouseMotion and ev.button_mask & 1: pivot.rotation.y += ev.relative.x * 0.01; auto = false)
func show_vehicle(id: String, spec := {}) -> void: _put(Vehicle.new().setup(id, spec)); item.remote = true; var s: Array = item.info.size; var d := maxf(s[2] * 1.22, 3.6); cam.fov = 40; cam.position = Vector3(0, s[1] * 0.95 + d * 0.12, d); cam.look_at_from_position(cam.position, Vector3(0, s[1] * 0.42, 0)); pivot.rotation.y = 2.5
func show_person(look: Dictionary) -> void:
	if item is Person and item.look.sex == look.sex: item.look = look; item.dress(); return
	var p := Person.new(); p.look = look; _put(p); cam.fov = 30; cam.position = Vector3(0, 1.15, 3.9); cam.look_at_from_position(cam.position, Vector3(0, 0.92, 0)); pivot.rotation.y = PI
func _put(n: Node3D) -> void:
	if item: item.queue_free()
	item = n; pivot.add_child(n)
func _process(dt: float) -> void: if auto and is_visible_in_tree(): pivot.rotation.y += dt * spin
