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
	env.adjustment_enabled = true; env.adjustment_saturation = 1.2; env.adjustment_contrast = 1.13; env.adjustment_brightness = 1.02
	sun = DirectionalLight3D.new(); sun.shadow_enabled = true; sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS; sun.light_angular_distance = 0.5; sun.light_specular = 0.09; sun.shadow_blur = 1.2; add_child(sun)
	moon = DirectionalLight3D.new(); moon.light_color = Color(0.55, 0.68, 1.0); moon.shadow_enabled = false; add_child(moon)
	drops = GPUParticles3D.new(); drops.amount = 3500 if not Config.is_mobile else 900; drops.lifetime = 0.9; drops.visibility_aabb = AABB(Vector3(-30, -20, -30), Vector3(60, 40, 60)); drops.emitting = false; drops.local_coords = false
	var pm := ParticleProcessMaterial.new(); pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX; pm.emission_box_extents = Vector3(22, 1, 22); pm.direction = Vector3(0.08, -1, 0.03); pm.spread = 1.5; pm.initial_velocity_min = 17.0; pm.initial_velocity_max = 21.0; pm.gravity = Vector3.ZERO; drops.process_material = pm
	var q := QuadMesh.new(); q.size = Vector2(0.012, 0.55); var dm := StandardMaterial3D.new(); dm.albedo_color = Color(0.75, 0.84, 0.95, 0.28); dm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; dm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; dm.billboard_mode = BaseMaterial3D.BILLBOARD_FIXED_Y; dm.disable_receive_shadows = true; q.material = dm; drops.draw_pass_1 = q; add_child(drops)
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
	RenderingServer.global_shader_parameter_set("night", night); RenderingServer.global_shader_parameter_set("wet", smoothstep(0.02, 0.6, rain)); RenderingServer.global_shader_parameter_set("wind", 0.35 + rain * 0.8)
	sm.set_shader_parameter("sun_dir", s); sm.set_shader_parameter("cover", cover); sm.set_shader_parameter("storm", rain)
	sun.look_at_from_position(Vector3.ZERO, -s, Vector3(0, 0, 1)); sun.light_color = Color(1.0, 0.95, 0.87).lerp(Color(1.0, 0.55, 0.26), clampf(dusk * 1.05, 0.0, 1.0)); sun.light_energy = 2.25 * smoothstep(-0.03, 0.16, h) * (1.0 - rain * 0.8) * lerpf(1.0, 0.55, smoothstep(0.55, 0.95, cover)); sun.visible = h > -0.04
	moon.look_at_from_position(Vector3.ZERO, Vector3(s.x, -maxf(0.5, -s.y), s.z - 0.35), Vector3(0, 0, 1)); moon.light_energy = 0.30 * night * (1.0 - rain * 0.7); moon.visible = night > 0.02
	env.ambient_light_energy = lerpf(3.2, 0.74, day); env.background_energy_multiplier = 1.0
	env.tonemap_exposure = lerpf(1.5, 0.92, day) + dusk * 0.12
	env.fog_density = lerpf(0.00042, 0.0003, day) + rain * 0.0013; env.fog_light_color = Color(0.05, 0.07, 0.13).lerp(Color(0.62, 0.74, 0.84), day).lerp(Color(0.95, 0.55, 0.36), dusk * 0.7); env.fog_light_energy = 0.9; env.fog_sun_scatter = 0.25 * day + 0.25 * dusk
	drops.emitting = rain > 0.12; drops.visible = rain > 0.05; drops.amount_ratio = clampf(rain, 0.05, 1.0)
	var c := get_viewport().get_camera_3d()
	if c: drops.global_position = c.global_position + Vector3(0, 11, 0) - c.global_basis.z * 6.0

func weather_tick(dt: float) -> void:   ## only the session host or a solo player runs this
	_w -= dt
	if _w <= 0.0:
		_w = _rng.randf_range(90.0, 210.0); var r := _rng.randf(); rain_goal = _rng.randf_range(0.5, 1.0) if r < 0.16 else 0.0; cover_goal = _rng.randf_range(0.15, 0.75)

func clock() -> String:
	var hh := int(hour); var mm := int(fmod(hour, 1.0) * 60.0); var h12 := hh % 12
	return "%d:%02d %s" % [12 if h12 == 0 else h12, mm, "AM" if hh < 12 else "PM"]
