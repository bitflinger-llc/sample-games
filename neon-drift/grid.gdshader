shader_type spatial;
render_mode unshaded;
// The floor: a dark plane with a glowing grid, drawn from world position so
// it needs no texture.

uniform vec3 base : source_color = vec3(0.02, 0.01, 0.05);
uniform vec3 line : source_color = vec3(0.36, 0.10, 0.62);
uniform float cell = 4.0;

varying vec3 world;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 at = world.xz / cell;
	vec2 near = abs(fract(at - 0.5) - 0.5) / fwidth(at);
	float on_line = 1.0 - min(min(near.x, near.y), 1.0);
	ALBEDO = mix(base, line, on_line * 0.8);
}
