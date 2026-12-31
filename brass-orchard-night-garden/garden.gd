extends Node2D
## The root supplies physical rails, targets, ball and HUD. These inlaid
## plants and moon motifs intentionally sit in a lower-contrast art layer.

const SHAPE := [Vector2(40,110),Vector2(110,30),Vector2(310,30),Vector2(380,110),Vector2(380,720),Vector2(40,720)]

func _draw() -> void:
	draw_colored_polygon(PackedVector2Array(SHAPE),Color("211f38"))
	var inner := PackedVector2Array([Vector2(57,118),Vector2(119,46),Vector2(301,46),Vector2(363,118),Vector2(363,504),Vector2(281,600),Vector2(281,702),Vector2(139,702),Vector2(139,600),Vector2(57,504),Vector2(57,118)])
	draw_polyline(inner,Color("464062"),2.0,true)
	# Moon etched into the table surface, not another circular bumper.
	draw_arc(Vector2(210,450),78,0.0,TAU,64,Color("413b60"),2,true)
	draw_arc(Vector2(210,450),68,0.0,TAU,64,Color("3a3656"),1,true)
	draw_circle(Vector2(210,450),42,Color("474261"))
	draw_circle(Vector2(229,439),39,Color("211f38"))
	var hedge := Color(str(Variations.rule("garden.hedge","095e47"))).lerp(Color("211f38"),0.58)
	for side in [-1,1]:
		var x: float = 210.0+side*151.0
		draw_line(Vector2(x,140),Vector2(x,505),hedge.lightened(0.12),1.2,true)
		for y in range(150,505,24):
			var leaf := PackedVector2Array([Vector2(x,y),Vector2(x-side*12,y-7),Vector2(x-side*17,y+5),Vector2(x-side*5,y+8)])
			draw_colored_polygon(leaf,hedge.lightened(0.12 if y%48==0 else 0.0))
	# Flowers are engraved and subdued; only the root's bright targets react.
	for flower in Variations.rule("garden.flowers",[]):
		var at := Vector2(flower[0],flower[1])
		var tint := Color(flower[2]).lerp(Color("211f38"),0.72)
		for petal in 5:
			draw_circle(at+Vector2.from_angle(TAU*petal/5.0)*6.0,4.5,tint)
		draw_circle(at,2.5,tint.lightened(0.12))
	for at in [Vector2(176,376),Vector2(242,378),Vector2(143,481),Vector2(276,493),Vector2(190,535),Vector2(245,550)]:
		draw_line(at-Vector2(4,0),at+Vector2(4,0),Color("4b466b"),1.1,true)
		draw_line(at-Vector2(0,4),at+Vector2(0,4),Color("4b466b"),1.1,true)
