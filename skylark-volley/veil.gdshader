shader_type canvas_item;
// Clouds, thin where the kite is.
uniform vec2 kite;
uniform float reach = 200.0;
varying vec2 at;

void vertex() {
	at = VERTEX;
}

void fragment() {
	COLOR.a *= mix(0.16, 1.0, smoothstep(0.72, 1.0, distance(at, kite) / reach));
}
