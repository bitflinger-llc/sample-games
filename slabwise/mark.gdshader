shader_type spatial;
render_mode unshaded, depth_draw_never, blend_mix, cull_disabled, shadows_disabled;
// A flat outline on the tower: where the next slab should land.
uniform vec4 colour : source_color = vec4(0.18, 0.9, 0.77, 1.0);
uniform float fill = 0.1;
uniform float wide = 2.2;

void fragment() {
	vec2 far = min(UV, 1.0 - UV) / max(fwidth(UV), vec2(0.00001));
	float edge = 1.0 - smoothstep(wide * 0.7, wide * 1.5, min(far.x, far.y));
	ALBEDO = colour.rgb;
	ALPHA = max(edge, fill) * colour.a;
}
