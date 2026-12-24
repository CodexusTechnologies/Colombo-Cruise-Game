shader_type spatial;
render_mode cull_disabled;
// Woven fabric with optional patterns: 0 plain 1 stripe 2 check 3 batik 4 denim
uniform vec3 color : source_color = vec3(0.8); uniform vec3 color2 : source_color = vec3(0.1, 0.2, 0.4); uniform int pattern = 0;
uniform sampler2D noise_t : filter_linear_mipmap, repeat_enable;
float petal(vec2 p, float n){ float a = atan(p.y, p.x); float r = length(p); return smoothstep(0.03, 0.0, r - 0.30 * (0.62 + 0.38 * cos(a * n))); }
void fragment(){
	vec2 u = UV; vec3 c = color; float n = texture(noise_t, u * 0.9).r;
	if (pattern == 1) c = mix(color, color2, smoothstep(0.42, 0.46, abs(fract(u.y * 9.0) - 0.5)));
	else if (pattern == 2) { float a = smoothstep(0.28, 0.30, abs(fract(u.x * 7.0) - 0.5)); float b = smoothstep(0.28, 0.30, abs(fract(u.y * 7.0) - 0.5)); c = mix(color, color2, (a + b) * 0.42); }
	else if (pattern == 3) { vec2 g = u * 5.5; g.x += 0.5 * mod(floor(g.y), 2.0); vec2 p = fract(g) - 0.5; float f = petal(p, 5.0); float ring = smoothstep(0.03, 0.0, abs(length(p) - 0.40)); float dot_ = smoothstep(0.08, 0.05, length(p)); c = mix(color, color2, max(f, ring * 0.8)); c = mix(c, vec3(0.96, 0.78, 0.36), dot_); vec2 q = fract(g * 1.0 + 0.5) - 0.5; c = mix(c, vec3(0.96, 0.78, 0.36), smoothstep(0.09, 0.06, length(q)) * 0.7); }
	else if (pattern == 4) { c = mix(color, color * 1.7, smoothstep(0.45, 0.75, n) * 0.5); c *= 0.85 + 0.3 * step(0.5, fract((u.x + u.y) * 150.0)); }
	c *= 0.86 + 0.28 * n; vec2 w = u * 260.0; float far = clamp(max(fwidth(w.x), fwidth(w.y)) - 0.5, 0.0, 1.0); c *= mix(0.92 + 0.10 * sin(w.x * 6.283) * sin(w.y * 6.283), 0.95, far);
	ALBEDO = FRONT_FACING ? c : c * 0.45; ROUGHNESS = 0.92; SPECULAR = 0.2; RIM = 0.18; RIM_TINT = 0.7;
}
