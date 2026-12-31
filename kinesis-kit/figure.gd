extends Node3D
## A person: one mesh of flat planes that bends on a skeleton, built in
## code, so none of it adds to the size of the layer.
##
## Who someone is shows three ways. Their `build` is their body: leg
## length, shoulders, hips, waist, how heavy the limbs are. Their `manner`
## is how they move: the length and bounce of a stride, how they hold
## their arms and head when still, the small thing they do when nobody is
## talking to them. And their eyes: lids, brows and pupils all move.
##
## Walking follows the joint angles measured in gait studies (hip, knee
## and ankle through one stride), scaled by the manner. On top of that the
## body reacts to how it is being moved: it leans into a start and a turn,
## sinks on landing, and hair and bags swing behind.

const Look := preload("res://layers/kinesis-kit/look.gd")
const Body := preload("res://layers/kinesis-kit/body.gd")
const Sculpted := preload("res://layers/kinesis-kit/sculpted.gd")

enum B {HIPS, SPINE, CHEST, NECK, HEAD, ARM_A, FORE_A, HAND_A, ARM_B, FORE_B, HAND_B, THIGH_A, SHIN_A, FOOT_A, THIGH_B, SHIN_B, FOOT_B, LID_A, LID_B, BROW_A, BROW_B, EYE_A, EYE_B, TAIL, PACK}

## Degrees through one stride, heel strike to heel strike, in tenths.
const HIP := [30.0, 25.0, 15.0, 5.0, -5.0, -10.0, -5.0, 12.0, 27.0, 32.0, 30.0]
const KNEE := [5.0, 18.0, 15.0, 8.0, 6.0, 12.0, 38.0, 62.0, 55.0, 25.0, 5.0]
const KNEE_RUN := [20.0, 38.0, 40.0, 30.0, 22.0, 35.0, 75.0, 105.0, 95.0, 55.0, 20.0]
const ANKLE := [0.0, -6.0, 2.0, 6.0, 9.0, 10.0, -15.0, -18.0, -5.0, 2.0, 0.0]

const CUTS := ["fringe", "crop", "puffs", "braid", "flop", "bun", "part", "tall", "long", "bob", "tail", "curls"]
const EXTRAS := ["", "headphones", "glasses", "satchel", "pack", "scarf", "wraps", "bangles"]
## What is worn on top. `hem` is where it ends: "crop" above the belt,
## "hip", or "long" to the thigh. `front` runs down the chest, `neck` sits
## at the collar, `sleeve` is which colour the arms are, `yoke` puts a
## second tone across the shoulders, `loose` is how roomy it is, `cuff`
## lets the sleeves reach over the hands and `roll` pushes them up: "a",
## "b" or "both".
const WEAR := {
	"jacket": {"hem": "hip", "front": "zip", "neck": "up", "sleeve": "coat", "loose": 1.06, "yoke": true, "roll": "a"},
	"cardigan": {"hem": "hip", "front": "buttons", "neck": "shirt", "sleeve": "coat", "loose": 1.02},
	"vest": {"hem": "hip", "front": "zip", "neck": "up", "sleeve": "trim", "loose": 1.1, "roll": "both"},
	"sweater": {"hem": "long", "front": "", "neck": "round", "sleeve": "coat", "loose": 1.16, "cuff": true},
	"blazer": {"hem": "hip", "front": "lapels", "neck": "shirt", "sleeve": "coat", "loose": 1.04},
	"varsity": {"hem": "hip", "front": "buttons", "neck": "round", "sleeve": "trim", "loose": 1.1, "yoke": true, "roll": "b"},
	"coat": {"hem": "long", "front": "buttons", "neck": "round", "sleeve": "coat", "loose": 1.08},
	"cropped": {"hem": "crop", "front": "zip", "neck": "up", "sleeve": "coat", "loose": 1.04},
	"hoodie": {"hem": "hip", "front": "pouch", "neck": "hood", "sleeve": "coat", "loose": 1.14, "cuff": true},
	"tee": {"hem": "hip", "front": "print", "neck": "round", "sleeve": "coat", "loose": 1.04, "short": true},
	"polo": {"hem": "hip", "front": "placket", "neck": "shirt", "sleeve": "coat", "loose": 1.03, "short": true, "band": true},
	"overalls": {"hem": "crop", "front": "bib", "neck": "round", "sleeve": "trim", "loose": 1.06, "roll": "both"},
	"tunic": {"hem": "long", "front": "buttons", "neck": "shirt", "sleeve": "coat", "loose": 1.06, "belt": true},
}
## How someone moves. Every number is a multiple of the ordinary, or an
## angle in radians. `pose_a` and `pose_b` are how each arm rests (POSES),
## `fidget` is what they do when left alone and `every` how often.
const MANNERS := {
	"": {},
	"guarded": {"stride": 0.9, "bounce": 0.7, "arm": 0.5, "shrug": 0.02, "chin": -0.07, "pose_a": "pocket", "fidget": "scan", "every": 5.0, "lid": 0.22, "brow": -0.3, "stance": 0.05},
	"precise": {"tempo": 1.1, "stride": 0.85, "bounce": 0.5, "sway": 0.4, "twist": 0.5, "arm": 0.45, "slouch": -0.05, "chin": 0.04, "pose_a": "clasp", "pose_b": "clasp", "fidget": "adjust", "every": 8.0, "toe": 0.02, "stance": 0.01},
	"eager": {"tempo": 1.15, "stride": 1.12, "bounce": 1.7, "arm": 1.5, "chin": 0.09, "pose_b": "hip", "fidget": "bounce", "every": 4.0, "brow": 0.45, "lid": -0.1},
	"slouch": {"tempo": 0.85, "stride": 0.8, "bounce": 0.8, "sway": 1.5, "arm": 0.3, "slouch": 0.24, "chin": 0.1, "pose_a": "straps", "pose_b": "straps", "fidget": "tilt", "every": 6.0, "lid": 0.18, "toe": 0.3, "tilt": 0.12},
	"steady": {"tempo": 0.82, "stride": 1.1, "bounce": 0.55, "sway": 1.3, "twist": 0.7, "arm": 0.7, "stance": 0.06, "lid": 0.2, "every": 9.0, "fidget": "tilt"},
	"stiff": {"stride": 0.9, "bounce": 0.6, "sway": 0.3, "twist": 0.3, "arm": 0.2, "slouch": 0.13, "chin": -0.17, "shrug": 0.012, "pose_b": "pocket", "fidget": "glance", "every": 5.0, "lid": 0.1, "brow": 0.2, "worry": 0.5, "toe": -0.05, "look": -0.6},
	"swagger": {"tempo": 0.95, "stride": 1.15, "bounce": 1.2, "sway": 1.8, "twist": 1.7, "arm": 1.3, "chin": 0.1, "stance": 0.09, "toe": 0.25, "pose_a": "hip", "fidget": "roll", "every": 6.0, "tilt": -0.08, "lid": 0.12},
	"light": {"tempo": 1.1, "stride": 0.95, "bounce": 1.1, "sway": 1.5, "twist": 1.2, "arm": 0.9, "chin": 0.1, "stance": 0.0, "toe": 0.05, "pose_b": "hip", "fidget": "flick", "every": 6.0, "brow": 0.3, "tilt": 0.1},
}
const ORDINARY := {"tempo": 1.0, "stride": 1.0, "bounce": 1.0, "sway": 1.0, "twist": 1.0, "arm": 1.0, "slouch": 0.0, "chin": 0.0, "shrug": 0.0, "stance": 0.03, "toe": 0.12, "pose_a": "hang", "pose_b": "hang", "fidget": "", "every": 7.0, "lid": 0.0, "brow": 0.0, "worry": 0.0, "tilt": 0.0, "look": 0.0}
## How an arm rests: [forward, turned in, out from the side, elbow bend].
const BOLD := {"head": 1.28, "hands": 1.3, "feet": 1.2, "limb": 1.18, "legs": 0.95, "eyes": 1.2}
const POSES := {
	"hang": [0.03, 0.0, 0.07, 0.18],
	"pocket": [-0.18, 0.5, 0.14, 0.65],
	"clasp": [0.3, 0.8, -0.08, 0.95],
	"straps": [0.25, 0.3, 0.12, 2.35],
	"hip": [-0.15, 1.3, 0.75, 1.35],
}
## What a face is doing: [lids lowered, brows raised, brows drawn down].
const MOODS := {"": [0.0, 0.0, 0.0], "wary": [0.3, -0.4, 0.5], "glad": [0.08, 0.6, -0.2], "shock": [-0.35, 1.0, 0.0], "focus": [0.3, -0.5, 0.6], "sad": [0.25, 0.3, -0.7]}

## A student: {skin, hair, coat, trim, legs} as hex colours, and optionally
## {scores, tall, cut, wear, extra, eyes, build, manner}.
var colours: Dictionary = {}
## Metres tall. 0 takes the student's own `tall`, or 1.66.
var tall := 0.0
## Kept for the player, which still sets it. Movement is now measured.
var pace := 0.0
var airborne := false
## Where the casting hand points, in world space, or null.
var aim: Variant = null
## 0..1: brightens the hand while a routine is being set and held.
var charge := 0.0
var charge_colour := Color.WHITE
## One of MOODS.
var mood := ""
## 0 standing, 1 down on their heels with a hand to their face: someone
## who has had enough of a fight.
var crouch := 0.0
## Where the eyes look, in world space, or null to let them wander.
var gaze: Variant = null
## How many triangles each feature took, once built.
var planes: Dictionary = {}

var _skeleton: Skeleton3D
var _rest: Array[Vector3] = []
var _at: Array[Vector3] = []
var _hand_glow: MeshInstance3D
var _manner: Dictionary = {}
var _leg := 0.4
var _eye_tall := 0.016
var _head_size := 1.0
var _seed := 0.0

var _clock := 0.0
var _phase := 0.0
var _was := Vector3.ZERO
var _moved := Vector2.ZERO
var _yaw_was := 0.0
var _started := false
var _speed := 0.0
var _push := 0.0
var _turn := 0.0
var _air := 0.0
var _crouch := 0.0
var _drop := Vector2.ZERO
var _tail := Vector2.ZERO
var _tail_side := Vector2.ZERO
var _blink_at := 2.0
var _dart_at := 1.0
var _dart := Vector2.ZERO
var _eyes := Vector2.ZERO


## A score as a lean either way: -1 at 8, 0 near 12, 1 at 15.
func _lean(scores: Dictionary, score: String) -> float:
	return clampf((float(scores.get(score, 11.5)) - 11.5) / 3.5, -1.0, 1.0)


func _bone(bone_name: String, parent: int, at: Vector3) -> void:
	var index := _skeleton.add_bone(bone_name)
	_skeleton.set_bone_parent(index, parent)
	var from := _at[parent] if parent >= 0 else Vector3.ZERO
	_skeleton.set_bone_rest(index, Transform3D(Basis.IDENTITY, at - from))
	# A bone nothing moves must still stand where it rests, not at its parent.
	_skeleton.set_bone_pose_position(index, at - from)
	_rest.append(at - from)
	_at.append(at)


func _ready() -> void:
	add_to_group("figure")
	var scores: Dictionary = colours.get("scores", {})
	var mass := _lean(scores, "mass")
	var made: Dictionary = colours.get("build", {}).duplicate()
	# People are built plain unless asked for "mesh": "full". A plain figure
	# is drawn a little bolder than life: a bigger head, hands and boots,
	# thicker limbs. A build that names its own hand size is left as it is.
	var plain := str(colours.get("mesh", "plain")) == "plain"
	if plain and not made.has("hands"):
		for key in BOLD:
			made[key] = float(made.get(key, 1.0)) * float(BOLD[key])
	var legs := float(made.get("legs", 1.0))
	var shoulders := float(made.get("shoulders", 0.19 + 0.02 * mass + 0.012 * _lean(scores, "stamina")))
	var hips := float(made.get("hips", 0.155 + 0.015 * mass))
	var waist := float(made.get("waist", 0.135 + 0.03 * maxf(mass, 0.0)))
	var belly := float(made.get("belly", 0.0))
	var chest := float(made.get("chest", 0.105 + 0.012 * mass))
	var limb := float(made.get("limb", 1.0 + 0.14 * mass))
	var neck := float(made.get("neck", 1.0))
	var jaw := float(made.get("jaw", 1.0))
	var neck_wide := lerpf(1.0, jaw, 0.6)
	var grip := (1.0 + _lean(scores, "output") * 0.16) * 1.08 * float(made.get("hands", 1.0))
	var feet := float(made.get("feet", 1.0))
	var reach := float(made.get("arms", 1.0))
	var thatch := float(made.get("hair", 1.0))
	var dot := float(made.get("eyes", 1.0))
	var gap := float(made.get("gap", 1.0))
	var head_wide := float(made.get("wide", 1.0))
	var head_long := float(made.get("long", 1.0))
	var wide_eyed := 1.0 + _lean(scores, "read") * 0.2
	var neat := _lean(scores, "focus") > 0.2
	var poise := _lean(scores, "rapport")
	_manner = ORDINARY.duplicate()
	_manner.merge(MANNERS.get(str(colours.get("manner", "")), {}), true)
	_seed = float(hash(str(colours.get("id", colours.get("coat", "")))) % 1000) / 1000.0
	_blink_at = 1.0 + _seed * 3.0
	var wear: Dictionary = WEAR.get(str(colours.get("wear", "jacket")), WEAR["jacket"])
	var cut := str(colours.get("cut", "fringe"))
	var extra := str(colours.get("extra", ""))
	var loose := float(wear.loose)
	var roll := str(wear.get("roll", ""))

	# Where every joint is, standing straight.
	var ankle := 0.075
	_leg = 0.4 * legs
	var hip_y := ankle + 2.0 * _leg
	var trunk := (1.0 + (1.0 - legs) * 0.8) * float(made.get("torso", 1.0))
	var spine_y := hip_y + 0.05 + 0.09 * trunk
	var chest_y := spine_y + 0.14 * trunk
	var shoulder_y := chest_y + 0.2 * trunk
	var neck_y := chest_y + 0.25 * trunk
	var head_y := neck_y + 0.045 * neck
	_head_size = float(made.get("head", 1.0)) * 1.16 * ((1.06 if cut == "tall" else 1.04) if Look.story() else 1.0)
	var top := head_y + 0.24 * _head_size * head_long
	if tall <= 0.0:
		tall = float(colours.get("tall", 1.66))
	scale = Vector3.ONE * (tall / top)
	var head := Transform3D(Basis.from_scale(Vector3(1.1 * head_wide, 0.96 * head_long, 1.04) * _head_size), Vector3(0, head_y, 0))
	_eye_tall = 0.0088 * wide_eyed
	var back := chest * loose * 0.924 + 0.006
	var tail_on := B.CHEST if extra == "scarf" else B.HEAD

	_skeleton = Skeleton3D.new()
	add_child(_skeleton)
	_bone("hips", -1, Vector3(0, hip_y + 0.05, 0))
	_bone("spine", B.HIPS, Vector3(0, spine_y, 0))
	_bone("chest", B.SPINE, Vector3(0, chest_y, 0))
	_bone("neck", B.CHEST, Vector3(0, neck_y, 0))
	_bone("head", B.NECK, Vector3(0, head_y, 0))
	for side in [-1.0, 1.0]:
		var tag := "a" if side < 0.0 else "b"
		var x: float = side * (shoulders + 0.014)
		_bone("arm_" + tag, B.CHEST, Vector3(x, shoulder_y, 0))
		_bone("fore_" + tag, _at.size() - 1, Vector3(x, shoulder_y - 0.26 * reach, 0))
		_bone("hand_" + tag, _at.size() - 1, Vector3(x, shoulder_y - 0.5 * reach, 0))
	for side in [-1.0, 1.0]:
		var tag := "a" if side < 0.0 else "b"
		var x: float = side * hips * 0.55
		_bone("thigh_" + tag, B.HIPS, Vector3(x, hip_y, 0))
		_bone("shin_" + tag, _at.size() - 1, Vector3(x, hip_y - _leg, 0))
		_bone("foot_" + tag, _at.size() - 1, Vector3(x, ankle, 0))
	for part in [["lid", _eye_tall + 0.008, -0.09], ["brow", _eye_tall + 0.015, -0.098], ["eye", 0.0, -0.09]]:
		for side in [-1.0, 1.0]:
			_bone(str(part[0]) + ("_a" if side < 0.0 else "_b"), B.HEAD, head * Vector3(0.036 * side, 0.138 + float(part[1]), float(part[2])))
	_bone("tail", tail_on, Vector3(0.05, neck_y, back) if extra == "scarf" else head * Vector3(0, 0.06, 0.1))
	_bone("pack", B.CHEST, Vector3(0.1 if extra == "satchel" else 0.0, shoulder_y, 0.0 if extra == "satchel" else back))

	# Colours, as the look in use shows them.
	var skin_colour := Color(str(colours.get("skin", "8a5a3c")))
	var coat_colour := Color(str(colours.get("coat", "2f4a52")))
	var trim_colour := Color(str(colours.get("trim", "c9772b")))
	var legs_colour := Color(str(colours.get("legs", "23232b")))
	var c := {
		"skin": skin_colour, "lid": skin_colour.darkened(0.12), "lip": skin_colour.darkened(0.35).lerp(Color("7a2828"), 0.3),
		"hair": Color(str(colours.get("hair", "1d1a1c"))), "coat": coat_colour, "rib": coat_colour.darkened(0.35),
		"trim": trim_colour, "shirt": Color("c9c3d6"), "legs": legs_colour, "cuff": legs_colour.lightened(0.18),
		"shoe": Color("2c2430"), "sole": Color("8f8798"), "belt": Color("2a211c"), "brass": Look.BRASS,
		"ink": Look.INK, "white": Color("ece8e0"), "eye": Color(str(colours.get("eyes", "3a2616"))), "hide": Look.WOOD,
	}
	for key in c:
		c[key] = Look.tone(coat_colour if Look.look() == "stark" else c[key], true)
	var sleeve: Color = c.trim if wear.sleeve == "trim" else c.coat

	var body := Body.new()
	var limb_shape := Body.ring(6, PI / 6.0)
	var trunk_shape := Body.ring(8)

	if plain:
		_plain(body, {"c": c, "wear": wear, "cut": cut, "extra": extra, "made": made, "ankle": ankle, "legs": legs, "hip_y": hip_y, "spine_y": spine_y, "chest_y": chest_y, "shoulder_y": shoulder_y, "neck_y": neck_y, "head_y": head_y, "head": head, "shoulders": shoulders, "hips": hips, "waist": waist, "belly": belly, "chest": chest, "limb": limb, "neck_wide": neck_wide, "grip": grip, "feet": feet, "reach": reach, "thatch": thatch, "dot": dot, "gap": gap, "loose": loose, "roll": roll, "sleeve": sleeve, "neat": neat, "back": back, "jaw": jaw})
	else:
		# Legs: one mesh from ankle to hip, so the knee folds.
		for side in [-1.0, 1.0]:
			var thigh: int = B.THIGH_A if side < 0.0 else B.THIGH_B
			var shin := thigh + 1
			var foot := thigh + 2
			var x: float = side * hips * 0.55
			var knee := ankle + _leg
			# One trouser leg is turned up higher than the other.
			var turn_up := 0.17 if side < 0.0 else 0.13
			# Trousers bunch at the ankle, crease behind the knee and pull
			# across the thigh, a little differently on each leg.
			var crease: float = 0.004 * side
			body.loft([
				[0.085, 0.05 * limb, 0.056 * limb, c.cuff, {shin: 1.0}, 0.004, x],
				[turn_up, 0.058 * limb, 0.062 * limb, c.legs, {shin: 1.0}, 0.0, x],
				[turn_up + 0.035, 0.05 * limb, 0.055 * limb, c.legs, {shin: 1.0}, 0.006, x + crease],
				[turn_up + 0.075, 0.056 * limb, 0.06 * limb, c.legs, {shin: 1.0}, -0.002, x - crease],
				[knee - 0.23 * legs, 0.058 * limb, 0.068 * limb, c.legs, {shin: 1.0}, 0.016, x],
				[knee - 0.1, 0.05 * limb, 0.055 * limb, c.legs, {shin: 1.0}, 0.006, x + crease],
				[knee - 0.04, 0.058 * limb, 0.06 * limb, c.legs, {shin: 1.0}, -0.008, x],
				[knee, 0.06 * limb, 0.066 * limb, c.legs, {shin: 0.5, thigh: 0.5}, -0.016, x],
				[knee + 0.04, 0.056 * limb, 0.058 * limb, c.legs, {thigh: 1.0}, -0.004, x - crease],
				[knee + 0.085, 0.064 * limb, 0.068 * limb, c.legs, {thigh: 1.0}, -0.008, x],
				[hip_y - 0.2, 0.072 * limb, 0.08 * limb, c.legs, {thigh: 1.0}, -0.01, x + crease],
				[hip_y - 0.09, 0.082 * limb, 0.088 * limb, c.legs, {thigh: 1.0}, 0.0, x],
				[hip_y - 0.02, 0.084 * limb, 0.088 * limb, c.legs, {thigh: 1.0}, 0.006, x],
				[hip_y + 0.05, 0.055 * limb, 0.055 * limb, c.legs, {thigh: 0.5, B.HIPS: 0.5}, 0.0, x],
			], limb_shape)
			# A cargo pocket on the thigh of one leg only.
			if side < 0.0:
				body.box(Vector3(0.014, 0.12, 0.105), Vector3(x - 0.08 * limb, hip_y - 0.2, 0.004), (c.legs as Color).lightened(0.07), {thigh: 1.0}, Vector3(0, 0, -3))
				body.box(Vector3(0.018, 0.035, 0.11), Vector3(x - 0.082 * limb, hip_y - 0.15, 0.004), (c.legs as Color).lightened(0.12), {thigh: 1.0}, Vector3(4, 0, -3))
			# Boots: a heel, a laced upper that leans, a toe cap.
			body.space = Transform3D(Basis.from_scale(Vector3(feet, 1.0, feet)), Vector3(x - x * feet, 0, 0))
			body.loft([[0.02, 0.058, 0.068, c.shoe, {foot: 1.0}, 0.016, x], [0.09, 0.058, 0.064, c.shoe, {foot: 1.0}, 0.006, x], [0.15, 0.062, 0.066, c.sole, {foot: 0.6, shin: 0.4}, 0.0, x + 0.004 * side], [0.165, 0.058, 0.062, c.shoe, {foot: 0.6, shin: 0.4}, 0.0, x]], limb_shape)
			body.loft([[0.02, 0.078, 0.104, c.shoe, {foot: 1.0}, -0.085, x], [0.062, 0.068, 0.09, c.shoe, {foot: 1.0}, -0.082, x], [0.085, 0.05, 0.05, c.shoe, {foot: 1.0}, -0.06, x], [0.1, 0.03, 0.022, c.shoe, {foot: 1.0}, -0.04, x]], Body.ring(4))
			body.box(Vector3(0.09, 0.03, 0.07), Vector3(x, 0.05, -0.15), (c.shoe as Color).lightened(0.12), {foot: 1.0}, Vector3(-8, 0, 0))
			body.box(Vector3(0.118, 0.024, 0.285), Vector3(x, 0.012, -0.05), c.sole, {foot: 1.0})
			body.space = Transform3D.IDENTITY

		# The trunk, from hips to neck, in whatever is worn on top.
		var hem := str(wear.hem)
		var top_colour: Color = c.coat
		var low_colour: Color = c.legs if hem != "long" else c.coat
		var mid_colour: Color = c.shirt if hem == "crop" else c.coat
		var yoke: Color = c.rib if wear.get("yoke", false) else c.coat
		var room := loose if hem != "crop" else 1.0
		var fill := chest * loose
		body.loft([
			[hip_y - 0.07, hips * 0.8 * room, 0.085 * room, low_colour, {B.HIPS: 1.0}],
			[hip_y + 0.02, hips * 1.04 * room, 0.104 * room, c.belt if hem == "crop" else low_colour, {B.HIPS: 1.0}],
			[hip_y + 0.022, hips * (1.16 if hem == "hip" else 1.05) * room, (0.118 if hem == "hip" else 0.106) * room, c.rib if hem == "hip" else mid_colour, {B.HIPS: 1.0}, -0.004],
			[hip_y + 0.07, hips * 1.1 * room, 0.112 * room, mid_colour, {B.HIPS: 1.0}, 0.0, 0.004],
			[spine_y - 0.02, waist * 1.14 * loose, (0.1 + belly) * loose, top_colour, {B.HIPS: 0.6, B.SPINE: 0.4}, -belly * 0.5, -0.004],
			[spine_y + 0.02, waist * 1.06 * loose, (0.09 + belly) * loose, top_colour, {B.HIPS: 0.4, B.SPINE: 0.6}, -belly * 0.6, 0.004],
			[(spine_y + chest_y) / 2.0, lerpf(waist, shoulders, 0.3) * 1.06 * loose, (fill * 0.94 + belly * 0.5), top_colour, {B.SPINE: 1.0}, -0.004 - belly * 0.3],
			[chest_y, lerpf(waist, shoulders, 0.62) * 1.05 * loose, fill, top_colour, {B.SPINE: 0.5, B.CHEST: 0.5}, -0.014],
			[shoulder_y - 0.1, shoulders * 0.93, fill * 1.02, yoke, {B.CHEST: 1.0}, -0.012],
			[shoulder_y - 0.025, shoulders * 0.9, fill * 0.9, yoke, {B.CHEST: 1.0}, 0.0],
			[shoulder_y + 0.035, shoulders * 0.82, fill * 0.7, yoke, {B.CHEST: 1.0}, 0.012],
			[neck_y - 0.01, 0.078, 0.062, yoke, {B.CHEST: 1.0}, 0.01],
			[neck_y + 0.012, 0.05, 0.05, yoke, {B.CHEST: 1.0}, 0.004],
		], trunk_shape)
		if hem == "long":
			body.loft([[hip_y - 0.36, hips * 1.34, 0.165, c.rib, {B.HIPS: 1.0}], [hip_y - 0.32, hips * 1.34, 0.165, c.coat, {B.HIPS: 1.0}], [hip_y - 0.0, hips * 1.0 * room, 0.118 * room, c.coat, {B.HIPS: 1.0}]], trunk_shape)
		var front := -fill * 0.924 - 0.012
		var mid_y := (chest_y + shoulder_y) / 2.0
		match str(wear.front):
			"zip":
				body.box(Vector3(0.02, shoulder_y - spine_y, 0.012), Vector3(0, mid_y - 0.03, front), c.trim if neat else c.rib, {B.CHEST: 1.0})
			"buttons":
				for i in 3:
					body.box(Vector3(0.026, 0.026, 0.012), Vector3(0, chest_y - 0.03 + i * 0.085, front), c.trim, {B.CHEST: 1.0}, Vector3(0, 0, 45))
			"lapels":
				body.box(Vector3(0.08, 0.2, 0.008), Vector3(0, mid_y + 0.03, front + 0.004), c.shirt, {B.CHEST: 1.0})
				body.box(Vector3(0.03, 0.19, 0.01), Vector3(0, mid_y + 0.025, front - 0.002), c.trim, {B.CHEST: 1.0}, Vector3(0, 0, 0.0 if neat else 9.0))
				for side in [-1.0, 1.0]:
					body.box(Vector3(0.058, 0.26, 0.014), Vector3(0.055 * side, mid_y + 0.01, front), c.rib, {B.CHEST: 1.0}, Vector3(0, 0, -15.0 * side))
		if str(wear.front) != "":
			# A pocket on one side only, and a mark on one shoulder blade.
			body.box(Vector3(0.07, 0.06, 0.012), Vector3(-shoulders * 0.48, mid_y + 0.02, front + 0.004), c.rib, {B.CHEST: 1.0}, Vector3(0, -8, 0))
		if wear.get("yoke", false):
			body.box(Vector3(0.085, 0.085, 0.012), Vector3(shoulders * 0.4, mid_y, back), c.trim, {B.CHEST: 1.0}, Vector3(0, 0, 45))
		# What gives a top its shape: seams over the shoulders, a seam down
		# the back, flapped pockets at the hip that do not match, and a fold
		# where the cloth pulls under one arm.
		var seam: Color = (c.coat as Color).darkened(0.16)
		var cloth := {B.CHEST: 1.0}
		var low := {B.HIPS: 0.5, B.SPINE: 0.5}
		body.line = 0.3
		for side in [-1.0, 1.0]:
			body.box(Vector3(shoulders * 0.62, 0.016, fill * 1.5), Vector3(shoulders * 0.56 * side, shoulder_y + 0.012, 0.004), seam, cloth, Vector3(0, 6.0 * side, -17.0 * side))
			if hem != "crop":
				body.box(Vector3(0.085 - 0.01 * side, 0.034, 0.016), Vector3(hips * 0.6 * room * side, hip_y + 0.11 + 0.012 * side, -0.095 * room - 0.006), seam, low, Vector3(0, -24.0 * side, 5.0 + 4.0 * side))
		body.box(Vector3(0.012, shoulder_y - spine_y - 0.02, 0.012), Vector3(0.006, mid_y - 0.04, back + 0.004), seam, cloth, Vector3(0, 0, 1.5))
		body.box(Vector3(0.016, 0.12, fill * 1.3), Vector3(-shoulders * 0.86, chest_y + 0.02, 0.0), seam, {B.SPINE: 0.5, B.CHEST: 0.5}, Vector3(0, 0, 12))
		if str(wear.front) in ["zip", "buttons"]:
			# Worn open at the throat: a wedge of shirt shows, off centre.
			body.loft([[shoulder_y - 0.1, 0.004, 0.006, c.shirt, cloth, front + 0.006, 0.006], [shoulder_y + 0.0, 0.03, 0.008, c.shirt, cloth, front + 0.03, 0.01], [neck_y - 0.01, 0.045, 0.01, c.shirt, cloth, front + 0.058, 0.008]], Body.ring(4, PI / 4.0))
		body.line = 1.0
		if hem == "crop":
			body.box(Vector3(0.05, 0.04, 0.012), Vector3(0.01, hip_y + 0.05, -0.105 * 0.924 - 0.006), c.brass, {B.HIPS: 1.0})
		match str(wear.neck):
			"up":
				# Someone neat stands their collar straight.
				body.loft([[-0.03, 0.078, 0.07, c.rib, {B.CHEST: 1.0}], [0.06, 0.098, 0.086, c.rib, {B.CHEST: 1.0}]], trunk_shape, Transform3D(Basis(Vector3.BACK, 0.0 if neat else 0.14), Vector3(0, neck_y, 0)))
			"shirt":
				for side in [-1.0, 1.0]:
					body.box(Vector3(0.062, 0.018, 0.048), Vector3(0.038 * side, neck_y + 0.012, -0.046), c.shirt, {B.CHEST: 1.0}, Vector3(14, 0, -24.0 * side))
			"round":
				body.loft([[neck_y - 0.014, 0.078, 0.068, c.rib, {B.CHEST: 1.0}], [neck_y + 0.02, 0.064, 0.06, c.rib, {B.CHEST: 1.0}]], trunk_shape)

		# Arms: one mesh from wrist to shoulder, so the elbow folds.
		for side in [-1.0, 1.0]:
			var arm: int = B.ARM_A if side < 0.0 else B.ARM_B
			var fore := arm + 1
			var hand := arm + 2
			var x: float = side * (shoulders + 0.014)
			var elbow := shoulder_y - 0.26 * reach
			var wrist := shoulder_y - 0.5 * reach
			var fat := limb * loose
			var rolled := roll == "both" or roll == ("a" if side < 0.0 else "b")
			var lower: Array = [[wrist - (0.05 if wear.get("cuff", false) else 0.0), 0.040 * fat, 0.040 * fat, c.rib, {fore: 1.0}, 0.0, x], [wrist + 0.045, 0.041 * fat, 0.041 * fat, sleeve, {fore: 1.0}, 0.0, x]]
			if rolled:
				lower = [[wrist, 0.033 * limb, 0.028 * limb, c.skin, {fore: 1.0}, 0.0, x], [elbow - 0.15, 0.042 * limb, 0.04 * limb, c.skin, {fore: 1.0}, 0.0, x], [elbow - 0.085, 0.044 * limb, 0.044 * limb, c.skin, {fore: 1.0}, 0.0, x], [elbow - 0.085, 0.049 * fat, 0.049 * fat, c.rib, {fore: 1.0}, 0.0, x]]
			if not rolled:
				lower.append([elbow - 0.11, 0.047 * fat, 0.047 * fat, sleeve, {fore: 1.0}, -0.006, x])
			body.loft(lower + [
				[elbow - 0.07, 0.04 * fat, 0.041 * fat, sleeve, {fore: 1.0}, 0.002, x + 0.004 * side],
				[elbow - 0.035, 0.048 * fat, 0.048 * fat, sleeve, {fore: 1.0}, 0.0, x],
				[elbow, 0.04 * fat, 0.044 * fat, sleeve, {fore: 0.5, arm: 0.5}, 0.014, x],
				[elbow + 0.035, 0.049 * fat, 0.05 * fat, sleeve, {arm: 1.0}, 0.0, x - 0.004 * side],
				[elbow + 0.075, 0.042 * fat, 0.044 * fat, sleeve, {arm: 1.0}, 0.004, x],
				[shoulder_y - 0.15 * reach, 0.047 * fat, 0.050 * fat, sleeve, {arm: 1.0}, -0.004, x],
				[shoulder_y - 0.06, 0.050 * fat, 0.054 * fat, sleeve, {arm: 1.0}, 0.0, x + 0.004 * side],
				[shoulder_y + 0.005, 0.045 * fat, 0.050 * fat, sleeve, {arm: 1.0}, 0.0, x - 0.008 * side],
				[shoulder_y + 0.032, 0.027 * fat, 0.034 * fat, sleeve, {arm: 0.6, B.CHEST: 0.4}, 0.0, x - 0.03 * side],
			], limb_shape)
			# A hand: a palm, the fingers as one block, and a thumb.
			# A hand: one tapering shape from wrist to fingertips, thin through
			# the palm, the fingers curled a little, and a thumb.
			var turned := Transform3D(Basis(Vector3.UP, 0.45 * side), Vector3(x, 0, 0))
			body.loft([
				[wrist - 0.17 * grip, 0.012 * grip, 0.022 * grip, c.skin, {hand: 1.0}, -0.02 * grip],
				[wrist - 0.125 * grip, 0.019 * grip, 0.036 * grip, c.skin, {hand: 1.0}, -0.008 * grip],
				[wrist - 0.08 * grip, 0.024 * grip, 0.042 * grip, c.skin, {hand: 1.0}],
				[wrist - 0.03 * grip, 0.024 * grip, 0.037 * grip, c.skin, {hand: 1.0}],
				[wrist + 0.01, 0.026 * grip, 0.03 * grip, c.skin, {hand: 1.0}],
			], limb_shape, turned)
			body.lump(Vector3(0.012, 0.03, 0.014) * grip, turned * Vector3(0, wrist - 0.065 * grip, -0.036 * grip), c.skin, {hand: 1.0}, 4, Vector3(-10, 0, 0))
			if extra == "wraps" and side > 0.0:
				body.loft([[wrist - 0.05 * grip, 0.05 * grip, 0.034 * grip, c.shirt, {hand: 1.0}, 0.0, x], [wrist + 0.07, 0.05 * limb, 0.05 * limb, c.shirt, {fore: 1.0}, 0.0, x]], limb_shape)
			if extra == "bangles" and side < 0.0:
				for i in 2:
					body.loft([[wrist + 0.05 + i * 0.026, 0.066, 0.066, c.brass, {fore: 1.0}, 0.0, x], [wrist + 0.064 + i * 0.026, 0.066, 0.066, c.brass, {fore: 1.0}, 0.0, x]], limb_shape)
			if extra == "glasses" and side < 0.0:
				# A watch, worn by the one who is never late.
				body.box(Vector3(0.05, 0.03, 0.05) * limb, Vector3(x - 0.035 * limb, wrist + 0.03, 0), c.ink, {fore: 1.0})

		body.loft([[neck_y - 0.04, 0.046 * sqrt(limb) * neck_wide, 0.05 * sqrt(limb), c.skin, {B.CHEST: 1.0}], [(neck_y + head_y) / 2.0, 0.043 * sqrt(limb) * neck_wide, 0.047, c.skin, {B.NECK: 1.0}, -0.004], [head_y + 0.06, 0.044 * neck_wide, 0.05, c.skin, {B.NECK: 0.5, B.HEAD: 0.5}, 0.012]], trunk_shape)

		# The head. Everything from here to the hair is measured in the
		# head's own space, with the top of the neck at zero.
		body.space = head
		var skull := {B.HEAD: 1.0}
		var nose := float(made.get("nose", 1.0))
		var chin := float(made.get("chin", 1.0))
		var cheek := float(made.get("cheek", 1.0))
		var ridge := float(made.get("brow", 1.0))
		# `taper` widens the top of the head and narrows the jaw, or the other
		# way about; `jut` pushes the lower face forward; `ears` is their size.
		var taper := float(made.get("taper", 0.0))
		var jut := float(made.get("jut", 0.0))
		var ears := float(made.get("ears", 1.0))
		# One sculpted shape from chin to crown. Each row is [height, half
		# width, then how far forward the middle, the sides of the nose and the
		# cheeks come, then the back]. The nose is a ridge between two planes
		# and the mouth is only where the planes of the face change angle:
		# neither is drawn.
		var rows := []
		for r in [
			[0.0, 0.02 * jaw * chin, -0.066 - 0.008 * chin, -0.065 - 0.007 * chin, -0.06, -0.034],
			[0.014, 0.036 * jaw, -0.082 - 0.008 * chin, -0.08 - 0.007 * chin, -0.07, 0.0],
			[0.034, 0.053 * jaw, -0.09 - 0.004 * chin, -0.088 - 0.003 * chin, -0.077, 0.04],
			[0.05, 0.061 * lerpf(1.0, jaw, 0.6), -0.097, -0.094, -0.081, 0.064],
			[0.062, 0.066 * lerpf(1.0, jaw, 0.4), -0.094, -0.092, -0.083, 0.074],
			[0.076, 0.07 * lerpf(1.0, jaw, 0.2), -0.101, -0.096, -0.085, 0.082],
			[0.09, 0.074 * cheek, -0.103 - 0.012 * nose, -0.098, -0.087, 0.089],
			[0.118, 0.078 * cheek, -0.1 - 0.008 * nose, -0.094, -0.084, 0.096],
			[0.138, 0.077, -0.098, -0.091, -0.081, 0.099],
			[0.155, 0.076, -0.096 - 0.004 * ridge, -0.095 - 0.004 * ridge, -0.089 - 0.004 * ridge, 0.1],
			[0.186, 0.072, -0.092, -0.091, -0.085, 0.098],
			[0.212, 0.061, -0.074, -0.073, -0.066, 0.088],
			[0.232, 0.04, -0.045, -0.044, -0.038, 0.058],
			[0.24, 0.016, -0.016, -0.016, -0.014, 0.024],
		]:
			var w: float = r[1] * lerpf(1.0 - taper, 1.0 + taper, float(r[0]) / 0.24)
			var out: float = jut * 0.02 * maxf(0.0, 1.0 - float(r[0]) / 0.085)
			var f: float = r[4] - out
			var b: float = r[5]
			var bridge := minf(0.017, w * 0.34)
			rows.append([r[0], [
				Vector2(w, lerpf(f, b, 0.5)), Vector2(w * 0.8, lerpf(f, b, 0.82)), Vector2(w * 0.42, lerpf(f, b, 0.97)), Vector2(0, b + 0.003),
				Vector2(-w * 0.42, lerpf(f, b, 0.97)), Vector2(-w * 0.8, lerpf(f, b, 0.82)), Vector2(-w, lerpf(f, b, 0.5)), Vector2(-w * 0.84, lerpf(f, b, 0.2)),
				Vector2(-w * 0.46, f), Vector2(-bridge, r[3] - out), Vector2(0, r[2] - out), Vector2(bridge, r[3] - out), Vector2(w * 0.46, f), Vector2(w * 0.84, lerpf(f, b, 0.2)),
			], c.skin, skull])
		body.sculpt(rows)
		body.line = 0.4
		for side in [-1.0, 1.0]:
			body.box(Vector3(0.012, 0.042, 0.024) * ears, Vector3((0.073 * (1.0 + taper * 0.03) + 0.006 * ears) * side, 0.124, 0.014), c.skin, skull, Vector3(0, 16.0 * side, -6.0 * side))
		# A face is planes and two dots. Who someone is shows in the body, the
		# clothes and the hair, where the shapes are spent.
		body.line = 0.0
		for side in [-1.0, 1.0]:
			var lid: int = B.LID_A if side < 0.0 else B.LID_B
			# Eyes set wide sit where the face has begun to turn away.
			var face_wide: float = 0.077 * lerpf(1.0 - taper, 1.0 + taper, 0.57)
			var set_back: float = maxf(0.0, 0.034 * gap - 0.46 * face_wide) / (0.38 * face_wide) * 0.036
			body.plate(Vector2(0.0085, 0.0085 * wide_eyed) * dot, Vector3(0.034 * gap * side, 0.137, -0.0865 + set_back), c.ink, {lid + 4: 1.0}, 6, 0.0, 0.006, -18.0 * side)
		body.line = 1.0
		# Hair was cut for a rounder head, so it is fitted to this one.
		body.space = head * Transform3D(Basis.IDENTITY, Vector3(0, 0.15, 0.01)) * Transform3D(Basis.from_scale(Vector3(0.84, 1.0, 1.0) * thatch), Vector3.ZERO) * Transform3D(Basis.IDENTITY, Vector3(0, -0.15, -0.01))
		_hair(body, cut, c)
		body.space = head
		if extra == "glasses":
			# Square frames: a bar across the brow and a box round each eye.
			body.line = 0.0
			var rim := _eye_tall + 0.007
			body.box(Vector3(0.11, 0.004, 0.004), Vector3(0, 0.138 + rim, -0.103), c.ink, skull)
			for side in [-1.0, 1.0]:
				body.box(Vector3(0.046, 0.004, 0.004), Vector3(0.036 * side, 0.138 - rim, -0.1), c.ink, skull, Vector3(0, -12.0 * side, 0))
				body.box(Vector3(0.004, rim * 2.0, 0.004), Vector3(0.013 * side, 0.138, -0.103), c.ink, skull)
				body.box(Vector3(0.004, rim * 2.0, 0.004), Vector3(0.059 * side, 0.138, -0.097), c.ink, skull)
				body.box(Vector3(0.004, 0.004, 0.1), Vector3(0.076 * side, 0.142, -0.046), c.ink, skull, Vector3(0, 6.0 * side, 0))
			body.line = 1.0
		body.space = Transform3D.IDENTITY
		_extra(body, extra, c, front, back, shoulder_y, neck_y, hip_y, shoulders)

	planes = body.counts
	var instance := MeshInstance3D.new()
	instance.mesh = body.mesh()
	var material := Look.paint(Color.WHITE, true, 0.5, 0.007)
	material.set_shader_parameter("colour", Color.WHITE)
	material.set_shader_parameter("marks", 1.0)
	instance.material_override = material
	instance.extra_cull_margin = 1.0
	if Look.story():
		instance.layers = 3
	_skeleton.add_child(instance)
	instance.skeleton = NodePath("..")
	instance.skin = _skeleton.create_skin_from_rest_transforms()
	var held := BoneAttachment3D.new()
	held.bone_name = "hand_b"
	_skeleton.add_child(held)
	_hand_glow = Look.ball(held, Vector3(0.09, 0.09, 0.11), Vector3(0, -0.06, 0), Look.glow(Color(1, 1, 1, 0.0), true))


## The same person in far fewer, larger planes: about 1,200 triangles,
## where the full build spends several thousand. What the planes cannot
## say is painted on them instead (`Body.mark`): trims, cuffs, stripes,
## pockets, zips, eyes under a brow, and most planes cut in two tones.
## Asked for with "mesh": "plain" in a student's colours.
## Rest coordinates of the bespoke outfit match the current figure rig.
## Per-vertex blend zones articulate fabric and skin, rather than rigid
## primitive elbows/knees. The game still owns the original animation.
func _vik_weights(group: String, v: Vector3, d: Dictionary) -> Dictionary:
	var side := -1.0 if group.ends_with("_a") else 1.0
	var arm: int = B.ARM_A if side < 0.0 else B.ARM_B
	var fore := arm + 1
	var hand := arm + 2
	var thigh: int = B.THIGH_A if side < 0.0 else B.THIGH_B
	var shin := thigh + 1
	var foot := thigh + 2
	var elbow: float = d.shoulder_y - 0.26 * d.reach
	var knee: float = d.ankle + _leg
	if group.begins_with("jacket"):
		var hips_weight := 1.0 - smoothstep(d.hip_y + 0.03, d.spine_y + 0.03, v.y)
		var chest_weight := smoothstep(d.spine_y, d.chest_y + 0.045, v.y) * (1.0 - hips_weight)
		return {B.HIPS: hips_weight, B.SPINE: 1.0 - hips_weight - chest_weight, B.CHEST: chest_weight}
	if group.begins_with("sleeve") or group.begins_with("stripe") or group.begins_with("cuff"):
		var upper := smoothstep(elbow - 0.095, elbow + 0.085, v.y)
		var shoulder := smoothstep(d.shoulder_y - 0.075, d.shoulder_y + 0.028, v.y) * upper * lerpf(0.48, 0.88, 1.0 - smoothstep(0.135, 0.245, absf(v.x)))
		return {fore: 1.0 - upper, arm: upper - shoulder, B.CHEST: shoulder}
	if group.begins_with("hand") or group.begins_with("wrap"):
		return {hand: 1.0}
	if group == "shorts":
		var leg := B.THIGH_A if v.x < 0.0 else B.THIGH_B
		var t := 1.0 - smoothstep(d.hip_y - 0.15, d.hip_y - 0.045, v.y)
		return {B.HIPS: 1.0 - t * 0.65, leg: t * 0.65}
	if group.begins_with("short") or group.begins_with("calf"):
		var high := smoothstep(knee - 0.07, knee + 0.075, v.y)
		var hips := smoothstep(d.hip_y - 0.16, d.hip_y - 0.02, v.y) * high * 0.98
		# Both halves meet on a shared crotch seam. Its matching weights
		# prevent the stitched fabric opening when the legs separate.
		if group.begins_with("short"):
			var other_thigh := B.THIGH_B if side < 0.0 else B.THIGH_A
			var seam := (1.0 - smoothstep(0.0, 0.035, absf(v.x))) * smoothstep(0.67, 0.75, v.y) * (high - hips) * 0.5
			return {shin: 1.0 - high, thigh: high - hips - seam, B.HIPS: hips, other_thigh: seam}
		return {shin: 1.0 - high, thigh: high - hips, B.HIPS: hips}
	var higher := smoothstep(0.10, 0.235, v.y)
	return {foot: 1.0 - higher, shin: higher}


func _vik_outfit(body: Body, d: Dictionary) -> bool:
	var parts := Sculpted.vik_parts()
	if parts.is_empty():
		return false
	var c: Dictionary = d.c
	for part: Array in parts:
		var group := str(part[0]).split(".")[0]
		var pigment: Color = c.coat
		body.tag = "jacket"
		body.weave = 0.18
		if group == "jacket_rib":
			pigment = (c.coat as Color).darkened(0.24)
		elif group == "jacket_stitch":
			pigment = (c.coat as Color).darkened(0.17)
		elif group == "jacket_button":
			pigment = (c.coat as Color).lightened(0.22)
		elif group.begins_with("sleeve") or group.begins_with("cuff"):
			body.tag = "sleeves"
			pigment = (c.trim as Color).darkened(0.06) if group.begins_with("sleevestitch") else ((c.trim as Color).lightened(0.09) if group.begins_with("sleeve") else (c.coat as Color).darkened(0.13))
		elif group.begins_with("stripe"):
			body.tag = "sleeves"
			pigment = Color("d7c8bd")
		elif group.begins_with("short"):
			body.tag = "shorts"
			pigment = (c.legs as Color).lightened(0.055 if group.begins_with("shorthem") else 0.025)
			if group.begins_with("shortseam"):
				pigment = (c.legs as Color).darkened(0.10)
		elif group.begins_with("hand") or group.begins_with("calf"):
			body.tag = "hands" if group.begins_with("hand") else "legs"
			body.weave = 0.015
			pigment = c.skin
		elif group.begins_with("sock") or group.begins_with("wrap"):
			body.tag = "trim"
			pigment = Color("dcd0bd")
		elif group.begins_with("boot") or group.begins_with("sole") or group.begins_with("lace"):
			body.tag = "boots"
			pigment = (c.shoe as Color).lightened(0.10) if group.begins_with("sole") else ((c.shoe as Color).lightened(0.045) if group.begins_with("lace") else c.shoe)
		var weight := func(v: Vector3) -> Dictionary: return _vik_weights(group, v, d)
		body.authored(part[1], pigment, {}, part[2], {}, {}, weight)
	return true


## Continuous cloth silhouette for the other seven students. The upper
## cap is a raglan seam extending inside the chest, not a shoulder ball.
## The elbow is a shaped bent fabric volume and the cuffs are physical rings.
func _tailored_arm(body: Body, d: Dictionary, c: Dictionary, wear: Dictionary, side: float) -> void:
	var arm: int = B.ARM_A if side < 0.0 else B.ARM_B
	var fore := arm + 1
	var hand := arm + 2
	var sh: float = d.shoulder_y
	var x: float = side * (float(d.shoulders) + 0.014)
	var elbow: float = sh - 0.26 * float(d.reach)
	var wrist: float = sh - 0.5 * float(d.reach)
	var limb: float = d.limb
	var fat: float = clampf(lerpf(1.0, limb * float(d.loose), 0.82), 0.78, 1.40)
	var sleeve: Color = d.sleeve
	var rib: Color = c.rib
	var rolled: bool = d.roll == "both" or d.roll == ("a" if side < 0.0 else "b")
	var short: bool = bool(wear.get("short", false))
	var skin: Color = c.skin
	var section := Body.ring(12)
	body.weave = 0.14
	var rows: Array = []
	if rolled or short:
		rows = [
			[wrist, 0.031*limb, 0.031*limb, skin, {fore: 0.8, hand: 0.2}, 0.0, x],
			[wrist+0.035, 0.038*limb, 0.039*limb, skin, {fore: 1.0}, -0.002, x],
			[elbow-0.10, 0.044*limb, 0.047*limb, skin, {fore: 1.0}, -0.005, x+0.002*side],
		]
		if short:
			rows += [
				[elbow-0.03, 0.040*limb, 0.043*limb, skin, {fore: 0.75, arm: 0.25}, 0.002, x],
				[elbow+0.018, 0.042*limb, 0.044*limb, skin, {fore: 0.25, arm: 0.75}, 0.008, x],
				[elbow+0.059, 0.045*limb, 0.048*limb, skin, {arm: 1.0}, 0.004, x],
				[elbow+0.061, 0.052*fat, 0.054*fat, rib, {arm: 1.0}, 0.004, x],
				[elbow+0.081, 0.054*fat, 0.056*fat, sleeve, {arm: 1.0}, 0.005, x],
			]
		else:
			rows += [
				[elbow-0.093, 0.046*limb, 0.047*limb, skin, {fore: 1.0}, 0.0, x],
				[elbow-0.090, 0.052*fat, 0.053*fat, rib, {fore: 1.0}, 0.0, x],
				[elbow-0.066, 0.051*fat, 0.052*fat, sleeve, {fore: 0.9, arm: 0.1}, 0.003, x],
			]
	else:
		var low := wrist - (0.018 if wear.get("cuff", false) else 0.0)
		rows = [
			[low, 0.041*fat, 0.039*fat, rib, {fore: 0.9, hand: 0.1}, 0.0, x],
			[low+0.012, 0.047*fat, 0.045*fat, rib, {fore: 1.0}, 0.0, x],
			[low+0.035, 0.045*fat, 0.043*fat, sleeve, {fore: 1.0}, 0.001, x],
			[low+0.084, 0.049*fat, 0.050*fat, sleeve, {fore: 1.0}, -0.003, x+0.002*side],
			[elbow-0.105, 0.053*fat, 0.054*fat, sleeve, {fore: 1.0}, -0.006, x+0.002*side],
			[elbow-0.068, 0.048*fat, 0.052*fat, sleeve, {fore: 0.9, arm: 0.1}, -0.004, x],
		]
	if not short:
		rows += [
			[elbow-0.035, 0.050*fat, 0.053*fat, sleeve, {fore: 0.74, arm: 0.26}, 0.008, x],
			[elbow+0.008, 0.046*fat, 0.050*fat, sleeve, {fore: 0.42, arm: 0.58}, 0.012, x],
			[elbow+0.045, 0.053*fat, 0.057*fat, sleeve, {fore: 0.12, arm: 0.88}, 0.004, x-0.002*side],
		]
	rows += [
		[elbow+0.095, 0.052*fat, 0.055*fat, sleeve, {arm: 1.0}, 0.0, x-0.005*side],
		[sh-0.100, 0.054*fat, 0.058*fat, sleeve, {arm: 1.0}, -0.003, x-0.009*side],
		[sh-0.055, 0.053*fat, 0.056*fat, sleeve, {arm: 0.90, B.CHEST: 0.10}, -0.002, x-0.018*side],
		[sh-0.012, 0.049*fat, 0.048*fat, sleeve, {arm: 0.68, B.CHEST: 0.32}, 0.0, x-0.036*side],
		[sh+0.022, 0.039*fat, 0.041*fat, sleeve, {arm: 0.35, B.CHEST: 0.65}, 0.0, x-0.061*side],
		[sh+0.038, 0.022*fat, 0.029*fat, sleeve, {arm: 0.14, B.CHEST: 0.86}, 0.0, x-0.084*side],
	]
	# Sort by height for unusual body lengths, keeping geometry valid
	# even where two crease rows overlap a slightly shorter upper arm.
	rows.sort_custom(func(a: Array, b: Array) -> bool: return float(a[0]) < float(b[0]))
	body.tailored(rows, section, "sleeve")


func _plain(body: Body, d: Dictionary) -> void:
	var c: Dictionary = d.c
	var wear: Dictionary = d.wear
	var made: Dictionary = d.made
	var cut: String = d.cut
	var extra: String = d.extra
	var hip_y: float = d.hip_y
	var spine_y: float = d.spine_y
	var chest_y: float = d.chest_y
	var shoulder_y: float = d.shoulder_y
	var neck_y: float = d.neck_y
	var head_y: float = d.head_y
	var shoulders: float = d.shoulders
	var hips: float = d.hips
	var waist: float = d.waist
	var belly: float = d.belly
	var limb: float = d.limb
	var grip: float = d.grip
	var loose: float = d.loose
	var legs: float = d.legs
	var ankle: float = d.ankle
	var back: float = d.back
	var sleeve: Color = d.sleeve
	var hem := str(wear.hem)
	var five := Body.ring(5, PI / 10.0)
	var four := Body.ring(4)
	var eight := Body.ring(8)
	var coat: Color = c.coat
	var rib: Color = c.rib
	body.split = 0.09

	var front: float = -float(d.chest) * loose * 0.924 - 0.016
	var full_vik := body.soft and str(colours.get("id", "")) == "vik" and _vik_outfit(body, d)
	if not full_vik:
		var bottom := str(colours.get("bottom", "trousers"))
		var bare := bottom != "trousers"
		var pattern := str(colours.get("pattern", ""))
		if str(wear.front) == "bib":
			# Overalls are one cloth from ankle to chest, over a shirt.
			c = c.duplicate()
			c.legs = coat
			c.cuff = coat.lightened(0.18)
			coat = c.trim
			rib = coat.darkened(0.3)
			bottom = "trousers"
			bare = false
		body.tag = "legs"
		for side in [-1.0, 1.0]:
			var thigh: int = B.THIGH_A if side < 0.0 else B.THIGH_B
			var shin := thigh + 1
			var foot := thigh + 2
			var x: float = side * hips * 0.55
			var knee := ankle + _leg
			body.tag = "legs"
			var shin_cloth: Color = c.skin if bare else c.legs
			var knee_cloth: Color = c.legs if bottom == "shorts" or not bare else c.skin
			var turn_up := {"mark": 1, "other": c.shirt if bare else c.cuff, "more": Vector2((0.5 if side < 0.0 else 0.38) if bare else (0.16 if side < 0.0 else 0.1), 0)}
			body.tailored([
				[0.12, (0.05 if bare else 0.062) * limb, (0.054 if bare else 0.066) * limb, shin_cloth, {shin: 1.0}, 0.004, x, turn_up],
				[knee - 0.2 * legs, (0.058 if bare else 0.066) * limb, (0.066 if bare else 0.074) * limb, shin_cloth, {shin: 1.0}, 0.014, x],
				[knee - 0.035, (0.05 if bare else 0.058) * limb, (0.054 if bare else 0.062) * limb, shin_cloth, {shin: 1.0}, -0.004, x + 0.004 * side],
				[knee + 0.04, 0.066 * limb, 0.07 * limb, knee_cloth, {thigh: 1.0}, -0.012, x, {"mark": 1, "other": (c.legs as Color).lightened(0.14), "more": Vector2(0.12, 0)} if bottom == "shorts" else {}],
				[hip_y - 0.1, 0.084 * limb, 0.09 * limb, c.legs, {thigh: 1.0}, -0.004, x],
				[hip_y + 0.04, 0.058 * limb, 0.06 * limb, c.legs, {thigh: 0.5, B.HIPS: 0.5}, 0.0, x],
			], five, "skin" if bare else "trouser")
			if side < 0.0 and bottom == "trousers":
				body.patch(Vector2(0.1, 0.11), Vector3(x - 0.079 * limb, hip_y - 0.2, 0.0), (c.legs as Color).lightened(0.08), {thigh: 1.0}, 8, (c.legs as Color).lightened(0.16), Vector2(0.3, 0), Vector3(0, 90, 0))
			body.tag = "boots"
			body.space = Transform3D(Basis.from_scale(Vector3(d.feet, 1.0, d.feet)), Vector3(x - x * float(d.feet), 0, 0))
			var boot_at := Transform3D(Basis.IDENTITY, Vector3(x, 0, 0))
			if body.soft and body.authored(Sculpted.component("boot"), c.shoe, {foot: 1.0}, boot_at, {}, {shin: 0.4, foot: 0.6}):
				body.authored(Sculpted.component("sole"), c.sole, {foot: 1.0}, boot_at)
				body.authored(Sculpted.component("cuff"), (c.shoe as Color).lightened(0.16), {foot: 1.0}, boot_at, {}, {shin: 0.4, foot: 0.6})
				body.authored(Sculpted.component("laces"), c.sole, {foot: 1.0}, boot_at)
			else:
				body.facets([[0.03, 0.064, 0.07, c.shoe, {foot: 1.0}, 0.012, x, {"mark": 8, "other": c.sole, "more": Vector2(0.22, 0)}], [0.19, 0.072, 0.076, c.shoe, {foot: 0.6, shin: 0.4}, 0.0, x + 0.004 * side]], five)
				body.facets([[0.0, 0.074, 0.105, c.sole, {foot: 1.0}, -0.075, x], [0.028, 0.076, 0.108, c.shoe, {foot: 1.0}, -0.075, x], [0.082, 0.064, 0.084, c.shoe, {foot: 1.0}, -0.062, x, {"mark": 4, "other": (c.shoe as Color).lightened(0.2), "more": Vector2(3, 0)}], [0.108, 0.04, 0.03, c.shoe, {foot: 1.0}, -0.03, x]], four)
			body.space = Transform3D.IDENTITY

		body.tag = "torso"
		var low: Color = c.legs if hem != "long" else coat
		var mid: Color = c.shirt if hem == "crop" else coat
		var yoke: Color = rib if wear.get("yoke", false) else coat
		var room := loose if hem != "crop" else 1.0
		var fill: float = float(d.chest) * loose
		var trim_band := {"mark": 1, "other": c.belt if hem == "crop" else rib, "more": Vector2(0.2, 0)}
		var collar_band := {"mark": 8, "other": rib, "more": Vector2(0.5, 0)} if str(wear.neck) == "round" else {}
		var cloth_mark := {}
		if pattern == "stripes":
			cloth_mark = {"mark": 4, "other": coat.lightened(0.3), "more": Vector2(3, 0)}
		elif pattern == "check":
			cloth_mark = {"mark": 5, "other": coat.darkened(0.32), "more": Vector2(3, 3)}
		elif pattern == "block":
			cloth_mark = {"mark": 1, "other": c.trim, "more": Vector2(1.0, 0)}
		var chest_mark := {"mark": 1, "other": c.trim, "more": Vector2(0.4, 0)} if wear.get("band", false) else cloth_mark
		var torso_cuts := [
			[hip_y - 0.07, hips * 0.8 * room, 0.085 * room, low, {B.HIPS: 1.0}],
			[hip_y + 0.024, hips * 1.02 * room, 0.1 * room, low, {B.HIPS: 1.0}],
			[hip_y + 0.03, hips * (1.17 if hem == "hip" else 1.05) * room, (0.12 if hem == "hip" else 0.106) * room, mid, {B.HIPS: 1.0}, -0.004, 0.0, trim_band],
			[spine_y, waist * 1.1 * loose, (0.095 + belly) * loose, coat, {B.HIPS: 0.4, B.SPINE: 0.6}, -belly * 0.55, 0.004, cloth_mark],
			[chest_y, lerpf(waist, shoulders, 0.62) * 1.05 * loose, fill + belly * 0.3, coat, {B.SPINE: 0.5, B.CHEST: 0.5}, -0.012, 0.0, chest_mark],
			[shoulder_y - 0.05, shoulders * 0.93, fill * 0.98, yoke, {B.CHEST: 1.0}, -0.008],
			[shoulder_y + 0.035, shoulders * 0.8, fill * 0.68, yoke, {B.CHEST: 1.0}, 0.01, 0.0, collar_band],
			[neck_y + 0.012, 0.056, 0.052, yoke, {B.CHEST: 1.0}, 0.004],
		]
		if body.soft and hem == "long":
			# One continuous coat/sweater from hem to shoulder. The old
			# separate cone intersected the thighs and left a visible
			# seam across the waist. A sweater ends at the upper thigh;
			# a coat has a flared angular skirt and room for the stride.
			var sweater: bool = str(wear.front) == ""
			var hem_y := hip_y - (0.21 if sweater else 0.36)
			var flare := 1.43 if sweater else 1.58
			var depth := 0.19 if sweater else 0.24
			var long_cuts := [
				[hem_y, hips * flare * room, depth * room, rib, {B.HIPS: 1.0}],
				[hem_y + 0.022, hips * flare * room, depth * room, coat, {B.HIPS: 1.0}, 0.0, 0.0, cloth_mark],
				[lerpf(hem_y, hip_y + 0.03, 0.52), hips * (flare - 0.09) * room, (depth - 0.025) * room, coat, {B.HIPS: 1.0}, 0.0, 0.0, cloth_mark],
				[hip_y + 0.03, hips * 1.28 * room, 0.158 * room, coat, {B.HIPS: 1.0}, 0.0, 0.0, cloth_mark],
			]
			torso_cuts = long_cuts + torso_cuts.slice(3)
		body.tailored(torso_cuts, eight, "torso")
		if body.soft and hem == "hip":
			body.tailored([[hip_y + 0.016, hips * 1.15 * room, 0.121 * room, rib, {B.HIPS: 1.0}], [hip_y + 0.043, hips * 1.17 * room, 0.123 * room, coat.lightened(0.07), {B.HIPS: 1.0}]], eight, "trim")
		if hem == "long" and not body.soft:
			body.facets([[hip_y - 0.36, hips * 1.34, 0.165, coat, {B.HIPS: 1.0}, 0.0, 0.0, {"mark": 1, "other": rib, "more": Vector2(0.12, 0)}], [hip_y + 0.0, hips * 1.02 * room, 0.118 * room, coat, {B.HIPS: 1.0}]], eight)

		if bottom == "skirt" and hem != "long":
			body.tailored([[hip_y - 0.3, hips * 1.5, 0.19, c.legs, {B.HIPS: 1.0}, 0.0, 0.0, {"mark": 5, "other": (c.trim as Color).darkened(0.35), "more": Vector2(2, 3)}], [hip_y + 0.02, hips * 1.04, 0.108, c.legs, {B.HIPS: 1.0}]], eight, "coat")
		if wear.get("belt", false):
			body.facets([[spine_y - 0.045, waist * 1.16 * loose, (0.102 + belly) * loose, c.belt, {B.HIPS: 0.5, B.SPINE: 0.5}, -belly * 0.5], [spine_y - 0.005, waist * 1.15 * loose, (0.1 + belly) * loose, c.belt, {B.HIPS: 0.5, B.SPINE: 0.5}, -belly * 0.55]], eight)
			body.patch(Vector2(0.045, 0.045), Vector3(0.0, spine_y - 0.025, -(0.102 + belly * 1.5) * loose * 0.924 - 0.012), c.brass, {B.HIPS: 0.5, B.SPINE: 0.5}, 10, Color.BLACK, Vector2(0.25, 0))
		front = -fill * 0.924 - 0.016 - (0.012 if body.soft else 0.0)
		var mid_y := (chest_y + shoulder_y) / 2.0
		var on := {B.CHEST: 1.0}
		var slope := Vector3(-6, 0, 0)
		var belly_on := {B.HIPS: 0.4, B.SPINE: 0.6}
		match str(wear.front):
			"pouch":
				if body.soft:
					var pocket_at := Vector3(0.0, spine_y + 0.005, -(0.095 + belly) * loose * 0.91 - 0.007)
					body.slab(Vector3(0.19, 0.095, 0.025), pocket_at, coat.darkened(0.10), belly_on, Vector3(4, 0, 0))
					for side in [-1.0, 1.0]:
						body.slab(Vector3(0.014, 0.066, 0.009), pocket_at + Vector3(side * 0.077, 0.004, -0.014), rib, belly_on, Vector3(4, 0, side * 28))
				else:
					body.patch(Vector2(0.17, 0.085), Vector3(0.0, spine_y + 0.005, -(0.095 + belly) * loose * 0.924 - 0.014), rib, belly_on, 8, coat.darkened(0.5), Vector2(0.14, 0), Vector3(4, 0, 0))
				for side in [-1.0, 1.0]:
					body.patch(Vector2(0.009, 0.1 + 0.02 * side), Vector3(0.028 * side, shoulder_y - 0.06 - 0.01 * side, front + 0.012), c.shirt, on, 0, Color.BLACK, Vector2.ZERO, Vector3(-14, 0, 3.0 * side))
			"print":
				body.patch(Vector2(0.09, 0.09), Vector3(0.006, mid_y - 0.01, front + 0.004), c.trim, on, 9 if int(_seed * 10.0) % 2 == 0 else 5, (c.trim as Color).darkened(0.4), Vector2(2, 2), slope + Vector3(0, 0, 0.0 if int(_seed * 10.0) % 2 == 0 else 45.0))
			"placket":
				body.patch(Vector2(0.03, 0.11), Vector3(0.0, shoulder_y - 0.05, front + 0.016), rib, on, 0, Color.BLACK, Vector2.ZERO, Vector3(-16, 0, 0))
				for i in 2:
					body.patch(Vector2(0.012, 0.012), Vector3(0.0, shoulder_y - 0.07 + i * 0.045, front + 0.012 + i * 0.012), c.shirt, on, 9, Color.BLACK, Vector2.ZERO, Vector3(-16, 0, 0))
			"bib":
				if body.soft and not body.torso_rings.is_empty():
					var n: int = body.torso_rings.size()
					# Sew the overall front, pocket and both straps to the
					# exact fabric surface. The satchel stays above them.
					body.sewn_panel([[n-6,.06,.94],[n-5,.05,.95],[n-4,.07,.93]], c.legs, .003)
					body.sewn_panel([[n-5,.29,.71],[n-4,.30,.70]], (c.legs as Color).lightened(.13), .006)
					body.sewn_panel([[n-4,.09,.25],[n-3,.09,.25],[n-2,.08,.26],[n-1,.02,.29]], c.legs, .005)
					body.sewn_panel([[n-4,.75,.91],[n-3,.75,.91],[n-2,.74,.92],[n-1,.71,.98]], c.legs, .005)
				else:
					body.patch(Vector2(0.16, 0.17), Vector3(0.0, chest_y + 0.04, front + 0.002), c.legs, on, 8, (c.legs as Color).darkened(0.3), Vector2(0.1, 0), slope)
					body.patch(Vector2(0.07, 0.05), Vector3(0.0, chest_y + 0.05, front - 0.002), (c.legs as Color).lightened(0.1), on, 8, (c.legs as Color).darkened(0.3), Vector2(0.25, 0), slope)
					for side in [-1.0, 1.0]:
						body.patch(Vector2(0.032, 0.14), Vector3(0.062 * side, shoulder_y - 0.03, front + 0.03), c.legs, on, 0, Color.BLACK, Vector2.ZERO, Vector3(-24, 0, -6.0 * side))
						body.patch(Vector2(0.022, 0.022), Vector3(0.066 * side, chest_y + 0.105, front - 0.002), c.brass, on, 9, Color.BLACK, Vector2.ZERO, slope)
			"zip":
				if body.soft and not body.torso_rings.is_empty():
					var zip_rows := []
					for i in range(2, body.torso_rings.size()-1):
						zip_rows.append([i, .45, .55])
					body.sewn_panel(zip_rows, c.trim if d.neat else rib, .004)
					var seam_rows := []
					for r in zip_rows:
						seam_rows.append([r[0], .49, .51])
					body.sewn_panel(seam_rows, (c.trim as Color).darkened(.18), .005)
				else:
					body.patch(Vector2(0.016, shoulder_y - spine_y - 0.02), Vector3(0.004, mid_y - 0.03, front + 0.004), c.trim if d.neat else rib, on, 0, Color.BLACK, Vector2.ZERO, slope)
					body.patch(Vector2(0.05, 0.07), Vector3(0.008, shoulder_y - 0.01, front + 0.014), c.shirt, on, 3, coat, Vector2.ZERO, Vector3(-28, 0, 0))
			"buttons":
				for i in 3:
					if body.soft:
						body.plate(Vector2(0.011, 0.011), Vector3(0.004 * (i % 2), chest_y - 0.04 + i * 0.08, front + 0.009 + 0.004 * i), c.trim,  on, 8, 0.0, 0.008)
					else:
						body.patch(Vector2(0.026, 0.026), Vector3(0.004 * (i % 2), chest_y - 0.04 + i * 0.08, front + 0.002 + 0.004 * i), c.trim, on, 9, Color.BLACK, Vector2.ZERO, slope)
			"lapels":
				if body.soft and not body.torso_rings.is_empty():
					var n: int = body.torso_rings.size()
					var shirt := [[n-5,.43,.57],[n-4,.29,.71],[n-3,.25,.75],[n-2,.24,.76],[n-1,.12,.88]]
					body.sewn_panel(shirt, c.shirt, .003)
					body.sewn_panel([[n-5,.48,.52],[n-4,.44,.56],[n-3,.44,.56],[n-2,.44,.56],[n-1,.35,.65]], c.trim, .005)
					body.sewn_panel([[n-5,.42,.45],[n-4,.20,.41],[n-3,.12,.37],[n-2,.10,.38],[n-1,.0,.28]], rib, .006)
					body.sewn_panel([[n-5,.55,.58],[n-4,.59,.80],[n-3,.63,.88],[n-2,.62,.90],[n-1,.72,1.0]], rib, .006)
				else:
					body.patch(Vector2(0.075, 0.2), Vector3(0, mid_y + 0.02, front + 0.006), c.shirt, on, 0, Color.BLACK, Vector2.ZERO, slope)
					body.patch(Vector2(0.026, 0.18), Vector3(0.002, mid_y + 0.015, front + 0.003), c.trim, on, 4, (c.trim as Color).darkened(0.3), Vector2(5, 0), slope + Vector3(0, 0, 0.0 if d.neat else 8.0))
					for side in [-1.0, 1.0]:
						body.patch(Vector2(0.056, 0.25), Vector3(0.052 * side, mid_y + 0.005, front), rib, on, 0, Color.BLACK, Vector2.ZERO, slope + Vector3(0, 0, -14.0 * side))
		if str(wear.front) in ["zip", "buttons", "lapels"]:
			body.patch(Vector2(0.066, 0.06), Vector3(-shoulders * 0.5, mid_y + 0.0, front + 0.004), rib, on, 8, coat.darkened(0.5), Vector2(0.3, 0), slope + Vector3(0, -10, 3))
		if hem != "crop" and str(wear.front) in ["zip", "buttons", "lapels", ""]:
			for side in [-1.0, 1.0]:
				body.patch(Vector2(0.08 - 0.012 * side, 0.03), Vector3(hips * 0.56 * room * side, hip_y + 0.12 + 0.014 * side, -0.1 * room - 0.012), rib, {B.HIPS: 0.5, B.SPINE: 0.5}, 0, Color.BLACK, Vector2.ZERO, Vector3(0, -22.0 * side, 5.0 + 4.0 * side))
		elif hem == "crop":
			body.patch(Vector2(0.05, 0.04), Vector3(0.01, hip_y + 0.05, -0.105 - 0.01), c.brass, {B.HIPS: 1.0}, 10, Color.BLACK, Vector2(0.25, 0))
		if wear.get("yoke", false):
			body.patch(Vector2(0.09, 0.09), Vector3(shoulders * 0.36, mid_y, back + 0.012), c.trim, on, 9, Color.BLACK, Vector2.ZERO, Vector3(0, 180, 0))
		match str(wear.neck):
			"up":
				body.facets([[-0.03, 0.078, 0.07, rib, on], [0.06, 0.1, 0.088, rib, on]], Body.ring(6), Transform3D(Basis(Vector3.BACK, 0.0 if d.neat else 0.14), Vector3(0, neck_y, 0)))
			"shirt":
				for side in [-1.0, 1.0]:
					body.slab(Vector3(0.062, 0.018, 0.05), Vector3(0.038 * side, neck_y + 0.012, -0.046), c.shirt, on, Vector3(14, 0, -24.0 * side))
			"hood":
				# A hood lies in folds behind the neck, a little to one side.
				body.facets([[neck_y - 0.13, 0.06, 0.03, coat, on, back + 0.0, 0.01], [neck_y - 0.03, 0.11, 0.06, coat, on, back + 0.01, 0.012], [neck_y + 0.04, 0.1, 0.07, rib, on, back - 0.035, 0.008], [neck_y + 0.062, 0.06, 0.04, rib, on, back - 0.05, 0.004]], Body.ring(6))
				body.facets([[neck_y - 0.02, 0.08, 0.072, coat, on], [neck_y + 0.03, 0.074, 0.07, coat, on, 0.006]], Body.ring(6))

		for side in [-1.0, 1.0]:
			body.tag = "arms"
			var arm: int = B.ARM_A if side < 0.0 else B.ARM_B
			var fore := arm + 1
			var hand := arm + 2
			var x: float = side * (shoulders + 0.014)
			var elbow: float = shoulder_y - 0.26 * float(d.reach)
			var wrist: float = shoulder_y - 0.5 * float(d.reach)
			var fat := limb * loose
			var rolled: bool = d.roll == "both" or d.roll == ("a" if side < 0.0 else "b")
			var cuff := {"mark": 1, "other": rib, "more": Vector2(0.3 if rolled else 0.2, 0)}
			if body.soft:
				_tailored_arm(body, d, c, wear, side)
			else:
				var lower: Array = [[wrist - (0.04 if wear.get("cuff", false) else 0.0), 0.043 * fat, 0.043 * fat, sleeve, {fore: 1.0}, 0.0, x, cuff], [elbow - 0.1, 0.052 * fat, 0.052 * fat, sleeve, {fore: 1.0}, -0.004, x]]
				if rolled:
					lower = [[wrist, 0.035 * limb, 0.03 * limb, c.skin, {fore: 1.0}, 0.0, x], [elbow - 0.1, 0.046 * limb, 0.044 * limb, c.skin, {fore: 1.0}, 0.0, x], [elbow - 0.095, 0.054 * fat, 0.054 * fat, sleeve, {fore: 1.0}, 0.0, x, cuff]]
				if wear.get("short", false):
					body.facets([
						[wrist, 0.035 * limb, 0.03 * limb, c.skin, {fore: 1.0}, 0.0, x], [elbow - 0.1, 0.046 * limb, 0.044 * limb, c.skin, {fore: 1.0}, 0.0, x],
						[elbow, 0.04 * limb, 0.043 * limb, c.skin, {fore: 0.5, arm: 0.5}, 0.012, x], [elbow + 0.07, 0.044 * limb, 0.046 * limb, c.skin, {arm: 1.0}, 0.0, x],
						[elbow + 0.072, 0.058 * fat, 0.06 * fat, sleeve, {arm: 1.0}, 0.0, x, {"mark": 1, "other": rib, "more": Vector2(0.22, 0)}],
						[shoulder_y - 0.05, 0.057 * fat, 0.061 * fat, sleeve, {arm: 1.0}, 0.0, x + 0.004 * side],
						[shoulder_y + 0.03, 0.03 * fat, 0.038 * fat, sleeve, {arm: 0.6, B.CHEST: 0.4}, 0.0, x - 0.03 * side],
					], five)
					lower = []
				var stripes := {"mark": 4, "other": c.shirt, "more": Vector2(4, 0)} if str(colours.get("wear", "")) == "varsity" and side > 0.0 else {}
				if not lower.is_empty():
					body.facets(lower + [
					[elbow, 0.045 * fat, 0.048 * fat, sleeve, {fore: 0.5, arm: 0.5}, 0.014, x],
					[elbow + 0.08, 0.052 * fat, 0.054 * fat, sleeve, {arm: 1.0}, 0.0, x - 0.004 * side, stripes],
					[shoulder_y - 0.05, 0.056 * fat, 0.06 * fat, sleeve, {arm: 1.0}, 0.0, x + 0.004 * side],
					[shoulder_y + 0.03, 0.03 * fat, 0.038 * fat, sleeve, {arm: 0.6, B.CHEST: 0.4}, 0.0, x - 0.03 * side],
				], five)
			body.tag = "hands"
			body.weave = 0.045 if body.soft else 0.15
			var turned := Transform3D(Basis(Vector3.UP, 0.45 * side), Vector3(x, 0, 0))
			var wrap := {"mark": 8, "other": c.shirt, "more": Vector2(0.6, 0)} if extra == "wraps" and side > 0.0 else {}
			var hand_at := turned * Transform3D(Basis.from_scale(Vector3.ONE * grip * (0.90 if body.soft else 1.0)), Vector3(0, wrist, 0))
			if not (body.soft and wrap.is_empty() and body.authored(Sculpted.component("hand"), c.skin, {hand: 1.0}, hand_at)):
				body.facets([
					[wrist - 0.16 * grip, 0.013 * grip, 0.026 * grip, c.skin, {hand: 1.0}, -0.022 * grip],
					[wrist - 0.1 * grip, 0.024 * grip, 0.042 * grip, c.skin, {hand: 1.0}, -0.006 * grip],
					[wrist - 0.035 * grip, 0.027 * grip, 0.04 * grip, c.skin, {hand: 1.0}, 0.0, 0.0, wrap],
					[wrist + 0.012, 0.027 * grip, 0.03 * grip, c.skin, {hand: 1.0}],
				], four, turned)
				body.slab(Vector3(0.02, 0.05, 0.022) * grip, turned * Vector3(0, wrist - 0.065 * grip, -0.042 * grip), c.skin, {hand: 1.0}, Vector3(-12, 0, 0))
			if extra == "bangles" and side < 0.0:
				body.facets([[wrist + 0.03, 0.06, 0.06, c.brass, {fore: 1.0}, 0.0, x, {"mark": 4, "other": (c.brass as Color).darkened(0.4), "more": Vector2(3, 0)}], [wrist + 0.08, 0.062, 0.062, c.brass, {fore: 1.0}, 0.0, x]], five)
	body.tag = "head"
	body.weave = 0.025 if full_vik else 0.15
	var wide: float = d.neck_wide
	body.facets([[neck_y - 0.03, 0.048 * sqrt(limb) * wide, 0.052 * sqrt(limb), c.skin, {B.CHEST: 1.0}], [head_y + 0.05, 0.045 * wide, 0.05, c.skin, {B.NECK: 0.5, B.HEAD: 0.5}, 0.008]], Body.ring(6))
	body.space = d.head
	var skull := {B.HEAD: 1.0}
	var jaw: float = d.jaw
	var nose := float(made.get("nose", 1.0))
	var chin := float(made.get("chin", 1.0))
	var cheek := float(made.get("cheek", 1.0))
	var ridge := float(made.get("brow", 1.0))
	var taper := float(made.get("taper", 0.0))
	var jut := float(made.get("jut", 0.0))
	var ears := float(made.get("ears", 1.0))
	var rows := []
	for r in [
		[0.0, 0.022 * jaw * chin, -0.066 - 0.008 * chin, -0.065 - 0.007 * chin, -0.06, -0.03],
		[0.03, 0.05 * jaw, -0.09 - 0.004 * chin, -0.088 - 0.003 * chin, -0.076, 0.035],
		[0.07, 0.068 * lerpf(1.0, jaw, 0.3), -0.098, -0.095, -0.084, 0.08],
		[0.094, 0.075 * cheek, -0.104 - 0.014 * nose, -0.097, -0.087, 0.09],
		[0.15, 0.077, -0.097 - 0.004 * ridge, -0.096 - 0.004 * ridge, -0.089 - 0.004 * ridge, 0.1],
		[0.205, 0.067, -0.08, -0.079, -0.072, 0.092],
		[0.24, 0.022, -0.02, -0.02, -0.018, 0.03],
	]:
		var w: float = r[1] * lerpf(1.0 - taper, 1.0 + taper, float(r[0]) / 0.24)
		var out: float = jut * 0.02 * maxf(0.0, 1.0 - float(r[0]) / 0.085)
		var f: float = r[4] - out
		var b: float = r[5]
		var bridge := minf(0.017, w * 0.34)
		rows.append([r[0], [
			Vector2(w, lerpf(f, b, 0.45)), Vector2(w * 0.7, lerpf(f, b, 0.9)), Vector2(0, b + 0.003), Vector2(-w * 0.7, lerpf(f, b, 0.9)), Vector2(-w, lerpf(f, b, 0.45)),
			Vector2(-w * 0.8, lerpf(f, b, 0.12)), Vector2(-bridge, r[3] - out), Vector2(0, r[2] - out), Vector2(bridge, r[3] - out), Vector2(w * 0.8, lerpf(f, b, 0.12)),
		], c.skin, skull])
	body.split = 0.06
	var sculpted_head: bool = body.soft and cut in ["crop", "puffs", "braid", "tail", "flop", "part", "tall", "long"] and body.authored(Sculpted.student_part("skin"), c.skin, skull, Transform3D.IDENTITY, made)
	if not sculpted_head:
		body.carve(rows)

	body.split = 0.09
	for side in [-1.0, 1.0]:
		if not sculpted_head:
			body.slab(Vector3(0.014, 0.044, 0.026) * ears, Vector3((0.072 + 0.006 * ears) * side, 0.118, 0.012), c.skin, skull, Vector3(0, 16.0 * side, -6.0 * side))
		# An eye is paint on one plane: a white, an iris, a lid and a brow.
		var eye: int = B.EYE_A if side < 0.0 else B.EYE_B
		var open := 1.0 + _lean(colours.get("scores", {}), "read") * 0.2
		body.patch(Vector2(0.046, 0.05 * open) * float(d.dot), Vector3(0.036 * float(d.gap) * side, 0.137, -0.0935), c.skin, {eye: 1.0}, 7, (c.eye as Color).darkened(0.45), Vector2(float(_manner.brow) * -0.5 * side, float(_manner.lid)), Vector3(-4, -22.0 * side, 0))
	body.tag = "hair"
	body.weave = 0.065 if sculpted_head else 0.45
	var thatch: float = d.thatch
	body.space = d.head * Transform3D(Basis.IDENTITY, Vector3(0, 0.15, 0.01)) * Transform3D(Basis.from_scale(Vector3(0.84, 1.0, 1.0) * thatch), Vector3.ZERO) * Transform3D(Basis.IDENTITY, Vector3(0, -0.15, -0.01))
	var hair: Color = (c.hair as Color).lerp(Color("c28e4e"), 0.65).darkened(0.035) if full_vik else c.hair
	var deep := hair.darkened(0.22)
	var tail := {B.TAIL: 1.0}
	var hat := str(colours.get("hat", ""))
	var authored_hair := sculpted_head and hat == "" and body.authored(Sculpted.vik_hair() if full_vik else Sculpted.hair_part(cut, "hair"), hair, skull)
	if authored_hair:
		body.authored(Sculpted.hair_part(cut, "tail"), hair, skull if extra == "scarf" else tail)
	if not authored_hair:
		var crown_shape := Body.ring(12) if body.soft else Body.SKULL
		var hair_cap := hair if body.soft else deep
		body.facets([[0.185, 0.1, 0.1, hair_cap, skull, 0.03], [0.225, 0.095, 0.102, hair_cap, skull, 0.006], [0.25, 0.05, 0.06, hair_cap, skull, 0.008]], crown_shape)
		var nape_shape := [Vector2(1.0, -0.12), Vector2(0.9, 0.52), Vector2(0.57, 0.90), Vector2(0.0, 1.02), Vector2(-0.57, 0.90), Vector2(-0.9, 0.52), Vector2(-1.0, -0.12)] if body.soft else Body.NAPE
		body.facets([[0.06, 0.085, 0.075, hair_cap, skull, 0.028], [0.13, 0.1, 0.1, hair_cap, skull, 0.008], [0.2, 0.1, 0.102, hair_cap, skull, 0.004]], nape_shape)
		# Hair is combed, cut and kept: locks laid in one direction that end in
		# points. Only a few cuts are round.
		var n := 0
		for l: Array in _locks(cut):
			n += 1
			if hat != "" and (l[4] as Vector3).y > 0.5:
				continue
			var hangs: bool = (l[1] as Vector3).y < 0.0
			var root: Vector3 = l[0]
			var tip: Vector3 = l[1]
			var bend: Vector3 = l[5] if l.size() > 5 else Vector3.ZERO
			if body.soft and (l[4] as Vector3).z > 0.8 and tip.y > 0.0:
				# A few overlapping swept locks at the back, not a flat hair helmet.
				root.z += 0.012
				tip.z += 0.023
				bend.z += 0.012
			body.lock(root, tip, l[2], l[3], l[4], hair if n % 3 != 0 else deep.lerp(hair, 0.72 if body.soft else 0.45), skull, bend, tail if hangs else {})
		match cut:
			"curls":
				for i in 7:
					var turn := TAU * float(i) / 7.0
					body.knob(Vector3(0.062, 0.05, 0.062), Vector3(sin(turn) * 0.07, 0.215 + 0.012 * cos(turn * 2.0), 0.02 + cos(turn) * 0.075), hair if i % 2 == 0 else deep.lerp(hair, 0.5), skull, 5, Vector3(0, i * 40.0, 0))
				if hat == "":
					body.knob(Vector3(0.07, 0.04, 0.07), Vector3(0, 0.262, 0.01), hair, skull, 6)
			"puffs":
				for side in [-1.0, 1.0]:
					body.knob(Vector3(0.05, 0.05, 0.05), Vector3(0.07 * side, 0.1 - 0.01 * side, 0.125), hair, skull, 6, Vector3(0, 30.0 * side, 0))
					body.patch(Vector2(0.03, 0.02), Vector3(0.062 * side, 0.135, 0.118), c.trim, skull, 0, Color.BLACK, Vector2.ZERO, Vector3(0, 180, 0))
			"braid":
				for i in 4:
					body.knob(Vector3(0.042, 0.042, 0.04) * (1.0 - i * 0.12), Vector3(0.0, 0.1 - i * 0.075, 0.118 + i * 0.006), hair if i % 2 == 0 else deep.lerp(hair, 0.5), tail if i > 0 else skull, 4, Vector3(0, 45.0 * (i % 2), 0))
				body.lock(Vector3(0, -0.17, 0.136), Vector3(0.004, -0.28, 0.14), 0.02, 0.018, Vector3.BACK, hair, tail)
			"bun":
				body.knob(Vector3(0.058, 0.05, 0.058), Vector3(0.0, 0.25, 0.085), hair, skull, 6, Vector3(-30, 0, 0))
				body.lock(Vector3(0.02, 0.27, 0.1), Vector3(0.05, 0.31, 0.15), 0.014, 0.012, Vector3.UP, hair, skull)
			"tail":
				body.patch(Vector2(0.05, 0.022), Vector3(0, 0.2, 0.128), c.trim, skull, 0, Color.BLACK, Vector2.ZERO, Vector3(20, 180, 0))
	body.space = d.head
	if hat == "beanie" or hat == "cap":
		body.tag = "hat"
		body.weave = 1.0
		var cloth: Color = c.trim if hat == "beanie" else rib
		body.facets([[0.176, 0.094, 0.11, cloth, skull, 0.006, 0.0, {"mark": 1, "other": cloth.darkened(0.3), "more": Vector2(0.4 if hat == "beanie" else 0.0, 0)}], [0.232, 0.088, 0.104, cloth, skull, 0.01, 0.004], [0.272 if hat == "beanie" else 0.256, 0.046, 0.055, cloth, skull, 0.022, 0.008]], Body.ring(6), Transform3D(Basis(Vector3.RIGHT, 0.1) * Basis(Vector3.BACK, 0.06), Vector3.ZERO))
		if hat == "cap":
			body.slab(Vector3(0.12, 0.012, 0.085), Vector3(0.006, 0.196, -0.14), cloth.darkened(0.2), skull, Vector3(-10, 6, 0))
	if extra == "glasses":
		body.tag = "extra"
		body.weave = 1.0
		for side in [-1.0, 1.0]:
			body.patch(Vector2(0.052, 0.04), Vector3(0.036 * float(d.gap) * side, 0.138, -0.101), c.ink, skull, 10, Color.BLACK, Vector2(0.14, 0), Vector3(0, -14.0 * side, 0))
		body.patch(Vector2(0.024, 0.006), Vector3(0, 0.144, -0.104), c.ink, skull)
	body.space = Transform3D.IDENTITY
	body.tag = "extra"
	body.weave = 1.0
	body.split = 0.0
	_extra(body, extra, c, front, back, shoulder_y, neck_y, hip_y, shoulders)


## Each cut as locks: [root, tip, width, thickness, the way the scalp
## faces, bend]. Measured in the head's own space: the crown is at 0.25,
## the hairline at the front is near (0, 0.22, -0.09), the ears at 0.1.
func _locks(cut: String) -> Array:
	var out := []
	var up := Vector3.UP
	# The back and sides most cuts share: tapered to points at the nape and
	# in front of each ear.
	var nape := func(low: float, wide: float) -> void:
		for i in [-1, 0, 1]:
			out.append([Vector3(i * 0.05, 0.215, 0.092), Vector3(i * wide, low + 0.012 * absf(i), 0.096 - 0.012 * absf(i)), 0.044, 0.02, Vector3.BACK])
	var sides := func(low: float, forward: float) -> void:
		for side in [-1.0, 1.0]:
			out.append([Vector3(0.094 * side, 0.225, 0.02), Vector3(0.096 * side, low + 0.008 * side, forward), 0.04, 0.016, Vector3(side, 0, 0)])
	match cut:
		"crop":
			for i in [-2, -1, 0, 1, 2]:
				out.append([Vector3(i * 0.034, 0.252 - absf(i) * 0.008, 0.05), Vector3(i * 0.04 + 0.008, 0.222 - absf(i) * 0.006, -0.118), 0.03, 0.022, up, Vector3(0, 0.022, 0)])
			sides.call(0.125, -0.035)
			nape.call(0.075, 0.042)
		"fringe":
			var tips := [Vector3(-0.094, 0.15, -0.062), Vector3(-0.066, 0.166, -0.1), Vector3(-0.026, 0.18, -0.113), Vector3(0.022, 0.196, -0.113)]
			for i in 4:
				out.append([Vector3(0.05, 0.256, 0.03 - i * 0.03), tips[i], 0.04, 0.024, up, Vector3(0, 0.03, -0.018)])
			out.append([Vector3(0.062, 0.25, 0.0), Vector3(0.106, 0.11, -0.02), 0.045, 0.02, Vector3.RIGHT])
			out.append([Vector3(-0.09, 0.225, 0.03), Vector3(-0.102, 0.1, -0.012), 0.04, 0.018, Vector3.LEFT])
			nape.call(0.04, 0.05)
		"part":
			for z in [-0.05, 0.0, 0.05]:
				out.append([Vector3(-0.03, 0.257, z), Vector3(0.104, 0.152, z - 0.03), 0.042, 0.022, up, Vector3(0, 0.03, 0)])
			for z in [-0.03, 0.04]:
				out.append([Vector3(-0.03, 0.255, z), Vector3(-0.103, 0.165, z - 0.02), 0.04, 0.02, up, Vector3(0, 0.014, 0)])
			out.append([Vector3(-0.03, 0.25, -0.06), Vector3(0.07, 0.2, -0.113), 0.036, 0.022, up, Vector3(0, 0.02, -0.01)])
			sides.call(0.13, -0.03)
			nape.call(0.08, 0.04)
		"flop":
			var tips := [Vector3(0.1, 0.14, -0.07), Vector3(0.084, 0.15, -0.106), Vector3(0.05, 0.166, -0.118)]
			for i in 3:
				out.append([Vector3(-0.05, 0.258, 0.04 - i * 0.04), tips[i], 0.046, 0.028, up, Vector3(0, 0.04, -0.01)])
			out.append([Vector3(-0.05, 0.25, 0.0), Vector3(-0.1, 0.17, -0.03), 0.04, 0.018, Vector3.LEFT])
			sides.call(0.13, -0.02)
			nape.call(0.07, 0.042)
		"tall":
			for i in [-2, -1, 0, 1, 2]:
				out.append([Vector3(i * 0.036, 0.222, -0.09), Vector3(i * 0.03, 0.2 - absf(i) * 0.01, 0.136), 0.034, 0.03, up, Vector3(0, 0.07 - absf(i) * 0.008, 0)])
			for side in [-1.0, 1.0]:
				out.append([Vector3(0.096 * side, 0.2, -0.03), Vector3(0.088 * side, 0.15, 0.104), 0.04, 0.016, Vector3(side, 0, 0)])
			nape.call(0.085, 0.036)
		"long":
			for i in [-2, -1, 0, 1, 2]:
				out.append([Vector3(i * 0.04, 0.225, 0.088), Vector3(i * 0.056, -0.2 - (absi(i) % 2) * 0.05, 0.13), 0.05, 0.026, Vector3.BACK])
			for side in [-1.0, 1.0]:
				out.append([Vector3(0.05 * side, 0.252, -0.03), Vector3(0.1 * side, 0.01 + 0.03 * side, -0.05), 0.042, 0.02, Vector3(side, 0, 0), Vector3(0.022 * side, 0, 0)])
				out.append([Vector3(0.04 * side, 0.256, 0.03), Vector3(0.106 * side, 0.03, 0.03), 0.05, 0.02, Vector3(side, 0, 0), Vector3(0.02 * side, 0.02, 0)])
		"bob":
			for side in [-1.0, 1.0]:
				for z in [-0.03, 0.03, 0.085]:
					out.append([Vector3(0.05 * side, 0.254, z * 0.5), Vector3(0.108 * side, 0.04 - z * 0.2, z - 0.035), 0.05, 0.024, Vector3(side, 0, 0), Vector3(0.024 * side, 0.01, 0)])
			for i in [-1, 0, 1]:
				out.append([Vector3(i * 0.04, 0.252, -0.03), Vector3(i * 0.046, 0.172 + absf(i) * 0.008, -0.113), 0.04, 0.02, Vector3.FORWARD, Vector3(0, 0, -0.012)])
			nape.call(0.035, 0.05)
		"tail":
			for i in [-1, 0, 1]:
				out.append([Vector3(i * 0.046, 0.224, -0.088), Vector3(i * 0.03, 0.22, 0.112), 0.044, 0.024, up, Vector3(0, 0.045, 0)])
			sides.call(0.14, 0.03)
			out.append([Vector3(0, 0.215, 0.105), Vector3(0.012, -0.09, 0.2), 0.05, 0.04, Vector3.BACK, Vector3(0, 0, 0.03)])
			out.append([Vector3(0.016, 0.2, 0.11), Vector3(0.03, -0.17, 0.185), 0.03, 0.03, Vector3.BACK, Vector3(0, 0, 0.03)])
		"braid":
			var tips := [Vector3(-0.09, 0.16, -0.07), Vector3(-0.05, 0.178, -0.108), Vector3(0.0, 0.192, -0.114)]
			for i in 3:
				out.append([Vector3(0.04, 0.256, 0.02 - i * 0.03), tips[i], 0.04, 0.022, up, Vector3(0, 0.028, -0.014)])
			sides.call(0.12, 0.0)
			nape.call(0.11, 0.03)
		"bun":
			for i in [-1, 0, 1]:
				out.append([Vector3(i * 0.046, 0.224, -0.088), Vector3(i * 0.026, 0.235, 0.09), 0.044, 0.022, up, Vector3(0, 0.04, 0)])
			sides.call(0.15, 0.04)
			nape.call(0.12, 0.03)
		"puffs":
			for i in [-1, 0, 1]:
				out.append([Vector3(i * 0.046, 0.224, -0.088), Vector3(i * 0.04, 0.2, 0.105), 0.044, 0.022, up, Vector3(0, 0.045, 0)])
			sides.call(0.15, 0.05)
	return out


## Hair is the part of a person the player sees most, so every cut has
## its own outline. It is built in thick bunches that stand off the head,
## never a cap lying flat on it, and no cut is the same on both sides.
## Each bunch is [size, where, turn in degrees, sides].
const BUNCHES := {
	"crop": [[Vector3(0.05, 0.03, 0.055), Vector3(-0.04, 0.245, -0.045), Vector3(-10, 0, 14), 5], [Vector3(0.055, 0.032, 0.05), Vector3(0.04, 0.25, -0.03), Vector3(-6, 30, -10), 5], [Vector3(0.06, 0.03, 0.06), Vector3(0.0, 0.255, 0.04), Vector3(10, 10, 0), 5], [Vector3(0.03, 0.05, 0.06), Vector3(-0.098, 0.19, 0.03), Vector3(0, 0, 10), 4], [Vector3(0.028, 0.045, 0.055), Vector3(0.1, 0.195, 0.035), Vector3(0, 0, -8), 4], [Vector3(0.07, 0.05, 0.035), Vector3(0.0, 0.16, 0.108), Vector3(8, 0, 0), 5]],
	"fringe": [[Vector3(0.04, 0.075, 0.06), Vector3(-0.108, 0.165, 0.01), Vector3(0, 0, 10), 5], [Vector3(0.036, 0.06, 0.055), Vector3(0.11, 0.18, 0.015), Vector3(0, 0, -14), 5], [Vector3(0.08, 0.045, 0.075), Vector3(-0.02, 0.26, 0.0), Vector3(0, 20, 6), 6], [Vector3(0.08, 0.08, 0.045), Vector3(0.01, 0.15, 0.115), Vector3(10, 0, 4), 5], [Vector3(0.05, 0.05, 0.05), Vector3(0.07, 0.235, 0.06), Vector3(0, 0, -20), 5]],
	"puffs": [[Vector3(0.075, 0.04, 0.07), Vector3(-0.01, 0.258, -0.01), Vector3(-6, 0, 5), 6], [Vector3(0.05, 0.04, 0.05), Vector3(0.05, 0.25, 0.05), Vector3(0, 30, -10), 5], [Vector3(0.035, 0.05, 0.05), Vector3(-0.1, 0.2, 0.02), Vector3(0, 0, 12), 5]],
	"braid": [[Vector3(0.04, 0.07, 0.055), Vector3(-0.108, 0.17, 0.0), Vector3(0, 0, 8), 5], [Vector3(0.042, 0.085, 0.055), Vector3(0.11, 0.155, 0.005), Vector3(0, 0, -10), 5], [Vector3(0.085, 0.045, 0.08), Vector3(0.01, 0.262, 0.01), Vector3(0, 15, -5), 6], [Vector3(0.07, 0.06, 0.05), Vector3(0.0, 0.2, 0.11), Vector3(14, 0, 0), 5]],
	"flop": [[Vector3(0.09, 0.05, 0.08), Vector3(-0.02, 0.262, -0.005), Vector3(-8, 10, 12), 6], [Vector3(0.045, 0.075, 0.06), Vector3(-0.112, 0.175, 0.0), Vector3(0, 0, 14), 5], [Vector3(0.038, 0.055, 0.055), Vector3(0.108, 0.2, 0.02), Vector3(0, 0, -10), 5], [Vector3(0.08, 0.075, 0.045), Vector3(0.0, 0.15, 0.112), Vector3(8, 0, -5), 5]],
	"bun": [[Vector3(0.036, 0.06, 0.06), Vector3(-0.104, 0.195, 0.02), Vector3(0, 0, 12), 5], [Vector3(0.036, 0.055, 0.06), Vector3(0.104, 0.2, 0.025), Vector3(0, 0, -12), 5], [Vector3(0.08, 0.04, 0.075), Vector3(0.0, 0.258, -0.01), Vector3(-10, 0, 4), 6], [Vector3(0.075, 0.06, 0.045), Vector3(0.0, 0.17, 0.11), Vector3(12, 0, 0), 5]],
	"part": [[Vector3(0.075, 0.045, 0.085), Vector3(-0.045, 0.258, -0.02), Vector3(-6, 0, 22), 6], [Vector3(0.05, 0.04, 0.075), Vector3(0.06, 0.25, -0.01), Vector3(-4, 0, -28), 5], [Vector3(0.036, 0.06, 0.06), Vector3(-0.108, 0.19, 0.01), Vector3(0, 0, 10), 5], [Vector3(0.03, 0.045, 0.055), Vector3(0.104, 0.2, 0.02), Vector3(0, 0, -8), 4], [Vector3(0.075, 0.06, 0.04), Vector3(0.0, 0.17, 0.11), Vector3(10, 0, 0), 5]],
	"tall": [[Vector3(0.085, 0.05, 0.075), Vector3(-0.015, 0.268, -0.045), Vector3(-18, 0, 10), 6], [Vector3(0.075, 0.045, 0.08), Vector3(0.02, 0.272, 0.03), Vector3(10, 24, 6), 6], [Vector3(0.05, 0.04, 0.06), Vector3(0.06, 0.25, -0.06), Vector3(-30, -20, -14), 5], [Vector3(0.028, 0.04, 0.05), Vector3(-0.1, 0.2, 0.03), Vector3(0, 0, 8), 4], [Vector3(0.026, 0.04, 0.05), Vector3(0.1, 0.205, 0.03), Vector3(0, 0, -8), 4], [Vector3(0.07, 0.05, 0.04), Vector3(0.0, 0.19, 0.108), Vector3(14, 0, 0), 5]],
	"long": [[Vector3(0.085, 0.045, 0.08), Vector3(0.015, 0.26, 0.0), Vector3(-4, 0, -8), 6], [Vector3(0.05, 0.04, 0.06), Vector3(-0.06, 0.245, -0.04), Vector3(-10, 0, 24), 5], [Vector3(0.045, 0.08, 0.06), Vector3(-0.108, 0.16, 0.0), Vector3(0, 0, 8), 5], [Vector3(0.042, 0.075, 0.06), Vector3(0.11, 0.165, 0.005), Vector3(0, 0, -8), 5]],
}


func _hair(body: Body, cut: String, c: Dictionary) -> void:
	var hair: Color = c.hair
	var deep := hair.darkened(0.22)
	var on := {B.HEAD: 1.0}
	var tail := {B.TAIL: 1.0}
	# Under the bunches, a close layer so no scalp shows between them.
	body.loft([[0.19, 0.1, 0.1, deep, on, 0.03], [0.22, 0.096, 0.104, deep, on, 0.006], [0.248, 0.06, 0.068, deep, on, 0.008]], Body.SKULL)
	body.loft([[0.06, 0.085, 0.075, deep, on, 0.028], [0.12, 0.1, 0.1, deep, on, 0.008], [0.2, 0.1, 0.102, deep, on, 0.004]], Body.NAPE)
	var count := 0
	for bunch in BUNCHES.get(cut, BUNCHES["crop"]):
		body.lump(bunch[0] * 1.22, bunch[1] * Vector3(1.04, 1.0, 1.04) + Vector3(0, 0.006, 0.004), hair if count % 3 != 2 else deep.lerp(hair, 0.5), on, bunch[3], bunch[2])
		count += 1
	match cut:
		"fringe":
			for i in 3:
				var across := (float(i) - 1.0) * 0.055 + 0.01
				body.point(0.034, 0.06 + 0.016 * (i % 2), Vector3(across, 0.236, -0.092), hair, on, Vector3(172, 0, across * 260.0), 3)
		"puffs":
			# Two low puffs behind the ears, one fuller and lower than the other.
			body.lump(Vector3(0.07, 0.066, 0.064), Vector3(-0.118, 0.105, 0.085), hair, on, 7, Vector3(8, 0, 34))
			body.lump(Vector3(0.058, 0.056, 0.056), Vector3(0.112, 0.128, 0.08), hair, on, 6, Vector3(-6, 20, -30))
			for side in [-1.0, 1.0]:
				body.lump(Vector3.ONE * 0.02, Vector3(0.094 * side, 0.135 + 0.012 * side, 0.06), c.trim, on, 4)
		"braid":
			for i in 2:
				body.point(0.036, 0.055 + 0.02 * i, Vector3(-0.04 + i * 0.075, 0.236, -0.092), hair, on, Vector3(172, 0, -14.0 + i * 30.0), 3)
			for i in 5:
				body.lump(Vector3(0.05, 0.05, 0.046) * (1.0 - i * 0.08), Vector3(0.012 * (i % 2), 0.02 - i * 0.07, 0.125 + i * 0.008), hair if i % 2 == 0 else deep.lerp(hair, 0.5), tail if i > 0 else on, 4, Vector3(0, 45.0 * (i % 2), 8.0 * (i % 2)))
			body.lump(Vector3.ONE * 0.026, Vector3(0, -0.33, 0.165), c.trim, tail, 4)
		"flop":
			# Swept across one eye in two heavy locks.
			body.lump(Vector3(0.06, 0.036, 0.046), Vector3(-0.04, 0.228, -0.088), hair, on, 5, Vector3(0, 0, -24))
			body.lump(Vector3(0.056, 0.04, 0.04), Vector3(0.02, 0.204, -0.1), hair, on, 5, Vector3(0, 0, -36))
			body.point(0.038, 0.085, Vector3(0.062, 0.202, -0.098), hair, on, Vector3(180, 0, 18), 3)
		"bun":
			body.lump(Vector3(0.075, 0.07, 0.072), Vector3(0.02, 0.325, 0.05), hair, on, 6, Vector3(0, 0, -12))
			body.lump(Vector3(0.04, 0.035, 0.04), Vector3(-0.03, 0.365, 0.03), hair, on, 5, Vector3(0, 0, 30))
			body.loft([[0.268, 0.05, 0.05, c.trim, on, 0.045, 0.014], [0.288, 0.05, 0.05, c.trim, on, 0.046, 0.016]], Body.ring(5))
		"part":
			body.point(0.036, 0.06, Vector3(-0.07, 0.24, -0.085), hair, on, Vector3(165, 0, -30), 3)
		"tall":
			body.point(0.034, 0.07, Vector3(0.05, 0.25, -0.085), hair, on, Vector3(-62, -24, 0), 3)
		"long":
			# Long hair falls in separate heavy locks, each a different length.
			var locks := [[-0.085, 0.1, -0.24, 0.05], [-0.03, 0.125, -0.3, 0.055], [0.03, 0.128, -0.26, 0.05], [0.085, 0.105, -0.2, 0.048], [-0.118, 0.02, -0.16, 0.04], [0.118, 0.025, -0.1, 0.036]]
			for lock in locks:
				body.loft([[lock[2], 0.012, 0.014, hair, tail, lock[1] + 0.012, lock[0] * 1.05], [lock[2] * 0.55, lock[3] * 0.8, lock[3] * 0.62, hair, tail, lock[1] + 0.008, lock[0] * 1.04], [0.0, lock[3], lock[3] * 0.7, hair, {B.TAIL: 0.5, B.HEAD: 0.5}, lock[1], lock[0]], [0.15, lock[3] * 0.8, lock[3] * 0.6, hair, on, lock[1] - 0.02, lock[0] * 0.9]], Body.ring(4, PI / 4.0))
			body.lump(Vector3(0.05, 0.03, 0.034), Vector3(-0.05, 0.232, -0.088), hair, on, 5, Vector3(0, 0, 24))
			body.lump(Vector3(0.04, 0.028, 0.032), Vector3(0.06, 0.228, -0.088), hair, on, 5, Vector3(0, 0, -28))


## The one thing each person wears or carries that nobody else does.
func _extra(body: Body, extra: String, c: Dictionary, front: float, back: float, shoulder_y: float, neck_y: float, hip_y: float, shoulders: float) -> void:
	var on := {B.CHEST: 1.0}
	var swing := {B.PACK: 1.0}
	match extra:
		"headphones":
			body.box(Vector3(0.17, 0.024, 0.024), Vector3(0, neck_y + 0.02, 0.075), c.ink, on)
			for side in [-1.0, 1.0]:
				body.lump(Vector3(0.036, 0.054, 0.048), Vector3(0.092 * side, neck_y + 0.005, -0.02), c.belt, on, 6)
				body.box(Vector3(0.014, 0.05, 0.044), Vector3(0.126 * side, neck_y + 0.005, -0.02), c.trim, on)
		"satchel":
			if body.soft and not body.torso_rings.is_empty():
				var n: int = body.torso_rings.size()
				var strap := [[n-6,.0,.14],[n-5,.10,.28],[n-4,.30,.49],[n-3,.54,.73],[n-2,.72,.91],[n-1,.75,1.0]]
				body.sewn_panel(strap, c.hide, .010)
				body.sewn_panel(strap, c.hide, .010, true)
			else:
				body.box(Vector3(shoulders * 2.5, 0.036, 0.012), Vector3(0, shoulder_y - 0.17, front - 0.004), c.hide, on, Vector3(0, 0, -52))
				body.box(Vector3(shoulders * 2.5, 0.036, 0.012), Vector3(0, shoulder_y - 0.17, back + 0.002), c.hide, on, Vector3(0, 0, 52))
			var bag := Vector3(-shoulders - 0.04, hip_y + 0.0, 0.0)
			body.box(Vector3(0.09, 0.22, 0.28), bag, c.hide, swing)
			body.box(Vector3(0.098, 0.1, 0.29), bag + Vector3(0, 0.065, 0), (c.hide as Color).darkened(0.35), swing)
			body.box(Vector3(0.106, 0.036, 0.046), bag + Vector3(0, 0.01, 0), c.brass, swing)
		"pack":
			# Worn off one shoulder, so it hangs crooked.
			var hung := Transform3D(Basis(Vector3.BACK, 0.14), Vector3(0.03, shoulder_y - 0.4, back + 0.08))
			body.loft([[0.0, 0.23, 0.105, c.trim, swing], [0.27, 0.25, 0.13, c.trim, swing], [0.44, 0.19, 0.085, c.trim, swing]], Body.ring(4, PI / 4.0), hung)
			body.box(Vector3(0.2, 0.13, 0.05), Vector3(0.02, shoulder_y - 0.28, back + 0.17), c.rib, swing, Vector3(0, 0, 8))
			if body.soft and not body.torso_rings.is_empty():
				var n: int = body.torso_rings.size()
				body.sewn_panel([[n-5,.76,.97],[n-4,.76,.97],[n-3,.76,.97],[n-2,.76,.97],[n-1,.70,.98]], c.rib, .010)
			else:
				body.box(Vector3(0.04, 0.36, 0.014), Vector3(0.11, shoulder_y - 0.13, front - 0.004), c.rib, on)
		"scarf":
			body.loft([[neck_y - 0.02, 0.092, 0.084, c.trim, on], [neck_y + 0.06, 0.1, 0.092, c.trim, on]], Body.ring(6, PI / 6.0))
			body.box(Vector3(0.085, 0.34, 0.026), Vector3(0.05, neck_y - 0.17, back + 0.012), c.trim, {B.TAIL: 1.0}, Vector3(-4, 0, 5))
			body.box(Vector3(0.078, 0.2, 0.026), Vector3(-0.05, neck_y - 0.1, front - 0.006), c.trim, on, Vector3(4, 0, 6))


static func _through(table: Array, t: float) -> float:
	var f := fposmod(t, 1.0) * 10.0
	var i := mini(int(f), 9)
	var u := f - float(i)
	u = u * u * (3.0 - 2.0 * u)
	return deg_to_rad(lerpf(table[i], table[i + 1], u))


func _put(bone: int, turn: Vector3, shift := Vector3.ZERO) -> void:
	_skeleton.set_bone_pose_rotation(bone, Quaternion.from_euler(turn))
	_skeleton.set_bone_pose_position(bone, _rest[bone] + shift)


func _process(delta: float) -> void:
	delta = minf(delta, 0.1)
	if delta <= 0.0:
		return
	_clock += delta
	var m := _manner
	# How it is being moved, measured from where it was a moment ago, so
	# it works the same for the player and for anyone a story walks about.
	var here := global_position
	var yaw := global_rotation.y
	if not _started:
		_started = true
		_was = here
		_yaw_was = yaw
	var local := global_transform.basis.orthonormalized().inverse() * ((here - _was) / delta) / maxf(scale.y, 0.01)
	var moved := Vector2(local.x, -local.z)
	if moved.length() > 9.0:
		moved = Vector2.ZERO
	var quick := 1.0 - exp(-10.0 * delta)
	_push = lerpf(_push, clampf((moved.y - _moved.y) / delta, -30.0, 30.0), 1.0 - exp(-6.0 * delta))
	_turn = lerpf(_turn, clampf(wrapf(yaw - _yaw_was, -PI, PI) / delta, -8.0, 8.0), 1.0 - exp(-6.0 * delta))
	_speed = lerpf(_speed, moved.length(), quick)
	_was = here
	_yaw_was = yaw
	_moved = moved

	var go := smoothstep(0.08, 0.6, _speed)
	var run := smoothstep(2.2, 3.8, _speed)
	var still := 1.0 - go
	var stride := minf(2.0 * _leg * (1.3 + 0.42 * _speed), 2.0 * _leg * 3.6) * float(m.stride)
	_phase = fposmod(_phase + _speed / stride * delta, 1.0)
	var wave := TAU * _phase
	_air = lerpf(_air, 1.0 if airborne else 0.0, 1.0 - exp(-14.0 * delta))
	# Landing: the body keeps falling for a moment after the feet stop.
	if not airborne and _air > 0.6 and _drop.y <= 0.0:
		_drop.y = 1.1
	_drop.y += (-140.0 * _drop.x - 15.0 * _drop.y) * delta
	_drop.x += _drop.y * delta

	# What they do when left alone.
	var fidget := str(m.fidget)
	var beat := fposmod((_clock + _seed * 5.0) / float(m.every), 1.0) * float(m.every) / 2.4
	var act := (smoothstep(0.0, 0.25, beat) * (1.0 - smoothstep(0.75, 1.0, beat)) if beat < 1.0 else 0.0) * still * (1.0 - _air)
	var turn_act := sin(beat * TAU) * act
	# Standing, the weight rests on one leg and then the other.
	var weight := sin(_clock * 0.45 * float(m.tempo) + _seed * 6.0) * still
	var breath := sin(_clock * 1.7 * float(m.tempo) + _seed)

	var bob := (0.022 + 0.05 * run) * float(m.bounce) * go
	var dip := maxf(_drop.x, 0.0) * 0.5 + (absf(sin(beat * PI * 3.0)) * 0.035 * act if fidget == "bounce" else 0.0)
	_crouch = lerpf(_crouch, clampf(crouch, 0.0, 1.0), 1.0 - exp(-5.0 * delta))
	dip += _crouch * _leg * 0.95
	var hips_turn := Vector3(0.0, -0.1 * float(m.twist) * cos(wave) * go, 0.05 * float(m.sway) * sin(wave) * go + 0.05 * weight * float(m.sway))
	var hips_shift := Vector3(-0.02 * float(m.sway) * sin(wave) * go + 0.03 * weight * float(m.sway), -cos(2.0 * wave) * 0.5 * bob - 0.5 * bob - dip, 0.0)
	_put(B.HIPS, hips_turn, hips_shift)

	# Leaning: into a start, back at a stop, into a turn, forward at a run.
	var lean := -clampf(_push * 0.022, -0.3, 0.3) - 0.13 * run - float(m.slouch)
	var bank := clampf(_turn * _speed * 0.035, -0.25, 0.25)
	_put(B.SPINE, Vector3(lean * 0.45, 0.06 * float(m.twist) * cos(wave) * go, -hips_turn.z * 0.9 + bank * 0.5))
	_put(B.CHEST, Vector3(lean * 0.55 + breath * 0.012, 0.2 * float(m.twist) * cos(wave) * go + (turn_act * 0.25 if fidget == "roll" else 0.0), -hips_turn.z * 0.5 + bank * 0.5))
	var look_turn := clampf(_turn * 0.18, -0.5, 0.5)
	var head_turn := Vector3(float(m.chin) - lean * 0.6 - 0.3 * _crouch, -0.16 * float(m.twist) * cos(wave) * go + look_turn, float(m.tilt) * still)
	match fidget:
		"scan":
			head_turn.y += turn_act * 0.75
		"tilt":
			head_turn.z += turn_act * 0.2
		"glance":
			head_turn.y += act * 0.45
			head_turn.x -= act * 0.08
		"roll":
			head_turn.z += turn_act * 0.2
		"adjust":
			head_turn.x -= act * 0.1
		"flick":
			head_turn.z += act * 0.16
			head_turn.y -= turn_act * 0.2
	_put(B.NECK, head_turn * 0.4)
	_put(B.HEAD, head_turn * 0.6)

	for i in 2:
		var side := -1.0 if i == 0 else 1.0
		var t := _phase + 0.5 * i
		# Legs follow the measured curves, deeper and higher at a run.
		var hip := _through(HIP, t) * go * (1.0 + 0.45 * run) * minf(float(m.stride), 1.15)
		var knee := lerpf(_through(KNEE, t), _through(KNEE_RUN, t), run) * go
		var foot := _through(ANKLE, t) * go
		# Bending both joints by the same angle lowers the hips and keeps the foot under them.
		var free := maxf(0.0, weight * side) * 0.16
		var fold := acos(clampf(1.0 - (dip + free * 0.02) / (2.0 * _leg), 0.2, 1.0)) + free
		var tuck := _air * (0.9 if i == 0 else 0.25)
		var thigh: int = B.THIGH_A + i * 3
		_put(thigh, Vector3(hip + fold + tuck - lean * 0.2, -float(m.toe) * side, float(m.stance) * side - hips_turn.z))
		_put(thigh + 1, Vector3(-(knee + 2.0 * fold + _air * (1.2 if i == 0 else 0.6)), 0, 0))
		_put(thigh + 2, Vector3(foot + fold - _air * 0.4, 0, 0))

		# Arms swing against the legs, and rest the way this person rests them.
		var swing := -cos(wave) * side * -1.0
		var rest: Array = POSES.get(str(m.pose_a if i == 0 else m.pose_b), POSES.hang)
		var hold := still * (1.0 - _air)
		var arm := Vector3(rest[0] * hold + swing * 0.4 * float(m.arm) * (1.0 + 0.6 * run) * go - lean * 0.5, rest[1] * hold * side, (lerpf(0.07, rest[2], hold) + _air * 0.8) * side)
		var elbow: float = lerpf(0.2 + (0.3 * maxf(0.0, swing) + 0.15) * go + 1.15 * run, rest[3], hold) + _air * 0.5
		var lift := float(m.shrug) + breath * 0.004
		if fidget == "roll":
			lift += sin(beat * TAU + PI * i) * 0.025 * act
		if (fidget == "adjust" and i == 0) or (fidget == "flick" and i == 1):
			arm = arm.lerp(Vector3(1.3 if fidget == "adjust" else 1.55, 0.55 * side, 0.1 * side), act)
			elbow = lerpf(elbow, 2.3, act)
		if fidget == "bounce":
			arm.x += turn_act * 0.25 * side
		if _crouch > 0.02:
			# One hand to the face, the other on a knee.
			arm = arm.lerp(Vector3(1.45, 0.6 * side, 0.1 * side) if i == 0 else Vector3(0.9, 0.2 * side, 0.15 * side), _crouch)
			elbow = lerpf(elbow, 2.35 if i == 0 else 0.5, _crouch)
		var shoulder: int = B.ARM_A + i * 3
		if aim != null and i == 1:
			# Point the casting arm at the target. The arm hangs along -Y.
			var chest := global_transform * _skeleton.get_bone_global_pose(B.CHEST)
			var toward: Vector3 = chest.basis.orthonormalized().inverse() * ((aim as Vector3) - global_transform * _skeleton.get_bone_global_pose(shoulder).origin)
			if toward.length() > 0.05:
				_skeleton.set_bone_pose_rotation(shoulder, Quaternion(Vector3.DOWN, toward.normalized()))
				_skeleton.set_bone_pose_position(shoulder, _rest[shoulder] + Vector3(0, lift, -0.02))
				_put(shoulder + 1, Vector3(0.12, 0, 0))
				continue
		# Out from the side, then forward, then turned about its own length.
		_skeleton.set_bone_pose_rotation(shoulder, Quaternion(Vector3.BACK, arm.z) * Quaternion(Vector3.RIGHT, arm.x) * Quaternion(Vector3.UP, arm.y))
		_skeleton.set_bone_pose_position(shoulder, _rest[shoulder] + Vector3(0, lift, 0))
		_put(shoulder + 1, Vector3(elbow, 0, 0))

	# Hair and bags hang, and are slow to follow.
	var trail := clampf(-_speed * 0.07 + _push * 0.03 + 0.1 * sin(2.0 * wave) * go * float(m.bounce), -0.9, 0.5)
	_tail.y += (60.0 * (trail - _tail.x) - 7.0 * _tail.y) * delta
	_tail.x += _tail.y * delta
	_tail_side.y += (60.0 * (-_turn * 0.07 - hips_turn.z - _tail_side.x) - 7.0 * _tail_side.y) * delta
	_tail_side.x += _tail_side.y * delta
	_put(B.TAIL, Vector3(_tail.x - head_turn.x, 0, _tail_side.x - head_turn.z))
	_put(B.PACK, Vector3(_tail.x * 0.25, 0, _tail_side.x * 0.5))

	_face(delta, act, turn_act, fidget, head_turn)
	var material := _hand_glow.material_override as StandardMaterial3D
	material.albedo_color = Color(charge_colour, 0.75 * charge if aim != null else 0.0)


## Eyes: they blink, dart, follow what the head is doing and show a mood.
func _face(delta: float, act: float, turn_act: float, fidget: String, head_turn: Vector3) -> void:
	var m := _manner
	var feeling: Array = MOODS.get("focus" if aim != null and mood == "" else mood, MOODS[""])
	var blinking := _clock >= _blink_at
	if _clock >= _blink_at + 0.13:
		_blink_at = _clock + 1.6 + fposmod(_clock * 7.31 + _seed * 9.0, 1.0) * 4.0
	if _clock > _dart_at:
		_dart_at = _clock + 0.6 + fposmod(_clock * 3.77 + _seed, 1.0) * 2.2
		_dart = Vector2(fposmod(_clock * 5.13 + _seed, 1.0) - 0.5, fposmod(_clock * 2.71, 1.0) - 0.5) * 1.1
	var want := _dart + Vector2(head_turn.y * -1.2, float(m.look))
	if fidget == "scan":
		want.x -= turn_act * 1.3
	if fidget == "glance":
		want = want.lerp(Vector2(-0.9, -0.5), act)
	var target: Variant = aim if aim != null else gaze
	if target != null:
		var head := global_transform * _skeleton.get_bone_global_pose(B.HEAD)
		var toward := head.basis.orthonormalized().inverse() * ((target as Vector3) - head.origin)
		want = Vector2(clampf(toward.x / maxf(-toward.z, 0.3), -1.0, 1.0), clampf((toward.y - 0.12) / maxf(-toward.z, 0.3), -1.0, 1.0))
	_eyes = _eyes.lerp(want.clampf(-1.0, 1.0), 1.0 - exp(-22.0 * delta))
	var closed := 1.0 if blinking else clampf(float(m.lid) + float(feeling[0]) + maxf(-_eyes.y, 0.0) * 0.25, -0.3, 0.85)
	var raise := float(m.brow) + float(feeling[1]) + (act * 0.6 if fidget in ["bounce", "flick"] else 0.0)
	var draw := float(feeling[2]) - float(m.worry)
	for i in 2:
		var side := -1.0 if i == 0 else 1.0
		# A blink draws the dot back into the head for a moment.
		_put(B.EYE_A + i, Vector3.ZERO, Vector3(_eyes.x * 0.004, _eyes.y * 0.0025 - maxf(closed, 0.0) * 0.002, 0.014 if blinking else 0.0) * _head_size)
		_put(B.LID_A + i, Vector3.ZERO, Vector3(0, -closed * _eye_tall * 2.0, 0) * _head_size)
		_put(B.BROW_A + i, Vector3(0, 0, draw * 0.38 * side), Vector3(0, raise * 0.005 - closed * 0.002, 0) * _head_size)
