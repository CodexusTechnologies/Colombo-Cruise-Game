shader_type spatial;
render_mode cull_disabled;
// World space ground without visible tiling. Roads get cracks, repair patches,
// oil and covers, and rain leaves puddles with rings from every drop.
global uniform float wet;
uniform sampler2D tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D nrm : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D noise_t : filter_linear_mipmap, repeat_enable;
uniform sampler2D wear : filter_linear_mipmap_anisotropic, repeat_enable;
uniform float scale = 0.25; uniform float rough = 0.9; uniform vec3 tint : source_color = vec3(1.0); uniform float puddle = 0.0; uniform float vary = 0.35; uniform float road = 0.0; uniform float worn = 0.0; uniform sampler2D tex2 : source_color, filter_linear_mipmap_anisotropic, repeat_enable; uniform float mix2 = 0.0;
varying vec3 wp;
float h21(vec2 p){ p = fract(p * vec2(123.34, 456.21)); p += dot(p, p + 45.32); return fract(p.x * p.y); }
vec2 rings(vec2 u, float t){   // expanding rings left by falling drops
	vec2 o = vec2(0.0);
	for (int i = 0; i < 3; i++) {
		vec2 g = u * (1.0 + float(i) * 0.37) + float(i) * 7.3; vec2 id = floor(g); float r = h21(id + float(i) * 13.0); float ph = t * (0.9 + r * 0.5) + r * 9.0; float k = fract(ph); vec2 c = 0.25 + 0.5 * vec2(h21(id + floor(ph)), h21(id * 1.7 + floor(ph))); vec2 d = fract(g) - c; float l = length(d); float w = sin((l - k * 0.42) * 62.0) * smoothstep(0.06, 0.0, abs(l - k * 0.42)) * (1.0 - k);
		o += d / max(l, 0.01) * w;
	}
	return o;
}
void vertex(){ wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; TANGENT = vec3(1.0, 0.0, 0.0); BINORMAL = vec3(0.0, 0.0, 1.0); }
void fragment(){
	NORMAL = normalize((VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz); vec2 u = wp.xz * scale; float n = texture(noise_t, wp.xz * 0.004).r; float n2 = texture(noise_t, wp.xz * 0.031).r;
	vec3 a = texture(tex, u).rgb; vec3 b = texture(tex, u * 0.37 + 0.31).rgb; float k = smoothstep(0.35, 0.65, n2); float dist = length(VERTEX);
	vec3 c = mix(a, b, k * 0.55) * tint * (1.0 + (n - 0.5) * vary * 2.0) * (1.0 + (n2 - 0.5) * vary); vec3 nm = texture(nrm, u).rgb; float ro = rough; float met = 0.0;
	if (mix2 > 0.0) { float g2 = smoothstep(0.34, 0.74, n2 * 0.75 + n * 0.35 + (a.g - 0.3) * 0.5 + (mix2 - 0.5)); vec3 dirt = texture(tex2, wp.xz * 0.21).rgb * vec3(0.66, 0.68, 0.64); c = mix(c * 0.92, dirt * (0.8 + 0.4 * n), g2 * 0.82); }
	if (road + worn > 0.01) {
		vec3 w1 = texture(wear, wp.xz * 0.043).rgb; vec3 w2 = texture(wear, wp.zx * 0.13 + 0.4).rgb;
		c = mix(c, c * vec3(0.52, 0.50, 0.47), w1.g * 0.45 * max(road * 0.7, worn)); c = mix(c, c * 0.60, w2.g * w2.g * 0.45);
		if (road > 0.5) {
			vec2 gp = wp.xz / vec2(9.0, 7.0); vec2 pi = floor(gp); vec2 pf = (fract(gp) - 0.5) * vec2(9.0, 7.0); float pr = h21(pi + 3.0); vec2 ps = vec2(0.5 + 1.4 * h21(pi + 5.0), 0.4 + 0.9 * h21(pi + 8.0));   // repaired patches
			pf += (vec2(h21(pi + 1.0), h21(pi + 2.0)) - 0.5) * vec2(4.0, 3.0); vec2 q = abs(pf) - ps; float bd = max(q.x, q.y) + (n2 - 0.5) * 0.12; float on = step(pr, 0.30); c = mix(c, c * mix(0.62, 1.18, h21(pi + 11.0)), smoothstep(0.03, 0.0, bd) * on * 0.85); c = mix(c, vec3(0.018), smoothstep(0.035, 0.015, abs(bd)) * on * 0.7);
			vec2 mg = wp.xz / 23.0; vec2 mi = floor(mg); vec2 mf = (fract(mg) - 0.3 - 0.4 * vec2(h21(mi + 21.0), h21(mi + 22.0))) * 23.0; float ml = length(mf); float mo = step(h21(mi + 23.0), 0.62);   // iron covers
			if (ml < 0.42 && mo > 0.5) { float bars = smoothstep(0.35, 0.65, abs(fract(mf.x * 9.0) - 0.5) * 2.0) * smoothstep(0.35, 0.65, abs(fract(mf.y * 9.0) - 0.5) * 2.0); c = mix(vec3(0.075, 0.066, 0.058), vec3(0.17, 0.15, 0.13), bars * step(ml, 0.30)); c *= ml > 0.33 && ml < 0.36 ? 0.25 : 1.0; met = 0.55; ro = 0.5; nm.xy = mix(nm.xy, vec2(0.5), 0.6); }
			float seal = w1.r * 0.0 + texture(wear, wp.xz * 0.021 + 0.7).r; c = mix(c, vec3(0.022), smoothstep(0.45, 0.95, seal) * 0.42);   // tar sealed joints
			float oil = smoothstep(0.62, 0.80, texture(noise_t, wp.xz * 0.11 + 0.2).r); c *= 1.0 - oil * 0.35; ro = mix(ro, 0.6, oil);
		}
		c = mix(c, c * 0.32, w1.r * (road + worn * 0.6) * smoothstep(60.0, 10.0, dist) * 0.8);
	}
	float pd = smoothstep(0.46, 0.57, n2 * 0.6 + n * 0.45 + (0.5 - a.r) * 0.10) * wet * puddle; float damp = wet * step(0.01, puddle + 0.02);
	ALBEDO = c * mix(1.0, 0.46, damp * 0.9) * mix(1.0, 0.6, pd); float road_like = clamp(puddle * 1.6 - 0.1, 0.10, 1.0); ROUGHNESS = mix(mix(ro, 0.24 + 0.22 * a.r, damp * 0.9 * road_like), 0.015, pd); METALLIC = met;
	nm = mix(nm, vec3(0.5, 0.5, 1.0), max(pd, damp * 0.35));
	if (wet > 0.03 && puddle > 0.0 && dist < 45.0) { vec2 rp = rings(wp.xz * 3.2, TIME * 1.5) * (0.08 + 0.60 * pd) * wet * smoothstep(45.0, 8.0, dist); nm.xy += rp * 0.55; }
	NORMAL_MAP = nm; NORMAL_MAP_DEPTH = 0.9; SPECULAR = mix(0.4, mix(0.14, 0.62, road_like), damp);
}
