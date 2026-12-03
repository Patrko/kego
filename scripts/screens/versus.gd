extends "res://scripts/screens/screen.gd"
## Free fight: pick any unlocked fighter vs any unlocked opponent.

var roster: Array = []
var pick := [0, 1]
var side := 0
var stage := 0

func _ready() -> void:
	Sfx.music("title")
	var unlocked: Array = Game.save.get("versus", ["kego"])
	for id in Data.fighters:
		var f: Dictionary = Data.fighters[id]
		if f.get("versus", true) == false:
			continue
		if id in unlocked or id == "kego":
			roster.append(id)
	if roster.size() < 2:
		roster.append("sparring_tom")
	pick[1] = 1 % roster.size()

func tick(_delta: float) -> void:
	var cols := 6
	if pressed("m_right"):
		pick[side] = (pick[side] + 1) % roster.size()
		Sfx.sfx("blip")
	elif pressed("m_left"):
		pick[side] = posmod(pick[side] - 1, roster.size())
		Sfx.sfx("blip")
	elif pressed("m_down"):
		pick[side] = mini(pick[side] + cols, roster.size() - 1)
		Sfx.sfx("blip")
	elif pressed("m_up"):
		pick[side] = maxi(pick[side] - cols, 0)
		Sfx.sfx("blip")
	elif pressed("confirm"):
		Sfx.sfx("select")
		if side == 0:
			side = 1
		else:
			var e: String = roster[pick[1]]
			var bgs := ["gym", "street_night", "pit", "arena_small", "arena_league", "rooftop", "stadium", "lab", "dream"]
			Game.goto("fight", {"player": roster[pick[0]], "enemy": e, "mode": "versus", "rounds": 3,
				"bg": Data.fighter(e).get("bg", bgs[randi() % bgs.size()]), "return": {"screen": "versus", "params": {}}})
	elif pressed("back"):
		if side == 1:
			side = 0
		else:
			Game.goto("title")

func _draw() -> void:
	Art.draw_bg(self, "arena_league", t)
	draw_rect(Rect2(0, 0, 320, 180), Color(0, 0, 0, 0.55))
	Art.draw_text_c(self, "VERSUS", 160, 4, Art.C_GOLD, 2)
	Art.draw_text_c(self, "CHOOSE YOUR FIGHTER" if side == 0 else "CHOOSE YOUR OPPONENT", 160, 18, Art.C_WHITE)
	var a: String = roster[pick[0]]
	var b: String = roster[pick[1]]
	Art.draw_fighter(self, Data.look(a), "idle" if fmod(t * 2.5, 2.0) < 1.0 else "idle2", 50, 100, 1, t)
	Art.draw_fighter(self, Data.look(b), "idle" if fmod(t * 2.5, 2.0) < 1.0 else "idle2", 270, 100, -1, t, Color(0, 0, 0, 0) if side == 1 else Color(0.1, 0.1, 0.1, 0.5))
	Art.draw_text_c(self, Data.fighter(a).get("name", a), 50, 104, Art.C_GOLD if side == 0 else Art.C_WHITE)
	Art.draw_text_c(self, Data.fighter(b).get("name", b), 270, 104, Art.C_GOLD if side == 1 else Art.C_WHITE)
	Art.draw_text_c(self, Data.fighter(a).get("title", ""), 50, 112, Color("a8a0c0"))
	Art.draw_text_c(self, Data.fighter(b).get("title", ""), 270, 112, Color("a8a0c0"))
	var cols := 6
	for i in roster.size():
		var cx := 100 + (i % cols) * 20
		var cy := 34 + (i / cols) * 22
		var sel: bool = i == pick[side]
		draw_rect(Rect2(cx - 9, cy - 1, 18, 20), Art.C_GOLD if sel else Color("2a2438"))
		draw_rect(Rect2(cx - 8, cy, 16, 18), Color("120e18"))
		Art.draw_portrait(self, Data.look(roster[i]), cx - 1, cy + 4, 1.3, "normal", t)
	Art.draw_text_c(self, "ARROWS: PICK   ENTER: OK   ESC: BACK", 160, 170, Color(1, 1, 1, 0.5))
	Art.draw_text_c(self, "BEAT FIGHTERS IN STORY MODE TO UNLOCK THEM", 160, 160, Color("8a8494"))
