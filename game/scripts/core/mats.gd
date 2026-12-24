extends Node
## Shared material library. Models name their surfaces, this maps names to materials.

var _c: Dictionary = {}
const T := "res://assets/textures/"

func tex(n: String) -> Texture2D:
	return load(T + n + ".png")

func std(col: Color, rough := 0.8, metal := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = col; m.roughness = rough; m.metallic = metal
	return m

func glow(col: Color, energy: float) -> StandardMaterial3D:
	var m := std(col, 0.4)
	m.emission_enabled = true; m.emission = col; m.emission_energy_multiplier = energy
	return m

func textured(t: String, col: Color, scale: float, rough := 0.85, n := "") -> StandardMaterial3D:
	var m := std(col, rough)
	m.albedo_texture = tex(t); m.uv1_triplanar = true; m.uv1_world_triplanar = false; m.uv1_scale = Vector3.ONE * scale
	if n != "": m.normal_enabled = true; m.normal_texture = tex(n)
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	return m

func tiles(col: Color) -> StandardMaterial3D:
	var m := std(col, 0.8)
	m.albedo_texture = tex("tiles"); m.normal_enabled = true; m.normal_texture = tex("tiles_n"); m.uv1_scale = Vector3(0.25, 0.25, 1)
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	return m

func facade(style: int, tint := Color(0.92, 0.9, 0.85)) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/facade.gdshader"); m.set_shader_parameter("plaster", tex("plaster")); m.set_shader_parameter("fixed_style", style); m.set_shader_parameter("fixed_tint", tint)
	return m

func ground(t: String, n: String, scale: float, rough: float, tint := Color.WHITE, puddle := 0.0, vary := 0.35) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/ground.gdshader")
	for k in {"tex": tex(t), "nrm": tex(n), "noise_t": tex("noise"), "scale": scale, "rough": rough, "tint": tint, "puddle": puddle, "vary": vary}.keys():
		m.set_shader_parameter(k, {"tex": tex(t), "nrm": tex(n), "noise_t": tex("noise"), "scale": scale, "rough": rough, "tint": tint, "puddle": puddle, "vary": vary}[k])
	return m

func water(deep: Color, shallow: Color, swell: float, foam: float) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/water.gdshader"); m.set_shader_parameter("nrm", tex("water_n")); m.set_shader_parameter("noise_t", tex("noise"))
	m.set_shader_parameter("deep", deep); m.set_shader_parameter("shallow", shallow); m.set_shader_parameter("swell", swell); m.set_shader_parameter("foam_line", foam)
	return m

func foliage(t: String, sway := 1.0) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/foliage.gdshader"); m.set_shader_parameter("tex", tex(t)); m.set_shader_parameter("sway", sway)
	return m

func paint(col: Color, finish := 0) -> StandardMaterial3D:
	# finish: 0 metallic, 1 solid gloss, 2 matte, 3 pearl
	var m := std(col, [0.12, 0.10, 0.5, 0.09][finish], [0.5, 0.05, 0.2, 0.7][finish])
	if finish != 2:
		m.metallic_specular = 0.75
	if finish == 3:
		m.rim_enabled = true; m.rim = 0.4; m.rim_tint = 0.3
	return m

func glass(tint: Color) -> StandardMaterial3D:
	var m := std(tint, 0.03, 0.1)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; m.specular_mode = BaseMaterial3D.SPECULAR_SCHLICK_GGX; m.metallic_specular = 0.9; m.cull_mode = BaseMaterial3D.CULL_DISABLED
	return m

## artwork from the brand folder, kept bright enough to read at night
func art(n: String, lit := 0.35, alpha := false) -> StandardMaterial3D:
	var k := "art:%s:%s:%s" % [n, lit, alpha]
	if _c.has(k): return _c[k]
	var m := std(Color.WHITE, 0.45); m.albedo_texture = load("res://assets/brands/" + n); m.emission_enabled = true; m.emission_texture = m.albedo_texture; m.emission_energy_multiplier = lit; m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	if alpha: m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR; m.alpha_scissor_threshold = 0.4; m.emission_operator = BaseMaterial3D.EMISSION_OP_ADD
	_c[k] = m; return m

## digital boards. tall uses the portrait artwork
func ads(tall := false) -> ShaderMaterial:
	var k := "ads_tall" if tall else "ads_wide"
	if not _c.has(k):
		var m := ShaderMaterial.new(); m.shader = load("res://shaders/ad.gdshader"); m.set_shader_parameter("atlas", load("res://assets/brands/%s.jpg" % k)); m.set_shader_parameter("grid", Vector2(6, 4) if tall else Vector2(4, 8)); m.set_shader_parameter("res", Vector2(192, 288) if tall else Vector2(320, 160)); _c[k] = m
	return _c[k]

func plate(i: int, col: Color) -> StandardMaterial3D:
	var m := std(col, 0.45); m.albedo_texture = load("res://assets/brands/plates.png"); m.uv1_scale = Vector3(0.25, 0.125, 1); m.uv1_offset = Vector3((i % 4) * 0.25, (i / 4) * 0.125, 0); m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC; return m

func get_mat(n: String) -> Material:
	if _c.has(n): return _c[n]
	var m: Material
	match n:
		"white": m = textured("plaster", Color(0.93, 0.92, 0.89), 0.15)
		"dome_white": m = std(Color(0.95, 0.95, 0.93), 0.45)
		"cream": m = textured("plaster", Color(0.90, 0.82, 0.64), 0.15)
		"stone": m = textured("paving", Color(0.95, 0.92, 0.88), 0.3, 0.8, "paving_n")
		"sandstone": m = textured("plaster", Color(0.80, 0.70, 0.54), 0.2)
		"concrete": m = textured("plaster", Color(0.62, 0.61, 0.59), 0.2)
		"roof": m = textured("plaster", Color(0.50, 0.49, 0.47), 0.1)
		"roof_tile": m = tiles(Color.WHITE)
		"roof_blue": m = tiles(Color(0.35, 0.75, 1.3))
		"roof_metal": m = std(Color(0.45, 0.50, 0.50), 0.5, 0.5)
		"tile_blue": m = tiles(Color(0.10, 0.36, 0.62)); m.albedo_texture = tex("tiles_grey")
		"bronze": m = std(Color(0.20, 0.13, 0.08), 0.38, 0.8)
		"bronze_panel": m = std(Color(0.46, 0.31, 0.18), 0.35, 0.75)
		"petal_white": m = textured("plaster", Color(0.98, 0.97, 0.94), 0.08, 0.5)
		"station_blue": m = std(Color(0.03, 0.10, 0.34), 0.35)
		"flag_green": m = std(Color(0.0, 0.33, 0.24), 0.8)
		"flag_orange": m = std(Color(0.92, 0.42, 0.05), 0.8)
		"flag_red": m = std(Color(0.50, 0.04, 0.10), 0.8)
		"hedge": m = textured("grass", Color(0.52, 0.72, 0.42), 1.6, 0.95, "grass_n")
		"lawn", "deck": m = textured("grass", Color(0.85, 1.0, 0.75), 0.4, 0.95)
		"flower_pink": m = std(Color(0.90, 0.22, 0.48), 0.7)
		"flower_yellow": m = std(Color(0.98, 0.72, 0.10), 0.7)
		"flower_red": m = std(Color(0.80, 0.06, 0.07), 0.7)
		"pot": m = std(Color(0.62, 0.30, 0.18), 0.8)
		"pave_light": m = textured("paving", Color(1.18, 1.16, 1.12), 0.5, 0.55, "paving_n")
		"floor_gloss": m = textured("paving", Color(0.62, 0.60, 0.58), 0.35, 0.34)
		"wall_in": m = textured("plaster", Color(0.86, 0.80, 0.72), 0.12, 0.75)
		"ceiling": m = std(Color(0.42, 0.42, 0.43), 0.9)
		"panel_dark": m = std(Color(0.045, 0.048, 0.056), 0.32, 0.55)
		"panel_light": m = std(Color(0.88, 0.88, 0.87), 0.38)
		"wood_light": m = std(Color(0.66, 0.48, 0.31), 0.5)
		"mat": m = std(Color(0.06, 0.06, 0.065), 0.95)
		"accent": m = std(Color(0.0, 0.5, 0.7), 0.35)
		"accent_glow": m = glow(Color(0.0, 0.62, 0.86), 2.2)
		"screen_b": m = glow(Color(0.85, 0.42, 0.30), 0.9)
		"holo": m = glow(Color(0.45, 0.25, 1.0), 1.4); m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; m.albedo_color.a = 0.32; m.cull_mode = BaseMaterial3D.CULL_DISABLED
		"cloth_a": m = std(Color(0.05, 0.05, 0.06), 0.9)
		"cloth_b": m = std(Color(0.42, 0.68, 0.88), 0.9)
		"cloth_c": m = std(Color(0.88, 0.50, 0.68), 0.9)
		"cloth_d": m = std(Color(0.76, 0.06, 0.08), 0.9)
		"cloth_e": m = std(Color(0.06, 0.28, 0.18), 0.9)
		"cloth_f": m = std(Color(0.86, 0.82, 0.74), 0.9)
		"copper": m = std(Color(0.42, 0.24, 0.14), 0.45, 0.7)
		"gold": m = std(Color(0.95, 0.70, 0.28), 0.28, 0.95)
		"metal": m = std(Color(0.36, 0.37, 0.39), 0.38, 0.8)
		"chrome": m = std(Color(0.82, 0.83, 0.85), 0.1, 1.0)
		"red": m = std(Color(0.75, 0.07, 0.05), 0.4)
		"brick_red": m = std(Color(0.62, 0.10, 0.09), 0.7)
		"wood": m = textured("bark", Color(0.62, 0.42, 0.28), 0.5, 0.7)
		"dark": m = std(Color(0.05, 0.05, 0.06), 0.6)
		"trim": m = std(Color(0.025, 0.026, 0.028), 0.45)
		"trim_dark": m = std(Color(0.05, 0.05, 0.055), 0.65)
		"under": m = std(Color(0.012, 0.012, 0.013), 0.95)
		"grille": m = std(Color(0.015, 0.015, 0.018), 0.3, 0.6)
		"lining": m = std(Color(0.16, 0.155, 0.15), 0.95)
		"tyre": m = std(Color(0.03, 0.03, 0.032), 0.88)
		"rim": m = std(Color(0.62, 0.64, 0.67), 0.25, 0.9)
		"disc": m = std(Color(0.45, 0.45, 0.47), 0.35, 0.9)
		"seat": m = std(Color(0.055, 0.055, 0.06), 0.7)
		"seat_tan": m = std(Color(0.46, 0.27, 0.14), 0.55)
		"seat_red": m = std(Color(0.42, 0.04, 0.045), 0.55)
		"seat_white": m = std(Color(0.78, 0.76, 0.72), 0.55)
		"seat_blue": m = std(Color(0.06, 0.13, 0.40), 0.85)
		"canopy": m = std(Color(0.045, 0.045, 0.05), 0.75)
		"roof_black": m = paint(Color(0.012, 0.012, 0.014), 1)
		"roof_white": m = paint(Color(0.9, 0.9, 0.88), 1)
		"glass_car": m = glass(Color(0.03, 0.045, 0.05, 0.42))
		"glass_clear": m = glass(Color(0.62, 0.74, 0.76, 0.07))
		"glass_dark": m = std(Color(0.012, 0.015, 0.018), 0.04, 0.3)
		"lamp_glass": m = std(Color(0.55, 0.58, 0.62), 0.08, 0.75)
		"glass": m = std(Color(0.10, 0.22, 0.26), 0.06, 0.75)
		"screen": m = glow(Color(0.10, 0.45, 0.75), 0.9)
		"plate_f": m = plate(0, Color(0.96, 0.96, 0.94))
		"plate_r": m = plate(0, Color(0.98, 0.80, 0.12))
		"badge": m = std(Color.WHITE, 0.22, 0.35); m.albedo_texture = load("res://assets/brands/badge.png"); m.emission_enabled = true; m.emission_texture = m.albedo_texture; m.emission_energy_multiplier = 0.12
		"stripe": m = std(Color(0.72, 0.05, 0.06), 0.3)
		"stripe2": m = std(Color(0.95, 0.72, 0.10), 0.3)
		"lotus_green": m = std(Color(0.22, 0.50, 0.30), 0.35, 0.2)
		"lotus_pale": m = std(Color(0.62, 0.78, 0.62), 0.4, 0.1)
		"tower_green": m = textured("plaster", Color(0.62, 0.74, 0.66), 0.1, 0.6)
		"lotus_pink": m = std(Color(0.55, 0.14, 0.42), 0.3, 0.3)
		"lotus_pink2": m = std(Color(0.74, 0.30, 0.58), 0.3, 0.3)
		"brand": m = glow(Color(0.0, 0.62, 0.86), 1.2)
		"light", "light_sign": m = glow(Color(1.0, 0.86, 0.62), 1.2)
		"beacon": m = glow(Color(1.0, 0.12, 0.08), 5.0)
		"clock", "clock_face": m = glow(Color(0.95, 0.93, 0.85), 0.35)
		"paint_bay": m = std(Color(0.95, 0.75, 0.1), 0.7)
		"tile_floor": m = textured("paving", Color(1.25, 1.24, 1.22), 0.5, 0.25)
		"water": m = water(Color(0.02, 0.10, 0.11), Color(0.05, 0.2, 0.2), 0.0, 0.0)
		"leaf": m = std(Color(0.13, 0.28, 0.08), 0.8)
		"f_glass": m = facade(0)
		"f_apt": m = facade(1, Color(0.90, 0.88, 0.84))
		"f_colonial": m = facade(4, Color(0.94, 0.92, 0.86))
		"f_sand": m = facade(4, Color(0.80, 0.70, 0.54))
		"f_shade": m = facade(4, Color(0.66, 0.60, 0.50))
		"f_res": m = facade(5, Color(0.93, 0.92, 0.90))
		"f_station": m = facade(4, Color(0.92, 0.84, 0.66))
		"head": m = glow(Color(0.95, 0.97, 1.0), 0.5)
		"drl": m = glow(Color(0.92, 0.96, 1.0), 2.0)
		"tail": m = glow(Color(0.65, 0.02, 0.02), 0.35)
		"indicator": m = std(Color(0.95, 0.45, 0.05), 0.2)
		"reverse", "fog": m = std(Color(0.88, 0.88, 0.88), 0.15)
		_: m = std(Color(0.7, 0.7, 0.7))
	_c[n] = m
	return m

func apply(node: Node, over := {}) -> void:
	if node is MeshInstance3D and node.mesh:
		for i in node.mesh.get_surface_count():
			var src: Material = node.mesh.surface_get_material(i)
			var n: String = src.resource_name if src else ""
			node.set_surface_override_material(i, over[n] if over.has(n) else get_mat(n))
	for c in node.get_children(): apply(c, over)
