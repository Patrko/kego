extends Node
## Loads all game content from res://data. Content is data-driven so the game
## can be updated (new fighters, chapters, lines) without touching engine code.

var config := {}
var fighters := {}
var characters := {}
var chapters := []
var sparring := []
var sides := []
var _looks := {}
var _story_cache := {}
var errors := []

var _speaker_re := RegEx.new()

func _ready() -> void:
	_speaker_re.compile("^([a-z_0-9]+)(\\(([a-z]+)\\))?:\\s*(.*)$")
	reload()

func reload() -> void:
	errors.clear()
	_looks.clear()
	_story_cache.clear()
	config = _load_json("res://data/config.json", {})
	fighters = _load_json("res://data/fighters.json", {})
	characters = _load_json("res://data/characters.json", {})
	var ch = _load_json("res://data/chapters.json", {})
	chapters = ch.get("chapters", [])
	sparring = ch.get("sparring", [])
	sides = ch.get("side", [])

func _load_json(path: String, fallback):
	if not FileAccess.file_exists(path):
		errors.append("Missing " + path)
		return fallback
	var f := FileAccess.open(path, FileAccess.READ)
	var parsed = JSON.parse_string(f.get_as_text())
	if parsed == null:
		errors.append("Bad JSON in " + path)
		return fallback
	return parsed

func fighter(id: String) -> Dictionary:
	return fighters.get(id, {})

## Prepared (color-converted) look for a fighter or character id.
func look(id: String) -> Dictionary:
	if id == "kego":
		var g: Dictionary = Game.gear_now()
		if not g.is_empty() and g["id"] != "classic":
			var key: String = "kego|" + String(g["id"])
			if not _looks.has(key):
				var raw0: Dictionary = fighters["kego"].get("look", {}).duplicate()
				raw0["gloves"] = g["gloves"]
				raw0["shorts"] = g["shorts"]
				_looks[key] = Art.prepare_look(raw0)
			return _looks[key]
	if _looks.has(id):
		return _looks[id]
	var raw := {}
	if fighters.has(id):
		raw = fighters[id].get("look", {})
	elif characters.has(id):
		var c: Dictionary = characters[id]
		if c.has("look"):
			raw = c["look"]
		elif c.has("look_of"):
			return look(c["look_of"])
	var L := Art.prepare_look(raw)
	_looks[id] = L
	return L

func speaker_name(id: String) -> String:
	if Art.lang == "ar":
		var src: Dictionary = characters.get(id, fighters.get(id, {}))
		if src.has("name_ar"):
			return src["name_ar"]
	if characters.has(id):
		return characters[id].get("name", id)
	if fighters.has(id):
		return fighters[id].get("name", id)
	return id.capitalize()

func speaker_color(id: String) -> Color:
	if characters.has(id) and characters[id].has("color"):
		return Color(characters[id]["color"])
	return Art.C_GOLD

## Story commands with text in the current language. Same length and order as story(),
## so saved positions work in any language. Missing translation file = English.
func story_tr(file: String) -> Array:
	var base := story(file)
	if Art.lang == "en":
		return base
	var key := Art.lang + "/" + file
	if _story_cache.has(key):
		return _story_cache[key]
	var tr := translation(file, Art.lang)
	if tr.is_empty():
		return base
	var out := []
	var si := 0
	var oi := 0
	var ti := 0
	for c in base:
		var d: Dictionary = c.duplicate(true)
		if d["type"] == "say" and si < tr["say"].size():
			d["text"] = tr["say"][si][1]
			si += 1
		elif d["type"] == "cmd" and d["cmd"] in ["title", "chapter"] and ti < tr["head"].size():
			d["rest"] = tr["head"][ti]
			ti += 1
		elif d["type"] == "cmd" and d["cmd"] == "choice":
			for o in d.get("options", []):
				if oi < tr["opt"].size():
					o["text"] = tr["opt"][oi]
					oi += 1
		out.append(d)
	_story_cache[key] = out
	return out

## Reads data/story/<lang>/<file>: say lines, "> option" lines and @title/@chapter lines, in story order.
func translation(file: String, lang: String) -> Dictionary:
	var path := "res://data/story/%s/%s" % [lang, file]
	if not FileAccess.file_exists(path):
		return {}
	var res := {"say": [], "opt": [], "head": []}
	for raw in FileAccess.open(path, FileAccess.READ).get_as_text().split("\n"):
		var line := raw.strip_edges()
		if line == "" or line.begins_with("//"):
			continue
		if line.begins_with("@"):
			var sp := line.find(" ")
			res["head"].append(line.substr(sp + 1).strip_edges() if sp > 0 else "")
		elif line.begins_with(">"):
			res["opt"].append(line.substr(1).strip_edges())
		else:
			var m := _speaker_re.search(line)
			if m:
				res["say"].append([m.get_string(1), m.get_string(4)])
			else:
				res["say"].append(["narrator", line])
	return res

## Parses a story script file into a list of command dictionaries.
## Format: see data/story/README.md
func story(file: String) -> Array:
	if _story_cache.has(file):
		return _story_cache[file]
	var path := "res://data/story/" + file
	var cmds := []
	if not FileAccess.file_exists(path):
		errors.append("Missing story " + path)
		return cmds
	var text := FileAccess.open(path, FileAccess.READ).get_as_text()
	var line_no := 0
	for raw in text.split("\n"):
		line_no += 1
		var line := raw.strip_edges()
		if line == "" or line.begins_with("//"):
			continue
		if line.begins_with("@"):
			var body := line.substr(1)
			var sp := body.find(" ")
			var cmd := body if sp < 0 else body.substr(0, sp)
			var rest := "" if sp < 0 else body.substr(sp + 1).strip_edges()
			cmds.append({"type": "cmd", "cmd": cmd, "rest": rest, "args": rest.split(" ", false), "line": line_no})
		elif line.begins_with(">"):
			var opt := line.substr(1).strip_edges()
			var parts := opt.split("|")
			var c = cmds.back() if cmds.size() > 0 else null
			if c != null and c["type"] == "cmd" and c["cmd"] == "choice":
				if not c.has("options"):
					c["options"] = []
				c["options"].append({"text": parts[0].strip_edges(), "label": parts[1].strip_edges() if parts.size() > 1 else ""})
			else:
				errors.append("%s:%d option without @choice" % [file, line_no])
		else:
			var m := _speaker_re.search(line)
			if m:
				cmds.append({"type": "say", "who": m.get_string(1), "expr": m.get_string(3) if m.get_string(3) != "" else "normal", "text": m.get_string(4), "line": line_no})
			else:
				cmds.append({"type": "say", "who": "narrator", "expr": "normal", "text": line, "line": line_no})
	_story_cache[file] = cmds
	return cmds
