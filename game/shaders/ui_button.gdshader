shader_type canvas_item;
// Modern button face: gradient, light rim, moving sheen on hover and a ripple from the click point.
uniform vec2 size = vec2(200.0, 48.0); uniform vec4 a : source_color = vec4(1.0); uniform vec4 b : source_color = vec4(1.0); uniform vec4 rim : source_color = vec4(1.0);
uniform float radius = 14.0; uniform float hover = 0.0; uniform float press = 0.0; uniform vec3 rip = vec3(0.0, 0.0, 2.0); uniform float strong = 0.0; uniform float off = 0.0; uniform float pad = 14.0;
float box(vec2 p, vec2 h, float r){ vec2 q = abs(p) - h + r; return min(max(q.x, q.y), 0.0) + length(max(q, vec2(0.0))) - r; }
void fragment(){
	vec2 full = size + pad * 2.0; vec2 p = UV * full - full * 0.5; float r = p.x * p.y > 0.0 ? min(size.y * 0.42, 26.0) : min(7.0, size.y * 0.2); float d = box(p, size * 0.5, r); vec2 u = (p + size * 0.5) / size;
	vec4 c = mix(a, b, clamp(u.x * 0.75 + u.y * 0.35, 0.0, 1.0)); c.rgb *= 1.0 + hover * 0.16 - press * 0.12; c.rgb += (1.0 - u.y) * 0.05 * (1.0 + strong);
	c.rgb += vec3(1.0) * smoothstep(0.0, 1.0, 1.0 - abs(u.y - 0.02) * 9.0) * 0.10;
	float sw = fract(TIME * 0.55) * 2.6 - 0.8; c.rgb += vec3(1.0) * hover * 0.20 * smoothstep(0.16, 0.0, abs(u.x + (u.y - 0.5) * 0.22 * size.y / size.x * 3.0 - sw)) * (1.0 - off);
	float dist = length(p - rip.xy); float rr = rip.z * size.x * 0.75; float ring = smoothstep(rr, rr - 26.0, dist) * (1.0 - smoothstep(0.35, 1.0, rip.z)); c.rgb += vec3(1.0) * ring * 0.30; c.a = min(1.0, c.a + ring * 0.25);
	float edge = smoothstep(1.4, 0.0, abs(d + 0.9)); c = mix(c, vec4(rim.rgb, 1.0), edge * rim.a * (0.55 + 0.45 * hover + (1.0 - u.y) * 0.25));
	float in_ = 1.0 - smoothstep(-0.7, 0.7, d); float glow = exp(-max(d, 0.0) * 0.20) * (0.10 * strong + hover * 0.34) * (1.0 - in_) * smoothstep(pad, pad * 0.4, d) * (1.0 - off);
	COLOR = vec4(mix(rim.rgb, c.rgb, in_), max(c.a * in_, glow) * (1.0 - off * 0.45)) * vec4(1.0, 1.0, 1.0, COLOR.a);
}
