shader_type spatial;
render_mode cull_disabled;
global uniform float night;
uniform sampler2D nrm : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D noise_t : filter_linear_mipmap, repeat_enable;
uniform vec3 deep : source_color = vec3(0.01, 0.10, 0.15); uniform vec3 shallow : source_color = vec3(0.05, 0.32, 0.34);
uniform float calm = 1.0; uniform float swell = 1.0; uniform float foam_line = 1.0;
uniform sampler2D shore_map : filter_linear_mipmap, repeat_disable; uniform vec4 map_rect = vec4(0.0, 0.0, 1.0, 1.0); uniform float inner = 0.0; uniform float outer = 1e6; uniform float has_shore = 0.0;
varying vec3 wp;
float wave(vec2 p, float t){ return sin(p.x * 0.09 + t * 0.9) * 0.35 + sin(dot(p, vec2(0.05, 0.043)) - t * 0.7) * 0.3 + sin(dot(p, vec2(0.13, -0.08)) + t * 1.3) * 0.12; }
void vertex(){ wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; float f = swell * (1.0 - smoothstep(250.0, 640.0, distance(wp, CAMERA_POSITION_WORLD))); VERTEX.y += wave(wp.xz, TIME) * f; TANGENT = vec3(1.0, 0.0, 0.0); BINORMAL = vec3(0.0, 0.0, 1.0); }
void fragment(){
	if (inner > 0.0 && distance(wp.xz, CAMERA_POSITION_WORLD.xz) < inner) discard; if (distance(wp.xz, CAMERA_POSITION_WORLD.xz) > outer) discard;
	float sr = has_shore > 0.5 ? texture(shore_map, (wp.xz - map_rect.xy) / (map_rect.zw - map_rect.xy)).r : 0.25;
	NORMAL = normalize((VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz);
	float t = TIME; float d = distance(wp, CAMERA_POSITION_WORLD); float fade = 1.0 / (1.0 + d * 0.006);
	vec3 n1 = texture(nrm, wp.xz * 0.045 + vec2(t * 0.012, t * 0.008)).xyz * 2.0 - 1.0; vec3 n2 = texture(nrm, wp.xz * 0.13 - vec2(t * 0.02, -t * 0.015)).xyz * 2.0 - 1.0; vec3 n3 = texture(nrm, wp.xz * 0.011 + vec2(-t * 0.004, t * 0.003)).xyz * 2.0 - 1.0;
	vec2 n = (n1.xy * 0.5 + n2.xy * 0.4) * fade + n3.xy * 0.45 * sqrt(fade); NORMAL_MAP = normalize(vec3(n, 1.0)) * 0.5 + 0.5; NORMAL_MAP_DEPTH = (0.20 + 0.12 * swell) * calm;
	float w = wave(wp.xz, t) * swell; float ns = texture(noise_t, wp.xz * 0.03 + t * 0.01).r;
	float crest = smoothstep(0.42, 0.75, w + (ns - 0.5) * 0.9) * 0.35 * swell * fade;
	float shore = smoothstep(0.35, 0.95, sr) ; float surf = shore * smoothstep(0.35, 0.7, sin(sr * 22.0 + t * 1.1) * 0.35 + ns) * foam_line * (1.0 - 0.94 * step(-700.0, wp.x) * step(-1500.0, wp.z) * step(wp.z, 800.0));   // the lake stays calm
	ALBEDO = mix(mix(deep, shallow, sr * 0.8 + 0.12 * w), vec3(0.93, 0.97, 0.98), clamp(crest + surf, 0.0, 0.9));
	ROUGHNESS = mix(0.06 + 0.2 * (1.0 - fade), 0.6, clamp(crest + surf, 0.0, 1.0)); METALLIC = 0.0; SPECULAR = 0.6;
}
