extends RefCounted
## Everything on the shore, drawn with a few flat shapes. One tile is one
## unit, and each thing stands on the point it is drawn at.

const BARK := Color("5b4030")
const TIMBER := Color("9a7048")
const TIMBER_LIGHT := Color("c09562")
const ROCK := Color("8b8f9c")


## The ground: one picture for a whole map. The mask holds each tile's height,
## and the edges between heights are smoothed and roughened here.
const GROUND := """
shader_type canvas_item;
uniform sampler2D mask : filter_linear, repeat_disable;
uniform vec2 grid = vec2(48.0, 28.0);
uniform float margin = 14.0;
uniform float sea = 0.3;
uniform vec4 grass : source_color;
uniform vec4 sand : source_color;
uniform vec4 water : source_color;
float hash(vec2 p) { return fract(sin(dot(p, vec2(41.3, 289.1))) * 4375.5); }
float noise(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}
void fragment() {
	vec2 p = UV * (grid + 2.0 * margin) - margin;
	float rough = noise(p * 1.7);
	vec2 q = (p + (vec2(rough, noise(p * 1.7 + 19.0)) - 0.5) * 0.7) / grid;
	vec4 m = texture(mask, q);
	float h = m.r;
	float speck = noise(p * 5.0);
	vec3 land = mix(sand.rgb, sand.rgb * 0.92, speck);
	land = mix(sand.rgb * vec3(0.66, 0.64, 0.68), land, smoothstep(0.44, 0.54, h));
	vec3 green = mix(grass.rgb, grass.rgb * 1.13, step(0.56, noise(p * 0.8 + 4.0)));
	green *= 0.95 + 0.1 * step(0.7, speck);
	green = mix(green, green * vec3(0.62, 0.7, 0.68), m.a);
	green = mix(green, mix(vec3(0.34, 0.37, 0.27), vec3(0.33, 0.47, 0.49), step(0.62, noise(p * 1.4 + 9.0))), smoothstep(0.45, 0.55, m.g));
	green = mix(green, sand.rgb * 0.88, smoothstep(0.47, 0.53, m.b));
	land = mix(land, green, smoothstep(0.69, 0.71, h));
	float up = texture(mask, q - vec2(0.0, 0.7) / grid).r;
	float left = texture(mask, q - vec2(0.45, 0.0) / grid).r;
	vec3 rock = vec3(0.49, 0.49, 0.55) * (0.92 + 0.16 * step(0.5, noise(p * 2.3)));
	rock *= 1.0 + 0.55 * clamp(h - up, 0.0, 0.3) + 0.4 * clamp(h - left, 0.0, 0.3) - 1.4 * clamp(0.94 - h, 0.0, 0.2);
	land = mix(land, land * 0.7, smoothstep(0.84, 0.895, h));
	land = mix(land, rock, smoothstep(0.895, 0.905, h));
	float wave = sin(TIME * 1.1 + rough * 5.0) * 0.012;
	float under = sea + wave - h;
	vec3 wet = mix(water.rgb * 1.35 + 0.05, water.rgb, smoothstep(0.0, 0.22, under));
	wet += 0.035 * step(0.78, noise(p * vec2(1.4, 3.4) + vec2(TIME * 0.25, sin(TIME * 0.4))));
	wet = mix(wet, vec3(0.93, 0.97, 0.97), 0.8 * (1.0 - smoothstep(0.012, 0.03, under)) + 0.35 * step(abs(under - 0.07 - wave), 0.008));
	COLOR = vec4(mix(land, wet, step(0.0, under)), 1.0);
}
"""

## Night, with a hole for each light, and fog with a hole for you.
const DARK := """
shader_type canvas_item;
uniform vec2 screen = vec2(1280.0, 720.0);
uniform vec4 night : source_color = vec4(0.08, 0.09, 0.2, 0.0);
uniform vec3 lights[12];
uniform int count = 0;
uniform float fog = 0.0;
uniform vec3 you = vec3(0.0, 0.0, 200.0);
uniform vec2 drift = vec2(0.0);
float hash(vec2 p) { return fract(sin(dot(p, vec2(41.3, 289.1))) * 4375.5); }
float noise(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}
void fragment() {
	vec2 at = UV * screen;
	float lit = 0.0;
	for (int i = 0; i < count; i++) {
		lit = max(lit, 1.0 - smoothstep(0.35, 1.0, distance(at, lights[i].xy) / lights[i].z));
	}
	vec3 colour = mix(night.rgb, vec3(1.0, 0.5, 0.18), smoothstep(0.55, 1.0, lit));
	float cover = mix(night.a, night.a * 0.2, lit);
	float mist = fog * smoothstep(0.45, 1.0, distance(at, you.xy) / you.z) * (0.82 + 0.18 * noise((at + drift) / 170.0)) * (1.0 - lit * 0.6);
	COLOR = vec4(mix(colour, vec3(0.74, 0.79, 0.82) * (1.0 - night.a * 0.6), mist), max(cover, mist));
}
"""


static func tri(c: CanvasItem, a: Vector2, b: Vector2, d: Vector2, colour: Color) -> void:
	c.draw_primitive(PackedVector2Array([a, b, d]), PackedColorArray([colour, colour, colour]), PackedVector2Array())


static func quad(c: CanvasItem, a: Vector2, b: Vector2, d: Vector2, e: Vector2, colour: Color) -> void:
	c.draw_primitive(PackedVector2Array([a, b, d, e]), PackedColorArray([colour, colour, colour, colour]), PackedVector2Array())


static func oval(c: CanvasItem, at: Vector2, wide: float, high: float, colour: Color) -> void:
	c.draw_set_transform(at, 0.0, Vector2(1.0, high / wide))
	c.draw_circle(Vector2.ZERO, wide, colour)
	c.draw_set_transform(Vector2.ZERO)


static func shade(c: CanvasItem, wide: float) -> void:
	oval(c, Vector2(0, 0.02), wide, wide * 0.36, Color(0.05, 0.06, 0.15, 0.25))


static func flame(c: CanvasItem, at: Vector2, tall: float, time: float, colour: Color) -> void:
	var lean := sin(time * 7.0) * 0.06 + sin(time * 11.3) * 0.03
	for part in [[1.0, colour.darkened(0.15)], [0.68, colour], [0.38, colour.lightened(0.6)]]:
		var high: float = tall * part[0] * (1.0 + 0.1 * sin(time * 9.0 + part[0] * 4.0))
		var wide: float = tall * 0.42 * part[0]
		tri(c, at + Vector2(-wide, 0), at + Vector2(lean, -high), at + Vector2(wide, 0), part[1])
		c.draw_circle(at + Vector2(0, -wide * 0.35), wide * 0.95, part[1])


static func pine(c: CanvasItem, tall: float, colour: Color) -> void:
	shade(c, 0.42)
	c.draw_rect(Rect2(-0.07, -0.28, 0.14, 0.3), BARK)
	for i in 3:
		var low := -0.2 - i * tall * 0.24
		var wide := 0.46 - i * 0.11
		tri(c, Vector2(-wide, low), Vector2(0, low - tall * 0.5), Vector2(wide, low), colour.darkened(0.12 - i * 0.05))
		tri(c, Vector2(-wide, low), Vector2(0, low - tall * 0.5), Vector2(-wide * 0.1, low), colour.lightened(0.09 + i * 0.03))


static func hut(c: CanvasItem, roofed: bool, lit: bool) -> void:
	oval(c, Vector2(0, 0.05), 1.5, 0.45, Color(0.05, 0.06, 0.15, 0.28))
	c.draw_rect(Rect2(-1.15, -1.0, 2.3, 1.0), TIMBER)
	for i in 5:
		c.draw_rect(Rect2(-1.15, -1.0 + i * 0.2, 2.3, 0.03), TIMBER.darkened(0.25))
	c.draw_rect(Rect2(-0.25, -0.75, 0.5, 0.75), BARK)
	c.draw_rect(Rect2(0.5, -0.72, 0.36, 0.34), Color("ffd98a") if lit else Color("35405a"))
	if roofed:
		quad(c, Vector2(-1.45, -0.9), Vector2(-0.95, -1.75), Vector2(0.95, -1.75), Vector2(1.45, -0.9), Color("8a5a44"))
		quad(c, Vector2(-1.45, -0.9), Vector2(-1.2, -1.32), Vector2(1.2, -1.32), Vector2(1.45, -0.9), Color("75493a"))
	else:
		for x in [-1.1, -0.35, 0.4, 1.0]:
			quad(c, Vector2(x, -1.0), Vector2(x * 0.8, -1.65), Vector2(x * 0.8 + 0.09, -1.65), Vector2(x + 0.1, -1.0), BARK)


static func person(c: CanvasItem, coat: Color, time: float, moving: bool, facing: float, skin := Color("d9a57c")) -> void:
	shade(c, 0.3)
	var step := sin(time * 11.0) * 0.09 if moving else 0.0
	var bob := -absf(sin(time * 11.0)) * 0.05 if moving else 0.0
	c.draw_rect(Rect2(-0.13, -0.2 + minf(step, 0.0), 0.1, 0.2), Color("3b3550"))
	c.draw_rect(Rect2(0.03, -0.2 - maxf(step, 0.0), 0.1, 0.2), Color("3b3550"))
	quad(c, Vector2(-0.24, -0.14 + bob), Vector2(-0.15, -0.58 + bob), Vector2(0.15, -0.58 + bob), Vector2(0.24, -0.14 + bob), coat)
	quad(c, Vector2(-0.24, -0.14 + bob), Vector2(-0.15, -0.58 + bob), Vector2(-0.02, -0.58 + bob), Vector2(-0.05, -0.14 + bob), coat.darkened(0.13))
	c.draw_circle(Vector2(0, -0.72 + bob), 0.17, skin)
	c.draw_circle(Vector2(-0.03 * facing, -0.77 + bob), 0.165, Color("4a2f28"))
	c.draw_circle(Vector2(0.045 * facing, -0.7 + bob), 0.125, skin)
	c.draw_rect(Rect2(-0.16, -0.6 + bob, 0.32, 0.08), Color("e3386b"))
	tri(c, Vector2(-0.12 * facing, -0.58 + bob), Vector2(-0.36 * facing, -0.5 + bob + step), Vector2(-0.12 * facing, -0.48 + bob), Color("e3386b"))


static func fire(c: CanvasItem, left: float, time: float, colour: Color) -> void:
	shade(c, 0.4)
	for angle in [-0.35, 0.35]:
		c.draw_set_transform(Vector2(0, -0.06), angle)
		c.draw_rect(Rect2(-0.34, -0.06, 0.68, 0.12), BARK.lightened(0.08))
	c.draw_set_transform(Vector2.ZERO)
	for i in 6:
		oval(c, Vector2(cos(i * 1.05) * 0.4, sin(i * 1.05) * 0.16), 0.1, 0.07, ROCK.darkened(0.15))
	if left > 0.0:
		flame(c, Vector2(0, -0.08), 0.35 + 0.35 * clampf(left / 50.0, 0.0, 1.0), time, colour)
	else:
		oval(c, Vector2(0, -0.05), 0.2, 0.08, Color("3a3440"))


static func shelter(c: CanvasItem, colour: Color) -> void:
	oval(c, Vector2(0, 0.05), 0.95, 0.32, Color(0.05, 0.06, 0.15, 0.28))
	quad(c, Vector2(-0.85, 0), Vector2(-0.1, -1.05), Vector2(0.1, -1.05), Vector2(0.85, 0), colour)
	quad(c, Vector2(-0.85, 0), Vector2(-0.1, -1.05), Vector2(0.0, -1.05), Vector2(-0.3, 0), colour.lightened(0.12))
	tri(c, Vector2(-0.3, 0), Vector2(0, -0.72), Vector2(0.3, 0), colour.darkened(0.6))
	c.draw_line(Vector2(-0.12, -1.0), Vector2(0.2, -1.2), BARK, 0.06)
	c.draw_line(Vector2(0.12, -1.0), Vector2(-0.2, -1.2), BARK, 0.06)


## A thing to gather. `look` is what it is, or a plain `shape` for a thing
## that only says that.
static func thing(c: CanvasItem, look: String, colour: Color) -> void:
	match look:
		"tree": pine(c, 0.95, colour)
		"rock":
			shade(c, 0.36)
			quad(c, Vector2(-0.34, 0), Vector2(-0.26, -0.3), Vector2(0.08, -0.42), Vector2(0.36, 0), colour.darkened(0.15))
			quad(c, Vector2(-0.26, -0.3), Vector2(0.08, -0.42), Vector2(0.14, -0.2), Vector2(-0.14, -0.13), colour.lightened(0.25))
			c.draw_line(Vector2(-0.14, -0.13), Vector2(-0.18, 0), colour.darkened(0.3), 0.03)
		"bush":
			shade(c, 0.36)
			for at in [Vector2(-0.18, -0.15), Vector2(0.18, -0.15), Vector2(0, -0.3)]:
				c.draw_circle(at, 0.21, Color("3f7a4c").lightened(0.06 if at.x == 0.0 else 0.0))
			for at in [Vector2(-0.24, -0.18), Vector2(-0.06, -0.1), Vector2(0.02, -0.37), Vector2(0.22, -0.2), Vector2(-0.1, -0.29), Vector2(0.13, -0.05)]:
				c.draw_circle(at, 0.062, colour)
		"reeds":
			for i in 5:
				var x := -0.24 + i * 0.12
				c.draw_line(Vector2(x * 0.6, 0), Vector2(x, -0.55 - (i % 2) * 0.16), Color("7f9a52"), 0.045)
				oval(c, Vector2(x, -0.6 - (i % 2) * 0.16), 0.045, 0.11, colour)
		"flower":
			for i in 4:
				var x := -0.2 + i * 0.13
				c.draw_line(Vector2(x * 0.5, 0), Vector2(x, -0.42 - (i % 2) * 0.14), Color("6d9a55"), 0.04)
				var at := Vector2(x, -0.45 - (i % 2) * 0.14)
				tri(c, at + Vector2(-0.09, 0.05), at + Vector2(0, -0.12), at + Vector2(0.09, 0.05), colour)
				c.draw_circle(at, 0.045, colour.lightened(0.5))
		"mussels":
			shade(c, 0.32)
			quad(c, Vector2(-0.32, 0), Vector2(-0.2, -0.16), Vector2(0.2, -0.18), Vector2(0.32, 0), ROCK.darkened(0.35))
			for at in [Vector2(-0.18, -0.12), Vector2(0.0, -0.18), Vector2(0.17, -0.12), Vector2(-0.05, -0.05), Vector2(0.1, -0.03)]:
				oval(c, at, 0.06, 0.09, colour)
		"herb":
			for i in 5:
				var angle := -PI / 2 + (i - 2) * 0.5
				var tip := Vector2(cos(angle), sin(angle)) * 0.36
				tri(c, Vector2(-0.05, 0), tip, Vector2(0.05, 0), colour.darkened(0.08 * (i % 2)))
			c.draw_circle(Vector2(0, -0.36), 0.05, Color("f0ecfa"))
		"shell":
			for i in 5:
				var angle := -PI / 2 + (i - 2) * 0.42
				c.draw_line(Vector2(0, 0), Vector2(cos(angle), sin(angle)) * 0.26, colour.lightened(0.15 * (i % 2)), 0.09)
		"handful":
			for at in [Vector2(-0.16, -0.14), Vector2(0.16, -0.14), Vector2(0, -0.38)]:
				c.draw_circle(at, 0.16, colour)
				c.draw_circle(at + Vector2(-0.05, -0.05), 0.05, colour.lightened(0.45))
		"fish":
			oval(c, Vector2(-0.05, -0.25), 0.26, 0.14, colour)
			tri(c, Vector2(0.12, -0.25), Vector2(0.36, -0.42), Vector2(0.36, -0.08), colour)
			c.draw_circle(Vector2(-0.18, -0.28), 0.03, Color("14162a"))
		"rope":
			c.draw_arc(Vector2(0, -0.25), 0.2, 0, TAU, 18, colour, 0.12)
			c.draw_line(Vector2(0.14, -0.1), Vector2(0.32, 0), colour, 0.1)
		"pot":
			quad(c, Vector2(-0.24, 0), Vector2(-0.3, -0.36), Vector2(0.3, -0.36), Vector2(0.24, 0), Color("555b72"))
			oval(c, Vector2(0, -0.36), 0.3, 0.1, colour)
		"peak": tri(c, Vector2(0, -0.8), Vector2(0.34, 0), Vector2(-0.34, 0), colour)
		"block": c.draw_rect(Rect2(-0.28, -0.56, 0.56, 0.56), colour)
		"diamond": quad(c, Vector2(0, -0.8), Vector2(0.28, -0.4), Vector2(0, 0), Vector2(-0.28, -0.4), colour)
		_:
			shade(c, 0.24)
			c.draw_circle(Vector2(0, -0.24), 0.24, colour)


## A place in a chapter: what is there, and how far along it is (0 to 1).
static func place(c: CanvasItem, look: String, along: float, lit: float, time: float, mark := "") -> void:
	match look:
		"hut": hut(c, along >= 1.0, true)
		"house": hut(c, true, true)
		"boat":
			oval(c, Vector2(0, 0.05), 1.25, 0.38, Color(0.05, 0.06, 0.15, 0.28))
			var up := 0.32 if along >= 1.0 else 0.0
			if up > 0.0:
				quad(c, Vector2(-0.9, 0), Vector2(-0.9, -0.5), Vector2(0.9, -0.5), Vector2(0.9, 0), Color("2a2330"))
				for x in [-0.95, 0.85]:
					c.draw_rect(Rect2(x, -0.55, 0.1, 0.57), BARK)
			quad(c, Vector2(-1.3, -up), Vector2(-0.75, -0.62 - up), Vector2(0.75, -0.62 - up), Vector2(1.3, -up), Color("3f6f8c"))
			quad(c, Vector2(-1.3, -up), Vector2(-1.14, -0.18 - up), Vector2(1.14, -0.18 - up), Vector2(1.3, -up), Color("e8e2d4"))
			c.draw_line(Vector2(-0.78, -0.64 - up), Vector2(0.78, -0.64 - up), BARK, 0.08)
		"leanto":
			oval(c, Vector2(0, 0.05), 1.2, 0.38, Color(0.05, 0.06, 0.15, 0.28))
			quad(c, Vector2(-0.95, 0), Vector2(-0.95, -0.5), Vector2(0.9, -1.2), Vector2(0.9, 0), Color("2a2330"))
			c.draw_rect(Rect2(-1.0, -0.55, 0.1, 0.57), BARK)
			c.draw_rect(Rect2(0.85, -1.25, 0.1, 1.27), BARK)
			for i in 6:
				if along >= 1.0 or i % 2 == 0 or float(i) / 6.0 < along:
					var x := -1.15 + i * 0.37
					quad(c, Vector2(x, -0.42 - i * 0.14), Vector2(x + 0.05, -0.62 - i * 0.14), Vector2(x + 0.4, -0.76 - i * 0.14), Vector2(x + 0.36, -0.55 - i * 0.14), TIMBER_LIGHT.darkened(0.08 * (i % 2)))
			for i in 3:
				oval(c, Vector2(0.05 + i * 0.2, -0.04), 0.11, 0.08, ROCK.darkened(0.1))
			if lit > 0.0:
				flame(c, Vector2(0.25, -0.08), 0.36, time, Color("f6b93b"))
		"camp":
			oval(c, Vector2.ZERO, 1.3, 0.55, Color(0.95, 0.85, 0.6, 0.35))
			c.draw_line(Vector2(0.9, 0), Vector2(0.9, -1.3), BARK, 0.07)
			tri(c, Vector2(0.9, -1.3), Vector2(0.9, -0.85), Vector2(0.35, -1.08), Color("7b4fe0"))
		"crate":
			shade(c, 0.36)
			c.draw_rect(Rect2(-0.3, -0.5, 0.6, 0.5), TIMBER_LIGHT)
			c.draw_rect(Rect2(-0.3, -0.5, 0.6, 0.12), TIMBER_LIGHT.lightened(0.2))
			c.draw_line(Vector2(-0.3, 0), Vector2(0.3, -0.38), TIMBER.darkened(0.2), 0.06)
			c.draw_rect(Rect2(-0.3, -0.5, 0.6, 0.5), TIMBER.darkened(0.3), false, 0.05)
		"lens":
			shade(c, 0.36)
			c.draw_circle(Vector2(0, -0.35), 0.33, Color("e9c46a"))
			c.draw_circle(Vector2(0, -0.35), 0.26, Color("9fe3ee"))
			c.draw_circle(Vector2(-0.07, -0.43), 0.1, Color.WHITE)
		"wreck":
			oval(c, Vector2(0, 0.1), 1.7, 0.4, Color(0.05, 0.06, 0.15, 0.25))
			quad(c, Vector2(-1.5, -0.7), Vector2(-1.1, 0.1), Vector2(1.0, 0.1), Vector2(1.5, -0.4), Color("6b4a3a"))
			for i in 4:
				c.draw_line(Vector2(-1.0 + i * 0.6, 0.0), Vector2(-1.15 + i * 0.66, -0.95 + i * 0.1), BARK, 0.09)
			c.draw_line(Vector2(-0.2, 0), Vector2(0.5, -1.9), BARK, 0.1)
		"bridge":
			c.draw_line(Vector2(-0.4, 0), Vector2(-0.4, -0.6), BARK, 0.1)
			c.draw_line(Vector2(0.4, 0), Vector2(0.4, -0.6), BARK, 0.1)
			if along < 1.0:
				c.draw_line(Vector2(-0.4, -0.45), Vector2(0.4, -0.45), Color("d8c7a0"), 0.04)
				for i in int(along * 6.0):
					c.draw_rect(Rect2(-0.35, -0.06 - i * 0.07, 0.7, 0.06), TIMBER_LIGHT)
		"jetty":
			for i in 6:
				if float(i) / 6.0 < along or along >= 1.0:
					c.draw_rect(Rect2(-0.45, i * 0.4, 0.9, 0.33), TIMBER_LIGHT.darkened(0.06 * (i % 2)))
				else:
					c.draw_line(Vector2(-0.4, i * 0.4), Vector2(-0.4, i * 0.4 - 0.25), BARK, 0.08)
					c.draw_line(Vector2(0.4, i * 0.4), Vector2(0.4, i * 0.4 - 0.25), BARK, 0.08)
		"stone", "tablet":
			shade(c, 0.42)
			quad(c, Vector2(-0.36, 0), Vector2(-0.26, -1.05), Vector2(0.2, -1.15), Vector2(0.36, 0), ROCK)
			quad(c, Vector2(-0.36, 0), Vector2(-0.26, -1.05), Vector2(-0.12, -1.08), Vector2(-0.16, 0), ROCK.lightened(0.15))
			glyph(c, mark, Vector2(0.03, -0.62), Color("2ee6c5") if lit > 0.0 else Color("3b3f52"))
		"brazier", "beacon":
			var tall := 1.5 if look == "beacon" else 0.7
			shade(c, 0.45)
			if along >= 1.0:
				quad(c, Vector2(-0.4, 0), Vector2(-0.24, -tall), Vector2(0.24, -tall), Vector2(0.4, 0), ROCK.darkened(0.1))
				quad(c, Vector2(-0.4, 0), Vector2(-0.24, -tall), Vector2(-0.08, -tall), Vector2(-0.12, 0), ROCK.lightened(0.1))
				c.draw_rect(Rect2(-0.34, -tall - 0.1, 0.68, 0.14), Color("3b3550"))
				if lit > 0.0:
					flame(c, Vector2(0, -tall - 0.05), 0.45 + 0.4 * clampf(lit / 60.0, 0.0, 1.0), time, Color("f6b93b"))
			else:
				for i in 5:
					oval(c, Vector2(cos(i * 1.26) * 0.36, sin(i * 1.26) * 0.15), 0.13, 0.09, ROCK if float(i) / 5.0 < along else ROCK.darkened(0.4))
		"signal":
			shade(c, 0.6)
			for i in 6:
				if float(i) / 6.0 <= along:
					c.draw_line(Vector2(-0.45 + (i % 3) * 0.12, 0.0), Vector2(0.1 - i * 0.03, -1.3), BARK.lightened(0.05 * i), 0.09)
			if along >= 1.0:
				flame(c, Vector2(0, -0.2), 0.9, time, Color("f6b93b"))
				for i in 5:
					var rise := fposmod(time * 0.5 + i * 0.4, 2.0)
					c.draw_circle(Vector2(sin(rise * 2.0 + i) * 0.2 + rise * 0.3, -1.2 - rise * 1.3), 0.2 + rise * 0.16, Color(0.9, 0.9, 0.95, 0.35 * (1.0 - rise / 2.0)))
		"shoal":
			for i in 3:
				var round_ := fposmod(time * 0.4 + i / 3.0, 1.0)
				c.draw_set_transform(Vector2(0.4, 0.2), 0.0, Vector2(1, 0.45))
				c.draw_arc(Vector2.ZERO, 0.2 + round_ * 0.7, 0, TAU, 24, Color(1, 1, 1, 0.5 * (1.0 - round_)), 0.05)
				c.draw_set_transform(Vector2.ZERO)
			c.draw_line(Vector2(-0.4, 0), Vector2(-0.4, -0.8), BARK, 0.08)
			c.draw_rect(Rect2(-0.62, -0.95, 0.44, 0.28), TIMBER_LIGHT)
			oval(c, Vector2(-0.42, -0.81), 0.11, 0.06, Color("3b5f7a"))
		"raft":
			oval(c, Vector2(0, 0.1), 1.1, 0.35, Color(0.05, 0.06, 0.15, 0.25))
			for i in 5:
				var there := along * 2.0 > float(i) / 5.0
				c.draw_rect(Rect2(-0.9, -0.36 + i * 0.12, 1.8, 0.1), TIMBER_LIGHT if there else Color(BARK, 0.35))
			if along > 0.6:
				c.draw_line(Vector2(0, 0), Vector2(0, -1.7), BARK, 0.08)
				tri(c, Vector2(0.06, -1.6), Vector2(0.06, -0.5), Vector2(0.85, -0.55), Color("efe6d0"))
		"light":
			oval(c, Vector2(0, 0.05), 0.95, 0.35, Color(0.05, 0.06, 0.15, 0.3))
			quad(c, Vector2(-0.7, 0), Vector2(-0.42, -2.6), Vector2(0.42, -2.6), Vector2(0.7, 0), Color("e8e2d4"))
			quad(c, Vector2(-0.61, -0.8), Vector2(-0.53, -1.5), Vector2(0.53, -1.5), Vector2(0.61, -0.8), Color("c8553d"))
			c.draw_rect(Rect2(-0.18, -0.55, 0.36, 0.55), BARK)
			if along > 0.45:
				c.draw_rect(Rect2(-0.4, -3.05, 0.8, 0.5), Color("35405a"))
				tri(c, Vector2(-0.52, -3.05), Vector2(0, -3.5), Vector2(0.52, -3.05), Color("c8553d"))
			if along > 0.7:
				c.draw_circle(Vector2(0, -2.8), 0.2, Color("fff0b8") if along >= 1.0 else Color("9fe3ee"))
		"buoy":
			var dip := sin(time * 1.6) * 0.05
			oval(c, Vector2.ZERO, 0.42, 0.16, Color(1, 1, 1, 0.35))
			quad(c, Vector2(-0.3, 0), Vector2(-0.14, -0.7 + dip), Vector2(0.14, -0.7 + dip), Vector2(0.3, 0), Color("2ee6c5") if along >= 1.0 else Color("e3386b"))
			c.draw_circle(Vector2(0, -0.78 + dip), 0.12, Color("ffd98a"))
		"keepsake":
			var shine := 0.6 + 0.4 * sin(time * 3.0)
			c.draw_circle(Vector2(0, -0.12), 0.34, Color(1, 1, 0.8, 0.16 * shine))
			thing(c, "shell", Color("ffb3c7"))


static func boat(c: CanvasItem, time: float, lean: float, sail: Color) -> void:
	var dip := sin(time * 2.0) * 0.05
	oval(c, Vector2(0, 0.08), 0.95, 0.3, Color(1, 1, 1, 0.3))
	c.draw_set_transform(Vector2(0, dip), lean)
	for i in 3:
		c.draw_rect(Rect2(-0.75, -0.24 + i * 0.12, 1.5, 0.1), TIMBER_LIGHT.darkened(0.08 * i))
	c.draw_line(Vector2(0, -0.1), Vector2(0, -1.5), BARK, 0.08)
	tri(c, Vector2(0.05, -1.45), Vector2(0.05, -0.35), Vector2(0.8, -0.4), sail)
	tri(c, Vector2(-0.05, -1.3), Vector2(-0.05, -0.35), Vector2(-0.45, -0.4), sail.darkened(0.12))
	c.draw_set_transform(Vector2(-0.3, dip - 0.1), lean, Vector2(0.75, 0.75))
	c.draw_circle(Vector2(0, -0.45), 0.17, Color("d9a57c"))
	c.draw_rect(Rect2(-0.17, -0.32, 0.34, 0.32), Color("f0ecfa"))
	c.draw_set_transform(Vector2.ZERO)


static func glyph(c: CanvasItem, mark: String, at: Vector2, colour: Color) -> void:
	match mark:
		"gull":
			c.draw_arc(at + Vector2(-0.1, 0.03), 0.1, PI, TAU, 8, colour, 0.05)
			c.draw_arc(at + Vector2(0.1, 0.03), 0.1, PI, TAU, 8, colour, 0.05)
		"moon": c.draw_arc(at, 0.14, 0.6, TAU - 1.4, 14, colour, 0.06)
		"sun":
			c.draw_circle(at, 0.08, colour)
			for i in 8:
				var way := Vector2.from_angle(i * TAU / 8)
				c.draw_line(at + way * 0.12, at + way * 0.18, colour, 0.035)
		"fish":
			oval(c, at + Vector2(-0.03, 0), 0.12, 0.07, colour)
			tri(c, at + Vector2(0.06, 0), at + Vector2(0.17, -0.08), at + Vector2(0.17, 0.08), colour)
		"text":
			for i in 4:
				c.draw_line(at + Vector2(-0.14, -0.2 + i * 0.12), at + Vector2(0.13 - 0.05 * (i % 2), -0.2 + i * 0.12), colour, 0.04)
