shader_type canvas_item;
// One band of woven cloth. Bare warp above `fill`; below it every found word
// is a weft thread, on top of the warp wherever the picture is.

uniform sampler2D picture : filter_nearest;   // red: 0 ground, 0.5 half tone, 1 picture
uniform sampler2D threads : filter_nearest;   // x 0: colour; x 1: place across the thread, odd or even
uniform float fill = 0.0;
uniform float columns = 48.0;

void fragment() {
	float up = 1.0 - UV.y;
	float col = floor(UV.x * columns);
	float across = fract(UV.x * columns);
	float round_warp = sin(across * 3.14159);
	vec3 warp = mix(vec3(0.10, 0.085, 0.16), vec3(0.27, 0.22, 0.45), round_warp);
	vec4 colour = vec4(warp * step(0.18, across), 1.0);
	if (up <= fill) {
		vec3 weft = texture(threads, vec2(0.25, up)).rgb;
		vec2 place = texture(threads, vec2(0.75, up)).rg;
		float ink = texture(picture, vec2((col + 0.5) / columns, UV.y)).r;
		float odd = mod(col + (place.g > 0.5 ? 1.0 : 0.0), 2.0);
		float twill = mod(col + (place.g > 0.5 ? 2.0 : 0.0), 4.0);
		bool over = ink > 0.75 || (ink > 0.25 ? twill < 3.0 && odd < 1.0 || twill < 1.0 : false);
		float round_weft = 0.72 + 0.28 * sin(place.r * 3.14159);
		if (over) {
			colour.rgb = weft * round_weft * (0.9 + 0.1 * round_warp);
		} else {
			// The weft runs behind: a little of it shows between the warp.
			colour.rgb = mix(weft * 0.30, warp * 0.9, smoothstep(0.1, 0.45, round_warp)) * (odd > 0.5 ? 1.0 : 0.82);
			if (ink > 0.25) { colour.rgb = mix(colour.rgb, weft, 0.28); }
		}
	}
	COLOR = colour;
}
