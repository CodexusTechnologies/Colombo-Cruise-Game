shader_type spatial;
render_mode cull_disabled;
// Woven fabric with patterns, printed artwork, contrast trims and side stripes.
// pattern: 0 plain 1 stripe 2 check 3 batik 4 denim 5 pinstripe
uniform vec3 color : source_color = vec3(0.8); uniform vec3 color2 : source_color = vec3(0.1, 0.2, 0.4); uniform int pattern = 0;
uniform vec3 trim_c : source_color = vec3(1.0); uniform float cuffs = 0.0; uniform float hem = 0.0; uniform float sleeve = 0.0; uniform float leg = 0.0; uniform float tank = 0.0;
uniform sampler2D print_f : source_color, filter_linear_mipmap_anisotropic, repeat_disable; uniform sampler2D print_b : source_color, filter_linear_mipmap_anisotropic, repeat_disable; uniform float has_f = 0.0; uniform float has_b = 0.0; uniform float print_w = 3.0; uniform float print_y = 0.85;
uniform sampler2D noise_t : filter_linear_mipmap, repeat_enable;
float petal(vec2 p, float n){ float a = atan(p.y, p.x); float r = length(p); return smoothstep(0.03, 0.0, r - 0.30 * (0.62 + 0.38 * cos(a * n))); }
void fragment(){
	vec2 u = UV; vec3 c = color; vec2 fo = vec2(UV2.x > 25.0 ? UV2.x - 50.0 : UV2.x, UV2.y) * 0.45; float seam = step(0.6, fwidth(UV2.x)); float n = mix(texture(noise_t, fo * 0.9).r, 0.5, seam);
	if (pattern == 1) c = mix(color, color2, smoothstep(0.42, 0.46, abs(fract(u.y * 9.0) - 0.5)));
	else if (pattern == 2) { float a = smoothstep(0.28, 0.30, abs(fract(u.x * 7.0) - 0.5)); float b = smoothstep(0.28, 0.30, abs(fract(u.y * 7.0) - 0.5)); c = mix(color, color2, (a + b) * 0.42); }
	else if (pattern == 3) { vec2 g = u * 5.5; g.x += 0.5 * mod(floor(g.y), 2.0); vec2 p = fract(g) - 0.5; float f = petal(p, 5.0); float ring = smoothstep(0.03, 0.0, abs(length(p) - 0.40)); float dot_ = smoothstep(0.08, 0.05, length(p)); c = mix(color, color2, max(f, ring * 0.8)); c = mix(c, vec3(0.96, 0.78, 0.36), dot_); vec2 q = fract(g + 0.5) - 0.5; c = mix(c, vec3(0.96, 0.78, 0.36), smoothstep(0.09, 0.06, length(q)) * 0.7); }
	else if (pattern == 4) { c = mix(color, color * 1.7, smoothstep(0.45, 0.75, n) * 0.5); c *= 0.85 + 0.3 * step(0.5, fract((u.x + u.y) * 150.0)); }
	else if (pattern == 5) { float fx = fract(UV2.x * 2.6); float aa = max(fwidth(UV2.x * 2.6), 0.02); c = mix(color, vec3(0.8), clamp((0.035 + aa * 0.5 - abs(fx - 0.5)) / aa, 0.0, 1.0) * min(1.0, 0.07 / aa) * 0.75); }
	float sg = COLOR.g; float w2 = max(fwidth(sg), 0.004); float band = 1.0 - smoothstep(0.035, 0.035 + w2, abs(sg - 0.085)); c = mix(c, trim_c, band * step(sg, 0.4) * sleeve);
	float lb = COLOR.b; float w3 = max(fwidth(lb), 0.004); c = mix(c, trim_c, (1.0 - smoothstep(0.05, 0.05 + w3, lb)) * leg);
	if (tank > 0.5) { float ax = abs(UV2.x > 25.0 ? UV2.x - 50.0 : UV2.x); float cut = mix(1.18, 1.62, smoothstep(0.5, 2.0, UV2.y)); cut = mix(cut, 9.0, smoothstep(1.75, 2.15, UV2.y)); if (ax > cut) discard; c = mix(c, c * 1.5 + 0.02, smoothstep(cut - 0.13, cut - 0.10, ax)); }
	c = mix(c, trim_c, smoothstep(0.42, 0.46, COLOR.r) * cuffs); c = mix(c, trim_c, smoothstep(0.42, 0.46, COLOR.a) * hem);
	float rib = max(COLOR.r * max(cuffs, 0.0), COLOR.a * hem);
	bool back = UV2.x > 25.0; float px = back ? UV2.x - 50.0 : UV2.x; vec2 pu = vec2(0.5 + (back ? -px : px) / print_w, (UV2.y - print_y) / print_w); vec4 pf = back ? texture(print_b, pu) * has_b : texture(print_f, pu) * has_f; float ink = pf.a * step(0.0, pu.x) * step(pu.x, 1.0) * step(0.0, pu.y) * step(pu.y, 1.0) * step(abs(px), 3.0);
	c = mix(c, pf.rgb, ink * 0.96);
	c *= 0.94 + 0.12 * n; vec2 w = u * 260.0; float far = clamp(max(fwidth(w.x), fwidth(w.y)) - 0.5, 0.0, 1.0); c *= mix(0.92 + 0.10 * sin(w.x * 6.283) * sin(w.y * 6.283), 0.95, far);
	// soft folds that gather towards the waist, elbows and knees
	vec2 fu = vec2(u.x * 0.20 + u.y * 0.05, u.y * 0.075 + n * 0.004); float f0 = texture(noise_t, fu).r + 0.5 * texture(noise_t, fu * 2.1 + 0.3).r; float near = smoothstep(9.0, 2.0, length(VERTEX)); vec3 dx = dFdx(VERTEX); vec3 dy = dFdy(VERTEX); vec3 r1 = cross(dy, NORMAL); vec3 r2 = cross(NORMAL, dx); float det = dot(dx, r1);
	vec3 gr = sign(det) * (dFdx(f0) * r1 + dFdy(f0) * r2) * 0.030; NORMAL = normalize(abs(det) * NORMAL - gr * near * (1.0 - seam)); c *= mix(1.0, 0.86 + 0.18 * f0, near * 0.7);
	c = min(max(c, vec3(0.016)) + 0.004, vec3(0.62)); ALBEDO = FRONT_FACING ? c : c * 0.45; ROUGHNESS = mix(0.92, 0.7, ink); SPECULAR = 0.2; RIM = 0.05; RIM_TINT = 0.7;
}
