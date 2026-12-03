extends Node
## Cinder Road: a 2D root with nothing 3D in it. The whole game is drawn by
## one script into a 320 by 180 viewport and scaled up without smoothing.
##
## Everything a child might change is data in rules: the map, the palette,
## the hero's numbers and every enemy. A child adds a monster by setting
## `enemy.<id>` and naming it in `encounters.grass`; it needs no zones, items
## or slots, so this root opens only rules. The screen size is sealed.

const Game := preload("res://layers/cinder-road/game.gd")

var _game: Node2D

const MAP := [
	"TTTTTTTTTTTTTTTTTTTT",
	"T..,,,..T....~~~..CT",
	"T.H.,,..T.,,.~~~.=.T",
	"T.=..,....,,,.~~.=.T",
	"T.=======.,,,....=.T",
	"T.=..N..=..,,..===.T",
	"T.=.....=======....T",
	"T.@.,,,.....,,,,..TT",
	"T...,,,,..~~.,,,,..T",
	"T..P.,,..~~~~..,,P.T",
	"TTTTTTTTTTTTTTTTTTTT",
]


func _ready() -> void:
	Variations.set_rule("screen.size", Vector2i(320, 180))
	Variations.set_rule("palette", ["17141f", "3a2a7a", "f6b93b", "ffe08a"])
	Variations.set_rule("map.rows", MAP)
	Variations.set_rule("hero.hp", 30)
	Variations.set_rule("hero.spirit", 8)
	Variations.set_rule("hero.attack", 6)
	Variations.set_rule("encounters.grass", ["mossling", "duskbat"])
	Variations.set_rule("encounters.chance", 0.16)
	Variations.set_rule("encounters.boss", "wyrm")
	Variations.set_rule("enemy.mossling", {"name": "Mossling", "hp": 12, "attack": 3, "xp": 4, "shape": "blob"})
	Variations.set_rule("enemy.duskbat", {"name": "Dusk Bat", "hp": 9, "attack": 4, "xp": 5, "shape": "bat"})
	Variations.set_rule("enemy.wyrm", {"name": "Cinder Wyrm", "hp": 64, "attack": 7, "xp": 50, "shape": "wyrm"})
	Variations.event.connect(func(event_name: String, _payload: Dictionary) -> void:
		if event_name == "start":
			_build())


func _build() -> void:
	var size: Vector2i = Variations.rule("screen.size")
	# The picture goes under the world's layer so the shared finish reaches
	# it; anything round its edges is the shared sky.
	var layer := CanvasLayer.new()
	layer.layer = -1
	add_child(layer)
	var viewport := SubViewport.new()
	viewport.size = size
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	viewport.canvas_item_default_texture_filter = Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_NEAREST
	add_child(viewport)
	var game := Game.new()
	_game = game
	viewport.add_child(game)
	var view := TextureRect.new()
	view.texture = viewport.get_texture()
	view.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	view.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	view.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	view.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	view.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(view)
	# Touch controls sit over the picture at full resolution.
	var buttons := Control.new()
	buttons.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	buttons.mouse_filter = Control.MOUSE_FILTER_IGNORE
	buttons.draw.connect(func() -> void:
		var tint := Color("f6dfa4", 0.28)
		for way in game.WAYS:
			buttons.draw_circle(game.way_centre(way, buttons.size), 44, tint)
		buttons.draw_circle(game.act_centre(buttons.size), 62, tint)
		buttons.draw_string(ThemeDB.fallback_font, game.act_centre(buttons.size) + Vector2(-62, 14), "A", HORIZONTAL_ALIGNMENT_CENTER, 124, 40, Color("f6dfa4", 0.7)))
	var controls := CanvasLayer.new()
	add_child(controls)
	controls.add_child(buttons)
	game.overlay = buttons
	Variations.emit_event("world.ready", {"game": game})


func _input(event: InputEvent) -> void:
	if _game != null:
		_game.handle_input(event)
