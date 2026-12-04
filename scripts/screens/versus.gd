extends "res://scripts/screens/screen.gd"
## BOT FIGHT: you vs a bot, bot vs bot, survival, and the training room.
## Bots can be any fighter. You can play as Kego or any fighter you beat in story mode.

const Menu = preload("res://scripts/ui/menu.gd")
const MODES := [
	{"id": "versus", "label": "YOU VS BOT", "info": "PICK A FIGHTER. PICK A BOT. SET ITS LEVEL."},
	{"id": "watch", "label": "BOT VS BOT", "info": "SIT BACK. TWO BOTS FIGHT. LEARN THEIR TRICKS."},
	{"id": "survival", "label": "SURVIVAL", "info": "ONE LIFE. RANDOM BOTS. THEY GET HARDER."},
	{"id": "training", "label": "TRAINING ROOM", "info": "A DUMMY THAT NEVER DIES. PRACTICE COMBOS."},
]
const STAGES := ["random", "gym", "street_night", "rain_street", "pit", "arena_small", "arena_league", "stadium", "rooftop",
	"lab", "old_arena", "dawn_road", "river", "snow_roof", "stairs", "dream", "sunset_gym", "beach", "space"]
## Shown first in the grid, and always playable.
const STARS := ["kego", "patrko", "alien"]
const DUMMIES := ["stand", "guard", "jab", "counter", "cpu"]
const COLS := 12

static var last := {}

var step := "mode"
var sub := "versus"
var menu
var roster_p: Array = []
var roster_b: Array = []
var pick := [0, 1]
var cfg := {"level": 3, "level_1": 3, "rounds": 3, "stage": 0, "dummy": "stand"}

func _ready() -> void:
	Sfx.music("arcade")
	var unlocked: Array = Game.save.get("versus", ["kego"]) if Game.has_save() else ["kego"]
	var beaten: Array = Game.save.get("defeated", []) if Game.has_save() else []
	var done: bool = Game.save.get("completed", false) if Game.has_save() else false
	var order: Array = []
	for id in STARS:
		if Data.fighters.has(id):
			order.append(id)
	for id in Data.fighters:
		if not id in order:
			order.append(id)
	for id in order:
		var f: Dictionary = Data.fighters[id]
		if f.get("versus", true) == false:
			continue
		roster_b.append(id)
		if done or id in STARS or f.get("always", false) or id in unlocked or id in beaten:
			roster_p.append(id)
	if not last.is_empty():
		sub = last.get("sub", "versus")
		cfg = last.get("cfg", cfg).duplicate()
		pick = last.get("pick", pick).duplicate()
	pick[0] = clampi(pick[0], 0, roster_p.size() - 1)
	pick[1] = clampi(pick[1], 0, roster_b.size() - 1)
	_mode_menu()

func _mode_menu() -> void:
	step = "mode"
	var items := []
	for m in MODES:
		items.append({"id": m["id"], "label": m["label"]})
	items.append({"id": "back", "label": "BACK"})
	menu = Menu.new(items)
	for i in MODES.size():
		if MODES[i]["id"] == sub:
			menu.index = i

func _opts_menu() -> void:
	step = "opts"
	var items := []
	if sub != "training":
		items.append({"id": "level", "label": "BOT LEVEL" if sub != "watch" else "RIGHT BOT LEVEL", "right": "%d / 5" % int(cfg["level"])})
	if sub == "watch":
		items.append({"id": "level_1", "label": "LEFT BOT LEVEL", "right": "%d / 5" % int(cfg["level_1"])})
	if sub in ["versus", "watch"]:
		items.append({"id": "rounds", "label": "ROUNDS", "right": str(int(cfg["rounds"]))})
	if sub == "training":
		items.append({"id": "dummy", "label": "DUMMY", "right": String(cfg["dummy"]).to_upper()})
	if sub != "survival":
		items.append({"id": "stage", "label": "STAGE", "right": String(STAGES[int(cfg["stage"])]).replace("_", " ").to_upper()})
	items.append({"id": "start", "label": "FIGHT!"})
	items.append({"id": "back", "label": "BACK"})
	var keep: int = menu.index if menu != null and step == "opts" else 0
	menu = Menu.new(items)
	menu.sides = true
	menu.index = mini(keep, items.size() - 1)

func _change(id: String, d: int) -> void:
	match id:
		"level", "level_1":
			cfg[id] = clampi(int(cfg[id]) + d, 1, 5)
		"rounds":
			var r := [1, 3, 5]
			cfg["rounds"] = r[posmod(r.find(int(cfg["rounds"])) + d, 3)]
		"stage":
			cfg["stage"] = posmod(int(cfg["stage"]) + d, STAGES.size())
		"dummy":
			cfg["dummy"] = DUMMIES[posmod(DUMMIES.find(cfg["dummy"]) + d, DUMMIES.size())]
		_:
			return
	Sfx.sfx("blip")
	var keep: int = menu.index
	_opts_menu()
	menu.index = keep

func _grid_rect(i: int) -> Rect2:
	return Rect2(160 - COLS * 10 + (i % COLS) * 20 - 9, 30 + (i / COLS) * 22 - 1, 18, 20)

func _roster() -> Array:
	return roster_p if step == "p1" and sub != "watch" else roster_b

func _left_id() -> String:
	var ros: Array = roster_b if sub == "watch" else roster_p
	return ros[pick[0] % ros.size()]

func tick(_delta: float) -> void:
	match step:
		"mode":
			var c: String = menu.update(self)
			if c == "back" or c == "__back":
				Game.goto("title")
			elif c != "":
				sub = c
				step = "p1"
		"p1", "p2":
			var side := 0 if step == "p1" else 1
			var ros := _roster()
			var n := ros.size()
			pick[side] = pick[side] % n
			if pressed("tap"):
				var mp := pointer()
				for i in n:
					if _grid_rect(i).has_point(mp):
						if pick[side] == i:
							_grid_ok()
						else:
							pick[side] = i
							Sfx.sfx("blip")
						return
				if mp.y > 160 and mp.x < 80:
					_grid_back()
					return
				if mp.y > 160 and mp.x > 240:
					_grid_ok()
					return
			if pressed("m_right"):
				pick[side] = (pick[side] + 1) % n
				Sfx.sfx("blip")
			elif pressed("m_left"):
				pick[side] = posmod(pick[side] - 1, n)
				Sfx.sfx("blip")
			elif pressed("m_down"):
				pick[side] = mini(pick[side] + COLS, n - 1)
				Sfx.sfx("blip")
			elif pressed("m_up"):
				pick[side] = maxi(pick[side] - COLS, 0)
				Sfx.sfx("blip")
			elif pressed("confirm"):
				_grid_ok()
			elif pressed("back"):
				_grid_back()
		"opts":
			if pressed("m_left"):
				_change(menu.current_id(), -1)
				return
			if pressed("m_right"):
				_change(menu.current_id(), 1)
				return
			var c: String = menu.update(self)
			if c.ends_with(":right"):
				_change(c.trim_suffix(":right"), 1)
			elif c == "start":
				_start()
			elif c == "back" or c == "__back":
				step = "p2" if sub in ["versus", "watch"] else "p1"
			elif c != "":
				_change(c, 1)

func _grid_ok() -> void:
	Sfx.sfx("select")
	if step == "p1":
		if sub in ["versus", "watch"]:
			step = "p2"
		else:
			_opts_menu()
	else:
		_opts_menu()

func _grid_back() -> void:
	Sfx.sfx("blip", 0.8)
	if step == "p2":
		step = "p1"
	else:
		_mode_menu()

func _start() -> void:
	last = {"sub": sub, "cfg": cfg.duplicate(), "pick": pick.duplicate()}
	var me := _left_id()
	var e: String = roster_b[pick[1] % roster_b.size()]
	var st: String = STAGES[int(cfg["stage"])]
	if st == "random":
		st = STAGES[1 + randi() % (STAGES.size() - 1)]
	var p := {"player": me, "enemy": e, "mode": sub, "rounds": int(cfg["rounds"]), "bg": st, "bot_level": int(cfg["level"])}
	if sub == "survival":
		p["music"] = "survival"
	match sub:
		"watch":
			p["bot_level_1"] = int(cfg["level_1"])
		"survival":
			p = load("res://scripts/screens/fight.gd").survival_next(p, 999.0)
			p["survival"] = {"wins": 0, "level": 1}
			p["bot_level"] = 1
			p.erase("p1_hp")
		"training":
			p["enemy"] = "sparring_tom"
			p["dummy"] = cfg["dummy"]
			p["rounds"] = 1
	Game.goto("fight", p)

func _draw() -> void:
	Art.draw_bg(self, "arena_league", t)
	draw_rect(Rect2(0, 0, 320, 180), Color(0, 0, 0, 0.55))
	Art.draw_text_c(self, "BOT FIGHT", 160, 4, Art.C_GOLD, 2)
	match step:
		"mode":
			Art.panel(self, Rect2(90, 30, 140, menu.items.size() * 10 + 8))
			menu.draw(self, 96, 35, 128, false, t)
			var cur: String = menu.current_id()
			for m in MODES:
				if m["id"] == cur:
					Art.panel(self, Rect2(20, 100, 280, 18))
					Art.draw_text_c(self, m["info"], 160, 105, Color("a0c8ff"))
			Art.draw_fighter(self, Data.look("kego"), "idle" if fmod(t * 2.5, 2.0) < 1.0 else "idle2", 50, 165, 1, t)
			var bot: String = roster_b[int(t * 0.5) % roster_b.size()]
			Art.draw_fighter(self, Data.look(bot), "idle" if fmod(t * 2.5, 2.0) < 1.0 else "idle2", 270, 165, -1, t)
		"p1", "p2":
			var side := 0 if step == "p1" else 1
			var ros := _roster()
			var head := "CHOOSE YOUR FIGHTER" if step == "p1" else "CHOOSE THE BOT"
			if sub == "watch":
				head = "CHOOSE LEFT BOT" if step == "p1" else "CHOOSE RIGHT BOT"
			if sub == "training" and step == "p1":
				head = "CHOOSE YOUR FIGHTER (VS DUMMY)"
			Art.draw_text_c(self, head, 160, 19, Art.C_WHITE)
			for i in ros.size():
				var r := _grid_rect(i)
				var sel: bool = i == pick[side]
				draw_rect(r, Art.C_GOLD if sel else Color("2a2438"))
				draw_rect(r.grow(-1), Color("120e18"))
				Art.draw_portrait(self, Data.look(ros[i]), r.position.x + 8, r.position.y + 5, 1.3, "normal", t)
			var id: String = ros[pick[side] % ros.size()]
			var fx := 40 if side == 0 else 280
			var gy := 30 + ((ros.size() - 1) / COLS + 1) * 22 + 4
			var fy := 168.0
			Art.draw_fighter(self, Data.look(id), "idle" if fmod(t * 2.5, 2.0) < 1.0 else "idle2", fx, fy, 1 if side == 0 else -1, t)
			Art.panel(self, Rect2(90, gy, 140, 22))
			Art.draw_text_c(self, Data.fighter(id).get("name", id), 160, gy + 4, Art.C_GOLD)
			Art.draw_text_c(self, Data.fighter(id).get("title", ""), 160, gy + 13, Color("a8a0c0"))
			if step == "p1" and roster_p.size() < roster_b.size():
				Art.draw_text_c(self, "BEAT FIGHTERS IN STORY MODE TO PLAY AS THEM", 160, gy + 26, Color("8a8494"))
			Art.draw_text(self, "< BACK", 6, 168, Color(1, 1, 1, 0.6))
			Art.draw_text_r(self, "OK >", 314, 168, Art.C_GOLD)
		"opts":
			var me := _left_id()
			var e: String = roster_b[pick[1] % roster_b.size()]
			Art.draw_fighter(self, Data.look(me), "idle" if fmod(t * 2.5, 2.0) < 1.0 else "idle2", 40, 150, 1, t)
			if sub != "survival":
				var right_id := e if sub != "training" else "sparring_tom"
				Art.draw_fighter(self, Data.look(right_id), "idle" if fmod(t * 2.5, 2.0) < 1.0 else "idle2", 280, 150, -1, t)
				Art.draw_text_c(self, "VS", 160, 24, Art.C_RED, 2)
			Art.panel(self, Rect2(80, 40, 160, menu.items.size() * 10 + 8))
			menu.draw(self, 86, 45, 148, false, t)
			Art.draw_text_c(self, "LEFT / RIGHT: CHANGE", 160, 168, Color(1, 1, 1, 0.5))
