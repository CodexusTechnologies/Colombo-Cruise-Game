shader_type spatial;
render_mode cull_disabled;
// World space texturing without visible tiling, plus rain puddles.
global uniform float wet;
uniform sampler2D tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D nrm : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D noise_t : filter_linear_mipmap, repeat_enable;
uniform float scale = 0.25; uniform float rough = 0.9; uniform vec3 tint : source_color = vec3(1.0); uniform float puddle = 0.0; uniform float vary = 0.35;
varying vec3 wp;
void vertex(){ wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; TANGENT = vec3(1.0, 0.0, 0.0); BINORMAL = vec3(0.0, 0.0, 1.0); }
void fragment(){
	NORMAL = normalize((VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz); vec2 u = wp.xz * scale; float n = texture(noise_t, wp.xz * 0.004).r; float n2 = texture(noise_t, wp.xz * 0.031).r;
	vec3 a = texture(tex, u).rgb; vec3 b = texture(tex, u * 0.37 + 0.31).rgb; float k = smoothstep(0.35, 0.65, n2);
	vec3 c = mix(a, b, k * 0.55) * tint * (1.0 + (n - 0.5) * vary * 2.0) * (1.0 + (n2 - 0.5) * vary);
	float pd = smoothstep(0.50, 0.62, n2 * 0.6 + n * 0.45) * wet * puddle;
	ALBEDO = c * mix(1.0, 0.55, wet * 0.8 * step(0.01, puddle + 0.02)); ROUGHNESS = mix(mix(rough, 0.32, wet * 0.85), 0.02, pd);
	NORMAL_MAP = mix(texture(nrm, u).rgb, vec3(0.5, 0.5, 1.0), pd); NORMAL_MAP_DEPTH = 0.8; SPECULAR = 0.5;
}
