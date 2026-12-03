extends Node
## Tramline Nightfall: the run starts at sunset and night falls as you go.
## Every game shares one jewel sky, and the Jewel helpers move it to any hour
## and give the light to match, so the child never picks a colour itself.

var _sky: ShaderMaterial
var _sun: DirectionalLight3D
var _fill: DirectionalLight3D
var _environment: Environment
var _hour := 17.0


func _ready() -> void:
	# The hour the run starts, the hour it stops getting darker, and how long
	# that takes in minutes.
	Variations.set_rule("nightfall.from", 17.0)
	Variations.set_rule("nightfall.to", 23.0)
	Variations.set_rule("nightfall.minutes", 1.5)
	Variations.set_rule("sky.hour", 17.0)
	Variations.event.connect(_on_event)


func _on_event(event_name: String, payload: Dictionary) -> void:
	if event_name == "world.ready":
		_sky = payload.sky
		_sun = payload.sun
		_fill = payload.fill
		_environment = payload.environment
		_hour = float(Variations.rule("nightfall.from"))


func _process(delta: float) -> void:
	if _sky == null:
		return
	var from := float(Variations.rule("nightfall.from"))
	var to := float(Variations.rule("nightfall.to"))
	var seconds := maxf(1.0, float(Variations.rule("nightfall.minutes")) * 60.0)
	# Move the hour towards `to` at a pace that gets there in time. With `to`
	# before `from`, the sky gets lighter instead: a sunrise.
	_hour = move_toward(_hour, to, delta * absf(to - from) / seconds)
	Jewel.set_sky_hour(_sky, _hour)
	var light: Dictionary = Jewel.light(_hour)
	_sun.light_color = light.sun
	_sun.light_energy = light.sun_energy * 2.0
	_fill.light_color = light.fill
	_environment.ambient_light_color = light.ambient
	# The haze on the horizon takes the colour of the sky too.
	_environment.fog_light_color = light.ambient.darkened(0.3)
