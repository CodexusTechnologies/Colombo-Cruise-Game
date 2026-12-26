shader_type canvas_item;
// Rain on the lens: beads that gather, run down and bend the picture behind them.
uniform sampler2D screen : hint_screen_texture, filter_linear_mipmap, repeat_disable; uniform float amount = 0.0; uniform float aspect = 1.78;
float h(vec2 p){ p = fract(p * vec2(123.34, 456.21)); p += dot(p, p + 45.32); return fract(p.x * p.y); }
vec3 beads(vec2 u, float t, float n){
	vec2 g = u * n; vec2 id = floor(g); vec2 f = fract(g) - 0.5; float r = h(id); vec2 c = (vec2(h(id + 1.7), h(id + 5.1)) - 0.5) * 0.6; float life = fract(t * 0.12 + r); float s = 0.16 * r * smoothstep(0.0, 0.05, life) * smoothstep(1.0, 0.6, life); vec2 d = f - c; float m = step(0.012, s) * smoothstep(max(s, 0.012), max(s, 0.012) * 0.55, length(d)) * step(0.62, h(id + 9.0)); return vec3(d * m, m);
}
vec3 runs(vec2 u, float t){
	vec2 g = vec2(u.x * 9.0, u.y * 2.2); float col = floor(g.x); g.y -= t * (0.35 + 0.4 * h(vec2(col, 1.0))) + h(vec2(col, 2.0)) * 7.0; vec2 id = floor(g); vec2 f = fract(g) - 0.5; float x = (h(id) - 0.5) * 0.5 + sin(u.y * 22.0 + h(id) * 6.0) * 0.05; float y = -0.36 + 0.72 * fract(h(id + 3.0)); vec2 d = vec2(f.x - x, (f.y - y) * 4.0); float on = step(0.72, h(id + 7.0)); float m = smoothstep(0.11, 0.05, length(d)) * on; float tr = smoothstep(0.05, 0.0, abs(f.x - x)) * smoothstep(y, y - 0.45, f.y) * step(f.y, y) * on * 0.25; return vec3(d * m, max(m, tr));
}
void fragment(){
	vec2 u = SCREEN_UV * vec2(aspect, 1.0); vec3 a = beads(u, TIME, 16.0) + beads(u + 0.37, TIME * 1.2, 27.0) + runs(u, TIME); vec2 off = -a.xy * 0.34 * amount; float m = clamp(a.z, 0.0, 1.0) * amount;
	vec3 c = textureLod(screen, SCREEN_UV + off, m * 1.0).rgb; c *= 1.0 - 0.10 * m; COLOR = vec4(c, clamp(m * 3.0, 0.0, 1.0));
}
