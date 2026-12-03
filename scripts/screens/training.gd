extends "res://scripts/screens/screen.gd"
## Training minigames: bag (rhythm), rope (timing), mitts (memory combos).
## params: type, story (bool), return {screen, params}

const Menu = preload("res://scripts/ui/menu.gd")
const KEYS := ["J", "K", "L"]
const ACTIONS := ["p_jab", "p_cross", "p_hook"]
const POSES := ["jab", "cross", "hook"]

var kind := "bag"
var phase := "intro"
var phase_t := 0.0
var score := 0
var combo := 0
var best_combo := 0
var gp := 0
var menu = null
var feedback := ""
var feedback_t := 0.0
var feedback_col := Color.WHITE
var punch_pose := ""
var punch_t := 0.0
var bag_hit := 0.0
# bag
var notes: Array = []
var clock := 0.0
var speed := 110.0
# rope
var phi := 0.0
var omega := 0.7
var jumps := 0
var misses := 0
var jump_t := -1.0
var stumble := 0.0
var last_frac := 0.0
# mitts
var seq: Array = []
var seq_pos := 0
var seq_time := 0.0
var seq_limit := 3.0
var round_i := 0
var show_t := 0.0
var bram_pose := "stand"

func _ready() -> void:
	kind = params.get("type", "bag")
	Sfx.music("street")
	match kind:
		"bag":
			var beat := 60.0 / 112.0
			var r := RandomNumberGenerator.new()
			r.randomize()
			var tt := 2.0
			for i in 40:
				tt += beat * (1 if r.randf() < 0.7 else 2) * (0.5 if r.randf() < 0.15 else 1.0)
				notes.append({"t": tt, "k": r.randi_range(0, 2), "done": false, "res": ""})
		"mitts":
			_next_seq()

func touch_mode() -> String:
	return "fight" if phase == "play" else "none"

func _title() -> String:
	return {"bag": "HEAVY BAG RHYTHM", "rope": "JUMP ROPE", "mitts": "MITT DRILLS"}.get(kind, "TRAINING")

func _help() -> String:
	match kind:
		"bag": return "PRESS J / K / L WHEN THE NOTE HITS THE LINE"
		"rope": return "PRESS SPACE TO JUMP WHEN THE ROPE REACHES YOUR FEET"
		_: return "WATCH BRAM'S CALL, THEN REPEAT IT WITH J / K / L"

func tick(delta: float) -> void:
	feedback_t -= delta
	punch_t -= delta
	bag_hit = maxf(0.0, bag_hit - delta * 3.0)
	phase_t += delta
	match phase:
		"intro":
			if phase_t > 1.2 and (pressed("confirm") or pressed("tap")) or phase_t > 4.0:
				phase = "play"
				phase_t = 0.0
		"play":
			match kind:
				"bag": _bag(delta)
				"rope": _rope(delta)
				"mitts": _mitts(delta)
		"done":
			var c: String = menu.update(self)
			if c == "again":
				Game.goto("training", params)
			elif c == "leave":
				var ret: Dictionary = params.get("return", {"screen": "hub", "params": {}})
				var rp: Dictionary = ret.get("params", {}).duplicate()
				rp["training_score"] = score
				Game.goto(ret.get("screen", "hub"), rp)

func _fb(txt: String, col: Color) -> void:
	feedback = txt
	feedback_col = col
	feedback_t = 0.5

func _punch(i: int) -> void:
	punch_pose = POSES[i]
	punch_t = 0.14

# ---------------------------------------------------------------- bag
func _bag(delta: float) -> void:
	clock += delta
	for i in 3:
		if Input.is_action_just_pressed(ACTIONS[i]):
			_punch(i)
			var best = null
			var bd := 999.0
			for n in notes:
				if n["done"]:
					continue
				var d: float = absf(n["t"] - clock)
				if d < bd:
					bd = d
					best = n
			if best != null and bd < 0.16:
				best["done"] = true
				if best["k"] == i:
					bag_hit = 1.0
					combo += 1
					best_combo = maxi(best_combo, combo)
					if bd < 0.06:
						score += 5
						best["res"] = "p"
						_fb("PERFECT", Art.C_GOLD)
						Sfx.sfx("hit", 1.1)
					else:
						score += 3
						best["res"] = "g"
						_fb("GOOD", Art.C_GREEN)
						Sfx.sfx("hit", 0.9, 0.7)
				else:
					best["res"] = "m"
					combo = 0
					_fb("WRONG", Art.C_RED)
					Sfx.sfx("block")
			else:
				Sfx.sfx("whoosh", 1.2, 0.5)
	for n in notes:
		if not n["done"] and clock - n["t"] > 0.16:
			n["done"] = true
			n["res"] = "m"
			combo = 0
			_fb("MISS", Art.C_RED)
	if clock > notes.back()["t"] + 1.0:
		_finish(score + best_combo * 2)

# ---------------------------------------------------------------- rope
func _rope(delta: float) -> void:
	if stumble > 0.0:
		stumble -= delta
		return
	phi += omega * delta
	var frac := fmod(phi, 1.0)
	if jump_t >= 0.0:
		jump_t += delta
		if jump_t > 0.42:
			jump_t = -1.0
	if pressed("p_dash") or pressed("confirm") or (pressed("tap") and not Game.touch_on()):
		if jump_t < 0.0:
			jump_t = 0.0
			Sfx.sfx("whoosh", 1.5, 0.4)
	if last_frac > 0.9 and frac < 0.1:
		var airborne := jump_t >= 0.06 and jump_t <= 0.38
		if airborne:
			jumps += 1
			combo += 1
			best_combo = maxi(best_combo, combo)
			omega = minf(2.3, omega + 0.045)
			Sfx.sfx("blip", 1.0 + combo * 0.02)
			if combo % 10 == 0:
				_fb("%d IN A ROW!" % combo, Art.C_GOLD)
		else:
			misses += 1
			combo = 0
			stumble = 0.9
			omega = maxf(0.7, omega - 0.25)
			_fb("TRIPPED!", Art.C_RED)
			Sfx.sfx("hit", 0.6)
			if misses >= 3:
				_finish(jumps * 3)
	last_frac = frac
	if jumps >= 50:
		_finish(jumps * 3 + 20)

# ---------------------------------------------------------------- mitts
func _next_seq() -> void:
	round_i += 1
	var n := mini(2 + round_i / 2, 7)
	seq.clear()
	for i in n:
		seq.append(randi_range(0, 2))
	seq_pos = 0
	seq_time = 0.0
	seq_limit = maxf(1.2, 0.55 * n + 1.0 - round_i * 0.05)
	show_t = 0.6 + n * 0.35
	bram_pose = "point"

func _mitts(delta: float) -> void:
	if show_t > 0.0:
		show_t -= delta
		if show_t <= 0.0:
			bram_pose = "block"
		return
	seq_time += delta
	for i in 3:
		if pressed(ACTIONS[i]):
			_punch(i)
			if seq[seq_pos] == i:
				seq_pos += 1
				Sfx.sfx("block", 1.3)
				bag_hit = 1.0
				if seq_pos >= seq.size():
					var pts: int = seq.size() * 4 + int(maxf(0.0, seq_limit - seq_time) * 5.0)
					score += pts
					combo += 1
					best_combo = maxi(best_combo, combo)
					_fb("NICE! +%d" % pts, Art.C_GOLD)
					Sfx.sfx("select")
					_after_round()
					return
			else:
				combo = 0
				_fb("WRONG ORDER", Art.C_RED)
				Sfx.sfx("hit", 0.6)
				_after_round()
				return
	if seq_time > seq_limit:
		combo = 0
		_fb("TOO SLOW", Art.C_RED)
		_after_round()

func _after_round() -> void:
	if round_i >= 12:
		_finish(score)
	else:
		_next_seq()

# ---------------------------------------------------------------- end
func _finish(points: int) -> void:
	phase = "done"
	phase_t = 0.0
	score = points
	gp = int(points * 0.9)
	if params.get("story", false):
		gp += 30
	Game.add_gp(gp)
	var best: int = int(Game.save["training_best"].get(kind, 0))
	if points > best:
		Game.save["training_best"][kind] = points
	Game.save_game()
	Sfx.sfx("bell", 1.2, 0.6)
	var items := [{"id": "leave", "label": "CONTINUE"}]
	if not params.get("story", false):
		items.append({"id": "again", "label": "TRAIN AGAIN"})
	menu = Menu.new(items)

# ---------------------------------------------------------------- draw
func _draw() -> void:
	Art.draw_bg(self, "gym" if not Game.flag("gym_burned") or Game.flag("gym_rebuilt") else "clinic", t)
	var kp := punch_pose if punch_t > 0.0 else ("idle" if fmod(t * 2.5, 2.0) < 1.0 else "idle2")
	match kind:
		"bag":
			var sway := bag_hit * 4.0
			draw_rect(Rect2(150, 0, 1, 80), Color("3a3a3a"))
			draw_rect(Rect2(144 + sway, 80, 14, 40), Color("8a3a2a"))
			draw_rect(Rect2(144 + sway, 82, 14, 2), Color("aa5a4a"))
			Art.draw_fighter(self, Data.look("kego"), kp, 128, 150, 1, t)
			_draw_lane()
		"rope":
			var yo := 0.0
			if jump_t >= 0.0:
				yo = -sin(clampf(jump_t / 0.42, 0.0, 1.0) * PI) * 14.0
			var pose := "kneel" if stumble > 0.0 else ("jab_wind" if jump_t >= 0.0 else "idle2")
			var th := fmod(phi, 1.0) * TAU
			var behind := sin(th) > 0.0
			if behind:
				_draw_rope(th, yo)
			Art.draw_fighter(self, Data.look("kego"), pose, 160, 150 + yo, 1, t)
			if not behind:
				_draw_rope(th, yo)
			Art.draw_text_c(self, "JUMPS %d   MISSES %d/3" % [jumps, misses], 160, 30, Art.C_WHITE)
		"mitts":
			Art.draw_fighter(self, Data.look("kego"), kp, 140, 150, 1, t)
			var L: Dictionary = Data.look("bram").duplicate()
			L["gloves"] = Color("d8d0a0")
			Art.draw_fighter(self, L, bram_pose, 176, 150, -1, t, Color(1, 1, 1, 0.5) if bag_hit > 0.5 else Color(0, 0, 0, 0))
			Art.panel(self, Rect2(60, 26, 200, 30))
			Art.draw_text_c(self, "ROUND %d/12" % round_i, 160, 30, Color("a8a0c0"))
			var sx := 160 - seq.size() * 9
			for i in seq.size():
				var vis := show_t > 0.0 and show_t < 0.6 + seq.size() * 0.35 - i * 0.35 or show_t <= 0.0
				var col: Color = Art.C_GREEN if i < seq_pos else (Art.C_GOLD if vis else Color("3a3448"))
				Art.draw_text(self, KEYS[seq[i]] if vis or show_t <= 0.0 else "?", sx + i * 18 + 6, 40, col, 2)
			if show_t <= 0.0:
				Art.bar(self, Rect2(80, 58, 160, 3), 1.0 - seq_time / seq_limit, Art.C_GOLD)
	draw_rect(Rect2(0, 0, 320, 14), Color(0, 0, 0, 0.6))
	Art.draw_text(self, _title(), 4, 4, Art.C_GOLD)
	Art.draw_text_r(self, "SCORE %d   COMBO %d" % [score, combo], 316, 4, Art.C_WHITE)
	if feedback_t > 0.0:
		var fc := feedback_col
		fc.a = clampf(feedback_t * 3.0, 0.0, 1.0)
		Art.draw_text_c(self, feedback, 160, 64, fc, 2)
	if phase == "intro":
		draw_rect(Rect2(0, 0, 320, 180), Color(0, 0, 0, 0.55))
		Art.draw_text_c(self, _title(), 160, 60, Art.C_GOLD, 2)
		Art.draw_text_c(self, _help(), 160, 80, Art.C_WHITE)
		Art.draw_text_c(self, "PRESS ENTER", 160, 96, Color(1, 1, 1, 0.5 + 0.5 * sin(t * 5.0)))
	elif phase == "done":
		draw_rect(Rect2(0, 0, 320, 180), Color(0, 0, 0, 0.55))
		Art.panel(self, Rect2(80, 48, 160, 80), Art.C_GOLD)
		Art.draw_text_c(self, "TRAINING DONE", 160, 54, Art.C_GOLD, 2)
		Art.draw_text_c(self, "SCORE %d   BEST COMBO %d" % [score, best_combo], 160, 72, Art.C_WHITE)
		Art.draw_text_c(self, "+%d GP" % gp, 160, 82, Art.C_GREEN)
		menu.draw(self, 160, 100, 0, true, t)

func _draw_lane() -> void:
	var y := 160
	draw_rect(Rect2(0, y - 8, 320, 18), Color(0, 0, 0, 0.6))
	draw_rect(Rect2(60, y - 9, 2, 20), Art.C_GOLD)
	var cols := [Color("e06060"), Color("60a0e0"), Color("60d060")]
	for n in notes:
		var x: float = 61.0 + (n["t"] - clock) * speed
		if x < 40.0 or x > 330.0:
			continue
		if n["done"] and n["res"] != "m":
			continue
		var c: Color = cols[n["k"]]
		if n["res"] == "m":
			c = Color(0.4, 0.4, 0.4)
		draw_rect(Rect2(x - 5, y - 6, 11, 13), c.darkened(0.4))
		draw_rect(Rect2(x - 4, y - 5, 9, 11), c)
		Art.draw_text(self, KEYS[n["k"]], x - 1, y - 2, Color.WHITE, 1, true)

func _draw_rope(th: float, yo: float) -> void:
	var hy := 150.0 - 30.0 + yo
	var r := 31.0 - yo
	for i in 29:
		var xx := -14.0 + i
		var k := 1.0 - pow(xx / 14.0, 2.0)
		var ry := hy + k * r * cos(th)
		draw_rect(Rect2(160 + xx, ry, 1, 1), Color("d8d0c0"))
