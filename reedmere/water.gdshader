shader_type canvas_item;
// The water from the surface down to the bed: deeper is darker, light comes in
// slanting beams and ripples, and a current shows as long moving streaks.
uniform vec4 top : source_color = vec4(0.2, 0.5, 0.8, 1.0);
uniform vec4 deep : source_color = vec4(0.05, 0.1, 0.3, 1.0);
uniform float clock = 0.0;
uniform float light = 1.0;
uniform float current = 0.0;
uniform float motion = 1.0;
uniform vec2 span = vec2(900.0, 600.0);  // how much lake this shows, in units
uniform float from = 0.0;                // the lake's unit at the left edge

void fragment() {
	float x = from + UV.x * span.x;
	float y = UV.y * span.y;
	float t = clock * motion;
	vec3 colour = mix(top.rgb, deep.rgb, pow(UV.y, 0.72));
	float beam = sin((x - y * 0.42) * 0.011 + sin(t * 0.13) * 1.2) * 0.5 + 0.5;
	beam *= sin((x - y * 0.42) * 0.027 - t * 0.11) * 0.5 + 0.5;
	colour += vec3(0.75, 0.85, 1.0) * beam * light * 0.24 * pow(1.0 - UV.y, 1.6);
	float net = sin(x * 0.055 + sin(y * 0.05 + t * 0.8) * 1.6 + t * 0.5) + sin(x * 0.034 - y * 0.06 - t * 0.6);
	colour += vec3(0.8, 0.95, 1.0) * smoothstep(1.35, 1.95, net) * light * 0.28 * pow(1.0 - UV.y, 3.0);
	if (current != 0.0) {
		float lane = floor(y / 26.0);
		float shift = fract(sin(lane * 12.9898) * 43758.5453);
		float run = fract((x - clock * current * (0.5 + 0.5 * shift)) / 420.0 + shift);
		float streak = smoothstep(0.0, 0.25, run) * smoothstep(0.42, 0.3, run);
		float fine = smoothstep(0.42, 0.5, fract(y / 26.0)) * smoothstep(0.6, 0.52, fract(y / 26.0));
		colour += vec3(0.7, 0.95, 1.0) * streak * fine * 0.26;
	}
	COLOR = vec4(colour, 1.0);
}
