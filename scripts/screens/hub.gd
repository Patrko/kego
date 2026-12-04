extends "res://scripts/screens/screen.gd"
## The gym between chapters: continue story, train, upgrade, spar, review moves.

const Menu = preload("res://scripts/ui/menu.gd")
const FightScreen = preload("res://scripts/screens/fight.gd")
const FighterScript = preload("res://scripts/fight/fighter.gd")

var menu
var page := 0
var sub := ""
var sub_menu = null
var tip := ""
var msg := ""
var msg_t := 0.0
var bg := "gym"

const TIPS := [
	"Bram: Keep your hands up. Everybody hits harder than you. That's fine. Be harder to hit.",
	"Bram: Stamina is your real health bar, kid. Tired fists are slow fists.",
	"Bram: Powers flash before they fire. Watch the glow, then slip.",
	"Bram: A jab is a question. A cross is the answer.",
	"Bram: Hold back to guard. Down and back if they go low.",
	"Bram: Ducking beats a high punch. An uppercut beats a duck. Think.",
	"Bram: Sparring pays less than real fights, but it pays.",
	"Bram: Your dad never had a Spark either. He had a left hand.",
	"Mina: Don't upgrade only power. Chin keeps you standing.",
	"Bram: If you lose twice, there's no shame in an assist. Pride doesn't pay rent.",
	"Bram: Throw the same punch five times and a smart fighter reads it. Mix it up.",
	"Tess: A whiff costs you. Miss a big punch and you're wide open.",
	"Rook: Ducker? Overhand. Turtle? Go to the body. Tired? Liver shot.",
	"Bram: Combos only link on hit. Land the first punch, then chain.",
]

func _ready() -> void:
	Game.in_game = true
	if Game.flag("gym_burned") and not Game.flag("gym_rebuilt"):
		bg = "clinic"
	elif int(Game.save["chapter"]) >= 13:
		bg = "sunset_gym"
	Sfx.music("sunset" if int(Game.save["chapter"]) >= 10 else "calm")
	tip = TIPS[randi() % TIPS.size()]
	_build()
	if params.get("sub", "") == "gear":
		sub = "gear"
		_build_gear()
	if params.has("chapter_done") and params["chapter_done"] != "":
		msg = "CHAPTER COMPLETE: " + String(params["chapter_done"]).to_upper()
		msg_t = 4.0
	Game.save_game()

func _build() -> void:
	var ch := Game.current_chapter()
	var story_label := "CONTINUE STORY"
	if not ch.is_empty():
		var n: int = int(Game.save["chapter"])
		story_label = ("PROLOGUE" if n == 0 else ("EPILOGUE" if ch.get("epilogue", false) else "CHAPTER %d" % n)) + ": " + String(ch.get("title", "")).to_upper()
	else:
		story_label = "STORY COMPLETE - WATCH ENDING"
	var items := [{"id": "story", "label": story_label}]
	items.append({"id": "train", "label": "TRAINING", "disabled": int(Game.save["chapter"]) < 2})
	items.append({"id": "upgrade", "label": "UPGRADES WITH BRAM", "disabled": int(Game.save["chapter"]) < 2})
	items.append({"id": "gear", "label": "GEAR SHOP", "disabled": int(Game.save["chapter"]) < 2})
	items.append({"id": "spar", "label": "SPARRING BOARD", "disabled": _spar_list().is_empty()})
	var sides := _side_list()
	var new_side := 0
	for s in sides:
		if not s["file"] in Game.save["side_done"]:
			new_side += 1
	items.append({"id": "side", "label": "SIDE STORIES" + (" (%d NEW)" % new_side if new_side > 0 else ""), "disabled": sides.is_empty()})
	items.append({"id": "moves", "label": "MOVES & COMBO BOOK"})
	items.append({"id": "quit", "label": "SAVE & QUIT"})
	var keep: int = menu.index if menu != null else 0
	menu = Menu.new(items)
	menu.index = keep

func _spar_list() -> Array:
	var out := []
	var ch := int(Game.save["chapter"])
	for s in Data.sparring:
		if ch >= int(s.get("after", 99)) and s["enemy"] in Game.save["defeated"]:
			out.append(s)
	return out

func _side_list() -> Array:
	var out := []
	var ch := int(Game.save["chapter"])
	for s in Data.sides:
		if ch >= int(s.get("after", 99)):
			out.append(s)
	return out

func tick(delta: float) -> void:
	msg_t -= delta
	match sub:
		"":
			var c: String = menu.update(self)
			match c:
				"story":
					if Game.current_chapter().is_empty():
						Game.goto("ending")
					else:
						Game.goto("story", {"resume": not Game.save.get("story", {}).is_empty()})
				"train":
					sub = "train"
					sub_menu = Menu.new([
						{"id": "bag", "label": "HEAVY BAG RHYTHM", "right": "BEST %d" % int(Game.save["training_best"].get("bag", 0))},
						{"id": "rope", "label": "JUMP ROPE", "right": "BEST %d" % int(Game.save["training_best"].get("rope", 0))},
						{"id": "mitts", "label": "MITT DRILLS WITH BRAM", "right": "BEST %d" % int(Game.save["training_best"].get("mitts", 0))},
						{"id": "back", "label": "BACK"}])
				"upgrade":
					sub = "upgrade"
					_build_upgrades()
				"gear":
					sub = "gear"
					sub_menu = null
					_build_gear()
				"spar":
					sub = "spar"
					var items := []
					for s in _spar_list():
						var f := Data.fighter(s["enemy"])
						items.append({"id": s["enemy"], "label": f.get("name", s["enemy"]), "right": "~%d GP  W%d" % [int(int(f.get("reward", 100)) * 0.5), int(Game.save["spar_wins"].get(s["enemy"], 0))]})
					items.append({"id": "back", "label": "BACK"})
					sub_menu = Menu.new(items)
				"moves":
					sub = "moves"
					page = 0
				"side":
					sub = "side"
					var items := []
					for s in _side_list():
						items.append({"id": s["file"], "label": String(s["title"]).to_upper(), "right": "DONE" if s["file"] in Game.save["side_done"] else "NEW"})
					items.append({"id": "back", "label": "BACK"})
					sub_menu = Menu.new(items)
				"quit":
					Game.save_game()
					Game.in_game = false
					Game.goto("title")
		"train":
			var c2: String = sub_menu.update(self)
			if c2 in ["bag", "rope", "mitts"]:
				Game.goto("training", {"type": c2, "return": {"screen": "hub", "params": {}}})
			elif c2 != "":
				sub = ""
		"gear":
			var cg: String = sub_menu.update(self)
			if cg == "back" or cg == "__back":
				sub = ""
				_build()
			elif cg != "":
				var r := Game.gear_pick(cg)
				match r:
					"buy":
						Sfx.sfx("power", 1.5)
						msg = Art.tx("BOUGHT") + ": " + Art.tx(String(Game.gear_def(cg)["name"]))
					"equip":
						Sfx.sfx("select")
						msg = Art.tx("EQUIPPED") + ": " + Art.tx(String(Game.gear_def(cg)["name"]))
					"poor":
						Sfx.sfx("block")
						msg = "NOT ENOUGH GP"
				msg_t = 1.6
				Game.save_game()
				_build_gear()
		"upgrade":
			var c3: String = sub_menu.update(self)
			if c3 in Game.STAT_KEYS:
				if Game.upgrade(c3):
					Sfx.sfx("power", 1.5)
					msg = Game.STAT_NAMES[c3] + " UP!"
					msg_t = 2.0
					Game.save_game()
				else:
					Sfx.sfx("block")
					msg = "NOT ENOUGH GP" if Game.stat(c3) < Game.STAT_MAX else "MAXED OUT"
					msg_t = 1.5
				_build_upgrades()
			elif c3 != "":
				sub = ""
				_build()
		"spar":
			var c4: String = sub_menu.update(self)
			if c4 == "back" or c4 == "__back":
				sub = ""
			elif c4 != "":
				var f := Data.fighter(c4)
				var sc := 1.0 + 0.04 * int(Game.save["chapter"])
				Game.goto("fight", {"enemy": c4, "mode": "spar", "rounds": 1, "scale": sc, "bg": f.get("bg", "gym"), "return": {"screen": "hub", "params": {}}})
		"side":
			var c5: String = sub_menu.update(self)
			if c5 == "back" or c5 == "__back":
				sub = ""
			elif c5 != "":
				Game.goto("story", {"side_file": c5})
		"moves":
			if pressed("m_right") or pressed("m_left") or (pressed("tap") and pointer().x > 160):
				page = 1 - page
				Sfx.sfx("blip")
			elif pressed("confirm") or pressed("back") or (pressed("tap") and pointer().x <= 160):
				sub = ""

func _draw_combo_book() -> void:
	var f = FighterScript.new()
	f.techniques = Game.save["techniques"].duplicate()
	var lines := FightScreen.combo_lines(f)
	var known := 0
	for l in lines:
		if l[3]:
			known += 1
	Art.panel(self, Rect2(14, 6, 292, 168), Art.C_GOLD)
	Art.draw_text_c(self, "COMBO BOOK  %d/%d LEARNED" % [known, lines.size()], 160, 11, Art.C_GOLD)
	for i in lines.size():
		var l: Array = lines[i]
		var y := 23 + i * 10
		var col: Color = Art.C_WHITE if l[2] else Color("5a5466")
		Art.draw_text(self, ("* " if l[3] else "  ") + l[0], 20, y, Art.C_GOLD if l[3] else col)
		Art.draw_text(self, l[1], 122, y, col)
		Art.draw_text_r(self, "x%.2f" % l[4], 300, y, Color("8a8494"))
	Art.draw_text_c(self, "LAND A COMBO IN A FIGHT TO LEARN IT", 160, 156, Color("a0c8ff"))

var _gear_looks := {}

func _gear_look(g: Dictionary) -> Dictionary:
	if not _gear_looks.has(g["id"]):
		var raw: Dictionary = Data.fighter("kego").get("look", {}).duplicate()
		raw["gloves"] = g["gloves"]
		raw["shorts"] = g["shorts"]
		_gear_looks[g["id"]] = Art.prepare_look(raw)
	return _gear_looks[g["id"]]

func _build_gear() -> void:
	var items := []
	for g in Game.GEAR:
		var right := ""
		if Game.save["gear"] == g["id"]:
			right = "ON"
		elif g["id"] in Game.save["gear_owned"]:
			right = "OWNED"
		else:
			right = "%d GP" % int(g["cost"])
		items.append({"id": g["id"], "label": g["name"], "right": right})
	items.append({"id": "back", "label": "BACK"})
	var keep: int = sub_menu.index if sub_menu != null and sub == "gear" else 0
	sub_menu = Menu.new(items)
	sub_menu.index = keep

func _build_upgrades() -> void:
	var items := []
	for k in Game.STAT_KEYS:
		var lvl := Game.stat(k)
		var right := "MAX" if lvl >= Game.STAT_MAX else "%d GP" % Game.stat_cost(k)
		items.append({"id": k, "label": "%s  LV %d" % [Game.STAT_NAMES[k], lvl], "right": right})
	items.append({"id": "back", "label": "BACK"})
	var keep: int = sub_menu.index if sub_menu != null and sub == "upgrade" else 0
	sub_menu = Menu.new(items)
	sub_menu.index = keep

func _draw() -> void:
	Art.draw_bg(self, bg, t)
	Art.draw_fighter(self, Data.look("kego"), "idle" if fmod(t * 2.5, 2.0) < 1.0 else "idle2", 250, 150, -1, t)
	Art.draw_fighter(self, Data.look("bram"), "arms_crossed", 290, 150, -1, t)
	draw_rect(Rect2(0, 0, 320, 14), Color(0, 0, 0, 0.6))
	Art.draw_text(self, "IRON LANTERN GYM" if bg != "clinic" else "MINA'S CLINIC (TEMPORARY GYM)", 4, 4, Art.C_GOLD)
	Art.draw_text_r(self, "GP %d   %s   %s" % [int(Game.save["gp"]), Game.playtime_text(), Game.difficulty_name()], 316, 4, Art.C_WHITE)
	Art.panel(self, Rect2(6, 18, 196, 78))
	menu.spacing = 10 if menu.items.size() <= 7 else 9
	menu.draw(self, 12, 22, 186, false, t)
	# stats card
	Art.panel(self, Rect2(6, 98, 196, 40))
	var x := 12
	for i in Game.STAT_KEYS.size():
		var k: String = Game.STAT_KEYS[i]
		var lbl: String = ["POW", "SPD", "GRD", "STA", "CHN"][i]
		Art.draw_text(self, lbl, x, 103, Color("a8a0c0"))
		for j in Game.STAT_MAX:
			draw_rect(Rect2(x + j * 3, 112, 2, 4), Art.C_GOLD if j < Game.stat(k) else Color("3a3448"))
		x += 38
	Art.draw_text(self, "RECORD %d-%d   TECHNIQUES %d" % [int(Game.save["fights_won"]), int(Game.save["fights_lost"]), Game.save["techniques"].size()], 12, 124, Color("c8c0d8"))
	# tip
	Art.panel(self, Rect2(6, 142, 308, 34))
	var ly := 147
	var tl := Art.wrap(tip, 296)
	var rtl := Art.lang == "ar" and tl.size() > 0 and Art.is_arabic(tl[0])
	for l in tl:
		if rtl:
			Art.draw_text_r(self, l, 308, ly, Color("e0d8c8"))
		else:
			Art.draw_text(self, l, 12, ly, Color("e0d8c8"))
		ly += Art.line_h(l)
	if sub != "":
		draw_rect(Rect2(0, 0, 320, 180), Color(0, 0, 0, 0.5))
	match sub:
		"train", "spar", "upgrade", "side", "gear":
			var h: int = sub_menu.items.size() * 10 + 24
			Art.panel(self, Rect2(40, 90 - h / 2, 240, h), Art.C_GOLD)
			var title: String = {"train": "TRAINING", "spar": "SPARRING BOARD", "side": "SIDE STORIES", "upgrade": "UPGRADES - GP %d" % int(Game.save["gp"]), "gear": "GEAR SHOP - GP %d" % int(Game.save["gp"])}[sub]
			Art.draw_text_c(self, title, 160, 96 - h / 2, Art.C_GOLD)
			sub_menu.draw(self, 48, 108 - h / 2, 226, false, t)
			if sub == "gear" and sub_menu.current_id() != "back":
				var g: Dictionary = Game.gear_def(sub_menu.current_id())
				draw_rect(Rect2(90, 90 + h / 2 + 1, 140, 12), Color(0.05, 0.04, 0.09, 0.95))
				Art.draw_text_c(self, Art.tx("BONUS") + ": " + Art.tx(String(g["perk"])), 160, 90 + h / 2 + 4, Color("a0c8ff"))
				Art.draw_fighter(self, _gear_look(g), "idle" if fmod(t * 2.5, 2.0) < 1.0 else "idle2", 300, 150, -1, t)
			if sub == "upgrade" and sub_menu.current_id() in Game.STAT_INFO:
				Art.draw_text_c(self, Game.STAT_INFO[sub_menu.current_id()], 160, 90 + h / 2 + 4, Color("a0c8ff"))
		"moves":
			if page == 1:
				_draw_combo_book()
			else:
				Art.panel(self, Rect2(14, 6, 292, 168), Art.C_GOLD)
				Art.draw_text_c(self, "TECHNIQUES", 160, 11, Art.C_GOLD)
				var y := 22
				Art.draw_text(self, "J JAB   K CROSS   L HOOK   (CHAIN THEM ON HIT)", 22, y, Art.C_WHITE)
				y += 10
				for k in Game.TECH_INFO:
					var info: Array = Game.TECH_INFO[k]
					var have := Game.has_tech(k)
					Art.draw_text(self, info[0] if have else "???", 22, y, Art.C_GOLD if have else Color("5a5466"))
					if have:
						Art.draw_text(self, info[1], 92, y, Art.C_WHITE)
					y += 9
			Art.draw_text_c(self, "< > : PAGE %d/2     ENTER: BACK" % (page + 1), 160, 166, Color("8a8494"))
	if msg_t > 0.0:
		Art.draw_text_c(self, msg, 160, 82 if sub == "" else 168, Color(0.5, 1.0, 0.5, clampf(msg_t, 0.0, 1.0)))
