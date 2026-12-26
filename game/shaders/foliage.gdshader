shader_type spatial;
render_mode cull_disabled, depth_prepass_alpha;
global uniform float wind;
uniform sampler2D tex : source_color, filter_linear_mipmap, repeat_disable;
uniform float sway = 1.0; uniform float cut = 0.42;
varying vec3 tintv; varying float shade; uniform float crown = 11.0;
float h(vec2 p){ return fract(sin(dot(p, vec2(12.99, 78.23))) * 43758.5); }
void vertex(){
	vec3 o = MODEL_MATRIX[3].xyz; vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; float k = clamp(VERTEX.y * 0.1, 0.0, 1.6) * sway * (0.35 + wind);
	VERTEX.x += (sin(TIME * 1.1 + o.x * 0.1 + w.y * 0.2) * 0.12 + sin(TIME * 3.1 + w.x * 1.3 + w.z) * 0.03) * k; VERTEX.z += (cos(TIME * 0.9 + o.z * 0.1) * 0.08 + sin(TIME * 2.7 + w.z * 1.7) * 0.03) * k;
	shade = mix(0.55, 1.12, clamp((VERTEX.y / crown - 0.55) * 2.2, 0.0, 1.0)); float r = h(floor(o.xz)); tintv = mix(vec3(0.82, 0.92, 0.8), vec3(1.12, 1.05, 0.85), r);
}
void fragment(){
	vec4 c = texture(tex, UV); c.a *= 1.0 + max(0.0, textureQueryLod(tex, UV).x) * 0.28; vec3 lc = c.rgb * tintv * shade; ALBEDO = mix(vec3(dot(lc, vec3(0.3, 0.6, 0.1))), lc, 0.80) * 1.12; ALPHA = smoothstep(cut - 0.12, cut + 0.12, c.a); ALPHA_SCISSOR_THRESHOLD = 0.5;
	ROUGHNESS = 0.72; SPECULAR = 0.25; BACKLIGHT = c.rgb * vec3(0.55, 0.62, 0.25);
}
