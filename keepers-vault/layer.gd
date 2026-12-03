extends Node
## The Keeper's Vault: an adventure, four layers deep. Starter World gives the
## meadow and the character, Sky Islands the islands and gliding, Sky Islands
## at Night the lanterns and their quest. This layer adds a story on top
## without replacing anything: a Keeper to talk to, a key to find and carry, a
## locked vault on the far island, and a stair of light that appears when the
## grandparent's lantern quest is done.

const Kit := preload("res://layers/starter-world/kit.gd")

const VAULT_AT := Vector3(-44, 14, -52)
const KEEPER_AT := Vector3(3, 0, 8)

var _world: Node3D
var _bag: Array[String] = []
var _talks := 0
var _door: Node3D
var _opened := false
var _won := false
var _speech: Label
var _panel: Panel
var _slots: Control
var _said := 0


func _ready() -> void:
	Variations.set_rule("sky.time", 6.7)
	# Where the lost key lies. On the tall stones west of the Keeper.
	Variations.set_rule("vault.key_at", Vector3(-11, 3.6, -8))
	# What the Keeper says: the first time you talk, every time after that
	# until you find the key, once you have the key, once the door is open, and
	# once you have the relic.
	Variations.set_rule("keeper.lines", {
		"first": "Traveller! I have lost the vault key. I set it down on the tall stones west of here.",
		"again": "The tall stones, to the west. Climb them like steps.",
		"key": "That is the one! The vault is on the far island. Glide from the high ground, or light the lanterns for an easier road.",
		"open": "The door is open? Then go in. Mind the glow.",
		"done": "You carried it home. The islands will not go dark again. Thank you.",
	})
	Variations.register_item("key", _key)
	Variations.register_item("relic", _relic)
	Variations.register_zone("keepers-vault", _build)
	Variations.event.connect(_on_event)


func _on_event(event_name: String, payload: Dictionary) -> void:
	match event_name:
		"world.ready":
			_world = payload.world
			_interface()
			Variations.emit_event("hud.message", {"text": "Someone is waiting by the lamp"})
		"picked_up":
			_bag.append(payload.item)
			_slots.queue_redraw()
			if payload.item == "key":
				_say("A heavy brass key. The Keeper will know what it opens.")
			elif payload.item == "relic":
				_won = true
				Variations.emit_event("quest.done", {"quest": "vault"})
				_say("The first light, warm in your hands. Take it home to the Keeper.")
		"quest.done":
			if payload.get("quest") == "lanterns":
				_stair()
				_say("Every lantern is lit. A stair of light climbs from the meadow to the vault.")


func _talk() -> void:
	_talks += 1
	var line := "again"
	if _won:
		line = "done"
	elif _opened:
		line = "open"
	elif "key" in _bag:
		line = "key"
	elif _talks == 1:
		line = "first"
	var lines: Dictionary = Variations.rule("keeper.lines")
	_say("Keeper: " + str(lines.get(line, "")))


func _at_door() -> void:
	if _opened:
		return
	if not "key" in _bag:
		_say("A stone door with a brass lock. It will not move.")
		return
	_opened = true
	_bag.erase("key")
	_slots.queue_redraw()
	_door.create_tween().tween_property(_door, "position:y", _door.position.y + 4.2, 1.6).set_trans(Tween.TRANS_SINE)
	_say("The key turns. The door grinds upward.")


func _say(text: String) -> void:
	_said += 1
	var mine := _said
	_speech.text = text
	_panel.visible = true
	await get_tree().create_timer(6.0).timeout
	if mine == _said:
		_panel.visible = false


func _interface() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	_panel = Panel.new()
	_panel.anchor_left = 0.2
	_panel.anchor_right = 0.8
	_panel.anchor_top = 1.0
	_panel.anchor_bottom = 1.0
	_panel.offset_top = -170
	_panel.offset_bottom = -40
	var box := StyleBoxFlat.new()
	box.bg_color = Color("1c1530", 0.92)
	box.border_color = Color("ffb347")
	box.set_border_width_all(3)
	box.set_corner_radius_all(14)
	_panel.add_theme_stylebox_override("panel", box)
	_panel.visible = false
	_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(_panel)
	_speech = Label.new()
	_speech.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 20)
	_speech.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_speech.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_speech.add_theme_font_size_override("font_size", 24)
	_speech.add_theme_color_override("font_color", Color("f6ead2"))
	_panel.add_child(_speech)
	_slots = Control.new()
	_slots.position = Vector2(28, 24)
	_slots.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_slots.draw.connect(func() -> void:
		for i in 2:
			var cell := Rect2(i * 66, 0, 56, 56)
			_slots.draw_rect(cell, Color("1c1530", 0.85))
			_slots.draw_rect(cell, Color("ffb347"), false, 3.0)
			if i < _bag.size():
				var centre := cell.get_center()
				if _bag[i] == "key":
					_slots.draw_arc(centre + Vector2(-10, 0), 8, 0, TAU, 20, Color("e8b84a"), 5.0)
					_slots.draw_line(centre + Vector2(-2, 0), centre + Vector2(20, 0), Color("e8b84a"), 5.0)
					_slots.draw_line(centre + Vector2(14, 0), centre + Vector2(14, 9), Color("e8b84a"), 5.0)
				else:
					_slots.draw_circle(centre, 15, Color("ffe9b0")))
	layer.add_child(_slots)


func _build() -> Node3D:
	var zone := Node3D.new()
	# The Keeper, beside a lamp that is already lit.
	var keeper := Node3D.new()
	keeper.position = KEEPER_AT
	var robe := CylinderMesh.new()
	robe.top_radius = 0.3
	robe.bottom_radius = 0.7
	robe.height = 1.9
	keeper.add_child(Kit.mesh(robe, Color("7a3e8a"), Vector3(0, 0.95, 0)))
	var head := SphereMesh.new()
	head.radius = 0.36
	head.height = 0.72
	keeper.add_child(Kit.mesh(head, Color("f0d2b0"), Vector3(0, 2.15, 0)))
	var hat := CylinderMesh.new()
	hat.top_radius = 0.0
	hat.bottom_radius = 0.6
	hat.height = 1.0
	keeper.add_child(Kit.mesh(hat, Color("4f2a5e"), Vector3(0, 2.85, 0)))
	var lamp := OmniLight3D.new()
	lamp.position = Vector3(1.2, 2.4, 0)
	lamp.light_color = Color("ffb347")
	lamp.omni_range = 10.0
	lamp.light_energy = 2.0
	keeper.add_child(lamp)
	var bulb := SphereMesh.new()
	bulb.radius = 0.2
	bulb.height = 0.4
	keeper.add_child(Kit.mesh(bulb, Color("ffb347"), Vector3(1.2, 2.4, 0), 3.0))
	var staff := CylinderMesh.new()
	staff.top_radius = 0.05
	staff.bottom_radius = 0.05
	staff.height = 2.4
	keeper.add_child(Kit.mesh(staff, Color("5e4a3a"), Vector3(1.2, 1.2, 0)))
	keeper.add_child(_zone_trigger(2.6, _talk))
	zone.add_child(keeper)

	var key := Variations.make_item("key")
	key.position = Variations.rule("vault.key_at")
	zone.add_child(key)

	# The vault: three walls, a roof, and a door that only the key lifts.
	var vault := Node3D.new()
	vault.position = VAULT_AT
	var stone := Color("7d7689")
	vault.add_child(Kit.box(Vector3(7, 4, 0.6), stone, Vector3(0, 4, -3.2)))
	vault.add_child(Kit.box(Vector3(0.6, 4, 7), stone, Vector3(-3.2, 4, 0)))
	vault.add_child(Kit.box(Vector3(0.6, 4, 7), stone, Vector3(3.2, 4, 0)))
	vault.add_child(Kit.box(Vector3(2.2, 4, 0.6), stone, Vector3(-2.4, 4, 3.2)))
	vault.add_child(Kit.box(Vector3(2.2, 4, 0.6), stone, Vector3(2.4, 4, 3.2)))
	vault.add_child(Kit.box(Vector3(8, 0.6, 8), stone.darkened(0.2), Vector3(0, 4.6, 0)))
	_door = Kit.box(Vector3(2.6, 4, 0.4), Color("9a6b3a"), Vector3(0, 4, 3.2))
	vault.add_child(_door)
	var lock := _zone_trigger(2.2, _at_door)
	lock.position = Vector3(0, 1, 4.6)
	vault.add_child(lock)
	var relic := Variations.make_item("relic")
	relic.position = Vector3(0, 1.4, -0.5)
	vault.add_child(relic)
	zone.add_child(vault)
	return zone


## Like the parent kit's trigger, but it fires every time the player walks in.
func _zone_trigger(radius: float, on_enter: Callable) -> Area3D:
	return Kit.trigger(radius, on_enter)


func _key() -> Node3D:
	var key := Node3D.new()
	var ring := TorusMesh.new()
	ring.inner_radius = 0.16
	ring.outer_radius = 0.3
	var bow := Kit.mesh(ring, Color("e8b84a"), Vector3(0, 0.5, 0), 1.2)
	bow.rotation.x = PI / 2.0
	key.add_child(bow)
	var shaft := BoxMesh.new()
	shaft.size = Vector3(0.1, 0.7, 0.1)
	key.add_child(Kit.mesh(shaft, Color("e8b84a"), Vector3(0, -0.1, 0), 1.2))
	var tooth := BoxMesh.new()
	tooth.size = Vector3(0.3, 0.12, 0.1)
	key.add_child(Kit.mesh(tooth, Color("e8b84a"), Vector3(0.15, -0.35, 0), 1.2))
	_pickup(key, "key")
	return key


func _relic() -> Node3D:
	var relic := Node3D.new()
	var orb := SphereMesh.new()
	orb.radius = 0.5
	orb.height = 1.0
	relic.add_child(Kit.mesh(orb, Color("ffe9b0"), Vector3.ZERO, 4.0))
	var glow := OmniLight3D.new()
	glow.light_color = Color("ffe9b0")
	glow.omni_range = 9.0
	glow.light_energy = 2.0
	relic.add_child(glow)
	_pickup(relic, "relic")
	return relic


func _pickup(item: Node3D, item_name: String) -> void:
	item.add_child(Kit.trigger(1.1, func() -> void:
		if item.is_queued_for_deletion():
			return
		Variations.emit_event("picked_up", {"item": item_name})
		item.queue_free()))
	item.tree_entered.connect(func() -> void:
		item.create_tween().set_loops().tween_property(item, "rotation:y", TAU, 2.5).from(0.0))


## The reward for the grandparent's quest: steps of light up to the vault.
func _stair() -> void:
	var from := Vector3(-22, 0.6, -6)
	var to := VAULT_AT + Vector3(7, 0, 9)
	var steps := 22
	for i in steps:
		var at := from.lerp(to, float(i + 1) / steps)
		var step := Kit.box(Vector3(3.2, 0.3, 3.2), Color("ffe9b0"), at)
		(step.get_child(0) as MeshInstance3D).material_override = Kit.material(Color("ffe9b0"), 0.4, 1.5)
		step.scale = Vector3.ONE * 0.01
		_world.add_child(step)
		step.create_tween().tween_property(step, "scale", Vector3.ONE, 0.3).set_delay(i * 0.08)
