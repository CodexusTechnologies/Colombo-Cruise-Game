shader_type spatial;
// Skin with pores, softer light through thin parts and an oily sheen on the face.
uniform sampler2D tex : source_color, filter_linear_mipmap_anisotropic; uniform sampler2D noise_t : filter_linear_mipmap, repeat_enable; uniform vec3 tone : source_color = vec3(1.0);
void fragment(){
	vec3 c = texture(tex, UV).rgb * tone; float far = smoothstep(6.0, 1.5, length(VERTEX)); vec2 u = UV * 26.0; float p = texture(noise_t, u).r; float px = texture(noise_t, u + vec2(0.004, 0.0)).r - p; float py = texture(noise_t, u + vec2(0.0, 0.004)).r - p; float m = texture(noise_t, UV * 5.0).r;
	NORMAL = normalize(NORMAL + (TANGENT * px + BINORMAL * py) * 1.6 * far); c *= 0.975 + 0.05 * m; float f = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	ALBEDO = c * (1.0 + vec3(0.10, 0.0, -0.03) * f); ROUGHNESS = mix(0.56, 0.44, m); SPECULAR = 0.26; SSS_STRENGTH = 0.045; BACKLIGHT = c * vec3(0.10, 0.03, 0.02); AO = 1.0; ALBEDO *= mix(0.86, 1.06, smoothstep(0.0, 0.8, NORMAL.y * 0.5 + 0.5));
}
