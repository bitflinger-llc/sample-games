shader_type canvas_item;
// A night with holes in it: each light is a place on the screen and a reach.
uniform vec3 lights[24];
uniform int count = 0;
uniform float depth = 0.93;
varying vec2 at;

void vertex() {
	at = VERTEX;
}

void fragment() {
	float dark = 1.0;
	for (int i = 0; i < count; i++) {
		float gap = distance(at, lights[i].xy) / max(lights[i].z, 1.0);
		dark *= smoothstep(0.45, 1.0, gap);
	}
	COLOR = vec4(0.055, 0.04, 0.11, dark * depth);
}
