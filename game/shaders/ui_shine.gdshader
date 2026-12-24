shader_type canvas_item;
// Light that sweeps across the title letters.
uniform float phase = -1.0; uniform vec4 top : source_color = vec4(1.0); uniform vec4 bottom : source_color = vec4(1.0); uniform float height = 110.0; varying vec2 p;
void vertex(){ p = VERTEX; }
void fragment(){ vec4 c = COLOR; float y = clamp(p.y / height, 0.0, 1.0); vec3 g = mix(top.rgb, bottom.rgb, y); g += vec3(1.0) * smoothstep(70.0, 0.0, abs(p.x + p.y * 0.4 - phase)) * 0.9; COLOR = vec4(g, c.a); }
