extends RefCounted
## Every word on the screen comes through here, out of the `strings` rule.
##
## The five strings older quizzes set keep their %d marks. The newer ones
## have names in braces, such as {n}. A child that sets only the five gets a
## game with those words and pictures on the buttons, never English ones.

const Words := preload("words.gd")
## What stands in for one of the five when it is missing or its marks are wrong.
const BARE := {"question": "%d / %d", "points": "%d", "streak": "×%d", "result": "%d / %d", "again": "%d"}
const MARKS := {"question": 2, "points": 1, "streak": 1, "result": 2, "again": 1}

var table := {}
var complete := true            # has every word the tour needs


func read(rule: Variant) -> void:
	table = {}
	complete = true
	var from: Dictionary = rule if rule is Dictionary else Words.ALL
	for key: Variant in from:
		if (key is String or key is StringName) and (from[key] is String or from[key] is StringName):
			table[str(key)] = str(from[key])
	for key: String in BARE:
		if _count(table.get(key, "")) != MARKS[key]:
			table[key] = BARE[key]
	for key: String in Words.ALL:
		if not table.has(key):
			complete = false


## How many numbers a string takes, or -1 when it has a mark that isn't %d.
static func _count(value: String) -> int:
	var plain := value.replace("%%", "")
	var n := plain.count("%d")
	return n if plain.count("%") == n else -1


func has(key: String) -> bool:
	return table.get(key, "") != ""


## A word or sentence with its {names} filled in; "" when nobody gave it.
func say(key: String, values := {}) -> String:
	var out: String = table.get(key, "")
	for name: String in values:
		out = out.replace("{" + name + "}", str(values[name]))
	return out


## The same, for one or many: `key` + ".one" when n is one, if there is such
## a string. {n} is n.
func many(key: String, n: int, values := {}) -> String:
	var all := values.duplicate()
	if not all.has("n"):
		all.n = num(n)
	var one := key + ".one"
	return say(one if str(absi(n)) in say("one").split(" ") and has(one) else key, all)


## One of the five old strings, with its numbers.
func old(key: String, numbers: Array) -> String:
	var out: String = table[key].replace("%%", "\u0001")
	for n: int in numbers:
		var at := out.find("%d")
		out = out.left(at) + num(n) + out.substr(at + 2)
	return out.replace("\u0001", "%")


## 12345 as this language writes it. Years go through str() instead.
func num(n: int) -> String:
	var digits := str(absi(n))
	var out := ""
	for i in digits.length():
		if i > 0 and (digits.length() - i) % 3 == 0:
			out += table.get("group", "\u00a0")
		out += digits[i]
	return ("−" if n < 0 else "") + out
