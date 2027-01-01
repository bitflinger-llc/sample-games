extends Node
## Mossling Hollow: a creature ranch root. You walk; everything else happens
## by being near things. Walk into a berry to carry it, near a hungry mossling
## to feed it, over a glint to pocket it, and to the well to bank what you
## hold. It is played two ways: "One day" is a quick game for a score, and the
## season is twelve days on a ranch that is kept.
##
## Mosslings, bushes and glints are items, so a game built on this one can
## give them a new look by registering its own `mossling`, `bush` or `glint`.
## Each item is built standing on the ground at its own origin. A mossling's
## part named `Body` takes its herd colour. The days, the kinds of mossling,
## the berries and the lands are rules: see season.gd.

const Art := preload("art.gd")
const Game := preload("game.gd")
const Season := preload("season.gd")


func _ready() -> void:
	# One day.
	Variations.set_rule("day.seconds", 150.0)
	Variations.set_rule("hollow.size", 16.0)
	Variations.set_rule("herd.start", 3)
	Variations.set_rule("herd.most", 14)
	Variations.set_rule("herd.feeds_to_split", 3)
	Variations.set_rule("herd.colours", ["3ddc97", "ffb52e", "b9a6ff", "4aa3ff"])
	Variations.set_rule("glint.seconds", 4.0)
	Variations.set_rule("bush.count", 6)
	Variations.set_rule("bush.seconds", 7.0)
	Variations.set_rule("keeper.speed", 6.5)
	Variations.set_rule("keeper.carries", 3)
	Variations.set_rule("seed", 11)
	Variations.set_rule("colours", {"sky": "8fd0e0", "grass": "62b356", "bush": "2f8a4a", "berry": "e3386b", "glint": "ffc83d", "well": "7b5fd6", "keeper": "c8452f"})
	# The season.
	Variations.set_rule("season", Season.days())
	Variations.set_rule("season.herd_start", 3)
	Variations.set_rule("season.herd_most", 20)
	Variations.set_rule("berries", Season.berries())
	Variations.set_rule("kinds", Season.kinds())
	Variations.set_rule("lands", Season.lands())
	Variations.set_rule("places", Season.places())
	Variations.set_rule("shop", Season.shop())
	Variations.set_rule("cost.roof", 12)
	Variations.set_rule("cost.bed", 4)
	Variations.set_rule("cost.lantern", 2)
	Variations.set_rule("lantern.seconds", 90.0)
	Variations.set_rule("cold.seconds", 80.0)
	Variations.register_item("mossling", _mossling)
	Variations.register_item("bush", _bush)
	Variations.register_item("glint", _glint)
	Variations.event.connect(func(event_name: String, _payload: Dictionary) -> void:
		if event_name == "start":
			Art.forget()
			# A meadow by daylight: only a little of the jewel finish.
			Jewel.set_finish(0.25)
			Jewel.set_bloom(0.2)
			add_child(Game.new()))


# The items. Each builds one thing standing at its own origin.

func _mossling() -> Node3D:
	var mossling := Node3D.new()
	var body := Art.node(Art.mossling_body())
	body.name = "Body"
	mossling.add_child(body)
	mossling.add_child(Art.node(Art.mossling_face()))
	return mossling


func _bush() -> Node3D:
	var leaf := Art.leaf_now if Art.leaf_now != "" else str(Variations.rule("colours").bush)
	var bush := Node3D.new()
	bush.add_child(Art.node(Art.kept("bush " + leaf, func() -> Mesh: return Art.bush(Color(leaf)))))
	return bush


func _glint() -> Node3D:
	var colour := Color(str(Variations.rule("colours").glint))
	var glint := Node3D.new()
	var gem := Art.node(Art.kept("glint", func() -> Mesh: return Art.glint(colour)))
	gem.material_override = Art.kept_glow(colour)
	glint.add_child(gem)
	return glint
