shader_type canvas_item;
// Slow evening colours behind the phone apps.
void fragment(){
	vec2 u = UV; float t = TIME * 0.12; vec3 c = mix(vec3(0.10, 0.07, 0.26), vec3(0.62, 0.16, 0.30), smoothstep(0.15, 0.95, u.y + 0.12 * sin(u.x * 3.0 + t))); c = mix(c, vec3(1.0, 0.48, 0.22), smoothstep(0.75, 1.15, u.y + 0.08 * sin(u.x * 5.0 - t * 1.4))); c += vec3(0.10, 0.35, 0.45) * exp(-pow(length(u - vec2(0.85 + 0.1 * sin(t), 0.12)) * 2.2, 2.0)); c = mix(c, vec3(0.03, 0.03, 0.08), 0.42);
	for (int i = 0; i < 3; i++) { float f = float(i); float h = 0.80 + f * 0.055 + 0.035 * sin(u.x * (6.0 + f * 3.0) + f * 2.0); c = mix(c, vec3(0.05, 0.04, 0.12) * (1.4 - f * 0.4), smoothstep(h, h + 0.004, u.y) * 0.6); } COLOR = vec4(c, 1.0);
}
