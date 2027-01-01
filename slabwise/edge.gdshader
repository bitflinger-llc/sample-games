shader_type spatial;
render_mode unshaded, depth_draw_never, blend_mix, shadows_disabled;
// Drawn over every slab: a lit edge as wide on the screen whatever the slab's
// size, and a soft shade towards its foot, where it meets the one below.
uniform float glow = 0.55;
uniform float wide = 1.6;
uniform vec4 tint : source_color = vec4(0.93, 0.9, 1.0, 1.0);
varying float high;
varying float up;

void vertex() {
	high = sign(VERTEX.y);
	up = NORMAL.y;
}

void fragment() {
	vec2 atlas = UV * vec2(3.0, 2.0);
	vec2 f = fract(atlas);
	vec2 far = min(f, 1.0 - f) / max(fwidth(atlas), vec2(0.00001));
	float edge = 1.0 - smoothstep(wide * 0.6, wide * 1.7, min(far.x, far.y));
	float soft = 1.0 - smoothstep(0.0, wide * 6.0, min(far.x, far.y));
	float foot = up < 0.5 ? smoothstep(0.25, -1.0, high) * 0.42 : 0.0;
	float lit = max(edge, soft * 0.28) * glow;
	ALPHA = clamp(lit + foot * (1.0 - lit), 0.0, 1.0);
	ALBEDO = mix(vec3(0.05, 0.04, 0.12), tint.rgb, lit / max(ALPHA, 0.0001));
}
