extends "res://scripts/screens/screen.gd"
## Plays a chapter script from data/story/*.txt.
## params: resume (bool), fight_result, fight_enemy, training_score

const Menu = preload("res://scripts/ui/menu.gd")
const POS := {"farleft": 50.0, "left": 95.0, "center": 160.0, "right": 225.0, "farright": 270.0, "offleft": -30.0, "offright": 350.0}

var file := ""
var chapter := 0
var cmds: Array = []
var idx := 0
var bg := "black"
var music := ""
var actors := {}
var waiting := ""
var wait_t := 0.0
var say := {}
var shown := 0.0
var choice_menu = null
var card := {}
var caption := ""
var caption_t := 0.0
var popup := {}
var notes: Array = []
var flash_t := 0.0
var flash_col := Color.WHITE
var shake := 0.0
var skip_t := 0.0
var tick_snd := 0

func _ready() -> void:
	chapter = int(Game.save["chapter"])
	var st: Dictionary = Game.save.get("story", {})
	if params.get("resume", false) and not st.is_empty():
		file = st["file"]
		chapter = int(st.get("chapter", chapter))
		cmds = Data.story(file)
		idx = int(st["idx"])
		bg = st.get("bg", "black")
		music = st.get("music", "")
		for a in st.get("actors", []):
			actors[a["id"]] = a.duplicate()
		if params.has("fight_result"):
			var e: String = params.get("fight_enemy", "")
			if params["fight_result"] == "win":
				Game.set_flag("won_" + e)
			else:
				Game.set_flag("lost_" + e)
			idx += 1
		elif params.has("training_score"):
			idx += 1
		if music != "":
			Sfx.music(music)
	else:
		if chapter >= Data.chapters.size():
			Game.goto("ending")
			return
		file = Data.chapters[chapter]["file"]
		cmds = Data.story(file)
		idx = 0
		Game.save["story"] = {}
		Game.save_game()
	_run()

func _checkpoint() -> void:
	var list := []
	for id in actors:
		list.append(actors[id].duplicate())
	Game.save["story"] = {"file": file, "chapter": chapter, "idx": idx, "bg": bg, "music": music, "actors": list}
	Game.save_game()

func _run() -> void:
	while idx < cmds.size():
		var c: Dictionary = cmds[idx]
		if c["type"] == "say":
			_start_say(c)
			return
		if _exec(c):
			return
		idx += 1
	_chapter_end()

func _advance() -> void:
	waiting = ""
	idx += 1
	_run()

func _find_label(lbl: String) -> int:
	for i in cmds.size():
		var c: Dictionary = cmds[i]
		if c["type"] == "cmd" and c["cmd"] == "label" and c["rest"] == lbl:
			return i
	push_error("Story label not found: " + lbl)
	return idx

func _pos(s: String) -> float:
	if POS.has(s):
		return POS[s]
	return float(s)

func _exec(c: Dictionary) -> bool:
	var a: PackedStringArray = c["args"]
	match c["cmd"]:
		"bg":
			bg = a[0]
		"music":
			music = a[0]
			Sfx.music(music)
		"stopmusic":
			music = ""
			Sfx.stop_music()
		"show":
			var id := a[0]
			var x := _pos(a[1]) if a.size() > 1 else 160.0
			var act := {"id": id, "x": x, "tx": x, "pose": a[2] if a.size() > 2 else _default_pose(id), "face": 1 if x < 160.0 else -1, "alpha": 0.0}
			if a.size() > 3:
				act["face"] = 1 if a[3] == "right" else -1
			if actors.has(id):
				act["alpha"] = actors[id]["alpha"]
			actors[id] = act
		"hide":
			if a.size() > 0 and a[0] == "all":
				actors.clear()
			elif actors.has(a[0]):
				actors.erase(a[0])
		"pose":
			if actors.has(a[0]):
				actors[a[0]]["pose"] = a[1]
		"face":
			if actors.has(a[0]):
				actors[a[0]]["face"] = 1 if a[1] == "right" else -1
		"move":
			if actors.has(a[0]):
				actors[a[0]]["tx"] = _pos(a[1])
		"chapter":
			var parts: PackedStringArray = c["rest"].split("|")
			card = {"num": parts[0].strip_edges(), "title": parts[1].strip_edges() if parts.size() > 1 else "", "t": 0.0}
			waiting = "card"
			Sfx.sfx("bell", 0.7, 0.5)
			return true
		"title":
			caption = c["rest"]
			caption_t = 2.6
			waiting = "wait"
			wait_t = 2.6
			return true
		"wait":
			waiting = "wait"
			wait_t = float(a[0]) if a.size() > 0 else 1.0
			return true
		"shake":
			shake = float(a[0]) if a.size() > 0 else 4.0
		"flash":
			flash_t = 0.5
			flash_col = Color(a[0]) if a.size() > 0 else Color.WHITE
		"sfx":
			Sfx.sfx(a[0])
		"flag":
			Game.set_flag(a[0])
		"unflag":
			Game.set_flag(a[0], false)
		"label":
			pass
		"goto":
			idx = _find_label(a[0])
		"if":
			if Game.flag(a[0]):
				idx = _find_label(a[1])
		"ifnot":
			if not Game.flag(a[0]):
				idx = _find_label(a[1])
		"reward":
			var n := int(a[a.size() - 1])
			Game.add_gp(n)
			notes.append({"txt": "+%d GP" % n, "t": 2.5})
			Sfx.sfx("select", 1.3)
		"unlock":
			if a[0] == "tech":
				if Game.unlock_tech(a[1]):
					var info: Array = Game.TECH_INFO.get(a[1], [a[1].to_upper(), ""])
					popup = {"head": "NEW TECHNIQUE", "title": info[0], "text": info[1]}
					waiting = "popup"
					Sfx.sfx("power", 1.4)
					return true
			elif a[0] == "versus":
				if not a[1] in Game.save["versus"]:
					Game.save["versus"].append(a[1])
		"choice":
			var items := []
			for o in c.get("options", []):
				items.append({"id": o["label"], "label": o["text"]})
			choice_menu = Menu.new(items)
			waiting = "choice"
			return true
		"fight":
			_checkpoint()
			var fp := {"enemy": a[0], "mode": "story", "return": {"screen": "story", "params": {"resume": true}}}
			for opt: String in a.slice(1):
				if opt.contains("="):
					var kv: PackedStringArray = opt.split("=")
					var v = kv[1]
					if kv[0] in ["rounds", "time", "loss_time"]:
						v = float(kv[1])
					fp[kv[0]] = v
				else:
					fp[opt] = true
			if fp.has("scripted"):
				fp["scripted_loss"] = true
			Game.goto("fight", fp)
			waiting = "away"
			return true
		"training":
			_checkpoint()
			Game.goto("training", {"type": a[0], "story": true, "return": {"screen": "story", "params": {"resume": true}}})
			waiting = "away"
			return true
		"end":
			_chapter_end()
			return true
		"credits":
			Game.save["completed"] = true
			Game.save["story"] = {}
			Game.save["chapter"] = Data.chapters.size()
			Game.save_game()
			Game.goto("ending")
			waiting = "away"
			return true
		_:
			push_warning("Unknown story command @" + c["cmd"])
	return false

func _default_pose(id: String) -> String:
	if Data.fighters.has(id) and not Data.characters.has(id):
		return "idle"
	return "stand"

func _chapter_end() -> void:
	if waiting == "away":
		return
	waiting = "away"
	Game.save["chapter"] = chapter + 1
	Game.save["story"] = {}
	Game.save_game()
	if chapter + 1 >= Data.chapters.size():
		Game.goto("ending")
	else:
		Game.goto("hub", {"chapter_done": Data.chapters[chapter].get("title", "")})

func _start_say(c: Dictionary) -> void:
	say = c
	shown = 0.0
	waiting = "say"
	if actors.has(c["who"]):
		var act: Dictionary = actors[c["who"]]
		if act["pose"] in ["stand", "stand2"]:
			act["pose"] = "talk"
		for id in actors:
			if id != c["who"] and actors[id]["pose"] == "talk":
				actors[id]["pose"] = "stand"

func tick(delta: float) -> void:
	shake = maxf(0.0, shake - delta * 10.0)
	flash_t = maxf(0.0, flash_t - delta)
	caption_t -= delta
	for n in notes.duplicate():
		n["t"] -= delta
		if n["t"] <= 0.0:
			notes.erase(n)
	for id in actors:
		var act: Dictionary = actors[id]
		act["alpha"] = minf(1.0, act["alpha"] + delta * 4.0)
		if absf(act["x"] - act["tx"]) > 0.5:
			act["face"] = 1 if act["tx"] > act["x"] else -1
			act["x"] = move_toward(act["x"], act["tx"], 70.0 * delta)
			act["walking"] = true
		else:
			act["walking"] = false
	if pressed("pause") and waiting in ["say", "choice"]:
		Game.goto("hub")
		return
	var skipping := held("skip")
	match waiting:
		"say":
			var spd: float = [35.0, 60.0, 140.0][clampi(int(Game.settings.get("text_speed", 1)), 0, 2)]
			var full: int = say["text"].length()
			var before := int(shown)
			shown = minf(full, shown + delta * spd * (6.0 if skipping else 1.0))
			if int(shown) != before:
				tick_snd += 1
				if tick_snd % 3 == 0:
					Sfx.sfx("text", 1.0 + (hash(say["who"]) % 5) * 0.08, 0.5)
			if skipping:
				skip_t += delta
				if shown >= full and skip_t > 0.08:
					skip_t = 0.0
					_advance()
			elif pressed("confirm"):
				if shown < full:
					shown = full
				else:
					Sfx.sfx("blip", 1.2, 0.5)
					_advance()
		"wait":
			wait_t -= delta * (4.0 if skipping else 1.0)
			if wait_t <= 0.0:
				_advance()
		"card":
			card["t"] += delta
			if card["t"] > 3.5 or (card["t"] > 0.8 and pressed("confirm")):
				card = {}
				_advance()
		"popup":
			if pressed("confirm"):
				popup = {}
				_advance()
		"choice":
			var r: String = choice_menu.update(self)
			if r != "" and r != "__back":
				choice_menu = null
				waiting = ""
				if r != "":
					idx = _find_label(r)
				_advance()

func _draw() -> void:
	var off := Vector2(randf_range(-shake, shake), randf_range(-shake, shake)) if shake > 0.3 else Vector2.ZERO
	draw_set_transform(off, 0.0, Vector2.ONE)
	Art.draw_bg(self, bg, t)
	var ids := actors.keys()
	for id in ids:
		var act: Dictionary = actors[id]
		var pose: String = act["pose"]
		if act.get("walking", false):
			pose = "walk1" if fmod(t * 6.0, 2.0) < 1.0 else "walk2"
		elif pose == "stand" and fmod(t * 0.7 + act["x"], 2.0) < 1.0:
			pose = "stand2"
		elif pose == "idle" and fmod(t * 2.5, 2.0) < 1.0:
			pose = "idle2"
		var dim := Color(0, 0, 0, 0)
		if waiting == "say" and say.get("who", "") != id and say.get("who", "") != "narrator":
			dim = Color(0.05, 0.03, 0.1, 0.35)
		var feet := 160.0 if pose != "down" else 121.0
		Art.draw_fighter(self, Data.look(id), pose, act["x"] + off.x, feet + off.y, int(act["face"]), t, dim, act["alpha"], 2.0)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	if flash_t > 0.0:
		draw_rect(Rect2(0, 0, 320, 180), Color(flash_col.r, flash_col.g, flash_col.b, flash_t * 1.6))
	if caption_t > 0.0 and caption != "":
		var a := clampf(caption_t, 0.0, 1.0)
		draw_rect(Rect2(0, 62, 320, 26), Color(0, 0, 0, 0.6 * a))
		Art.draw_text_c(self, caption, 160, 68, Color(1, 0.85, 0.4, a), 2)
	if waiting == "say" or waiting == "choice":
		_draw_dialog()
	if not card.is_empty():
		var ct: float = card["t"]
		draw_rect(Rect2(0, 0, 320, 180), Color(0.03, 0.02, 0.05, 1.0 if ct < 3.0 else (3.5 - ct) * 2.0))
		var a2 := clampf(ct * 2.0, 0.0, 1.0)
		var num: String = card["num"]
		Art.draw_text_c(self, ("CHAPTER " + num) if num.is_valid_int() else num, 160, 62, Color(0.75, 0.7, 0.85, a2))
		Art.draw_text_c(self, card["title"], 160, 76, Color(1, 0.82, 0.35, a2), 3)
		draw_rect(Rect2(160 - minf(ct, 1.0) * 70, 98, minf(ct, 1.0) * 140, 1), Color(1, 0.82, 0.35, a2))
	if not popup.is_empty():
		draw_rect(Rect2(0, 0, 320, 180), Color(0, 0, 0, 0.5))
		Art.panel(self, Rect2(50, 54, 220, 62), Art.C_GOLD)
		Art.draw_text_c(self, popup["head"], 160, 60, Color("a0c8ff"))
		Art.draw_text_c(self, popup["title"], 160, 72, Art.C_GOLD, 2)
		var ly := 88
		for l in Art.wrap(popup["text"], 200):
			Art.draw_text_c(self, l, 160, ly, Art.C_WHITE)
			ly += 8
		Art.draw_text_c(self, "PRESS ENTER", 160, 106, Color(1, 1, 1, 0.5 + 0.5 * sin(t * 5.0)))
	for i in notes.size():
		Art.draw_text_r(self, notes[i]["txt"], 314, 4 + i * 8, Art.C_GREEN)
	Art.draw_text(self, "TAB: SKIP  ESC: GYM", 4, 4, Color(1, 1, 1, 0.25), 1, false)

func _draw_dialog() -> void:
	var who: String = say.get("who", "narrator")
	var narr := who == "narrator"
	if choice_menu != null:
		var h: int = choice_menu.items.size() * 10 + 8
		Art.panel(self, Rect2(60, 116 - h, 200, h), Art.C_GOLD)
		choice_menu.draw(self, 66, 120 - h, 188, false, t)
	Art.panel(self, Rect2(3, 120, 314, 57))
	var tx := 12
	var tw := 296
	if not narr:
		draw_rect(Rect2(6, 123, 40, 51), Color(0.12, 0.1, 0.18))
		var L := Data.look(who)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		Art.draw_portrait(self, L, 25, 134, 3.0, say.get("expr", "normal"), t)
		draw_rect(Rect2(3, 177, 50, 3), Color(0.06, 0.05, 0.08))
		tx = 52
		tw = 258
		var nm := Data.speaker_name(who)
		var nw := Art.text_width(nm) + 10
		Art.panel(self, Rect2(50, 110, nw, 11), Data.speaker_color(who))
		Art.draw_text(self, nm, 55, 113, Data.speaker_color(who))
	var txt: String = say.get("text", "")
	var vis := txt.substr(0, int(shown))
	var lines := Art.wrap(txt, tw)
	var drawn := 0
	var y := 125
	for l in lines:
		if drawn >= vis.length():
			break
		var part: String = l.substr(0, maxi(0, vis.length() - drawn))
		Art.draw_text(self, part, tx, y, Color("c8c0e0") if narr else Art.C_WHITE)
		drawn += l.length() + 1
		y += 8
	if waiting == "say" and shown >= txt.length():
		Art.draw_text(self, "v", 308, 168 + int(sin(t * 6.0) * 1.5), Art.C_GOLD)
