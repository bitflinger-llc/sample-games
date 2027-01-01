// Glitter: the stroke's own colour, with bright specks that twinkle.
shader_type canvas_item;

// How much of the stroke sparkles, from 0 to 1.
uniform float sparkle = 0.15;
// How big a speck is, in pixels.
uniform float speck = 3.0;
// 1 to twinkle, 0 to hold still.
uniform float twinkling = 1.0;

// A number from 0 to 1 that looks random but is always the same for a spot.
float hash(vec2 spot) {
	return fract(sin(dot(spot, vec2(12.9898, 78.233))) * 43758.5453);
}

void fragment() {
	// Split the screen into specks, and give each one its own number.
	vec2 cell = floor(FRAGCOORD.xy / speck);
	float chance = hash(cell);
	// Each speck twinkles at its own moment.
	float twinkle = 0.5 + 0.5 * sin(TIME * 5.0 * twinkling + chance * 60.0);
	float lit = step(1.0 - sparkle, chance) * twinkle;
	// White specks can't be seen on a pale stroke, so there they are gold.
	float pale = smoothstep(0.55, 0.8, dot(COLOR.rgb, vec3(0.3, 0.6, 0.1)));
	vec3 bright = mix(vec3(1.0), vec3(0.8, 0.5, 0.05), pale);
	COLOR.rgb = mix(COLOR.rgb, bright, lit);
}
