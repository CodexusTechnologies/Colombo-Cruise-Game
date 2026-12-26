shader_type spatial;
// Timber floor boards with staggered joints and a satin finish.
uniform sampler2D tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable; uniform vec3 tone : source_color = vec3(1.0); varying vec3 op;
float h(vec2 p){ p = fract(p * vec2(123.34, 456.21)); p += dot(p, p + 45.32); return fract(p.x * p.y); }
void vertex(){ op = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment(){
	float w = 0.16; float r = floor(op.x / w); float z = op.z / 1.9 + h(vec2(r, 3.0)); float b = floor(z); float id = h(vec2(r, b)); vec2 u = vec2(op.x * 1.4 + id * 7.0, op.z * 0.32 + id * 3.0);
	vec3 c = texture(tex, u).rgb * tone * (0.78 + 0.44 * id); vec2 f = vec2(fract(op.x / w), fract(z)); vec2 e = min(f, 1.0 - f) * vec2(w, 1.9); float aw = max(fwidth(op.x), 0.0006); float g = smoothstep(0.0, 0.0018 + aw, e.x) * smoothstep(0.0, 0.002 + aw, e.y); ALBEDO = c * mix(0.35, 1.0, g); ROUGHNESS = 0.30 + 0.18 * id; SPECULAR = 0.45;
}
