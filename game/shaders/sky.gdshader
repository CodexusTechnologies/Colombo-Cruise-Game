shader_type sky;
// Tropical sky with sun, moon, stars, layered clouds and warm horizons.
uniform vec3 sun_dir = vec3(0.0, 1.0, 0.0); uniform float cover = 0.45; uniform float storm = 0.0;
uniform sampler2D noise_t : filter_linear_mipmap, repeat_enable;
float h31(vec3 p){ p = fract(p * vec3(443.897, 441.423, 437.195)); p += dot(p, p.yzx + 19.19); return fract((p.x + p.y) * p.z); }
void sky(){
	vec3 d = EYEDIR; float y = max(d.y, 0.0); float sh = sun_dir.y; float day = smoothstep(-0.10, 0.22, sh); float dusk = exp(-(sh - 0.02) * (sh - 0.02) / 0.0225); float sd = dot(d, sun_dir);
	vec3 top = mix(vec3(0.004, 0.008, 0.026), vec3(0.075, 0.23, 0.56), day); vec3 hor = mix(vec3(0.016, 0.022, 0.05), vec3(0.56, 0.72, 0.86), day);
	float side = clamp(0.5 + 0.5 * dot(normalize(vec3(d.x, 0.0, d.z) + 1e-5), normalize(vec3(sun_dir.x, 0.0, sun_dir.z) + 1e-5)), 0.0, 1.0);
	hor = mix(hor, mix(vec3(0.42, 0.22, 0.34), vec3(1.25, 0.46, 0.13), pow(side, 1.6)), dusk * 0.9); top = mix(top, mix(vec3(0.10, 0.10, 0.27), vec3(0.28, 0.17, 0.32), side), dusk * 0.65);
	vec3 c = mix(hor, top, pow(clamp(y * 1.15, 0.0, 1.0), 0.55 + 0.15 * day));
	c += vec3(1.0, 0.55, 0.22) * pow(max(sd, 0.0), 7.0) * dusk * 0.55 + vec3(1.0, 0.9, 0.7) * pow(max(sd, 0.0), 60.0) * 0.25 * day;
	c = mix(c, vec3(dot(c, vec3(0.33))) * vec3(0.62, 0.68, 0.74), storm * 0.8);
	float sun = smoothstep(0.99972, 0.99985, sd) * step(-0.03, sun_dir.y); 
	if (day < 0.6) { vec3 sp = floor(d * 190.0); float s = h31(sp); vec3 f = fract(d * 190.0) - 0.5; c += vec3(0.9, 0.95, 1.0) * step(0.9972, s) * smoothstep(0.35, 0.0, length(f)) * (1.0 - day * 1.6) * smoothstep(0.02, 0.25, d.y) * (0.5 + 0.5 * sin(TIME * 2.0 + s * 900.0)) * 1.3; }
	vec3 md = normalize(vec3(-sun_dir.x, max(0.35, -sun_dir.y), -sun_dir.z + 0.35)); float m = dot(d, md); float disc = smoothstep(0.99955, 0.99965, m); c += (vec3(0.95, 0.94, 0.86) * disc * (0.75 + 0.5 * texture(noise_t, d.xz * 9.0).r) + vec3(0.2, 0.25, 0.35) * pow(max(m, 0.0), 180.0) * 0.18) * (1.0 - day);
	if (d.y > 0.01) {
		vec2 u = d.xz / (d.y + 0.11); vec2 w = vec2(TIME * 0.0016, TIME * 0.0007);
		float n = texture(noise_t, u * 0.055 + w).r * 0.55 + texture(noise_t, u * 0.15 + w * 1.8).r * 0.29 + texture(noise_t, u * 0.41 + w * 3.0).r * 0.16;
		float th = mix(0.62, 0.36, cover); float k = smoothstep(th, th + 0.16, n);
		float n2 = texture(noise_t, (u + sun_dir.xz * 0.35) * 0.055 + w).r * 0.6 + texture(noise_t, (u + sun_dir.xz * 0.2) * 0.15 + w * 1.8).r * 0.4; float lit = clamp(0.62 + (n - n2) * 2.4, 0.0, 1.2);
		vec3 cl = mix(vec3(0.028, 0.033, 0.055), mix(vec3(0.60, 0.65, 0.73), vec3(1.05, 1.03, 1.0), lit), day); cl = mix(cl, mix(vec3(0.36, 0.20, 0.31), vec3(1.5, 0.62, 0.27), clamp(lit * 0.8 + pow(side, 2.0) * 0.4, 0.0, 1.0)), dusk * 0.85); cl = mix(cl, vec3(0.30, 0.33, 0.37) * (0.12 + 0.88 * day), storm * 0.85);
		cl += vec3(0.06, 0.045, 0.03) * (1.0 - day) * smoothstep(0.5, 0.05, d.y);
		c = mix(c, cl, k * smoothstep(0.01, 0.16, d.y) * 0.94); sun *= 1.0 - k;
	}
	if (!AT_CUBEMAP_PASS) c += vec3(1.0, 0.86, 0.62) * sun * 14.0;
	if (d.y < 0.0) c = mix(hor, mix(vec3(0.01, 0.016, 0.03), vec3(0.17, 0.22, 0.24), day), smoothstep(0.0, -0.18, d.y));
	COLOR = c;
}
