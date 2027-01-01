extends RefCounted
## Original flat, layered silhouettes: readable at a small size, no imported
## imagery, no continuous particles. All drawing happens in the host Control.

static func poly(n: Control, center: Vector2, scale_: float, points: Array, colour: Color) -> void:
	var p := PackedVector2Array()
	for point in points:
		p.append(center + Vector2(point[0], point[1]) * scale_)
	n.draw_colored_polygon(p, colour)

static func creature(n: Control, at: Vector2, s: float, kind: String, base: Color, flash: float = 0.0) -> void:
	var dark := base.darkened(0.48)
	var light := base.lightened(0.30)
	var ink := Color("19182a")
	var gold := Color("f5c76b")
	n.draw_circle(at + Vector2(0, 0.70) * s, s * 0.70, Color("1a142b"))
	if kind == "hound":
		poly(n, at, s, [[-0.7,-0.3],[-0.9,-0.88],[-0.22,-0.62],[0.58,-0.65],[0.82,-0.2],[0.68,0.62],[-0.50,0.65]], dark)
		n.draw_circle(at, s * 0.67, base)
		poly(n, at, s, [[-0.67,-0.28],[-0.96,-0.80],[-0.35,-0.61]], light)
		poly(n, at, s, [[0.46,-0.30],[0.80,-0.87],[0.87,-0.24]], light)
		n.draw_circle(at + Vector2(0, 0.24)*s, s*0.33, light)
		n.draw_circle(at + Vector2(0, 0.12)*s, s*0.10, ink)
		for side in [-1,1]:
			n.draw_circle(at + Vector2(side*0.30,-0.13)*s, s*0.065, ink)
			n.draw_circle(at + Vector2(side*0.4,0.56)*s, s*0.19, dark)
	elif kind == "shell":
		n.draw_circle(at, s*0.71, dark)
		n.draw_circle(at, s*0.59, base)
		poly(n, at, s, [[0,-0.52],[0.43,-0.23],[0.30,0.36],[-0.30,0.36],[-0.43,-0.23]], light)
		n.draw_circle(at + Vector2(0,0.54)*s, s*0.31, base)
		for side in [-1,1]:
			n.draw_circle(at + Vector2(side*0.14,0.47)*s, s*0.065, ink)
			n.draw_circle(at + Vector2(side*0.63,0.36)*s, s*0.18, dark)
	elif kind == "sprite":
		for i in 8:
			var angle := i * TAU / 8.0
			n.draw_circle(at + Vector2(cos(angle), sin(angle))*s*0.61, s*0.26, dark if i%2 else light)
		n.draw_circle(at, s*0.53, base)
		n.draw_circle(at, s*0.31, light)
		for side in [-1,1]:
			n.draw_circle(at + Vector2(side*0.14,-0.02)*s, s*0.062, ink)
		n.draw_arc(at + Vector2(0,0.05)*s, s*0.12, 0.0, PI, 12, ink, maxf(2.0,s*0.025))
	elif kind == "bird":
		for side in [-1,1]:
			poly(n, at, s, [[side*0.30,0.2],[side*0.98,-0.45],[side*0.63,0.55],[side*0.31,0.56]], dark)
		n.draw_circle(at, s*0.58, base)
		n.draw_circle(at + Vector2(0,-0.22)*s, s*0.36, light)
		poly(n, at, s, [[-0.18,0.0],[0.18,0.0],[0.0,0.22]], gold)
		for side in [-1,1]:
			n.draw_circle(at + Vector2(side*0.14,-0.25)*s, s*0.066, ink)
	elif kind == "monk":
		poly(n, at, s, [[0,-0.92],[0.67,-0.23],[0.77,0.66],[-0.77,0.66],[-0.67,-0.23]], dark)
		poly(n, at, s, [[0,-0.76],[0.50,-0.20],[0.37,0.25],[-0.37,0.25],[-0.50,-0.20]], base)
		n.draw_circle(at + Vector2(0,-0.10)*s, s*0.35, ink)
		for side in [-1,1]:
			n.draw_circle(at + Vector2(side*0.13,-0.12)*s, s*0.065, gold)
		n.draw_circle(at + Vector2(0,0.50)*s, s*0.12, gold)
	else:
		poly(n, at, s, [[-0.73,-0.42],[-0.40,-0.72],[0.40,-0.72],[0.73,-0.42],[0.73,0.55],[0.40,0.72],[-0.40,0.72],[-0.73,0.55]], dark)
		poly(n, at, s, [[-0.56,-0.40],[-0.37,-0.58],[0.37,-0.58],[0.56,-0.40],[0.56,0.40],[-0.56,0.40]], base)
		n.draw_rect(Rect2(at+Vector2(-0.42,-0.22)*s,Vector2(0.84,0.30)*s),ink)
		n.draw_circle(at + Vector2(0,0.30)*s, s*0.21, gold)
		for side in [-1,1]:
			n.draw_rect(Rect2(at+Vector2(side*0.88-0.13,-0.15)*s,Vector2(0.26,0.58)*s),light)
			n.draw_circle(at + Vector2(side*0.19,-0.09)*s, s*0.065, gold)
	if flash > 0.0:
		n.draw_arc(at, s*0.79, -PI, PI, 42, Color(1,0.88,0.64,flash*0.75),maxf(3.0,s*0.045))

static func icon(n: Control, at: Vector2, r: float, facts: Dictionary, colour: Color) -> void:
	if facts.has("guard") or facts.has("carry"):
		poly(n, at, r, [[-0.75,-0.65],[0.75,-0.65],[0.60,0.30],[0,0.86],[-0.60,0.30]],colour)
		poly(n, at, r, [[-0.43,-0.37],[0.43,-0.37],[0.30,0.20],[0,0.53],[-0.30,0.20]],colour.lightened(0.4))
	elif facts.has("mend"):
		poly(n, at, r, [[0,-0.85],[0.66,-0.40],[0.48,0.30],[0,0.81],[-0.48,0.30],[-0.66,-0.40]],colour)
		n.draw_line(at+Vector2(0,0.65)*r,at+Vector2(0,-0.55)*r,colour.lightened(0.5),maxf(2,r*0.09))
	elif facts.has("draw"):
		for i in 3:
			var rec:=Rect2(at+Vector2(-0.67+i*0.32,-0.55+i*0.10)*r,Vector2(0.65,1.1)*r)
			n.draw_rect(rec,colour.darkened(0.35))
			n.draw_rect(rec,colour.lightened(0.45),false,maxf(2,r*0.07))
	elif facts.has("ember") or facts.has("sparks") or facts.has("focus"):
		poly(n,at,r,[[0,-0.93],[0.77,0.12],[0.32,0.72],[-0.32,0.72],[-0.77,0.12]],colour)
		poly(n,at,r,[[0,-0.28],[0.28,0.40],[-0.28,0.40]],colour.lightened(0.5))
	else:
		poly(n,at,r,[[0,-0.80],[0.32,-0.16],[0.87,0],[0.32,0.16],[0,0.80],[-0.32,0.16],[-0.87,0],[-0.32,-0.16]],colour)
