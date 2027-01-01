extends Node
## Tidepool Pearls: a sixth shell, the pearl, and every pearl in a match
## doubles what that match is worth. Tidepool Trio sends `match.found` before
## it adds the points, so the child can change them. The child brings its
## own pools too: the pearl beds, where pearls sink to be gathered.

const PEARL := "f0ecfa"
const Beds := preload("res://layers/tidepool-pearls/beds.gd")


func _ready() -> void:
	var shells: Array = Variations.rule("shells").duplicate()
	shells.append(PEARL)
	Variations.set_rule("shells", shells)
	# What each pearl in a match multiplies its points by.
	Variations.set_rule("pearl.times", 2)
	Variations.set_rule("title", "Tidepool Pearls")
	Variations.set_rule("about", Beds.ABOUT)
	Variations.set_rule("finale", Beds.FINALE)
	Variations.set_rule("campaign", Beds.BEDS)
	Variations.event.connect(_on_event)


func _on_event(event_name: String, payload: Dictionary) -> void:
	if event_name != "match.found":
		return
	var pearls: int = payload.kinds.get(PEARL, 0)
	if pearls > 0:
		# Two pearls double it twice: four times the points.
		payload.points *= int(pow(int(Variations.rule("pearl.times")), pearls))
		payload.note = "Pearls! %d points" % payload.points
