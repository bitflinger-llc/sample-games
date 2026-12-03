// Glitter: the stroke's own colour, with specks of white that twinkle.
shader_type canvas_item;

// How much of the stroke sparkles, from 0 to 1.
uniform float sparkle = 0.15;
// How big a speck is, in pixels.
uniform float speck = 3.0;

// A number from 0 to 1 that looks random but is always the same for a spot.
float hash(vec2 spot) {
	return fract(sin(dot(spot, vec2(12.9898, 78.233))) * 43758.5453);
}

void fragment() {
	// Split the screen into specks, and give each one its own number.
	vec2 cell = floor(FRAGCOORD.xy / speck);
	float chance = hash(cell);
	// Each speck twinkles at its own moment.
	float twinkle = 0.5 + 0.5 * sin(TIME * 5.0 + chance * 60.0);
	float lit = step(1.0 - sparkle, chance) * twinkle;
	COLOR.rgb = mix(COLOR.rgb, vec3(1.0), lit);
}
