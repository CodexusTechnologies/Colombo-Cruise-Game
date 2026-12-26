shader_type spatial;
render_mode cull_disabled;
// Layered strands. UV2.x is the layer height, UV2.y the hairline mask.
uniform vec3 color : source_color = vec3(0.03, 0.022, 0.018);
uniform bool solid = false;
varying vec3 op;
float h(vec2 p){ p = fract(p * vec2(233.34, 851.73)); p += dot(p, p + 23.45); return fract(p.x * p.y); }
void vertex(){ op = VERTEX; }
void fragment(){
	float t = UV2.x; float edge = UV2.y; vec2 g = UV * (solid ? vec2(150.0, 3.0) : vec2(58.0, 7.0)); g.x += sin(g.y * 0.9) * 0.35; vec2 id = floor(g); float r = h(id); float x = fract(g.x) - 0.5 + (h(id + 3.1) - 0.5) * 0.4; float lock_ = h(vec2(floor(UV.x * 15.0 + sin(UV.y * 3.0) * 0.4), 7.0));
	if (!solid) {
		float len = clamp(0.45 + 0.55 * r, 0.0, 1.0) * mix(0.78, 1.0, lock_);   // strands end at different heights, in small tufts
		if (t > 0.03 && (t > len || abs(x) > 0.52 * (1.0 - 0.72 * t / max(len, 0.05)) || r * 0.5 + 0.10 > edge)) discard;
		if (t <= 0.03 && edge < 0.10 + 0.75 * h(floor(UV * vec2(150.0, 90.0)))) discard;
	}
	NORMAL = normalize(NORMAL + TANGENT * (x * 0.9 + (lock_ - 0.5) * 0.7)); ALBEDO = color * (0.35 + 0.95 * t) * (0.62 + 0.76 * r) * (0.8 + 0.4 * lock_); ROUGHNESS = 0.40 + 0.18 * r; SPECULAR = 0.36; RIM = 0.18; RIM_TINT = 0.6;
}
