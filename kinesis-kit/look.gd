extends RefCounted
## How Kinesis is drawn. The default look is flat planes of colour with
## visible brushwork, light in two hard bands the way a painter blocks in
## shadow, and an ink line around people and machines. Everything on a
## surface (strokes, joints, stains, bumps) is worked out in the shader as
## it is drawn, so it costs nothing to store until `picture` lays a
## painting over it.

const Story := preload("res://layers/kinesis-kit/storybook.gd")

const INK := Color("0f0d15")
const STONE := Color("4a4654")
const WALL := Color("34323f")
const FLOOR := Color("3d3944")
const WOOD := Color("5e432b")
const BRASS := Color("a8843c")
const SHELL := Color("cfc7b8")
const STEEL := Color("8f8a82")
const DAYLIGHT := Color("b9cad6")
const LAMP := Color("f2c078")

## The looks the kit can draw in. `jewel` is the default: painted by hand
## in the Bitflinger jewel tones, amethyst in the shadows, a thin line.
## The looks the kit can draw in. A game picks one with the `kinesis.look`
## rule; every surface made by `paint` then follows it.
##   paint    brushwork, light in two hard bands, an ink line (the default)
##   comic    flat saturated colour, heavy ink, shadows broken into dots
##   worn     stains, scratches and dirt, with bumps the light catches
##   simple   clean pastel surfaces, soft light, a tone for each way a wall faces
##   cartoon  chunky flat-sided shapes, bright colour, light in soft steps
##   stark    a white world; people and machines are the only colour in it
## And five more comics, each drawn a different way:
##   ink      heavy black shadows with a torn edge, little colour, a pale rim
##   hatch    pen lines crossed in the shadows, the faded colour of old print
##   line     one even line, flat bright colour, a single soft shadow
##   manga    black, white and grey, with shadows as fine dot tone
##   neon     dark colour, shadows that run teal to violet, a hot rim of light
##   storybook  a model built by hand: chunky worn shapes, matte colour, soft
##              light. Only rooms made for it use it (`kinesis.storybook`)
const LOOKS := ["jewel", "paint", "comic", "ink", "hatch", "line", "manga", "neon", "worn", "simple", "cartoon", "stark", "storybook"]

const HEAD := """
shader_type spatial;
uniform vec3 colour : source_color = vec3(0.5);
uniform float strokes = 1.0;
uniform sampler2D picture : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform float picture_size = 0.0;
uniform vec3 picture_tint : source_color = vec3(1.0);
uniform int built = 0;
uniform sampler2D surface : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D miniature_grain : repeat_enable, filter_linear_mipmap;
uniform vec2 surface_size = vec2(0.0);
uniform float surface_depth = 0.0;
uniform float body = 0.0;
uniform float marks = 0.0;
varying vec4 mark;
varying vec2 face;
varying vec2 more;
varying vec3 at;
varying vec3 facing;
varying vec3 grain_at;
varying vec3 grain_way;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

float cloud(vec2 p) {
	return noise(p) * 0.5 + noise(p * 2.1 + 7.0) * 0.3 + noise(p * 4.3 + 13.0) * 0.2;
}

// What the surface is built from: stone blocks, planks or floor tiles.
// x is 1 on a joint, y is a number that differs from piece to piece.
vec2 pieces(vec2 uv) {
	vec2 size = vec2(0.9);
	float shift = 0.0;
	if (built == 1) {
		size = vec2(0.64, 0.32);
		shift = 0.5;
	} else if (built == 2) {
		size = vec2(1.9, 0.17);
		shift = 0.37;
	} else if (built != 3) {
		return vec2(0.0, 0.5);
	}
	vec2 p = uv / size;
	p.x += floor(p.y) * shift;
	vec2 f = fract(p);
	vec2 edge = min(f, 1.0 - f) * size;
	return vec2(1.0 - smoothstep(0.005, 0.016, min(edge.x, edge.y)), hash(floor(p)));
}

// Tilts the surface as if it rose and fell by `height` metres, so light
// catches bumps that are not there.
vec3 bumped(vec3 n, vec3 p, float height, float amount) {
	vec3 dpx = dFdx(p);
	vec3 dpy = dFdy(p);
	vec3 r1 = cross(dpy, n);
	vec3 r2 = cross(n, dpx);
	float det = dot(dpx, r1);
	vec3 slope = sign(det) * (dFdx(height) * r1 + dFdy(height) * r2);
	return normalize(abs(det) * n - amount * slope);
}

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	facing = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	// A person carries their marks with them; a wall keeps its own.
	grain_at = body > 0.5 ? VERTEX : at;
	grain_way = body > 0.5 ? NORMAL : facing;
	mark = CUSTOM0;
	face = UV;
	more = UV2;
}

void fragment() {
	vec3 n = abs(facing);
	vec3 g = abs(grain_way);
	vec2 uv = g.y > 0.6 ? grain_at.xz : (g.x > g.z ? grain_at.zy : grain_at.xy);
	// A mesh may carry its own colours at its corners.
	vec3 base = colour * COLOR.rgb;
	if (body < 0.5) {
		// Nothing was laid with a ruler: courses of stone and boards wander.
		uv += ((vec2(noise(uv * 0.8 + 3.0), noise(uv * 0.8 + 17.0)) - 0.5) * 0.3 + (vec2(noise(uv * 2.6 + 29.0), noise(uv * 2.6 + 41.0)) - 0.5) * 0.08) * WOBBLE;
	}
	if (marks > 0.5) {
		// Paint that stands in for triangles: a plane cut in two tones, a
		// trim, stripes, an eye. See `Body.mark`.
		int id = int(mark.a + 0.5);
		float m = 0.0;
		if (id == 1) {
			m = step(face.y, more.x);
		} else if (id == 8) {
			m = step(1.0 - more.x, face.y);
		} else if (id == 2) {
			m = step(1.0, face.x + face.y);
		} else if (id == 3) {
			m = step(face.x, face.y);
		} else if (id == 4) {
			m = step(0.5, fract(face.y * more.x));
		} else if (id == 5) {
			m = abs(step(0.5, fract(face.x * more.x)) - step(0.5, fract(face.y * more.y)));
		} else if (id == 7) {
			vec2 p = face - vec2(0.5, 0.36);
			float top = 0.2 - more.y * 0.26;
			float white = step(length(p / vec2(0.4, 0.22)), 1.0) * step(p.y, top);
			float iris = step(length((p - vec2(0.0, 0.03)) / vec2(0.17, 0.21)), 1.0) * step(p.y, top);
			float lid = step(abs(p.y - top + p.x * p.x * 1.1), 0.04) * step(abs(p.x), 0.42);
			float brow = step(abs(p.y - 0.44 - more.x * p.x), 0.06) * step(abs(p.x), 0.46);
			if (white + lid + brow < 0.5) {
				discard;
			}
			base = mix(vec3(0.82, 0.8, 0.78), colour * mark.rgb, max(iris, max(lid, brow)));
		} else if (id == 9) {
			if (length(face - 0.5) > 0.5) {
				discard;
			}
		} else if (id == 10) {
			vec2 e = min(face, 1.0 - face);
			if (min(e.x, e.y) > more.x) {
				discard;
			}
		}
		base = mix(base, colour * mark.rgb, m);
	}
	// What the surface is made of: a picture whose colour is its detail
	// about a middle grey and whose alpha is how high it stands.
	float relief = 0.0;
	float grain = 0.0;
	if (surface_size.x > 0.0) {
		vec4 laid = texture(surface, uv / surface_size);
		// Skin and hair say how little of it they take (`Body.weave`).
		int cut = int(mark.a + 0.5);
		grain = (body > 0.5 && marks > 0.5 && (cut == 0 || cut == 2 || cut == 3)) ? more.x : 1.0;
		base *= mix(vec3(1.0), laid.rgb * 2.2, grain);
		relief = laid.a * surface_depth * grain;
	}
	float weight = strokes;
	if (picture_size > 0.0) {
		// Every other tile is turned over, so any painting meets itself
		// at the edges and no seam shows.
		vec2 tile = abs(fract(uv / (picture_size * 2.0)) * 2.0 - 1.0);
		base = texture(picture, tile).rgb * picture_tint;
		weight *= 0.3;
	}
	// A surface map draws its own joints.
	vec2 made = surface_size.x > 0.0 ? vec2(0.0, 0.5) : pieces(uv);
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
	if (body > 0.5) {
		// People and machines are cut from flat planes, and each plane
		// takes the light on its own.
		//FLAT
	}
	if (body > 0.5) {
		// No two planes of a figure are quite the same shade, whatever
		// the light is doing. It is most of why a few planes look rich.
		float plane = dot(NORMAL, normalize(vec3(0.4, 0.75, 0.5)));
		base *= mix(PLANE_LOW, PLANE_HIGH, plane * 0.5 + 0.5);
	}
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0) * body;
	//SURFACE
	if (grain > 0.0) {
		// The bump map: the plane tilts as the surface rises and falls,
		// so every light catches it, and one fixed light always does, so
		// the relief still reads where the room's own light is flat.
		vec3 flat_way = NORMAL;
		NORMAL = bumped(NORMAL, VERTEX, relief, BUMP);
		float caught = 1.0 + clamp(dot(NORMAL - flat_way, normalize(vec3(0.4, 0.75, 0.5))) * 1.6, -0.45, 0.45);
		// Hollows hold shadow.
		caught *= mix(1.0, 0.94 + 0.14 * relief / max(surface_depth, 0.0001), grain);
		ALBEDO *= caught;
		EMISSION *= caught;
	}
}

void light() {
	float lit = dot(NORMAL, LIGHT);
	//LIGHT
}
"""

const SURFACE := {
	"storybook": """
	// A restrained matte pigment grain; no normal or UV distortion.
	float miniature = 0.975 + 0.05 * texture(miniature_grain, uv * 4.0).r;
	ALBEDO = base * miniature;
	// A little of the room's violet in the shade, and a pale edge.
	EMISSION = base * vec3(0.075, 0.055, 0.10) + smoothstep(0.45, 1.0, rim) * base * vec3(0.07, 0.06, 0.10);
""",
	"jewel": """
	// Painted by hand: long strokes laid one way and short ones across
	// them, shifting the hue as well as the tone.
	// Fine strokes fade with distance, where they would only glitter.
	float near = 1.0 - smoothstep(4.0, 14.0, length(VERTEX));
	float stroke = mix(0.5, noise(uv * vec2(1.1, 7.5) + 3.0) * 0.6 + noise(uv.yx * vec2(2.3, 13.0) + 11.0) * 0.4, mix(1.0, 0.55 + 0.45 * near, 1.0 - body));
	base *= (0.84 + 0.3 * made.y) * (1.0 - 0.55 * made.x);
	vec3 painted = mix(base * vec3(0.8, 0.78, 1.06), base * vec3(1.14, 1.04, 0.9), stroke);
	base = mix(base, painted, mix(0.4, 0.3, body) * weight);
	if (body < 0.5) {
		// Walls and furniture are cut in flat planes like the people, and
		// painted the same way: a plane is often two tones, corner to corner.
		NORMAL = normalize(cross(dFdy(VERTEX), dFdx(VERTEX)));
		base *= mix(0.9, 1.08, dot(NORMAL, normalize(vec3(0.4, 0.75, 0.5))) * 0.5 + 0.5);
		vec2 q = uv / (built > 0 ? vec2(1.28, 0.64) : vec2(0.46, 0.38));
		q.x += floor(q.y) * 0.37;
		vec2 ci = floor(q);
		vec2 cf = fract(q);
		float way = hash(ci + 5.0);
		float part_of = way < 0.5 ? step(1.0, cf.x + cf.y) : step(cf.x, cf.y);
		float cut = step(0.36, hash(ci + 9.0));
		float shade = hash(ci * 1.7 + part_of * cut * 13.0 + 2.0);
		// Stone and timber are painted lighter than they are, the way a
		// stage set is, so a dim room still reads on a small screen.
		base *= mix(0.88, 1.12, shade) * 1.5;
		base = mix(base, base * vec3(0.92, 0.9, 1.08), step(0.7, shade) * 0.5);
	}
	// Grime gathers where a wall meets the floor.
	base *= 1.0 - 0.35 * (1.0 - smoothstep(0.0, 0.8, at.y)) * (1.0 - body) * (1.0 - clamp(facing.y, 0.0, 1.0));
	ALBEDO = base;
	// Shadow is amethyst, never grey, and an aqua light catches the edges
	// of people and machines.
	// Rooms are lifted further than people, so play can always be read.
	EMISSION = base * vec3(0.07, 0.04, 0.16) * mix(2.6, 1.0, body) + smoothstep(0.55, 0.9, rim) * vec3(0.18, 0.9, 0.77) * 0.1;
""",
	"paint": """
	// Long strokes laid one way, short ones across them.
	float stroke = noise(uv * vec2(0.9, 6.5) + 3.0) * 0.65 + noise(uv.yx * vec2(2.5, 17.0)) * 0.35;
	base *= (0.93 + 0.14 * made.y) * (1.0 - 0.3 * made.x);
	ALBEDO = base * (1.0 + (stroke - 0.5) * 0.34 * weight);
""",
	"comic": """
	base *= 0.88 + 0.24 * made.y;
	float grey = dot(base, vec3(0.3, 0.59, 0.11));
	base = clamp(mix(vec3(grey), base, 1.3), 0.0, 1.0);
	// Joints are inked, and loose pen marks break up bare walls.
	float fleck = step(0.8, noise(uv * vec2(2.5, 46.0))) * step(0.6, noise(uv * 1.1 + 9.0)) * (1.0 - body);
	base = mix(base, vec3(0.012, 0.01, 0.02), max(made.x, fleck * 0.7));
	ALBEDO = base;
	EMISSION = base * vec3(0.05, 0.0, 0.12);
""",
	"ink": """
	base *= 0.9 + 0.2 * made.y;
	float fleck = step(0.74, noise(uv * vec2(2.0, 38.0))) * step(0.5, noise(uv * 0.9 + 9.0)) * (1.0 - body);
	base = mix(base, vec3(0.004), max(made.x, fleck));
	ALBEDO = base;
	// A thin pale edge, as if lit from behind.
	EMISSION = step(0.62, rim) * vec3(0.3, 0.36, 0.46);
""",
	"hatch": """
	base *= 0.9 + 0.2 * made.y;
	// Old print: the paper shows through and the colour sits unevenly.
	float paper = noise(FRAGCOORD.xy * 0.9) * 0.5 + noise(FRAGCOORD.xy * 0.17) * 0.5;
	base = mix(base, base * vec3(1.08, 1.03, 0.9) + vec3(0.03, 0.025, 0.01), 0.6) * (0.9 + 0.2 * paper);
	base = mix(base, vec3(0.03, 0.02, 0.02), made.x);
	ALBEDO = base;
""",
	"line": """
	base *= 0.96 + 0.08 * made.y;
	base = mix(base, base * 0.55, made.x);
	ALBEDO = base;
""",
	"manga": """
	float grey = dot(base, vec3(0.3, 0.59, 0.11)) * (0.92 + 0.16 * made.y);
	ALBEDO = mix(vec3(grey), vec3(0.005), made.x);
	EMISSION = vec3(step(0.7, rim) * 0.25);
""",
	"neon": """
	base *= 0.86 + 0.28 * made.y;
	base = mix(base, vec3(0.01, 0.0, 0.03), made.x);
	ALBEDO = base;
	// Shadows are never grey: teal near the floor, violet higher up.
	vec3 shade = mix(vec3(0.0, 0.32, 0.36), vec3(0.34, 0.06, 0.5), clamp(at.y / 2.4, 0.0, 1.0));
	EMISSION = base * shade * 1.5 + step(0.5, rim) * mix(vec3(1.0, 0.15, 0.55), vec3(0.1, 0.8, 1.0), step(0.0, facing.x)) * 0.9;
""",
	"worn": """
	float grime = cloud(uv * 1.7 + 4.0);
	float fine = noise(uv * 41.0);
	float scratch = step(0.9, noise(uv * vec2(1.6, 80.0) + 5.0)) * step(0.45, noise(uv * 0.7 + 2.0));
	// Dirt gathers where walls meet the floor.
	float low = (1.0 - smoothstep(0.0, 0.9, at.y)) * (1.0 - body);
	// Cloth wears; skin and glass (low `strokes`) barely do.
	float wear = mix(1.0, strokes * 0.6, body);
	base *= 0.8 + 0.34 * made.y;
	base = mix(base, base * vec3(0.5, 0.46, 0.4), smoothstep(0.42, 0.75, grime) * 0.75 * wear);
	base = mix(base, base * vec3(0.55, 0.5, 0.42), low * 0.6);
	base = mix(base, base * 1.7 + 0.04, scratch * 0.6 * wear);
	base = mix(base, base * 0.3, made.x);
	ALBEDO = base * (1.0 + (fine - 0.5) * 0.2 * wear);
	float height = grime * 0.03 + fine * 0.0025 - made.x * 0.012 - scratch * 0.002;
	NORMAL = bumped(NORMAL, VERTEX, height, mix(1.0, 0.4 * wear, body));
	ROUGHNESS = 0.5 + 0.45 * grime;
""",
	"simple": """
	// Every way a surface faces has its own tone, and colour lifts with height.
	float up = clamp(facing.y, 0.0, 1.0);
	base = mix(base, base * vec3(1.1, 1.06, 0.98) + 0.03, up);
	base = mix(base, base * vec3(0.78, 0.83, 1.0), n.x * (1.0 - n.y) * 0.85);
	float rise = clamp(at.y / 5.0, 0.0, 1.0);
	base = base * mix(0.86, 1.12, rise) + vec3(0.05, 0.02, 0.06) * rise;
	float contact = (1.0 - smoothstep(0.0, 0.45, at.y)) * (1.0 - up) * (1.0 - body);
	base *= 1.0 - 0.25 * contact;
	base *= (0.96 + 0.08 * made.y) * (1.0 - 0.1 * made.x);
	ALBEDO = clamp(base, 0.0, 1.0);
""",
	"cartoon": """
	// Each flat side takes the light on its own.
	NORMAL = normalize(cross(dFdy(VERTEX), dFdx(VERTEX)));
	base *= (0.76 + 0.44 * made.y) * (0.9 + 0.2 * noise(uv * 1.3 + 2.0));
	base = mix(base * vec3(0.8, 0.78, 0.96), base * vec3(1.12, 1.08, 0.96), facing.y * 0.5 + 0.5);
	base = mix(base, base * vec3(0.3, 0.22, 0.26), made.x);
	ALBEDO = clamp(base, 0.0, 1.0);
""",
	"stark": """
	if (body < 0.5) {
		float grey = dot(base, vec3(0.3, 0.59, 0.11));
		base = vec3(mix(0.62, 0.9, clamp(grey * 3.0, 0.0, 1.0)));
		float contact = (1.0 - smoothstep(0.0, 0.5, at.y)) * (1.0 - clamp(facing.y, 0.0, 1.0));
		base *= (1.0 - 0.12 * made.x) * (1.0 - 0.14 * contact);
	} else {
		NORMAL = normalize(cross(dFdy(VERTEX), dFdx(VERTEX)));
	}
	ALBEDO = base;
""",
}

const LIGHT := {
	"storybook": """
	// One soft wrap from light to shade, and no shine.
	float soft = clamp(lit * 0.72 + 0.28, 0.0, 1.0);
	DIFFUSE_LIGHT += soft * soft * 0.60 * ATTENUATION * LIGHT_COLOR / PI;
	float sheen = pow(max(dot(NORMAL, normalize(LIGHT + VIEW)), 0.0), 9.0);
	SPECULAR_LIGHT += sheen * 0.005 * ATTENUATION * LIGHT_COLOR;
""",
	"jewel": """
	// Three tones, and the edges between them are dragged by the brush.
	// Only the angle to the light is banded: its fall-off stays smooth.
	float drag = (noise(at.xy * vec2(3.0, 11.0) + at.z * 5.0) - 0.5) * 0.06 * (1.0 - body);
	float band = smoothstep(-0.02, 0.1, lit + drag) * 0.5 + smoothstep(0.4, 0.6, lit + drag) * 0.5;
	DIFFUSE_LIGHT += band * ATTENUATION * LIGHT_COLOR * vec3(1.1, 1.0, 0.88) / PI;
""",
	"paint": """
	float band = smoothstep(-0.02, 0.04, lit) * 0.55 + smoothstep(0.5, 0.56, lit) * 0.45;
	DIFFUSE_LIGHT += band * ATTENUATION * LIGHT_COLOR / PI;
""",
	"comic": """
	float v = clamp(lit, 0.0, 1.0) * ATTENUATION;
	// Half-lit areas are printed as dots, the way a comic is.
	vec2 grid = mat2(vec2(0.707, -0.707), vec2(0.707, 0.707)) * FRAGCOORD.xy / 10.0;
	float spot = length(fract(grid) - 0.5) * 1.6;
	float band = step(0.5, v) * 0.5 + step(spot, v * 2.2) * 0.5;
	DIFFUSE_LIGHT += band * LIGHT_COLOR / PI;
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	SPECULAR_LIGHT += step(0.4, rim * v) * LIGHT_COLOR * 0.12;
""",
	"ink": """
	// Light or black, nothing between, and the edge between them is torn.
	float tear = (noise(at.xz * 23.0 + at.y * 31.0) - 0.5) * 0.1;
	DIFFUSE_LIGHT += step(0.06, lit * ATTENUATION + tear) * LIGHT_COLOR / PI * 1.3;
""",
	"hatch": """
	float v = clamp(lit, 0.0, 1.0) * ATTENUATION;
	// One set of pen lines where the light thins, a second across it in shadow.
	float one = step(0.2, fract((FRAGCOORD.x + FRAGCOORD.y) / 15.0));
	float two = step(0.2, fract((FRAGCOORD.x - FRAGCOORD.y * 0.6) / 15.0));
	float pen = v > 0.3 ? 1.0 : (v > 0.07 ? one : one * two);
	DIFFUSE_LIGHT += mix(0.15, 1.0, pen) * (0.55 + 0.45 * step(0.07, v)) * LIGHT_COLOR / PI * 0.95;
""",
	"line": """
	DIFFUSE_LIGHT += step(0.12, lit * ATTENUATION) * LIGHT_COLOR / PI * 0.55;
""",
	"manga": """
	float v = clamp(lit, 0.0, 1.0) * ATTENUATION;
	vec2 grid = mat2(vec2(0.707, -0.707), vec2(0.707, 0.707)) * FRAGCOORD.xy / 6.0;
	float tone = step(0.36, length(fract(grid) - 0.5));
	// Paper has no colour, so neither does the light.
	DIFFUSE_LIGHT += (v > 0.3 ? 1.0 : (v > 0.04 ? tone * 0.8 : 0.0)) * vec3(dot(LIGHT_COLOR, vec3(0.3, 0.59, 0.11))) / PI * 1.7;
""",
	"neon": """
	float v = clamp(lit, 0.0, 1.0) * ATTENUATION;
	DIFFUSE_LIGHT += (step(0.08, v) * 0.7 + step(0.45, v) * 0.3) * LIGHT_COLOR * vec3(1.15, 0.95, 0.8) / PI * 1.7;
""",
	"worn": """
	float v = clamp(lit, 0.0, 1.0) * ATTENUATION;
	DIFFUSE_LIGHT += v * LIGHT_COLOR / PI;
	SPECULAR_LIGHT += pow(max(dot(NORMAL, normalize(LIGHT + VIEW)), 0.0), 28.0) * v * 0.2 * (1.0 - ROUGHNESS) * LIGHT_COLOR;
""",
	"simple": """
	float wrap = clamp(lit * 0.6 + 0.4, 0.0, 1.0);
	DIFFUSE_LIGHT += wrap * wrap * mix(0.35, 1.0, ATTENUATION) * LIGHT_COLOR / PI;
""",
	"cartoon": """
	float v = lit * ATTENUATION;
	float band = smoothstep(0.0, 0.08, v) * 0.5 + smoothstep(0.45, 0.53, v) * 0.3 + smoothstep(0.8, 0.88, v) * 0.2;
	DIFFUSE_LIGHT += band * LIGHT_COLOR / PI;
""",
	"stark": """
	if (body < 0.5) {
		DIFFUSE_LIGHT += (lit * 0.3 + 0.7) * mix(0.6, 1.0, ATTENUATION) * LIGHT_COLOR / PI * 0.6;
	} else {
		float v = clamp(lit, 0.0, 1.0) * ATTENUATION;
		DIFFUSE_LIGHT += v * LIGHT_COLOR / PI;
		SPECULAR_LIGHT += pow(max(dot(NORMAL, normalize(LIGHT + VIEW)), 0.0), 40.0) * v * LIGHT_COLOR * 0.5;
	}
""",
}

const OUTLINE := """
shader_type spatial;
render_mode cull_front, unshaded;
uniform float grow = 0.012;
uniform vec3 ink : source_color = vec3(0.06, 0.05, 0.08);
void vertex() {
	// A mesh can thin its own line where the shapes are small.
	VERTEX += NORMAL * grow * COLOR.a;
}
void fragment() {
	ALBEDO = ink;
}
"""

## How much of a room's own fill light each look keeps. The brighter
## looks lift every colour, so they need less light to read.
## How much brighter lamps burn in each look. 1 where the look says nothing.
const LAMPS := {"jewel": 1.6}

const FILL := {"storybook": 0.72, "jewel": 2.0, "comic": 0.9, "ink": 0.26, "hatch": 0.4, "line": 0.75, "manga": 0.5, "neon": 0.3, "simple": 0.5, "cartoon": 0.62, "stark": 0.42}

## How heavy the ink line is in each look. 0 is none.
const LINE := {"storybook": 0.0, "jewel": 0.6, "paint": 1.0, "comic": 1.9, "ink": 2.4, "hatch": 1.3, "line": 1.1, "manga": 1.6, "neon": 1.2, "worn": 0.0, "simple": 0.0, "cartoon": 0.9, "stark": 0.0}
## How round things are. Under 1, shapes show their flat sides.
const ROUND := {"storybook": 0.45, "jewel": 0.26, "paint": 0.5, "comic": 0.4, "ink": 0.4, "hatch": 0.4, "line": 0.4, "manga": 0.4, "neon": 0.4, "worn": 0.6, "simple": 0.6, "cartoon": 0.4, "stark": 0.45}

## The look of the room being made or played, where it differs from the
## game's. The kit sets it as it makes each room.
static var here := ""

static var _shaders := {}
static var _outline: Shader


## The look in use: one of LOOKS.
static func look() -> String:
	if here != "":
		return here
	var named := str(Variations.rule("kinesis.look", "jewel"))
	# A storybook room is made as one, so it is never the look of a whole game.
	return named if named in LOOKS and named != "storybook" else "jewel"


## Whether what is being made is for a storybook room.
static func story() -> bool:
	return here == "storybook"


## A colour as this look shows it: brighter and cleaner in the simple and
## cartoon looks, stronger in the comic one. Near-black stays as it is.
static func tone(colour: Color, inked := false) -> Color:
	if colour.v < 0.12:
		return colour
	var out := colour
	match look():
		"comic":
			out.s = minf(colour.s * 1.25, 1.0)
			out.v = minf(colour.v * 1.15, 1.0)
		"ink":
			out.s = colour.s * 0.8
		"hatch":
			out.s = colour.s * 0.85
			out.v = lerpf(colour.v, 1.0, 0.12)
		"line":
			out.v = lerpf(colour.v, 1.0, 0.42)
			out.s = minf(colour.s * 1.25, 0.8)
		"manga":
			out.s = 0.0
			out.v = lerpf(colour.v, 1.0, 0.3)
		"neon":
			out.s = minf(colour.s * 1.4, 1.0)
			out.v = colour.v * 0.9
		"worn":
			out.s = colour.s * 0.9
		"simple":
			out.v = lerpf(colour.v, 1.0, 0.5)
			out.s = minf(colour.s * 1.05, 0.55)
		"cartoon":
			out.v = lerpf(colour.v, 1.0, 0.36)
			out.s = minf(colour.s * 1.45, 1.0)
		"stark":
			if inked:
				# Machines glow like coals; people keep their own colour.
				out = Color("e2401c") if colour.s < 0.25 else Color.from_hsv(colour.h, 0.72, maxf(colour.v, 0.78))
	return out


## A painted surface. `inked` marks a person or a machine: it gets the
## outline where the look has one. Use it on things with soft shapes,
## because a box's outline opens at its corners.
static func paint(colour: Color, inked := false, strokes := 1.0, grow := 0.012) -> ShaderMaterial:
	var named := look()
	if not _shaders.has(named):
		var shader := Shader.new()
		shader.code = HEAD.replace("WOBBLE", "0.5" if named == "jewel" else "0.0").replace("PLANE_LOW", "0.94" if named == "storybook" else ("0.86" if named == "jewel" else "0.66")).replace("PLANE_HIGH", "1.04" if named == "storybook" else ("1.08" if named == "jewel" else "1.16")).replace("BUMP", "0.30" if named == "storybook" else "2.5").replace("//FLAT", "NORMAL = normalize(NORMAL);" if named == "storybook" else "NORMAL = normalize(cross(dFdy(VERTEX), dFdx(VERTEX)));").replace("//SURFACE", SURFACE[named]).replace("//LIGHT", LIGHT[named])
		_shaders[named] = shader
		_outline = Shader.new()
		_outline.code = OUTLINE
	var material := ShaderMaterial.new()
	material.shader = _shaders[named]
	material.set_shader_parameter("colour", tone(colour, inked))
	material.set_shader_parameter("strokes", strokes)
	material.set_shader_parameter("body", 1.0 if inked else 0.0)
	if named == "storybook":
		material.set_shader_parameter("miniature_grain", Story.still().get_shader_parameter("grain"))
	surface(material, "cloth" if inked else "plaster")
	var weight: float = LINE[named]
	if inked and weight > 0.0:
		var line := ShaderMaterial.new()
		line.shader = _outline
		line.set_shader_parameter("grow", grow * weight)
		if named == "cartoon":
			line.set_shader_parameter("ink", tone(colour).darkened(0.72))
		material.next_pass = line
	return material


## Says what a surface is built from, so it shows joints: "blocks" of
## stone, "planks" or floor "tiles". Each look draws them its own way,
## and none of it is stored: the pattern is worked out as it is drawn.
static func built(material: ShaderMaterial, from: String) -> ShaderMaterial:
	material.set_shader_parameter("built", ["", "blocks", "planks", "tiles"].find(from))
	surface(material, {"blocks": "brick", "planks": "planks", "tiles": "flags"}.get(from, "plaster"))
	return material


## The surface maps: for each, its picture, how many metres one copy
## covers, and how many metres its highest point stands above its lowest.
const SURFACES := {
	"brick": [preload("surfaces/brick.webp"), Vector2(2.56, 2.56), 0.014],
	"flags": [preload("surfaces/flags.webp"), Vector2(2.7, 2.7), 0.012],
	"planks": [preload("surfaces/planks.webp"), Vector2(1.9, 1.36), 0.008],
	"timber": [preload("surfaces/timber.webp"), Vector2(1.1, 1.1), 0.008],
	"iron": [preload("surfaces/iron.webp"), Vector2(1.2, 1.2), 0.006],
	"plaster": [preload("surfaces/plaster.webp"), Vector2(1.6, 1.6), 0.004],
	"stone": [preload("surfaces/stone.webp"), Vector2(1.5, 1.5), 0.016],
	"cloth": [preload("surfaces/cloth.webp"), Vector2(0.42, 0.42), 0.004],
}

static var _maps := {}


## Says what a painted surface is made of, so it gets that material's
## texture and bump map: "brick", "flags", "planks", "timber", "iron",
## "plaster", "stone" or "cloth". The texture only adds detail: the colour
## is still the one the material was painted. `paint` starts everything as
## plaster (people and machines as cloth), and `built` picks brick, planks
## or flags. "" takes the map off. The `kinesis.surfaces` rule set to false
## turns every map off.
static func surface(material: ShaderMaterial, of: String) -> ShaderMaterial:
	if story() or not SURFACES.has(of) or not bool(Variations.rule("kinesis.surfaces", true)):
		material.set_shader_parameter("surface_size", Vector2.ZERO)
		return material
	if not _maps.has(of):
		# Smaller copies for far away, so a distant wall does not glitter.
		var image: Image = (SURFACES[of][0] as Texture2D).get_image()
		if image.is_compressed():
			image.decompress()
		image.generate_mipmaps()
		_maps[of] = ImageTexture.create_from_image(image)
	material.set_shader_parameter("surface", _maps[of])
	material.set_shader_parameter("surface_size", SURFACES[of][1])
	material.set_shader_parameter("surface_depth", SURFACES[of][2])
	return material


## Lays a painting over a painted surface. `metres` is how wide one copy of
## it is in the world. It repeats mirrored, so it need not be made to tile.
static func picture(material: ShaderMaterial, painting: Texture2D, metres: float, tint := Color.WHITE) -> void:
	material.set_shader_parameter("picture", painting)
	material.set_shader_parameter("picture_size", metres)
	material.set_shader_parameter("picture_tint", tint)


## Light with no surface: a window pane, a lamp, a shaft of daylight.
static func glow(colour: Color, additive := false) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.albedo_color = colour
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	if colour.a < 1.0 or additive:
		material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	if additive:
		material.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	return material


## How many sides a round shape of this radius needs to look round. A
## finger gets ten, a head two dozen, a machine's body three dozen. Detail
## costs nothing to store, but every triangle is drawn every frame, several
## times over once shadows and outlines are counted, so small things get
## only what the eye can see.
static func around(radius: float) -> int:
	var fine: float = ROUND.get(look(), 1.0)
	return clampi(int((8.0 + radius * 160.0) * fine), 8 if fine >= 1.0 else 5, 36)


## Things smaller than a fist cast no shadow of their own: nobody would
## see it, and it would be drawn once more for every light that has one.
static func small(instance: MeshInstance3D, radius: float) -> MeshInstance3D:
	if radius < 0.05:
		instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return instance


## A number from -1 to 1 that is always the same for the same place.
static func _chance(a: int, b: int, c: int, d: int) -> float:
	return float(posmod(hash(Vector4i(a, b, c, d)), 20001)) / 10000.0 - 1.0


## Nothing in Kinesis is made by a machine. Every shape that passes
## through here is knocked a little out of true: it tapers, leans, bows
## along its length, twists, and each corner sits slightly off. `key` is
## where the thing is, so two crates side by side come out differently and
## the same crate comes out the same every time. What stops a student is
## left exact, so this never changes how a room plays.
static func handmade(mesh: Mesh, key: Vector3, place = null) -> ArrayMesh:
	var arrays := mesh.surface_get_arrays(0)
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	if points.is_empty():
		return mesh as ArrayMesh
	var low := points[0]
	var high := points[0]
	for p in points:
		low = low.min(p)
		high = high.max(p)
	var size := high - low
	var mid := (low + high) / 2.0
	var long := size.max_axis_index()
	var a := (long + 1) % 3
	var b := (long + 2) % 3
	var length := maxf(size[long], 0.0001)
	var thin := length
	for axis in 3:
		if size[axis] > 0.0005:
			thin = minf(thin, size[axis])
	var seed := hash(Vector3i((key * 97.0).round()) + Vector3i((size * 1013.0).round()))
	# Walls and floors keep their line; they only lose their flatness.
	var big := length > 6.0
	var free := 0.0 if big else 1.0
	var taper := Vector2(_chance(seed, 1, 0, 0), _chance(seed, 2, 0, 0)) * 0.04 * free
	var bow := Vector2(_chance(seed, 3, 0, 0), _chance(seed, 4, 0, 0)) * minf(0.02 * length, 0.035) * free
	var lean := Vector2(_chance(seed, 5, 0, 0), _chance(seed, 6, 0, 0)) * minf(0.012 * length, 0.02) * free
	var twist := _chance(seed, 7, 0, 0) * 0.06 * free
	var knock := clampf(0.015 * thin, 0.0012, 0.012)
	# A flat thing stays flat: it only loses its square corners.
	if size[a] <= 0.0005 or size[b] <= 0.0005:
		twist = 0.0
		var keep := Vector2(1.0 if size[a] > 0.0005 else 0.0, 1.0 if size[b] > 0.0005 else 0.0)
		bow *= keep
		lean *= keep
	for i in points.size():
		var p := points[i]
		var q := Vector3i((p * 1000.0).round())
		var t := (p[long] - mid[long]) / length
		var across := Vector2(p[a] - mid[a], p[b] - mid[b])
		across *= Vector2.ONE + taper * t * 2.0
		across = across.rotated(twist * t)
		across += bow * (1.0 - 4.0 * t * t) + lean * t
		p[a] = mid[a] + across.x
		p[b] = mid[b] + across.y
		for axis in 3:
			if size[axis] > 0.0005:
				p[axis] += _chance(q.x, q.y, q.z, seed + axis) * knock
		if place != null:
			# Bent where it stands, so walls, floors and what leans on them
			# bend together and no line runs straight for long.
			var set_at: Transform3D = place
			p += set_at.basis.inverse() * drift(set_at * p)
		points[i] = p
	arrays[Mesh.ARRAY_VERTEX] = points
	var out := ArrayMesh.new()
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return out


## How far out of true the world is at `p`: a slow swell and a shorter one
## across it. Floors keep their level, so nobody trips on what they see.
static func drift(p: Vector3) -> Vector3:
	var x := (sin(p.y * 1.9 + p.z * 1.3 + 0.7) + sin(p.z * 0.83 + 2.1) * 0.8) * 0.035 + sin(p.y * 3.3 + p.z * 2.9 + 1.0) * 0.022
	var z := (sin(p.y * 1.7 + p.x * 1.2 + 4.0) + sin(p.x * 0.9 + 1.3) * 0.8) * 0.035 + sin(p.y * 3.1 + p.x * 3.4 + 2.0) * 0.022
	var y := ((sin(p.x * 1.6 + 0.4) + sin(p.z * 1.4 + 2.0)) * 0.022 + sin(p.x * 3.4 + p.z * 3.0) * 0.014) * smoothstep(0.08, 1.2, absf(p.y))
	return Vector3(x, y, z) * 0.5


## Spilled water has no edge a compass could draw: a flat shape with an
## uneven rim, different for every puddle.
static func pool(key: Vector3) -> ArrayMesh:
	var seed := hash(Vector3i((key * 31.0).round()))
	var points := PackedVector3Array([Vector3.ZERO])
	var normals := PackedVector3Array([Vector3.UP])
	var indices := PackedInt32Array()
	var rim := 18
	var lobes := 2 + posmod(seed, 3)
	for i in rim:
		var angle := TAU * float(i) / float(rim)
		var reach := 0.86 + 0.2 * sin(angle * lobes + float(seed % 7)) + 0.16 * _chance(seed, i, 0, 0)
		points.append(Vector3(cos(angle) * reach, 0.0, sin(angle) * reach))
		normals.append(Vector3.UP)
		indices.append_array(PackedInt32Array([0, 1 + (i + 1) % rim, 1 + i]))
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_INDEX] = indices
	var out := ArrayMesh.new()
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return out

## Puts a mesh in the world. It is made by hand on the way (`handmade`)
## unless `exact` says to leave it alone.
static func part(parent: Node3D, mesh: Mesh, at: Vector3, material: Material, turn := Vector3.ZERO, exact := false) -> MeshInstance3D:
	var instance := MeshInstance3D.new()
	if story() and not exact and material is ShaderMaterial and material.get_shader_parameter("marks") == null:
		# Kept as numbers until the room is whole, then gathered with the rest.
		var tint: Color = material.get_shader_parameter("colour")
		var shape := Story.soften(mesh, tint.lightened(0.1), hash(Vector3i((at * 97.0).round())))
		instance.position = at
		instance.rotation_degrees = turn
		parent.add_child(instance)
		if Story.gathering:
			instance.set_meta("shape", shape)
		else:
			var alone := ArrayMesh.new()
			alone.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, shape)
			instance.mesh = alone
			instance.material_override = Story.moving()
			instance.layers = 3
		return instance
	if story():
		exact = true
	if not exact:
		var where := at + parent.position * 1.7
		if parent.get_parent() is Node3D:
			where += (parent.get_parent() as Node3D).position * 2.3
		# What rides on a machine or a person is not bent by the room.
		var place = Transform3D(Basis.from_euler(turn * PI / 180.0), at)
		var up: Node = parent
		while up is Node3D:
			if up is Skeleton3D or up is BoneAttachment3D or up is CharacterBody3D or up is RigidBody3D or up.is_in_group("usher"):
				place = null
				break
			place = (up as Node3D).transform * place
			up = up.get_parent()
		mesh = handmade(mesh, where, place)
	instance.mesh = mesh
	instance.position = at
	instance.rotation_degrees = turn
	instance.material_override = material
	parent.add_child(instance)
	return instance


## A storybook shape made ahead, put in the room to be gathered with the rest.
static func _piled(parent: Node3D, pile: Story.Pile, at := Transform3D.IDENTITY) -> MeshInstance3D:
	if not Story.gathering:
		var alone := Story.put(parent, pile)
		alone.transform = at
		return alone
	var instance := MeshInstance3D.new()
	instance.set_meta("shape", pile.arrays())
	instance.transform = at
	parent.add_child(instance)
	return instance


static func box(parent: Node3D, size: Vector3, at: Vector3, material: Material, turn := Vector3.ZERO) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = size
	# Cut into lengths, so a long board can bow and a wall can ripple.
	if story():
		return part(parent, mesh, at, material, turn)
	mesh.subdivide_width = clampi(int(size.x / 0.45), 0, 36)
	mesh.subdivide_height = clampi(int(size.y / 0.45), 0, 36)
	mesh.subdivide_depth = clampi(int(size.z / 0.45), 0, 36)
	return part(parent, mesh, at, material, turn)


static func capsule(parent: Node3D, radius: float, height: float, at: Vector3, material: Material, turn := Vector3.ZERO) -> MeshInstance3D:
	var mesh := CapsuleMesh.new()
	mesh.radius = radius
	mesh.height = height
	mesh.radial_segments = around(radius)
	mesh.rings = maxi(around(radius) / 4, 2)
	return small(part(parent, mesh, at, material, turn), radius)


static func ball(parent: Node3D, radius: Vector3, at: Vector3, material: Material) -> MeshInstance3D:
	var mesh := SphereMesh.new()
	mesh.radius = 1.0
	mesh.height = 2.0
	var widest := maxf(radius.x, maxf(radius.y, radius.z))
	mesh.radial_segments = around(widest)
	mesh.rings = around(widest) / 2
	var instance := part(parent, mesh, at, material)
	instance.scale = radius
	return small(instance, widest)


static func drum(parent: Node3D, top: float, bottom: float, height: float, at: Vector3, material: Material, turn := Vector3.ZERO) -> MeshInstance3D:
	var mesh := CylinderMesh.new()
	mesh.top_radius = top
	mesh.bottom_radius = bottom
	mesh.height = height
	mesh.radial_segments = around(maxf(top, bottom))
	mesh.rings = clampi(int(height / 0.4), 1, 20)
	return small(part(parent, mesh, at, material, turn), maxf(top, bottom))


## A shape turned on a lathe: `profile` is a list of Vector2(radius, height)
## from the bottom up, spun round the Y axis. This is how limbs, bodies,
## heads and columns get their curves. It is made here from numbers, so it
## adds nothing to the size of the layer however fine it is.
static func turned(parent: Node3D, profile: Array, at: Vector3, material: Material, squash := Vector3.ONE, segments := 0) -> MeshInstance3D:
	var widest := 0.0
	for point in profile:
		widest = maxf(widest, point.x)
	if segments <= 0:
		segments = around(widest)
	# Run a smooth curve through the profile, two new points to each
	# stretch, so a few numbers give a rounded shape with no flat bands.
	var points: Array[Vector2] = []
	var last := profile.size() - 1
	for i in last:
		var p0: Vector2 = profile[maxi(i - 1, 0)]
		var p1: Vector2 = profile[i]
		var p2: Vector2 = profile[i + 1]
		var p3: Vector2 = profile[mini(i + 2, last)]
		for step in 3:
			var t := float(step) / 3.0
			var point := 0.5 * ((2.0 * p1) + (p2 - p0) * t + (2.0 * p0 - 5.0 * p1 + 4.0 * p2 - p3) * t * t + (3.0 * p1 - p0 - 3.0 * p2 + p3) * t * t * t)
			points.append(Vector2(maxf(point.x, 0.0), point.y))
	points.append(profile[last])
	# Close each end with a point on the axis, so nothing is left open.
	if points[0].x > 0.0005:
		points.insert(0, Vector2(0.0, points[0].y))
	if points[-1].x > 0.0005:
		points.append(Vector2(0.0, points[-1].y))
	var vertices := PackedVector3Array()
	var normals := PackedVector3Array()
	var indices := PackedInt32Array()
	var rings := points.size()
	for i in rings:
		var before: Vector2 = points[maxi(i - 1, 0)]
		var after: Vector2 = points[mini(i + 1, rings - 1)]
		var along := (after - before).normalized()
		# The surface faces away from the axis, square to the profile.
		var out := Vector2(along.y, -along.x)
		for j in segments + 1:
			var angle := TAU * float(j) / float(segments)
			var around := Vector3(cos(angle), 0.0, sin(angle))
			vertices.append(Vector3(around.x * points[i].x, points[i].y, around.z * points[i].x))
			normals.append(Vector3(around.x * out.x, out.y, around.z * out.x).normalized())
	for i in rings - 1:
		for j in segments:
			var a := i * (segments + 1) + j
			var b := a + 1
			var c := a + segments + 1
			var d := c + 1
			indices.append_array(PackedInt32Array([a, b, c, b, d, c]))
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_INDEX] = indices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var instance := part(parent, mesh, at, material)
	instance.scale = squash
	return instance


## A shape cut from flat planes, the way a figure is whittled from wood.
## `cuts` runs from the bottom up; each is [height, half width, half depth],
## and may add [forward, across] to move that cut off the axis. `sides` flat
## sides run round it, and `spin` turns them (radians). Four sides make a
## box, three a wedge, six or eight a limb or a body. A few planes with
## clear edges read as more detail than a smooth shape with many.
static func hewn(parent: Node3D, cuts: Array, at: Vector3, material: Material, sides := 6, spin := 0.0, turn := Vector3.ZERO) -> MeshInstance3D:
	var vertices := PackedVector3Array()
	var normals := PackedVector3Array()
	var indices := PackedInt32Array()
	var count := cuts.size()
	for cut in cuts:
		var forward: float = cut[3] if cut.size() > 3 else 0.0
		var across: float = cut[4] if cut.size() > 4 else 0.0
		for j in sides:
			var angle := spin + TAU * (float(j) + 0.5) / float(sides)
			vertices.append(Vector3(across + cos(angle) * cut[1], cut[0], forward + sin(angle) * cut[2]))
			var out := Vector3(cos(angle) * cut[2], 0.0, sin(angle) * cut[1])
			normals.append(out.normalized() if out.length() > 0.00001 else Vector3(cos(angle), 0.0, sin(angle)))
	for i in count - 1:
		for j in sides:
			var a := i * sides + j
			var b := i * sides + (j + 1) % sides
			indices.append_array(PackedInt32Array([a, b, a + sides, b, b + sides, a + sides]))
	# Close both ends.
	var first: Array = cuts[0]
	var last: Array = cuts[count - 1]
	vertices.append(Vector3(first[4] if first.size() > 4 else 0.0, first[0], first[3] if first.size() > 3 else 0.0))
	normals.append(Vector3.DOWN)
	vertices.append(Vector3(last[4] if last.size() > 4 else 0.0, last[0], last[3] if last.size() > 3 else 0.0))
	normals.append(Vector3.UP)
	var low := count * sides
	for j in sides:
		var next := (j + 1) % sides
		indices.append_array(PackedInt32Array([next, j, low, (count - 1) * sides + j, (count - 1) * sides + next, low + 1]))
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_INDEX] = indices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return part(parent, mesh, at, material, turn)


## A box whose outline stays closed at the corners, unlike `box`.
static func slab(parent: Node3D, size: Vector3, at: Vector3, material: Material, turn := Vector3.ZERO) -> MeshInstance3D:
	var x := size.x * 0.7071
	var z := size.z * 0.7071
	return hewn(parent, [[-size.y / 2.0, x, z], [size.y / 2.0, x, z]], at, material, 4, 0.0, turn)


## A rough lump with flat sides: a tuft of hair, a stone, a fist.
static func chunk(parent: Node3D, radius: Vector3, at: Vector3, material: Material, sides := 5, turn := Vector3.ZERO) -> MeshInstance3D:
	return hewn(parent, [[-radius.y, radius.x * 0.4, radius.z * 0.4], [-radius.y * 0.35, radius.x, radius.z], [radius.y * 0.45, radius.x * 0.9, radius.z * 0.9], [radius.y, radius.x * 0.35, radius.z * 0.35]], at, material, sides, 0.0, turn)


## A point, standing up from `at` until `turn` leans it.
static func spike(parent: Node3D, radius: float, length: float, at: Vector3, material: Material, turn := Vector3.ZERO, sides := 4) -> MeshInstance3D:
	return hewn(parent, [[0.0, radius, radius], [length * 0.4, radius * 0.8, radius * 0.8], [length, 0.002, 0.002]], at, material, sides, 0.0, turn)


## A ring, lying flat: a collar, a cuff, a band round a machine.
static func ring(parent: Node3D, radius: float, thick: float, at: Vector3, material: Material, turn := Vector3.ZERO) -> MeshInstance3D:
	var mesh := TorusMesh.new()
	mesh.inner_radius = radius - thick
	mesh.outer_radius = radius + thick
	mesh.rings = maxi(around(radius), 14)
	mesh.ring_segments = 6
	return part(parent, mesh, at, material, turn)


static func quad(parent: Node3D, size: Vector2, at: Vector3, material: Material, turn := Vector3.ZERO) -> MeshInstance3D:
	var mesh := QuadMesh.new()
	mesh.size = size
	mesh.subdivide_width = clampi(int(size.x / 0.45), 0, 36)
	mesh.subdivide_depth = clampi(int(size.y / 0.45), 0, 36)
	return part(parent, mesh, at, material, turn)


## A solid box: something to stand on or be stopped by. Layer 1 stops
## bodies. Adding 16 makes it thick stone, which stops Kinesis too.
static func solid(parent: Node3D, size: Vector3, at: Vector3, layers := 1) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.collision_layer = layers
	body.collision_mask = 0
	body.position = at
	var shape := BoxShape3D.new()
	shape.size = size
	var collider := CollisionShape3D.new()
	collider.shape = shape
	body.add_child(collider)
	parent.add_child(body)
	return body


## A solid box you can see.
static func block(parent: Node3D, size: Vector3, at: Vector3, colour: Color, layers := 1, from := "") -> StaticBody3D:
	var body := solid(parent, size, at, layers)
	if story() and from == "blocks":
		var pile := Story.Pile.new()
		Story.masonry(pile, size, Transform3D.IDENTITY, hash(Vector3i((at * 10.0).round())) % 9973)
		_piled(body, pile)
		return body
	box(body, size, Vector3.ZERO, built(paint(colour), from) if from != "" else surface(paint(colour), "stone"))
	return body


## A packing crate you can stand on: boards, a frame round every face and
## a brace across each side.
static func crate(parent: Node3D, size: Vector3, at: Vector3, colour: Color, layers := 1) -> StaticBody3D:
	var body := solid(parent, size, at, layers)
	if story():
		var pile := Story.Pile.new()
		Story.crate(pile, size, colour)
		_piled(body, pile)
		return body
	var board := surface(paint(colour), "timber")
	var frame := surface(paint(colour.darkened(0.28)), "timber")
	var beam := minf(size.x, minf(size.y, size.z)) * 0.09
	box(body, size - Vector3.ONE * beam * 0.9, Vector3.ZERO, board)
	for x in [-1.0, 1.0]:
		for y in [-1.0, 1.0]:
			box(body, Vector3(beam, beam, size.z), Vector3(x * (size.x - beam) / 2.0, y * (size.y - beam) / 2.0, 0), frame)
		for z in [-1.0, 1.0]:
			box(body, Vector3(beam, size.y, beam), Vector3(x * (size.x - beam) / 2.0, 0, z * (size.z - beam) / 2.0), frame)
	for y in [-1.0, 1.0]:
		for z in [-1.0, 1.0]:
			box(body, Vector3(size.x, beam, beam), Vector3(0, y * (size.y - beam) / 2.0, z * (size.z - beam) / 2.0), frame)
	# Boards show as thin dark gaps, and a brace crosses each long side.
	var gap := paint(colour.darkened(0.5), false, 0.0)
	var count := maxi(2, int(size.y / 0.2))
	for i in range(1, count):
		var y := -size.y / 2.0 + size.y * float(i) / float(count)
		box(body, Vector3(size.x - beam * 0.8, 0.012, size.z - beam * 0.8), Vector3(0, y, 0), gap)
	for z in [-1.0, 1.0]:
		var slope := rad_to_deg(atan2(size.y - beam * 2.0, size.x - beam * 2.0))
		box(body, Vector3(Vector2(size.x - beam * 2.0, size.y - beam * 2.0).length(), beam * 0.8, beam * 0.5), Vector3(0, 0, z * (size.z - beam * 0.4) / 2.0), frame, Vector3(0, 0, slope))
	return body


## A travelling trunk you can stand on: a rounded lid, two straps with
## buckles, metal corners and a handle.
static func trunk(parent: Node3D, size: Vector3, at: Vector3, colour: Color, layers := 1) -> StaticBody3D:
	var body := solid(parent, size, at, layers)
	var hide := paint(colour)
	var strap := paint(colour.darkened(0.45))
	var metal := paint(BRASS, false, 0.3)
	box(body, Vector3(size.x, size.y * 0.8, size.z), Vector3(0, -size.y * 0.1, 0), hide)
	# The lid: a half barrel lying along the trunk.
	var lid := drum(body, size.x / 2.0, size.x / 2.0, size.z, Vector3(0, size.y * 0.3, 0), hide, Vector3(90, 0, 0))
	lid.scale = Vector3(1.0, 1.0, size.y * 0.4 / size.x)
	box(body, Vector3(size.x + 0.012, 0.02, size.z + 0.012), Vector3(0, size.y * 0.3, 0), strap)
	for z in [-0.28, 0.28]:
		box(body, Vector3(size.x + 0.02, size.y * 0.82, size.z * 0.06), Vector3(0, -size.y * 0.09, z * size.z), strap)
		box(body, Vector3(0.02, 0.07, size.z * 0.085), Vector3(-size.x / 2.0 - 0.012, size.y * 0.16, z * size.z), metal)
		box(body, Vector3(0.02, 0.07, size.z * 0.085), Vector3(size.x / 2.0 + 0.012, size.y * 0.16, z * size.z), metal)
	for x in [-1.0, 1.0]:
		for z in [-1.0, 1.0]:
			box(body, Vector3(0.07, 0.07, 0.07), Vector3(x * (size.x - 0.06) / 2.0, -size.y / 2.0 + 0.035, z * (size.z - 0.06) / 2.0), metal)
	ring(body, 0.07, 0.012, Vector3(-size.x / 2.0 - 0.01, 0.0, 0), strap, Vector3(0, 0, 90)).scale = Vector3(1.0, 1.0, 1.6)
	return body
