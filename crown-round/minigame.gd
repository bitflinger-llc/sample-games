extends Control
## The base every minigame extends. The board shows `title` and `how`, adds the
## minigame full screen for one player at a time, and waits for `finished`.
## The player with the highest score wins the stars, and players who tie share
## them. `party_game.gd` builds on this one with fair difficulty and drawing
## that suits any screen: start there for a new minigame.
##
## The board only passes on the input of the player whose go it is: the first
## finger or key down, until it comes up. So `released` is always their own.

signal finished(score: float)

var title := "Minigame"
var how := "Tap"
## The colour of the player whose go it is, set by the board.
var tint := Color.WHITE
var _ended := false


func _ready() -> void:
	# Taps are read as plain input, so the control itself must not swallow them.
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func finish(score: float) -> void:
	if not _ended:
		_ended = true
		finished.emit(score)


## True for a tap or a key going down. Minigames are played with one finger.
func tapped(event: InputEvent) -> bool:
	return (event is InputEventScreenTouch and event.pressed) or (event is InputEventKey and event.pressed and not event.echo)


func released(event: InputEvent) -> bool:
	return (event is InputEventScreenTouch and not event.pressed) or (event is InputEventKey and not event.pressed)


func write(text: String, y: float, points: int, colour: Color = Color.WHITE) -> void:
	draw_string(ThemeDB.fallback_font, Vector2(0, y), text, HORIZONTAL_ALIGNMENT_CENTER, size.x, points, colour)
