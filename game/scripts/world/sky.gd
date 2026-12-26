class_name DaySky
extends Node3D
## Sun, moon, sky, fog, exposure and weather. One value, the hour, drives it all.

var hour := 8.0
var rain := 0.0
var rain_goal := 0.0
var cover := 0.4
var cover_goal := 0.4
var speed := 1.0
var paused := false
var env: Environment
var sun: DirectionalLight3D
var moon: DirectionalLight3D
var sm: ShaderMaterial
var drops: GPUParticles3D
var splash: GPUParticles3D
var roof: GPUParticlesCollisionHeightField3D
var lens: ColorRect
var soak := 0.0          ## how wet the lens is
var indoor := false     ## no rain falls inside a home
var night := 0.0
var _w := 0.0
var _rng := RandomNumberGenerator.new()

func _ready() -> void:
	var we := WorldEnvironment.new(); env = Environment.new(); we.environment = env; add_child(we)
	var sky := Sky.new(); sm = ShaderMaterial.new(); sm.shader = load("res://shaders/sky.gdshader"); sm.set_shader_parameter("noise_t", Mats.tex("noise")); sky.sky_material = sm; sky.process_mode = Sky.PROCESS_MODE_REALTIME; sky.radiance_size = Sky.RADIANCE_SIZE_256
	env.background_mode = Environment.BG_SKY; env.sky = sky; env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY; env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.tonemap_mode = Environment.TONE_MAPPER_AGX; env.tonemap_white = 6.0
	env.glow_enabled = true; env.glow_intensity = 0.42; env.glow_bloom = 0.04; env.glow_hdr_threshold = 1.25; env.glow_hdr_luminance_cap = 3.0; env.glow_blend_mode = Environment.GLOW_BLEND_MODE_SOFTLIGHT if false else Environment.GLOW_BLEND_MODE_ADDITIVE
	env.fog_enabled = true; env.fog_mode = Environment.FOG_MODE_EXPONENTIAL; env.fog_aerial_perspective = 0.55; env.fog_sky_affect = 0.0
	env.adjustment_enabled = true; env.adjustment_saturation = 1.08; env.adjustment_contrast = 1.12; env.adjustment_brightness = 1.03
	sun = DirectionalLight3D.new(); sun.shadow_enabled = true; sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS; sun.light_angular_distance = 0.5; sun.light_specular = 0.30; sun.shadow_blur = 1.2; add_child(sun)
	moon = DirectionalLight3D.new(); moon.light_color = Color(0.55, 0.68, 1.0); moon.shadow_enabled = false; add_child(moon)
	drops = GPUParticles3D.new(); drops.amount = 9000 if not Config.is_mobile else 2200; drops.lifetime = 1.0; drops.visibility_aabb = AABB(Vector3(-30, -24, -30), Vector3(60, 40, 60)); drops.emitting = false; drops.local_coords = false; drops.fixed_fps = 0; drops.interpolate = false; drops.preprocess = 0.8; drops.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var pm := ParticleProcessMaterial.new(); pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX; pm.emission_box_extents = Vector3(17, 1.5, 17); pm.direction = Vector3(0.09, -1, 0.03); pm.spread = 0.6; pm.initial_velocity_min = 13.0; pm.initial_velocity_max = 17.0; pm.gravity = Vector3.ZERO; pm.collision_mode = ParticleProcessMaterial.COLLISION_HIDE_ON_CONTACT; drops.process_material = pm; drops.collision_base_size = 0.02
	var q := QuadMesh.new(); q.size = Vector2.ONE; var dm := ShaderMaterial.new(); dm.shader = load("res://shaders/rain.gdshader"); q.material = dm; drops.draw_pass_1 = q; add_child(drops)
	splash = GPUParticles3D.new(); splash.amount = 1500 if not Config.is_mobile else 350; splash.lifetime = 0.32; splash.randomness = 1.0; splash.visibility_aabb = AABB(Vector3(-18, -4, -18), Vector3(36, 8, 36)); splash.emitting = false; splash.local_coords = false; splash.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var sp := ParticleProcessMaterial.new(); sp.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX; sp.emission_box_extents = Vector3(13, 0.0, 13); sp.gravity = Vector3.ZERO; sp.initial_velocity_min = 0.0; sp.initial_velocity_max = 0.0; sp.scale_min = 0.6; sp.scale_max = 1.3; splash.process_material = sp
	var sq := QuadMesh.new(); sq.size = Vector2(0.16, 0.09); sq.center_offset = Vector3(0, 0.045, 0); var smt := ShaderMaterial.new(); smt.shader = load("res://shaders/splash.gdshader"); sq.material = smt; splash.draw_pass_1 = sq; add_child(splash)
	roof = GPUParticlesCollisionHeightField3D.new(); roof.size = Vector3(40, 26, 40); roof.resolution = GPUParticlesCollisionHeightField3D.RESOLUTION_512; roof.update_mode = GPUParticlesCollisionHeightField3D.UPDATE_MODE_WHEN_MOVED; add_child(roof)
	var cl := CanvasLayer.new(); cl.layer = -1; add_child(cl); lens = ColorRect.new(); lens.set_anchors_preset(Control.PRESET_FULL_RECT); lens.mouse_filter = Control.MOUSE_FILTER_IGNORE; var lm := ShaderMaterial.new(); lm.shader = load("res://shaders/lens.gdshader"); lens.material = lm; lens.visible = false; cl.add_child(lens)
	quality(); Config.changed.connect(quality); _rng.randomize(); update(0.0)

func quality() -> void:
	var q := Config.q()
	env.ssao_enabled = q >= 1 and not Config.is_mobile; env.ssao_intensity = 2.2; env.ssao_radius = 1.2
	env.ssil_enabled = q >= 2 and not Config.is_mobile; env.ssil_radius = 4.0; env.ssil_intensity = 1.1; env.ssr_enabled = q >= 2 and not Config.is_mobile; env.ssr_max_steps = 40 if q == 2 else 64; env.ssr_fade_out = 2.5
	env.sdfgi_enabled = q >= 3 and not Config.shot; env.volumetric_fog_enabled = q >= 3; env.volumetric_fog_density = 0.004; env.volumetric_fog_length = 120.0
	env.glow_enabled = q >= 0
	sun.directional_shadow_max_distance = [90.0, 160.0, 260.0, 380.0][q]; sun.directional_shadow_split_1 = 0.06; sun.directional_shadow_split_2 = 0.16; sun.directional_shadow_split_3 = 0.42

func sun_vec(h: float) -> Vector3:
	# close to the equator the sun rises due east, climbs overhead and sets in the sea
	var a := (h - 6.0) / 12.0 * PI
	return Vector3(cos(a), sin(a) * 0.97, 0.22 + 0.05 * sin(a)).normalized()

func update(dt: float) -> void:
	if not paused: hour = fposmod(hour + dt * 24.0 / (float(Config.data.clock) * 60.0) * speed, 24.0)
	var s := sun_vec(hour); var h := s.y
	var day := smoothstep(-0.06, 0.25, h); var dusk := exp(-pow((h - 0.05) / 0.16, 2.0)); night = 1.0 - smoothstep(-0.05, 0.14, h)
	rain = move_toward(rain, rain_goal, dt * 0.06); cover = move_toward(cover, maxf(cover_goal, rain_goal * 0.95), dt * 0.05); Sfx.wet = rain
	RenderingServer.global_shader_parameter_set("night", night); Vehicle.nightness = maxf(night, rain * 0.4); RenderingServer.global_shader_parameter_set("wet", smoothstep(0.02, 0.6, rain)); RenderingServer.global_shader_parameter_set("wind", 0.35 + rain * 0.8)
	sm.set_shader_parameter("sun_dir", s); sm.set_shader_parameter("cover", cover); sm.set_shader_parameter("storm", rain)
	sun.look_at_from_position(Vector3.ZERO, -s, Vector3(0, 0, 1)); sun.light_color = Color(1.0, 0.95, 0.87).lerp(Color(1.0, 0.55, 0.26), clampf(dusk * 1.05, 0.0, 1.0)); sun.light_energy = 2.25 * smoothstep(-0.03, 0.16, h) * (1.0 - rain * 0.8) * lerpf(1.0, 0.55, smoothstep(0.55, 0.95, cover)); sun.visible = h > -0.04
	moon.look_at_from_position(Vector3.ZERO, Vector3(s.x, -maxf(0.5, -s.y), s.z - 0.35), Vector3(0, 0, 1)); moon.light_energy = 0.30 * night * (1.0 - rain * 0.7); moon.visible = night > 0.02
	env.ambient_light_energy = lerpf(3.2, 0.74, day); env.background_energy_multiplier = 1.0
	if indoor: env.ambient_light_energy *= 0.62
	env.tonemap_exposure = lerpf(1.5, 0.92, day) + dusk * 0.12
	env.fog_density = lerpf(0.00042, 0.0003, day) + rain * 0.0042; env.fog_light_color = Color(0.05, 0.07, 0.13).lerp(Color(0.62, 0.74, 0.84), day).lerp(Color(0.95, 0.55, 0.36), dusk * 0.7); env.fog_light_energy = 0.9; env.fog_sun_scatter = 0.25 * day + 0.25 * dusk
	var on := rain > 0.08 and not indoor; drops.emitting = on; drops.visible = rain > 0.04 and not indoor; drops.amount_ratio = clampf(rain * 1.1, 0.05, 1.0); splash.emitting = on; splash.visible = drops.visible; splash.amount_ratio = drops.amount_ratio; roof.visible = drops.visible
	sun.light_angular_distance = 0.0 if indoor else 0.5; sun.shadow_blur = 0.7 if indoor else 1.2; sun.shadow_normal_bias = 3.0 if indoor else 2.0; sun.shadow_bias = 0.16 if indoor else 0.1
	env.volumetric_fog_density = 0.004 + rain * 0.02
	var c := get_viewport().get_camera_3d()
	if not c or not drops.visible: soak = 0.0; lens.visible = false; return
	var f := -c.global_basis.z; f.y = 0.0; f = f.normalized() * 7.0; var p := c.global_position; var step := Vector3(snappedf(p.x + f.x, 4.0), 0, snappedf(p.z + f.z, 4.0)); drops.global_position = Vector3(p.x + f.x, p.y + 10.0, p.z + f.z); splash.global_position = Vector3(p.x + f.x, City.height(p.x + f.x, p.z + f.z) + 0.02, p.z + f.z)
	if roof.global_position.distance_to(step + Vector3.UP * 12.0) > 1.0: roof.global_position = step + Vector3.UP * 12.0
	var q := PhysicsRayQueryParameters3D.create(p, p + Vector3.UP * 30.0, 1); var under := not c.get_world_3d().direct_space_state.intersect_ray(q).is_empty(); soak = move_toward(soak, 0.0 if under else rain, dt * 0.5); lens.visible = soak > 0.02 and Config.q() > 0; lens.material.set_shader_parameter("amount", soak * 0.8); lens.material.set_shader_parameter("aspect", lens.size.x / maxf(lens.size.y, 1.0))

func weather_tick(dt: float) -> void:   ## only the session host or a solo player runs this
	_w -= dt
	if _w <= 0.0:
		_w = _rng.randf_range(90.0, 210.0); var r := _rng.randf(); rain_goal = _rng.randf_range(0.5, 1.0) if r < 0.16 else 0.0; cover_goal = _rng.randf_range(0.15, 0.75)

func clock() -> String:
	var hh := int(hour); var mm := int(fmod(hour, 1.0) * 60.0); var h12 := hh % 12
	return "%d:%02d %s" % [12 if h12 == 0 else h12, mm, "AM" if hh < 12 else "PM"]
func words() -> String: return "%s, %d degrees" % ["Heavy rain" if rain > 0.7 else "Rain" if rain > 0.25 else "Cloudy" if cover > 0.62 else ("Clear night" if night > 0.6 else ("Golden hour" if hour > 16.9 and hour < 18.3 else "Bright")), int(round(26.0 + 5.0 * sin(clampf((hour - 6.0) / 13.0, 0.0, 1.0) * PI) - rain * 3.0))]
