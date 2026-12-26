shader_type spatial;
render_mode cull_disabled;
// Kerb stones painted black and white at junctions and bends, worn by tyres.
uniform sampler2D noise_t : filter_linear_mipmap, repeat_enable; uniform sampler2D wear : filter_linear_mipmap, repeat_enable; varying vec3 wp;
void vertex(){ wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment(){
	float n = texture(noise_t, wp.xz * 0.0045).r; float a = wp.x + wp.z; float painted = smoothstep(0.49, 0.50, n); float stripe = step(0.5, fract((abs(dFdx(wp.x)) > abs(dFdx(wp.z)) ? a : a) * 0.62)); vec3 stone = vec3(0.40, 0.385, 0.36);
	float chip = texture(wear, vec2(a * 0.3, wp.y * 2.0)).g; vec3 c = mix(stone, mix(vec3(0.045), vec3(0.72, 0.71, 0.67), stripe), painted * (1.0 - chip * 0.65)); c *= 0.62 + 0.38 * smoothstep(-0.02, 0.10, wp.y); c *= 0.85 + 0.3 * texture(noise_t, wp.xz * 0.4).r;
	ALBEDO = c; ROUGHNESS = 0.8;
}
