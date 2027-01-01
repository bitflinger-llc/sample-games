extends Node3D
## The hollow and everything alive in it: walking, the herd, berries, glints,
## weather, lanterns and the magpie. There is no physics: everything is a
## distance check on the flat.
##
## It knows nothing of goals or days. It tells `game` what happened with
## `did(what, more)`, and `game` gives it the day to play.

const Art := preload("art.gd")

const NEAR := 1.3
const WELL := 1.75                     # how close the well lets you come

var game: Node
var quick := true
var lands := {}                        # name: {at, size, open, berry, look, ...}
var day := {}                          # the season's day, or empty
var paused := false

var _camera: Camera3D
var _keeper: Node3D
var _herd: Array[Dictionary] = []      # see _hatch
var _bushes: Array[Dictionary] = []    # {at, kind, berry, wait, land, dig, snow}
var _glints: Array[Node3D] = []
var _basket := {}                      # kind: how many
var _hand := ""                        # the kind you feed, or "" for none
var _pocket := 0
var _clock := 0.0
var _speed := Vector2.ZERO             # only the ice remembers it
var _still := 0.0
var _moving := false
var _rocks: Array[Vector3] = []        # x, z and how wide
var _gates := {}
var _roofs := {}                       # place: node
var _beds := {}                        # place: kind, "" while empty
var _lanterns := {}                    # place: {node, left, light}
var _visitors: Array[Dictionary] = []  # {node, kind, happy}
var _bird := {}
var _nest: Node3D
var _tint := {}
var _zoom := 1
var _ring_wait := 0.0
var _ring_mark: MeshInstance3D
var _rain: MultiMeshInstance3D
var _raining := false
var _gust := Vector2.ZERO
var _spots := {}
var _sun: DirectionalLight3D
var _sky: Environment
var _dim := 0.0
var _rng := RandomNumberGenerator.new()


func build(ranch: Dictionary) -> void:
	var colours: Dictionary = Variations.rule("colours")
	for key in colours:
		if colours[key] is String:
			_tint[key] = Color(colours[key])
	_rng.seed = int(Variations.rule("seed", 11))
	_spots = Variations.rule("places", {})
	_lay_out(ranch)
	_light()
	_stand_things(ranch)
	_keeper = Node3D.new()
	_keeper.position = Vector3(0, 0, 2.8)
	add_child(_keeper)
	_keeper.add_child(Art.shadow(0.6))
	_keeper.add_child(Art.node(Art.keeper(_tint.get("keeper", Color("7b4fe0")), Color(str(colours.get("hat", "f3d58a"))))))
	# You can still see where you are behind a bush.
	var ghost := CapsuleMesh.new()
	ghost.radius = 0.3
	ghost.height = 1.5
	var paint := StandardMaterial3D.new()
	paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	paint.no_depth_test = true
	paint.albedo_color = Color(_tint.get("keeper", Color("7b4fe0")), 0.28)
	ghost.material = paint
	_keeper.add_child(Art.node(ghost, Vector3(0, 0.75, 0)))
	var ring := TorusMesh.new()
	ring.inner_radius = 0.96
	ring.outer_radius = 1.0
	ring.rings = 32
	ring.ring_segments = 4
	var glow := StandardMaterial3D.new()
	glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glow.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glow.albedo_color = Color("ffd36b")
	ring.material = glow
	_ring_mark = Art.node(ring, Vector3(0, 0.1, 0))
	_ring_mark.visible = false
	_keeper.add_child(_ring_mark)
	_camera = Camera3D.new()
	_camera.fov = 50.0
	_camera.far = 90.0
	add_child(_camera)
	_follow(1.0)


# --- Laying it out -----------------------------------------------------------------

func _lay_out(ranch: Dictionary) -> void:
	var size := float(Variations.rule("hollow.size", 16.0))
	var all: Dictionary = Variations.rule("lands", {})
	lands.clear()
	for name_ in all:
		if quick and name_ != "meadow":
			continue
		var land: Dictionary = all[name_].duplicate()
		var side := Vector2(land.side[0], land.side[1])
		if name_ == "meadow":
			land.size = size
			land.ground = str(Variations.rule("colours").grass)
			land.leaf = str(Variations.rule("colours").bush)
		land.at = side * (size + float(land.size) - 4.0)
		land.open = name_ == "meadow" or name_ in ranch.get("lands", [])
		lands[name_] = land
	if not lands.has("meadow"):
		lands["meadow"] = {"at": Vector2.ZERO, "size": size, "open": true, "berry": "red", "ground": str(Variations.rule("colours").grass), "leaf": str(Variations.rule("colours").bush), "look": "meadow", "bushes": 6}
	var shapes := []
	for name_ in lands:
		var land: Dictionary = lands[name_]
		shapes.append({"at": land.at, "size": float(land.size), "colour": Color(str(land.ground)), "look": str(land.look), "water": Color(str(land.get("water", "3f9fc4")))})
	var wild := Color(str(Variations.rule("colours").get("wild", "3f8f4f")))
	var path := Color(str(Variations.rule("colours").get("path", "c9a56a")))
	add_child(Art.node(Art.kept("ground %s %s" % [size, shapes.size()], func() -> Mesh: return Art.ground(shapes, wild, path))))
	_plant_wild(shapes)


## The trees all round, which say where the valley ends.
func _plant_wild(shapes: Array) -> void:
	var spots := {"tree": [], "pine": []}
	var luck := RandomNumberGenerator.new()
	luck.seed = 77
	for i in 900:
		var p := Vector2(luck.randf_range(-58, 58), luck.randf_range(-58, 50))
		var gap := 99.0
		var look := ""
		for land in shapes:
			var here: float = p.distance_to(land.at) - land.size
			if here < gap:
				gap = here
				look = land.look
		# Fewer and further back on the camera's side, where they'd hide you.
		if gap < (4.5 if p.y > 4.0 else 1.6) or gap > 13.0:
			continue
		var clear := true
		for kind in spots:
			for other in spots[kind]:
				if Vector2(other.x, other.z).distance_to(p) < 2.7:
					clear = false
					break
		if clear:
			spots["pine" if look in ["grove", "pond"] or luck.randf() < 0.2 else "tree"].append(Vector3(p.x, minf(gap * 0.12, 1.6) - 0.3, p.y))
	var snow := float(Variations.rule("colours").get("snow", 0.0))
	for kind in spots:
		if spots[kind].is_empty():
			continue
		var many := MultiMesh.new()
		many.transform_format = MultiMesh.TRANSFORM_3D
		many.mesh = Art.kept("wild " + kind, func() -> Mesh: return Art.pine(Color(str(Variations.rule("colours").get("pine", "2f7f63"))), snow) if kind == "pine" or snow > 0.0 else Art.tree(Color(str(Variations.rule("colours").get("tree", "4fa04a")))))
		many.instance_count = spots[kind].size()
		for i in spots[kind].size():
			many.set_instance_transform(i, Transform3D(Basis(Vector3.UP, luck.randf() * TAU).scaled(Vector3.ONE * luck.randf_range(0.8, 1.35)), spots[kind][i]))
		var made := MultiMeshInstance3D.new()
		made.multimesh = many
		made.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(made)


	_strew(luck)


## Grass and flowers underfoot.
func _strew(luck: RandomNumberGenerator) -> void:
	var colours: Dictionary = Variations.rule("colours")
	var petals: Array = colours.get("petals", ["ffffff00", "fff2c9", "ff9db0"])
	for p in petals.size():
		var many := MultiMesh.new()
		many.transform_format = MultiMesh.TRANSFORM_3D
		many.mesh = Art.kept("tuft%d" % p, func() -> Mesh: return Art.tuft(Color(str(colours.get("tuft", "4a9a48"))), Color(str(petals[p]))))
		var spots := []
		for name_ in lands:
			for i in (46 if p == 0 else 16):
				var at := Vector2.from_angle(luck.randf() * TAU) * sqrt(luck.randf()) * (float(lands[name_].size) + 1.0)
				if at.length() > 3.4 and not (lands[name_].look == "pond" and at.length() < float(lands[name_].size) * 0.68):
					spots.append(Transform3D(Basis(Vector3.UP, luck.randf() * TAU).scaled(Vector3.ONE * luck.randf_range(0.7, 1.4)), Vector3(at.x + lands[name_].at.x, 0, at.y + lands[name_].at.y)))
		many.instance_count = spots.size()
		for i in spots.size():
			many.set_instance_transform(i, spots[i])
		var made := MultiMeshInstance3D.new()
		made.multimesh = many
		made.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(made)


func _light() -> void:
	_sky = Environment.new()
	_sky.background_mode = Environment.BG_COLOR
	_sky.background_color = _tint.get("sky", Color("8fd0e0"))
	_sky.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	var surroundings := WorldEnvironment.new()
	surroundings.environment = _sky
	add_child(surroundings)
	_sun = DirectionalLight3D.new()
	_sun.rotation_degrees = Vector3(-52, 38, 0)
	add_child(_sun)
	light_hour(0.5)


## How the day looks: 0 at dawn, 1 at dusk.
func light_hour(along: float) -> void:
	var night: bool = day.get("night", false)
	var late := smoothstep(0.65, 1.0, along)
	var early := 1.0 - smoothstep(0.0, 0.15, along)
	var sun := Color("fff3d6").lerp(Color("ff9f6b"), late).lerp(Color("ffd9b8"), early)
	var ambient := Color("b8cbe8").lerp(Color("9a86c8"), late)
	var strong := lerpf(0.95, 0.7, late)
	var soft := 0.62
	if night:
		sun = Color("9db8ff").lerp(Color("ffc9a0"), smoothstep(0.85, 1.0, along))
		ambient = Color("5a68b0")
		strong = 0.38
		soft = 0.55
	strong *= 1.0 - 0.45 * _dim
	_sun.light_color = sun.lerp(Color("b8c4d8"), _dim)
	_sun.light_energy = strong
	_sky.ambient_light_color = ambient
	_sky.ambient_light_energy = soft
	_sky.background_color = Color(_tint.get("sky", Color("8fd0e0"))).lerp(Color("e08a7a"), late * 0.7).darkened(0.65 if night else 0.3 * _dim)


func _spot(pair: Variant) -> Vector3:
	return Vector3(float(pair[0]), 0, float(pair[1]))


func land_of(at: Vector3) -> String:
	var best := ""
	var gap := 1e9
	for name_ in lands:
		var here: float = Vector2(at.x, at.z).distance_to(lands[name_].at) - float(lands[name_].size)
		if here < gap:
			gap = here
			best = name_
	return best


func _stand_things(ranch: Dictionary) -> void:
	add_child(Art.shadow(1.9))
	add_child(Art.node(Art.kept("well", func() -> Mesh: return Art.well(Color(str(Variations.rule("colours").get("stone", "a9a6bd"))), _tint.get("well", Color("7b4fe0"))))))
	var taken: Array[Vector3] = []
	if not quick:
		for list in ["roofs", "beds", "lanterns"]:
			for pair in _spots.get(list, []):
				taken.append(_spot(pair) + Vector3(0, 3.6 if list == "roofs" else 2.2, 0))
		for one in ["nest", "ring"]:
			if _spots.has(one):
				taken.append(_spot(_spots[one]) + Vector3(0, 4.4 if one == "ring" else 2.4, 0))
		for thing in Variations.rule("shop", []):
			if thing.has("at"):
				taken.append(_spot(thing.at) + Vector3(0, 2.2, 0))
	for name_ in lands:
		var land: Dictionary = lands[name_]
		var many := int(Variations.rule("bush.count", 6)) if name_ == "meadow" and quick else int(land.get("bushes", 5))
		for i in many:
			var at := _somewhere(name_, 5.0) if quick else _clear_spot(name_, taken)
			taken.append(at + Vector3(0, 2.8, 0))
			_add_bush(at, str(land.get("berry", "red")), name_, str(land.get("leaf", "")))
		if not quick:
			for i in 2:
				var at := _clear_spot(name_, taken)
				taken.append(at + Vector3(0, 2.6, 0))
				_rocks.append(Vector3(at.x, at.z, 1.1))
				var stone := Art.node(Art.kept("rock", func() -> Mesh: return Art.rock(Color(str(Variations.rule("colours").get("stone", "a9a6bd"))))), at)
				stone.rotation.y = _rng.randf() * TAU
				add_child(stone)
				add_child(Art.shadow(1.3))
				get_child(-1).position += at
	if quick:
		return
	for name_ in lands:
		if name_ != "meadow" and not lands[name_].open:
			_stand_gate(name_)
	for i in _spots.get("roofs", []).size():
		_stand_roof(i, i in ranch.get("roofs", []))
	for i in _spots.get("beds", []).size():
		var at := _spot(_spots.beds[i])
		add_child(Art.node(Art.plot(), at))
		_beds[i] = ""
		var kind := str(ranch.get("beds", {}).get(i, ""))
		if kind != "":
			plant(i, kind)
	for i in _spots.get("lanterns", []).size():
		var at := _spot(_spots.lanterns[i])
		var post := Art.node(Art.lantern(false), at)
		add_child(post)
		_lanterns[i] = {"node": post, "left": 0.0, "at": at, "light": null}
	for thing in Variations.rule("shop", []):
		if thing.has("at") and int(ranch.get("bought", {}).get(thing.id, 0)) > 0:
			decorate(thing)
	if _spots.has("nest") and (day.get("magpie", false) or ranch.get("friend", false)):
		_nest = Art.node(Art.nest(), _spot(_spots.nest))
		add_child(_nest)
	if day.get("visitors", []).size() > 0:
		_stand_fair()


func decorate(thing: Dictionary) -> void:
	var made := Art.node(Art.decoration(str(thing.id)), _spot(thing.at))
	add_child(made)


func _somewhere(name_: String, least: float) -> Vector3:
	var land: Dictionary = lands[name_]
	var spot := Vector2.from_angle(_rng.randf() * TAU) * _rng.randf_range(least if name_ == "meadow" else 1.0, float(land.size) - 1.5)
	return Vector3(land.at.x + spot.x, 0.0, land.at.y + spot.y)


## Somewhere with nothing on it and no path through it. `taken` holds each
## thing's place, with how much room it needs as its height.
func _clear_spot(name_: String, taken: Array[Vector3]) -> Vector3:
	var best := _somewhere(name_, 5.0)
	var room := -1e9
	for i in 60:
		var at := _somewhere(name_, 5.0)
		var free := 9.0
		for other in taken:
			free = minf(free, _flat(at, other) - other.y)
		free = minf(free, absf(at.z) - 2.0 if absf(at.x) > 1.0 else 9.0)
		free = minf(free, absf(at.x) - 2.0 if at.z < -1.0 else 9.0)
		if free > room:
			room = free
			best = at
		if room > 0.4:
			break
	return best


func _place(item_name: String, at: Vector3) -> Node3D:
	var node := Variations.make_item(item_name)
	node.position = at
	add_child(node)
	return node


func _add_bush(at: Vector3, kind: String, land: String, leaf := "") -> Dictionary:
	Art.leaf_now = leaf
	var node := _place("bush", at)
	Art.leaf_now = ""
	var under := Art.shadow(1.15)
	under.position += at
	add_child(under)
	var known: Dictionary = Variations.rule("berries", {}).get(kind, {})
	var colour: Color = _tint.berry if kind == "red" else Color(str(known.get("colour", "e3386b")))
	var shape := str(known.get("shape", "round"))
	var berry := Art.node(Art.kept("berry %s %s" % [shape, colour.to_html()], func() -> Mesh: return Art.berry(shape, colour)), at + Vector3(0, 1.62, 0.1))
	berry.scale = Vector3.ONE * 1.25
	add_child(berry)
	var bush := {"at": at, "kind": kind, "node": node, "under": under, "berry": berry, "wait": 0.0, "land": land, "dig": 0.0, "snow": null}
	if day.get("buried", false):
		var heap := Art.node(Art.kept("heap", func() -> Mesh:
			var m := Art.Maker.new(30)
			m.rings(Vector3.ZERO, [[0.0, 1.25, Color("dfe9fb")], [0.6, 1.05, Color("f4f8ff")], [1.2, 0.6, Color("ffffff")], [1.5, 0.001, Color("ffffff")]], 9, Vector2.ONE, 0.06)
			return m.mesh()), at)
		add_child(heap)
		bush.snow = heap
		bush.dig = 1.0
	_bushes.append(bush)
	return bush


func _stand_gate(name_: String) -> void:
	var way: Vector2 = lands[name_].at.normalized()
	var at := way * (float(lands.meadow.size) - 1.2)
	var gate := Art.node(Art.kept("gate", Art.gate), Vector3(at.x, 0, at.y))
	gate.rotation.y = -way.angle()
	add_child(gate)
	_gates[name_] = gate


func open_land(name_: String) -> void:
	lands[name_].open = true
	if _gates.has(name_):
		_gates[name_].queue_free()
		_gates.erase(name_)
	if name_ == "grove":
		call_shy()


func _stand_roof(i: int, built: bool) -> void:
	if _roofs.has(i):
		_roofs[i].node.queue_free()
	var mesh: Mesh = Art.kept("roof", func() -> Mesh: return Art.roof(Color(str(Variations.rule("colours").get("cloth", "e3765a"))))) if built else Art.site()
	var node := Art.node(mesh, _spot(_spots.roofs[i]))
	add_child(node)
	_roofs[i] = {"node": node, "built": built, "at": node.position}


func build_roof(i: int) -> void:
	_stand_roof(i, true)


func plant(i: int, kind: String) -> void:
	var at := _spot(_spots.beds[i])
	for bush in _bushes.duplicate():
		if bush.at == at:
			for part in ["node", "berry", "under", "snow"]:
				if bush[part] != null:
					bush[part].queue_free()
			_bushes.erase(bush)
	_beds[i] = kind
	var leaf := ""
	for name_ in lands:
		if str(lands[name_].get("berry", "")) == kind:
			leaf = str(lands[name_].leaf)
	var bush := _add_bush(at, kind, land_of(at), leaf)
	bush.berry.visible = false
	bush.wait = 6.0


func _stand_fair() -> void:
	var at := _spot(_spots.ring)
	add_child(Art.node(Art.ring(), at))
	var kinds: Array = day.visitors
	var coats := ["e3386b", "2f6bea", "f6b93b", "12a87e", "c96bd0", "e0743a", "5b6b9a"]
	for i in kinds.size():
		# In a curve behind the ring, so nobody stands in front of it.
		var a := PI + PI * (i + 0.5) / kinds.size()
		var spot := at + Vector3(cos(a) * 5.2, 0, sin(a) * 4.6)
		var body := Art.node(Art.keeper(Color(coats[i % coats.size()]), Color(coats[(i + 3) % coats.size()]).lightened(0.3)), spot)
		body.scale = Vector3.ONE * (0.85 + 0.05 * (i % 4))
		body.look_at_from_position(spot, 2.0 * spot - at)
		add_child(body)
		_visitors.append({"node": body, "kind": str(kinds[i]), "happy": false})


# --- The herd ------------------------------------------------------------------------

## A mossling: {node, body, kind, eaten, fed, today, aim, pause, skip, land,
## follow, wild ("", "stray" or "shy"), heat, under, lit, frozen, thaw, grown}.
func _hatch(at: Vector3, kind := "", wild := "") -> Dictionary:
	var colour: Color
	var known: Dictionary = Variations.rule("kinds", {})
	if quick:
		var colours: Array = Variations.rule("herd.colours")
		colour = Color(str(colours[_rng.randi() % colours.size()]))
	else:
		colour = Color(str(known.get(kind, {}).get("colour", "3ddc97")))
	var node := _place("mossling", at)
	node.add_child(Art.shadow(0.62))
	var body := node.get_node_or_null("Body") as MeshInstance3D
	if body != null:
		var skin := StandardMaterial3D.new()
		skin.albedo_color = colour
		skin.roughness = 0.9
		skin.metallic_specular = 0.1
		skin.vertex_color_use_as_albedo = true
		skin.vertex_color_is_srgb = true
		if known.get(kind, {}).get("gift", "") == "rich":
			skin.emission_enabled = true
			skin.emission = Color("8f7bff")
			skin.emission_energy_multiplier = 0.35
		body.material_override = skin
	var mossling := {"node": node, "kind": kind, "eaten": [], "fed": 0.0, "of": 1.0, "close": 0.0, "loved": false, "today": false, "aim": at, "pause": _rng.randf() * 2.0,
		"skip": _rng.randf() * TAU, "land": land_of(at), "follow": 0.0, "wild": wild, "heat": 1.0, "under": false, "lit": false, "thaw": 0.0, "ball": null, "grown": 1.0}
	_herd.append(mossling)
	return mossling


func gift(mossling: Dictionary) -> String:
	return str(Variations.rule("kinds", {}).get(mossling.kind, {}).get("gift", ""))


func herd() -> Array:
	return _herd.filter(func(m: Dictionary) -> bool: return m.wild == "")


## What a mossling becomes, from its last three berries.
static func kind_from(eaten: Array, otherwise: String) -> String:
	var kinds: Dictionary = Variations.rule("kinds", {})
	var last := eaten.slice(-3)
	var best := otherwise
	var most := 0
	for kind in kinds:
		var left := last.duplicate()
		var fits := true
		for berry in kinds[kind].get("from", []):
			if berry in left:
				left.erase(berry)
			else:
				fits = false
		if fits and kinds[kind].get("from", []).size() > most:
			most = kinds[kind].from.size()
			best = kind
	return best


func start_herd(list: Array) -> void:
	for one in list:
		var land := "meadow"
		if _rng.randf() < 0.35:
			var open := lands.keys().filter(func(name_: String) -> bool: return lands[name_].open)
			land = open[_rng.randi() % open.size()]
		var m := _hatch(_step_in(_somewhere(land, 3.0)), str(one.kind))
		m.eaten = one.get("eaten", []).duplicate()
		m.today = one.get("today", false)


func call_strays(many: int) -> void:
	for pair in _spots.get("strays", []):
		var at := _spot(pair)
		if many > 0 and lands[land_of(at)].open:
			many -= 1
			var kinds: Dictionary = Variations.rule("kinds", {})
			_hatch(at, str(kinds.keys()[_rng.randi() % mini(2, kinds.size())]), "stray")
			_tracks(at)


## Prints from the well to a stray, by way of the gate.
func _tracks(to: Vector3) -> void:
	var land: Dictionary = lands[land_of(to)]
	var points := [Vector2(to.x, to.z).normalized() * 3.2 if land.at == Vector2.ZERO else land.at.normalized() * 3.2]
	if land.at != Vector2.ZERO:
		points.append(land.at.normalized() * (float(lands.meadow.size) - 0.5))
	points.append(Vector2(to.x, to.z))
	var prints := []
	for i in points.size() - 1:
		var gap: Vector2 = points[i + 1] - points[i]
		var steps := int(gap.length() / 0.85)
		for s in steps:
			var side := gap.normalized().orthogonal() * (0.2 if s % 2 else -0.2)
			prints.append([points[i] + gap * (float(s) / steps) + side + Vector2.from_angle(s * 1.7) * 0.12, gap.angle()])
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.mesh = Art.kept("print", func() -> Mesh:
		var m := Art.Maker.new(31)
		m.rings(Vector3.ZERO, [[0.0, 0.17, Color(str(Variations.rule("colours").get("print", "2f6a3a")))], [0.02, 0.001, Color(str(Variations.rule("colours").get("print", "2f6a3a")))]], 7, Vector2(1.3, 0.8))
		return m.mesh())
	many.instance_count = prints.size()
	for i in prints.size():
		many.set_instance_transform(i, Transform3D(Basis(Vector3.UP, -prints[i][1]), Vector3(prints[i][0].x, 0.03, prints[i][0].y)))
	var made := MultiMeshInstance3D.new()
	made.multimesh = many
	add_child(made)


## The ones that live in the grove already.
func call_shy() -> void:
	var there := _herd.filter(func(m: Dictionary) -> bool: return m.wild == "shy").size()
	var wants := 0
	for step in day.get("steps", []):
		for goal in step.goals:
			if goal.do == "tame":
				wants = maxi(wants, int(goal.n))
	for i in maxi(0, wants - there):
		_hatch(_step_in(_somewhere("grove", 3.0)), "dusk", "shy")


## Rings the bell: those near enough come along. How many heard it.
func ring() -> int:
	if _ring_wait > 0.0:
		return -1
	_ring_wait = 1.0
	var better: bool = game.owns("bell") > 0
	var reach := 9.0 if better else 6.5
	_ring_mark.visible = true
	_ring_mark.set_meta("reach", reach)
	var heard := 0
	for m in _herd:
		if m.wild == "shy" or m.heat <= 0.0:
			continue
		if _flat(m.node.position, _keeper.position) < reach * (2.0 if gift(m) == "ears" else 1.0):
			m.follow = 24.0 if better else 15.0
			if m.wild == "stray":
				m.follow = 30.0
			heard += 1
	return heard


# --- A moment of play ------------------------------------------------------------------

func _flat(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()


func _follow(weight: float) -> void:
	var shape := get_viewport().get_visible_rect().size
	var far: float = [0.85, 1.12, 1.5][_zoom] * (1.35 if shape.x < shape.y else 1.0)
	var want := _keeper.position + Vector3(0, 11.5, 9.0) * far
	_camera.position = _camera.position.lerp(want, weight)
	_camera.look_at(_camera.position + Vector3(0, -11.5, -9.0) + Vector3(0, 0.8, 0))


func zoom() -> void:
	_zoom = (_zoom + 1) % 3
	_follow(1.0)


## The nearest place that can be stood on.
func _step_in(at: Vector3, margin := 1.0) -> Vector3:
	var p := Vector2(at.x, at.z)
	var best := Vector2.ZERO
	var gap := 1e9
	for name_ in lands:
		var land: Dictionary = lands[name_]
		if not land.open:
			continue
		var from: Vector2 = p - land.at
		var room := float(land.size) - margin
		if from.length() <= room:
			best = p
			gap = 0.0
			break
		var edge: Vector2 = land.at + from.normalized() * room
		if edge.distance_to(p) < gap:
			gap = edge.distance_to(p)
			best = edge
	if best.length() < WELL:
		best = best.normalized() * WELL if best.length() > 0.01 else Vector2(0, WELL)
	for rock in _rocks:
		var off := best - Vector2(rock.x, rock.y)
		if off.length() < rock.z:
			best = Vector2(rock.x, rock.y) + (off.normalized() if off.length() > 0.01 else Vector2.RIGHT) * rock.z
	return Vector3(best.x, 0, best.y)


## Moves everything on. `way` is where the player pushes, at most 1 long.
func tick(delta: float, way: Vector2) -> void:
	_clock += delta
	_ring_wait = maxf(0.0, _ring_wait - delta)
	_walk(delta, way)
	_follow(minf(1.0, delta * 5.0))
	_tend_bushes(delta)
	_tend_heat(delta)
	_tend_herd(delta)
	_tend_glints(delta)
	_tend_lanterns(delta)
	_tend_bird(delta)
	_tend_fair()
	_tend_rain(delta)
	if _ring_mark.visible:
		var along := 1.0 - _ring_wait
		var wide: float = lerpf(1.0, _ring_mark.get_meta("reach"), sqrt(along))
		_ring_mark.scale = Vector3(wide, 1, wide)
		((_ring_mark.mesh as TorusMesh).material as StandardMaterial3D).albedo_color.a = 1.0 - along
		if _ring_wait <= 0.0:
			_ring_mark.visible = false


func _on_ice() -> bool:
	var land: Dictionary = lands[land_of(_keeper.position)]
	return land.get("ice", false) and Vector2(_keeper.position.x, _keeper.position.z).distance_to(land.at) < float(land.size) * 0.66


func _walk(delta: float, way: Vector2) -> void:
	var fast := float(Variations.rule("keeper.speed", 6.5))
	if not quick:
		fast *= 1.0 + 0.15 * game.owns("boots")
	var want := way * fast
	_speed = _speed.lerp(want, 1.0 - exp(-delta * 1.7)) if _on_ice() else want
	var push := Vector2.ZERO
	if _raining and _gust != Vector2.ZERO and not _sheltered(_keeper.position):
		push = _gust * 2.2
	_moving = way.length() > 0.1
	_still = 0.0 if _moving else _still + delta
	_keeper.position = _step_in(_keeper.position + Vector3(_speed.x + push.x, 0, _speed.y + push.y) * delta)
	if _moving:
		_keeper.rotation.y = lerp_angle(_keeper.rotation.y, atan2(way.x, way.y), minf(1.0, delta * 12.0))
	var body := _keeper.get_child(1) as Node3D
	body.position.y = absf(sin(_clock * 10.0)) * 0.12 if _moving else 0.0
	body.rotation.z = sin(_clock * 10.0) * 0.06 if _moving else 0.0


func carried() -> int:
	var all := 0
	for kind in _basket:
		all += _basket[kind]
	return all


func room() -> int:
	return int(Variations.rule("keeper.carries", 3)) + (0 if quick else 2 * game.owns("basket"))


func _tend_bushes(delta: float) -> void:
	for bush in _bushes:
		var berry: Node3D = bush.berry
		berry.rotation.y = sin(_clock * 1.5 + bush.at.x) * 0.5
		if not lands[bush.land].open:
			continue
		if berry.visible:
			if _flat(bush.at, _keeper.position) < NEAR + (0.6 if quick else 1.2):
				if bush.dig > 0.0:
					# Winter: brush the snow off first, by standing there.
					bush.dig -= delta / 0.8
					bush.snow.scale = Vector3(1, maxf(bush.dig, 0.05), 1)
					if bush.dig <= 0.0:
						bush.snow.visible = false
						game.did("dig")
				elif carried() < room():
					berry.visible = false
					bush.wait = float(Variations.rule("bush.seconds", 7.0)) * (0.65 if not quick and game.owns("soil") > 0 else 1.0)
					_basket[bush.kind] = int(_basket.get(bush.kind, 0)) + 1
					if int(_basket.get(_hand, 0)) == 0 and _hand != "none":
						_hand = bush.kind
					game.did("pick", {"kind": bush.kind})
				else:
					game.did("full")
			elif bush.dig > 0.0 and bush.dig < 1.0:
				bush.dig = minf(1.0, bush.dig + delta * 0.3)
				bush.snow.scale = Vector3(1, bush.dig, 1)
		else:
			bush.wait -= delta * (2.0 if _raining and _gust == Vector2.ZERO else 1.0)
			if bush.wait <= 0.0:
				berry.visible = true
				if bush.snow != null:
					bush.dig = 1.0
					bush.snow.visible = true
					bush.snow.scale = Vector3.ONE


func _sheltered(at: Vector3) -> bool:
	for i in _roofs:
		if _roofs[i].built and absf(at.x - _roofs[i].at.x) < 3.1 and absf(at.z - _roofs[i].at.z) < 2.6:
			return true
	return false


func _lit_by(at: Vector3) -> bool:
	for i in _lanterns:
		if _lanterns[i].left > 0.0 and _flat(at, _lanterns[i].at) < 4.6:
			return true
	return false


## How far the well's own warmth reaches in winter: the more banked, the further.
func well_heat() -> float:
	return 0.0 if day.get("night", false) and not day.get("cold", false) else minf(4.0 + game.banked_today() * 0.12, 7.0)


func _tend_heat(delta: float) -> void:
	var winter: bool = day.get("cold", false)
	for m in _herd:
		var at: Vector3 = m.node.position
		m.under = _sheltered(at)
		if _raining and m.under and not _sheltered(_keeper.position):
			m.follow = 0.0                 # dry at last: it stays when you go for the rest
		m.lit = _lit_by(at)
		if not winter or m.wild != "" or gift(m) == "rest":
			continue
		var warm: bool = m.lit or _flat(at, Vector3.ZERO) < well_heat() or m.follow > 0.0
		if not warm:
			for other in _herd:
				if gift(other) == "heat" and _flat(at, other.node.position) < 3.5:
					warm = true
					break
		if m.heat > 0.0:
			m.heat = minf(1.0, m.heat + delta * 0.25) if warm else m.heat - delta / float(Variations.rule("cold.seconds", 80.0)) * (0.5 if m.under else 1.0) * (1.6 if _raining else 1.0)
			if m.heat <= 0.0:
				m.fed = 0.0
				m.follow = 0.0
				m.node.scale = Vector3.ONE
				m.ball = Art.node(Art.kept("snowball", func() -> Mesh:
					var b := Art.Maker.new(32)
					b.ball(Vector3(0, 0.5, 0), Vector3(0.78, 0.68, 0.78), Color("eef4ff"), 8, 0.05)
					return b.mesh()))
				m.node.add_child(m.ball)
				m.node.position.y = 0.0
				game.did("froze")
		else:
			m.thaw = m.thaw + delta if _flat(at, _keeper.position) < 1.9 else maxf(0.0, m.thaw - delta)
			if m.thaw > 1.2 or m.lit:
				m.thaw = 0.0
				m.heat = 0.7
				if m.ball != null:
					m.ball.queue_free()
					m.ball = null
				game.did("thaw")


func _tend_herd(delta: float) -> void:
	var meals := int(Variations.rule("herd.feeds_to_split", 3))
	for m in _herd.duplicate():
		var node: Node3D = m.node
		var at := Vector3(node.position.x, 0, node.position.z)
		if m.heat <= 0.0:
			continue
		var slow := 1.6
		var goal: Vector3 = m.aim
		var walks := false
		var waits := false
		m.follow = maxf(0.0, m.follow - delta)
		if m.wild == "shy" and _flat(at, _keeper.position) < 6.0 and _moving:
			# Runs from anyone who walks at it.
			goal = _step_in(at + (at - _keeper.position).normalized() * 3.0, 1.5)
			slow = 5.0
			walks = _flat(goal, at) > 0.3
			m.aim = goal
		elif m.wild == "shy" and _still > 0.9 and carried() > 0 and _flat(at, _keeper.position) < 9.0:
			goal = _keeper.position
			slow = 2.6
			walks = _flat(goal, at) > NEAR * 0.8
			m.aim = at
		elif m.follow > 0.0:
			goal = _keeper.position
			slow = 5.6
			walks = _flat(goal, at) > 1.7
			m.aim = at
		elif m.wild == "stray":
			pass
		elif not quick and m.fed <= 0.0 and int(_basket.get(_hand, 0)) > 0 and _flat(at, _keeper.position) < 3.4:
			# It has seen the berry, so it stops and waits for it.
			m.aim = at
			waits = true
		else:
			var gap := _flat(m.aim, at)
			walks = gap > 0.2
			if not walks:
				m.pause -= delta
				if m.pause <= 0.0:
					m.pause = _rng.randf_range(0.5, 2.5)
					var spot := at + Vector3(_rng.randf_range(-4, 4), 0, _rng.randf_range(-4, 4))
					var home := land_of(at)
					var land: Dictionary = lands[home]
					var ok: bool = land.open and Vector2(spot.x, spot.z).distance_to(land.at) < float(land.size) - 1.5 and Vector2(spot.x, spot.z).length() > 2.5
					# Snug ones stay where it's dry, or light.
					if _raining and m.under and not _sheltered(spot):
						ok = false
					if (day.get("night", false) or day.get("cold", false)) and m.lit and not _lit_by(spot):
						ok = false
					if ok:
						m.aim = spot
		if walks:
			var heading := (goal - at)
			heading.y = 0
			heading = heading.normalized()
			var to := _step_in(at + heading * minf(slow * delta, _flat(goal, at)), 1.4)
			if _flat(to, at) < slow * delta * 0.2 and m.follow <= 0.0:
				m.aim = at
			at = to
			node.rotation.y = lerp_angle(node.rotation.y, atan2(heading.x, heading.z), minf(1.0, delta * 10.0))
		elif waits or m.follow > 0.0 or m.wild == "shy":
			var look := _keeper.position - at
			node.rotation.y = lerp_angle(node.rotation.y, atan2(look.x, look.z), minf(1.0, delta * 6.0))
		if _raining and _gust != Vector2.ZERO and not m.under and m.wild == "":
			at = _step_in(at + Vector3(_gust.x, 0, _gust.y) * 0.7 * delta, 1.4)
		# Nobody stands inside anybody else.
		for other in _herd:
			if other.node == node:
				continue
			var off := at - Vector3(other.node.position.x, 0, other.node.position.z)
			if off.length() < 1.05:
				at += (off.normalized() if off.length() > 0.01 else Vector3(sin(m.skip), 0, cos(m.skip))) * delta * 1.6
		at = _step_in(at, 1.2)
		node.position = Vector3(at.x, absf(sin(_clock * (9.0 if slow > 4.0 and walks else 5.0) + m.skip)) * (0.35 if walks else 0.05), at.z)
		m.grown = minf(1.0, m.grown + delta / 14.0)
		var big := lerpf(0.55, 1.0, m.grown)
		if m.wild == "stray" and _flat(at, Vector3.ZERO) < 5.0:
			m.wild = ""
			game.did("home", {"kind": m.kind})
		# A fed mossling glows while it makes a glint.
		if m.fed > 0.0:
			m.fed -= delta
			big *= 1.0 + 0.1 * sin(_clock * 9.0)
			if m.fed <= 0.0:
				_drop_glint(m, at)
				if m.eaten.size() >= meals:
					_split(m, at)
		elif m.wild != "stray" and _hand != "" and int(_basket.get(_hand, 0)) > 0 and _flat(at, _keeper.position) < (NEAR if quick else NEAR + 0.8):
			if _raining and not m.under and gift(m) != "rain":
				game.did("wet")
			else:
				# On the ranch you stop beside one to feed it, so walking through
				# the herd doesn't give away a berry meant for somebody else.
				m.close += delta
				if quick or (m.close > 0.35 and _closest(m)):
					m.close = 0.0
					_feed(m)
		else:
			m.close = 0.0
		node.scale = Vector3.ONE * big


func _closest(m: Dictionary) -> bool:
	for other in _herd:
		if other.close > 0.0 and other.node != m.node and _flat(other.node.position, _keeper.position) < _flat(m.node.position, _keeper.position):
			return false
	return true


func _feed(m: Dictionary) -> void:
	var kind := _hand
	_basket[kind] -= 1
	m.eaten.append(kind)
	m.eaten = m.eaten.slice(-maxi(3, int(Variations.rule("herd.feeds_to_split", 3))))
	m.of = float(Variations.rule("glint.seconds", 4.0)) * (0.5 if gift(m) == "quick" else 1.0)
	m.fed = m.of
	m.today = true
	m.loved = not quick and str(Variations.rule("kinds", {}).get(m.kind, {}).get("loves", "")) == kind
	var shy: bool = m.wild == "shy"
	m.wild = ""
	next_hand()
	game.did("feed", {"kind": m.kind, "berry": kind, "loved": m.loved})
	if shy:
		game.did("tame")


## When the last of a berry is gone, holds out the next kind in the basket.
func next_hand() -> void:
	if quick or int(_basket.get(_hand, 0)) > 0:
		return
	for other in _basket:
		if _basket[other] > 0:
			_hand = other
			return


func _drop_glint(m: Dictionary, at: Vector3) -> void:
	var worth := 1
	if m.loved:
		worth += 1
	if gift(m) == "rich":
		worth += 2
	var to := at + Vector3(1.0, 0, 0).rotated(Vector3.UP, _rng.randf() * TAU)
	if not quick:
		to = _step_in(to, 1.0)
		if _flat(to, Vector3.ZERO) < WELL + 0.8:
			to = Vector3(to.x, 0, to.z).normalized() * (WELL + 0.8)
	lay_glint(to, worth)
	m.loved = false


func lay_glint(at: Vector3, worth: int) -> void:
	var glint := _place("glint", Vector3(at.x, 0, at.z))
	glint.set_meta("worth", worth)
	glint.scale = Vector3.ONE * (1.0 + 0.3 * (worth - 1))
	# A bright spot under it, so it shows on grass and on snow.
	var spot := Art.node(Art.kept("spot", func() -> Mesh:
		var m := Art.Maker.new(33)
		m.rings(Vector3.ZERO, [[0.02, 0.62, Color(str(Variations.rule("colours").get("spot", "fff3b0")))], [0.03, 0.001, Color(str(Variations.rule("colours").get("spot", "fff3b0")))]], 6)
		var mesh := m.mesh()
		var paint := StandardMaterial3D.new()
		paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		paint.vertex_color_use_as_albedo = true
		paint.vertex_color_is_srgb = true
		mesh.surface_set_material(0, paint)
		return mesh))
	glint.add_child(spot)
	_glints.append(glint)


func _split(m: Dictionary, at: Vector3) -> void:
	var most := int(Variations.rule("herd.most", 14)) if quick else int(Variations.rule("season.herd_most", 20))
	var all := herd()
	if all.size() >= most:
		if quick:
			return
		# A full ranch: one of the commonest kind sets off to see the world.
		var count := {}
		for one in all:
			count[one.kind] = int(count.get(one.kind, 0)) + 1
		# Never one that is following, and one part way through a mix only last.
		var leaver := {}
		var best := -INF
		for one in all:
			var worth: float = count[one.kind] - 100.0 * one.eaten.size() - (1000.0 if one.follow > 0.0 else 0.0)
			if one.node != m.node and worth > best:
				best = worth
				leaver = one
		_herd.erase(leaver)
		leaver.node.queue_free()
		game.did("left", {"kind": leaver.kind})
	var kind := "" if quick else kind_from(m.eaten, m.kind)
	m.eaten = []
	var young := _hatch(_step_in(at + Vector3(1.1, 0, 0).rotated(Vector3.UP, _rng.randf() * TAU), 1.2), kind)
	young.grown = 0.0
	young.today = true
	young.follow = m.follow
	game.did("split", {"kind": kind})


func _tend_glints(delta: float) -> void:
	for glint in _glints.duplicate():
		glint.rotation.y += delta * 3.0
		glint.position.y = 0.08 + sin(_clock * 3.0 + glint.position.x) * 0.08
		if _flat(glint.position, _keeper.position) < NEAR:
			_glints.erase(glint)
			_pocket += int(glint.get_meta("worth", 1))
			glint.queue_free()
			game.did("glint")
	if _pocket > 0 and _flat(_keeper.position, Vector3.ZERO) < 2.4:
		var all := _pocket
		_pocket = 0
		game.did("bank", {"many": all})


# --- Weather, lanterns, visitors and the magpie ------------------------------------------

func rain(on: bool, wind := false) -> void:
	_raining = on
	if not on:
		_gust = Vector2.ZERO
	elif wind:
		_gust = Vector2(1, 0.2)
	if on and _rain == null:
		var drop := Art.Maker.new(34)
		var colour := Color(str(Variations.rule("colours").get("drop", "bfe0ff")))
		if wind:
			drop.ball(Vector3.ZERO, Vector3(0.07, 0.07, 0.07), colour, 4)
		else:
			drop.box(Vector3.ZERO, Vector3(0.035, 0.7, 0.035), colour)
		var many := MultiMesh.new()
		many.transform_format = MultiMesh.TRANSFORM_3D
		many.mesh = drop.mesh()
		many.instance_count = 220
		_rain = MultiMeshInstance3D.new()
		_rain.multimesh = many
		_rain.custom_aabb = AABB(Vector3(-20, -2, -20), Vector3(40, 20, 40))
		add_child(_rain)
	if _rain != null:
		_rain.visible = on


func _tend_rain(delta: float) -> void:
	_dim = move_toward(_dim, 1.0 if _raining else 0.0, delta * 0.5)
	if not _raining:
		return
	var windy := _gust != Vector2.ZERO
	if windy:
		var turn := sin(_clock * 0.23) * 1.2
		_gust = Vector2.from_angle(turn) * (0.55 + 0.45 * sin(_clock * 0.9))
	_rain.position = _keeper.position
	for i in 220:
		var fall := fposmod(i * 0.618 - _clock * (0.35 if windy else 1.5), 1.0)
		var x := fposmod(i * 7.31 + (_clock * 9.0 if windy else 0.0) - _keeper.position.x, 30.0) - 15.0
		var z := fposmod(i * 3.77 - _keeper.position.z, 26.0) - 13.0
		_rain.multimesh.set_instance_transform(i, Transform3D(Basis.IDENTITY, Vector3(x, fall * 11.0, z)))


func light_lantern(i: int) -> void:
	var lantern: Dictionary = _lanterns[i]
	lantern.left = float(Variations.rule("lantern.seconds", 90.0))
	(lantern.node as MeshInstance3D).mesh = Art.lantern(true)
	if lantern.light == null:
		var lamp := Jewel.new_lamp_light(Color("ffc46b"), 9.0, 2.4)
		lamp.position = lantern.at + Vector3(0, 2.4, 0)
		add_child(lamp)
		var pool := Art.node(Art.kept("pool", func() -> Mesh:
			var m := Art.Maker.new(35)
			m.rings(Vector3.ZERO, [[0.02, 4.6, Color("ffd98a")], [0.03, 0.001, Color("fff0c0")]], 22)
			var mesh := m.mesh()
			var paint := StandardMaterial3D.new()
			paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			paint.vertex_color_use_as_albedo = true
			paint.albedo_color = Color(1, 1, 1, 0.22)
			mesh.surface_set_material(0, paint)
			return mesh), lantern.at + Vector3(0, 0.03, 0))
		add_child(pool)
		lantern.light = lamp
		lantern.pool = pool
	lantern.light.visible = true
	lantern.pool.visible = true


func _tend_lanterns(delta: float) -> void:
	for i in _lanterns:
		var lantern: Dictionary = _lanterns[i]
		if lantern.left > 0.0:
			lantern.left -= delta
			lantern.light.light_energy = 2.4 * clampf(lantern.left / 12.0, 0.25, 1.0) + sin(_clock * 8.0 + i) * 0.12
			if lantern.left <= 0.0:
				(lantern.node as MeshInstance3D).mesh = Art.lantern(false)
				lantern.light.visible = false
				lantern.pool.visible = false
				game.did("out")


func _tend_fair() -> void:
	if _visitors.is_empty():
		return
	var at := _spot(_spots.ring)
	for visitor in _visitors:
		if visitor.happy:
			visitor.node.position.y = absf(sin(_clock * 5.0 + visitor.node.position.x)) * 0.25
			continue
		for m in _herd:
			if m.kind == visitor.kind and m.wild == "" and _flat(m.node.position, at) < 3.9:
				visitor.happy = true
				game.did("visitor", {"kind": visitor.kind})
				break


## The magpie: flies in, stands by a glint for a while, and is off with it
## unless someone runs at it.
func _tend_bird(delta: float) -> void:
	if not _wants_bird():
		if not _bird.is_empty():
			_bird.node.queue_free()
			_bird = {}
		return
	if _bird.is_empty():
		var node := Art.node(Art.bird(), Vector3(20, 9, -14))
		node.scale = Vector3.ONE * 1.5
		add_child(node)
		_bird = {"node": node, "doing": "away", "wait": 5.0, "to": Vector3.ZERO, "glint": null}
	var node: Node3D = _bird.node
	match _bird.doing:
		"away":
			_bird.wait -= delta
			if _bird.wait <= 0.0:
				var there := _glints.filter(func(glint: Node3D) -> bool: return not _guarded(glint.position))
				if there.is_empty():
					_bird.glint = null
					var bush: Dictionary = _bushes[_rng.randi() % _bushes.size()]
					_bird.to = _step_in(bush.at + Vector3(0, 0, 1.6)) if lands[bush.land].open else Vector3(3, 0, 3)
				else:
					_bird.glint = there[_rng.randi() % there.size()]
					_bird.to = Vector3(_bird.glint.position.x + 0.6, 0, _bird.glint.position.z)
				node.position = _bird.to + Vector3(14 if _rng.randf() < 0.5 else -14, 9, -9)
				_bird.doing = "coming"
		"coming":
			node.position = node.position.move_toward(_bird.to, delta * 9.0)
			_face_bird(node, _bird.to)
			if node.position.distance_to(_bird.to) < 0.1:
				_bird.doing = "looking"
				_bird.wait = 5.0
				game.did("bird")
		"looking":
			_bird.wait -= delta
			node.position.y = absf(sin(_clock * 6.0)) * 0.12
			node.rotation.y += sin(_clock * 3.0) * delta * 2.0
			if _flat(node.position, _keeper.position) < 3.0:
				_bird.doing = "leaving"
				game.did("shoo")
			elif _bird.wait <= 0.0:
				_bird.doing = "leaving"
				if _bird.glint != null and is_instance_valid(_bird.glint) and _bird.glint in _glints:
					_glints.erase(_bird.glint)
					_bird.glint.queue_free()
					game.did("stolen")
				_bird.glint = null
		"leaving":
			var off := node.position + Vector3(node.position.x - _keeper.position.x, 9, -12).normalized() * 6.0
			_face_bird(node, off)
			node.position = node.position.move_toward(off, delta * 11.0)
			if node.position.y > 10.0:
				_bird.doing = "away"
				_bird.wait = _rng.randf_range(3.0, 7.0)


func _wants_bird() -> bool:
	return day.get("magpie", false) and not game.befriended()


func _guarded(at: Vector3) -> bool:
	for m in _herd:
		if gift(m) == "guard" and _flat(m.node.position, at) < 5.0:
			return true
	return false


func _face_bird(node: Node3D, to: Vector3) -> void:
	var way := to - node.position
	if Vector2(way.x, way.z).length() > 0.05:
		node.rotation.y = atan2(way.x, way.z)


# --- What the screen shows ---------------------------------------------------------------

func on_screen(at: Vector3) -> Vector2:
	if _camera.is_position_behind(at):
		# Below the screen, on the right side.
		var side := (at - _camera.position).dot(_camera.global_basis.x)
		return Vector2(get_viewport().get_visible_rect().size.x / 2.0 + side * 40.0, 99999.0)
	return _camera.unproject_position(at)


func marks() -> Array:
	var out := []
	var screen := get_viewport().get_visible_rect().size
	for m in _herd:
		var at := on_screen(m.node.position + Vector3(0, 1.75, 0))
		if at.x < -40 or at.y < -40 or at.x > screen.x + 40 or at.y > screen.y + 40:
			continue
		if m.heat <= 0.0 and m.thaw > 0.0:
			out.append({"at": at, "dig": clampf(m.thaw / 1.2, 0.0, 1.0)})
			continue
		var trouble := ""
		if m.wild == "shy":
			trouble = "shy"
		elif _raining and not m.under and gift(m) != "rain":
			trouble = "wet"
		elif m.heat < 0.35:
			trouble = "cold"
		out.append({"at": at, "meals": m.eaten, "of": int(Variations.rule("herd.feeds_to_split", 3)), "busy": m.fed / m.of if m.fed > 0.0 else 0.0,
			"trouble": trouble, "ate": m.today or quick, "follow": m.follow > 0.0})
	for bush in _bushes:
		if bush.dig > 0.0 and bush.dig < 1.0:
			out.append({"at": on_screen(bush.at + Vector3(0, 2.4, 0)), "dig": 1.0 - bush.dig})
	var kinds: Dictionary = Variations.rule("kinds", {})
	for visitor in _visitors:
		var kind: Dictionary = kinds.get(visitor.kind, {})
		out.append({"at": on_screen(visitor.node.position + Vector3(0, 2.1, 0)), "wants": Color(str(kind.get("colour", "ffffff"))), "name": kind.get("name", visitor.kind), "happy": visitor.happy})
	return out


## The nearest of some places to the keeper, or null.
func nearest(places: Array) -> Variant:
	var best: Variant = null
	for at in places:
		if best == null or _flat(at, _keeper.position) < _flat(best, _keeper.position):
			best = at
	return best
