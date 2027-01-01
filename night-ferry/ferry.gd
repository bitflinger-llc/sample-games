extends RefCounted
## The story's rules, without any screen: where the reader is, what they have
## found, and what each scene says and offers. The stage shows it; a test can
## walk it. Everything here comes from the `story.*` rules, so a game built on
## this one can tell a different story with no code.
##
## A scene: `place`, `who` speaks (empty for the teller), `says`, and then
## `next` (a scene), `choices`, `branch`, `end_chapter` (the next chapter's
## first scene) or `ending` (a title, with an `ending_id`). More it may have:
##   lines    [[condition, words], ...]: the first that holds replaces `says`
##   choices  [words, scene] pairs, or {text, go, if, set, add, clue}
##   branch   [[condition, scene], ...]: goes on at once to the first that
##            holds ("" always holds)
##   set, add flags to set or add to when the scene comes up; clue, a clue
##   chapter  the chapter this scene begins
##   people, props   who and what the picture shows
## A condition: `name`, `!name`, `name>=2`, `name<2`, `clue:id`, `clues>=3`,
## joined by ` and ` and ` or ` (`and` binds first).

var scenes: Dictionary = {}
var start := ""
var chapters: Array = []
var clue_words: Dictionary = {}
var endings: Array = []

# This reading.
var scene := ""
var flags := {}
var clues: Array = []
var log: Array = []          # [who, words], oldest first, the last LOG_KEEP
var chapter := 0
var classic := false
var finished := false

# Across readings: kept when the reader starts again.
var read := {}               # scene -> true
var found := {}              # ending id -> true
var reached := {}            # chapter number (as text) -> the reading at its start

const LOG_KEEP := 80
const CLASSIC_START := "k_quay"


func _init(rules: Dictionary) -> void:
	scenes = rules.get("scenes", {})
	start = str(rules.get("start", ""))
	chapters = rules.get("chapters", [])
	clue_words = rules.get("clues", {})
	endings = rules.get("endings", [])


func facts(name := "") -> Dictionary:
	return scenes.get(scene if name == "" else name, {})


## A new reading from the first scene (or the first crossing, as it was).
func begin(first_crossing := false) -> void:
	flags = {}
	clues = []
	log = []
	chapter = 0
	finished = false
	classic = first_crossing
	go(CLASSIC_START if classic and scenes.has(CLASSIC_START) else start)


## Goes to a scene and applies what it sets. A scene with nothing to say
## and a `branch` goes straight on. Returns the scene it lands on.
func go(name: String) -> String:
	var guard := 0
	while guard < 32:
		guard += 1
		var f: Dictionary = scenes.get(name, {})
		if f.is_empty():
			push_warning("story: no scene named " + name)
			return scene
		scene = name
		if f.has("chapter"):
			chapter = int(f.chapter)
			reached[str(chapter)] = snapshot_reading(name)
		_apply(f)
		if says(name) == "" and f.has("branch"):
			var to := _branch(f)
			if to != "":
				name = to
				continue
		break
	_remember(scene)
	if facts().has("ending"):
		found[ending_id()] = true
		finished = true
	return scene


func _branch(f: Dictionary) -> String:
	for pair in f.get("branch", []):
		if holds(str(pair[0])):
			return str(pair[1])
	return ""


func _remember(name: String) -> void:
	var words := says(name)
	if words != "" and (log.is_empty() or log[-1][1] != words):
		log.append([str(scenes.get(name, {}).get("who", "")), words])
		if log.size() > LOG_KEEP:
			log = log.slice(log.size() - LOG_KEEP)


func ending_id(name := "") -> String:
	var f := facts(name)
	return str(f.get("ending_id", name if name != "" else scene))


func _apply(f: Dictionary) -> void:
	var set_flags: Dictionary = f.get("set", {})
	for key in set_flags:
		flags[key] = set_flags[key]
	var add_flags: Dictionary = f.get("add", {})
	for key in add_flags:
		flags[key] = int(flags.get(key, 0)) + int(add_flags[key])
	if f.has("clue"):
		find_clue(str(f.clue))


func find_clue(id: String) -> bool:
	if id == "" or id in clues:
		return false
	clues.append(id)
	return true


## Whether a condition holds for this reading.
func holds(condition: String) -> bool:
	condition = condition.strip_edges()
	if condition == "":
		return true
	for either in condition.split(" or "):
		var all := true
		for term in either.split(" and "):
			if not _term(term.strip_edges()):
				all = false
				break
		if all:
			return true
	return false


func _term(term: String) -> bool:
	if term.begins_with("!"):
		return not _term(term.substr(1))
	if term.begins_with("clue:"):
		return term.substr(5) in clues
	for op in [">=", "<=", ">", "<", "=="]:
		var at := term.find(op)
		if at > 0:
			var name := term.substr(0, at).strip_edges()
			var want := int(term.substr(at + op.length()))
			var have := clues.size() if name == "clues" else int(flags.get(name, 0))
			match op:
				">=": return have >= want
				"<=": return have <= want
				">": return have > want
				"<": return have < want
				_: return have == want
	var value: Variant = flags.get(term, 0)
	match typeof(value):
		TYPE_BOOL: return value
		TYPE_INT, TYPE_FLOAT: return value != 0
		TYPE_NIL: return false
		_: return str(value) != ""


## What a scene says, after its `lines`.
func says(name := "") -> String:
	var f := facts(name)
	for pair in f.get("lines", []):
		if holds(str(pair[0])):
			return str(pair[1])
	return str(f.get("says", ""))


## The choices a scene offers now: [{text, go, index}], those whose `if` holds.
func choices(name := "") -> Array:
	var out := []
	var list: Array = facts(name).get("choices", [])
	for i in list.size():
		var c: Variant = list[i]
		if c is Array:
			out.append({"text": str(c[0]), "go": str(c[1]), "index": i})
		elif c is Dictionary and holds(str(c.get("if", ""))):
			out.append({"text": str(c.get("text", "")), "go": str(c.get("go", "")), "index": i})
	return out


func choose(i: int) -> String:
	var shown := choices()
	if i < 0 or i >= shown.size():
		return scene
	var c: Variant = facts().get("choices", [])[shown[i].index]
	if c is Dictionary:
		_apply(c)
	return go(shown[i].go)


## What reading on does: the next scene, or "" when there is a choice to make
## or the reading is over.
func onward() -> String:
	var f := facts()
	if f.has("next"):
		return str(f.next)
	if f.has("branch"):
		return _branch(f)
	if f.has("end_chapter"):
		return str(f.end_chapter)
	return ""


func read_on() -> String:
	var to := onward()
	return scene if to == "" else go(to)


func chapter_title(n: int) -> String:
	for c in chapters:
		if int(c.get("n", 0)) == n:
			return str(c.get("title", ""))
	return ""


func endings_total(with_classic := true) -> int:
	var n := 0
	for e in endings:
		if with_classic or not e.get("classic", false):
			n += 1
	return n


func found_count() -> int:
	var n := 0
	for e in endings:
		if found.has(str(e.id)):
			n += 1
	return n


# --- Saving ------------------------------------------------------------------

func snapshot_reading(at := "") -> Dictionary:
	return {"scene": at if at != "" else scene, "flags": flags.duplicate(true), "clues": clues.duplicate(),
		"chapter": chapter, "classic": classic, "finished": finished, "log": log.duplicate(true)}


func restore_reading(saved: Dictionary) -> bool:
	if not saved.get("scene") is String or not scenes.has(saved.scene):
		return false
	if not saved.get("flags", {}) is Dictionary or not saved.get("clues", []) is Array:
		return false
	scene = saved.scene
	flags = (saved.get("flags", {}) as Dictionary).duplicate(true)
	clues = []
	for id in saved.get("clues", []):
		if str(id) in clue_words:
			clues.append(str(id))
	chapter = int(saved.get("chapter", 0))
	classic = bool(saved.get("classic", false))
	finished = bool(saved.get("finished", false))
	log = []
	for line in saved.get("log", []):
		if line is Array and line.size() == 2:
			log.append([str(line[0]), str(line[1])])
	return true


func snapshot() -> Dictionary:
	var keep_reached := {}
	for n in reached:
		keep_reached[n] = reached[n]
	return {"reading": snapshot_reading(), "read": read.keys(), "found": found.keys(), "reached": keep_reached}


## Takes a save back. False when it can't be used; the reader starts anew.
func restore(saved: Dictionary) -> bool:
	if not saved.get("reading") is Dictionary or not restore_reading(saved.reading):
		return false
	read = {}
	for name in saved.get("read", []):
		if scenes.has(str(name)):
			read[str(name)] = true
	found = {}
	for id in saved.get("found", []):
		found[str(id)] = true
	reached = {}
	var kept: Variant = saved.get("reached", {})
	if kept is Dictionary:
		for n in kept:
			if kept[n] is Dictionary and scenes.has(str(kept[n].get("scene", ""))):
				reached[str(n)] = kept[n]
	return true
