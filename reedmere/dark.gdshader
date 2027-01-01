shader_type canvas_item;
// Night, with round holes where the lamps reach.
uniform vec4 shade : source_color = vec4(0.03, 0.03, 0.1, 1.0);
uniform vec2 area = vec2(100.0, 100.0);
uniform vec4 lamps[4];   // x, y and reach in pixels; w is 1 for a lamp that is lit

void fragment() {
	vec2 at = UV * area;
	float near = 2.0;
	for (int i = 0; i < 4; i++) {
		if (lamps[i].w > 0.5) {
			near = min(near, distance(at, lamps[i].xy) / max(lamps[i].z, 1.0));
		}
	}
	float dark = smoothstep(0.62, 1.05, near);
	// A warm glow near each lamp, thinning to clear water, then the night.
	float glow = pow(1.0 - smoothstep(0.0, 0.8, near), 1.6) * 0.34;
	float night = shade.a * dark;
	COLOR = vec4((vec3(1.0, 0.66, 0.2) * glow + shade.rgb * night) / max(glow + night, 0.001), max(night, glow));
}
