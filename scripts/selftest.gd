extends Node
## Run: godot --headless --path . -- --selftest
## Validates every story script and simulates CPU-vs-CPU fights for every fighter.

const KNOWN := ["bg", "music", "stopmusic", "show", "hide", "pose", "face", "move", "chapter", "title", "wait", "shake",
	"flash", "sfx", "flag", "unflag", "label", "goto", "if", "ifnot", "reward", "unlock", "choice", "fight", "training", "end", "credits",
	"letterbox", "anim", "stopanim", "prop", "scroll"]
const ANIMS := ["bag", "shadow", "rope", "run", "pushup", "mitts", "sweep", "lift", "carry", "cheer", "wrap", "paint", "slip", "guard", "combo", "cane", "think"]
const PROPS := ["bag", "rope", "broom", "barbell", "beam", "cane", "tape", "paint", "none"]

var problems := []
var lines_total := 0
var words_total := 0

func _ready() -> void:
	call_deferred("_run")

func _p(msg: String) -> void:
	problems.append(msg)
	print("PROBLEM: ", msg)

func _run() -> void:
	print("== KEGO SELFTEST ==")
	for e in Data.errors:
		_p(e)
	var poses := Art.POSES.keys() + ["down", "pushup", "pushup2"]
	var fight_count := 0
	var files := []
	for ch in Data.chapters:
		files.append(ch["file"])
	for s in Data.sides:
		files.append(s["file"])
	for file: String in files:
		var cmds := Data.story(file)
		var labels := []
		for c in cmds:
			if c["type"] == "cmd" and c["cmd"] == "label":
				labels.append(c["rest"])
		var has_end := false
		for c in cmds:
			var where := "%s:%d" % [file, c["line"]]
			if c["type"] == "say":
				lines_total += 1
				words_total += c["text"].split(" ", false).size()
				if c["who"] != "narrator" and not Data.characters.has(c["who"]) and not Data.fighters.has(c["who"]):
					_p(where + " unknown speaker " + c["who"])
				for chr in c["text"]:
					if not Art.has_glyph(chr):
						_p(where + " missing glyph '" + chr + "'")
				if Art.wrap(c["text"], 258).size() > 6:
					_p(where + " line too long for dialog box")
				continue
			var a: PackedStringArray = c["args"]
			match c["cmd"]:
				"bg":
					if not a[0] in Art.BACKGROUNDS:
						_p(where + " unknown bg " + a[0])
				"music":
					if not Sfx.SONGS.has(a[0]):
						_p(where + " unknown song " + a[0])
				"show":
					if not Data.characters.has(a[0]) and not Data.fighters.has(a[0]):
						_p(where + " unknown actor " + a[0])
					if a.size() > 2 and not a[2] in poses:
						_p(where + " unknown pose " + a[2])
				"pose":
					if not a[1] in poses:
						_p(where + " unknown pose " + a[1])
				"fight":
					fight_count += 1
					if not Data.fighters.has(a[0]):
						_p(where + " unknown fighter " + a[0])
				"training":
					if not a[0] in ["bag", "rope", "mitts"]:
						_p(where + " unknown training " + a[0])
				"goto":
					if not a[0] in labels:
						_p(where + " missing label " + a[0])
				"if", "ifnot":
					if not a[1] in labels:
						_p(where + " missing label " + a[1])
				"choice":
					for o in c.get("options", []):
						if not o["label"] in labels:
							_p(where + " choice label missing " + o["label"])
				"unlock":
					if a[0] == "tech" and not Game.TECH_INFO.has(a[1]):
						_p(where + " unknown technique " + a[1])
				"sfx":
					if not Sfx._sfx.has(a[0]):
						_p(where + " unknown sfx " + a[0])
				"anim":
					if a.size() < 2 or not a[1] in ANIMS:
						_p(where + " unknown anim " + str(a))
				"prop":
					if a.size() < 2 or not a[1] in PROPS:
						_p(where + " unknown prop " + str(a))
				"end", "credits":
					has_end = true
			if not c["cmd"] in KNOWN:
				_p(where + " unknown command @" + c["cmd"])
		if not has_end:
			_p(file + " has no @end")
	print("Story: %d chapters + %d side stories, %d dialogue lines, %d words, %d fights" % [Data.chapters.size(), Data.sides.size(), lines_total, words_total, fight_count])
	print("Estimated reading time: %d min" % int(words_total / 160.0 + lines_total * 1.5 / 60.0))
	# Arabic: translations must line up with the English script, line for line
	var ar_files := 0
	for file: String in files:
		var tr := Data.translation(file, "ar")
		if tr.is_empty():
			continue
		ar_files += 1
		var says := []
		var opts := 0
		var heads := 0
		for c in Data.story(file):
			if c["type"] == "say":
				says.append(c["who"])
			elif c["cmd"] in ["title", "chapter"]:
				heads += 1
			elif c["cmd"] == "choice":
				opts += c.get("options", []).size()
		if says.size() != tr["say"].size():
			_p("ar/%s: %d say lines, English has %d" % [file, tr["say"].size(), says.size()])
		else:
			for i in says.size():
				if says[i] != tr["say"][i][0]:
					_p("ar/%s: line %d speaker %s, English has %s" % [file, i + 1, tr["say"][i][0], says[i]])
					break
		if opts != tr["opt"].size():
			_p("ar/%s: %d options, English has %d" % [file, tr["opt"].size(), opts])
		if heads != tr["head"].size():
			_p("ar/%s: %d title lines, English has %d" % [file, tr["head"].size(), heads])
		Art.set_lang("ar")
		for s in tr["say"]:
			if Art.wrap(s[1], 258).size() > 4:
				_p("ar/%s: line too long: %s" % [file, s[1].substr(0, 30)])
		Art.set_lang("en")
	print("Arabic story files: %d / %d" % [ar_files, files.size()])
	# Arabic UI strings
	var missing := 0
	for k in Art.ui_dict:
		if not Art.is_arabic(str(Art.ui_dict[k])) and str(Art.ui_dict[k]) != "":
			missing += 1
	print("Arabic UI strings: %d" % Art.ui_dict.size())
	for s in Data.sparring:
		if not Data.fighters.has(s["enemy"]):
			_p("sparring unknown fighter " + s["enemy"])
	# fights: CPU Kego with the upgrades a player would roughly have by that chapter
	var chapter_of := {}
	for ci in Data.chapters.size():
		for c in Data.story(Data.chapters[ci]["file"]):
			if c["type"] == "cmd" and c["cmd"] == "fight" and not chapter_of.has(c["args"][0]):
				chapter_of[c["args"][0]] = ci
	var FightScript = load("res://scripts/screens/fight.gd")
	Game.start_new_game()
	Game.save["techniques"] = Game.TECH_INFO.keys()
	var trials := 0 if "--quick" in OS.get_cmdline_user_args() else 4
	for id in Data.fighters:
		var ch: int = chapter_of.get(id, 6)
		for k in Game.STAT_KEYS:
			Game.save["stats"][k] = mini(10, int(ch * 0.6))
		var wins := 0
		var secs := 0.0
		for n in trials:
			var f = FightScript.new()
			f.params = {"enemy": id, "player": "kego", "mode": "test", "rounds": 1}
			add_child(f)
			f.set_process(false)
			var steps := 0
			while f.phase != "results" and steps < 60 * 120:
				f.step(1.0 / 60.0)
				steps += 1
			if f.result == "win":
				wins += 1
			secs += steps / 60.0
			f.queue_free()
		print("  ch%-2d %-14s CPU-Kego wins %d/%d, avg round %.0fs" % [ch, id, wins, trials, secs / trials])
	Game.delete_save()
	# screens
	# save migration from v1.0
	var old := Game.new_save_data()
	if true:
		old["save_version"] = 1
		old["chapter"] = 10
		old["techniques"] = ["duck", "dash"]
		var m: Dictionary = Game.migrate(old)
		if int(m["chapter"]) != 11 or not "overhand" in m["techniques"] or not "liver_shot" in m["techniques"]:
			_p("save migration v1 -> v2 wrong: chapter %d techs %s" % [int(m["chapter"]), str(m["techniques"])])
	for s in ["title", "hub", "story", "training", "versus", "settings", "ending"]:
		var scr = load("res://scripts/screens/%s.gd" % s)
		if scr == null:
			_p("screen failed to load: " + s)
	print("== %d PROBLEMS ==" % problems.size())
	get_tree().quit(1 if problems.size() > 0 else 0)
