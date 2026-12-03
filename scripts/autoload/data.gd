extends Node
## Loads all game content from res://data. Content is data-driven so the game
## can be updated (new fighters, chapters, lines) without touching engine code.

var config := {}
var fighters := {}
var characters := {}
var chapters := []
var sparring := []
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
	if characters.has(id):
		return characters[id].get("name", id)
	if fighters.has(id):
		return fighters[id].get("name", id)
	return id.capitalize()

func speaker_color(id: String) -> Color:
	if characters.has(id) and characters[id].has("color"):
		return Color(characters[id]["color"])
	return Art.C_GOLD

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
