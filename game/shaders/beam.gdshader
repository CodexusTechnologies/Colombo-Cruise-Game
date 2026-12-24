shader_type spatial;
render_mode unshaded, cull_disabled, blend_add, depth_draw_never, shadows_disabled;
uniform vec3 color : source_color = vec3(0.0, 0.8, 1.0);
void fragment(){ float y = 1.0 - UV.y; float a = pow(1.0 - UV.y * 0.0 - (1.0 - UV.y * 2.0) * 0.0, 1.0); float h = clamp(UV.y * 2.0, 0.0, 1.0); float w = 0.6 + 0.4 * sin(UV.x * 62.83 + TIME * 2.0); float r = smoothstep(0.06, 0.0, abs(fract(h * 1.0 + TIME * 0.35) - 0.5)); ALBEDO = color * (pow(h, 2.2) * w * 0.9 + r * 0.45 * h + smoothstep(0.96, 1.0, h) * 1.5); }
