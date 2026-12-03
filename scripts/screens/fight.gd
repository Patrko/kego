extends "res://scripts/screens/screen.gd"
## The boxing match. params:
##  enemy, player (default kego), rounds, bg, music,
##  mode: story | spar | versus (you vs bot) | watch (bot vs bot) | survival | training | demo | test
##  bot_level (1-5), dummy (stand|guard|jab|counter|cpu), survival {wins, level},
##  scripted_loss, loss_time, loss_ok, tutorial, assist, return {screen, params}

const Fighter = preload("res://scripts/fight/fighter.gd")
const AI = preload("res://scripts/fight/ai.gd")
const Menu = preload("res://scripts/ui/menu.gd")
const Proxy = preload("res://scripts/ui/proxy.gd")
const STEP := 1.0 / 60.0
const FLOOR := 150.0
const BOT_SKILL := [0.45, 0.7, 1.0, 1.25, 1.5]
const DUMMIES := ["stand", "guard", "jab", "counter", "cpu"]

var LEFT := 18.0
var RIGHT := 302.0

var p1
var p2
var ai1 = null
var ai2
var edef := {}
var enemy_id := ""
var mode := "story"
var projectiles: Array = []
var markers: Array = []
var sparks: Array = []
var texts: Array = []
var impacts: Array = []
var phase := "intro"
var phase_before := ""
var phase_t := 0.0
var round_num := 1
var wins := [0, 0]
var rounds_to_win := 1
var round_time := 60.0
var timer := 60.0
var round_clock := 0.0
var hitstop := 0.0
var shake := 0.0
var slowmo := 0.0
var zoom_t := 0.0
var zoom_at := Vector2(160, 120)
var focus_t := 0.0
var focus_owner = null
var super_t := 0.0
var super_owner = null
var super_name := ""
var time := 0.0
var acc := 0.0
var bg := "gym"
var banner := ""
var banner_sub := ""
var banner_t := 0.0
var banner_col := Color.WHITE
var result := ""
var menu = null
var reward := 0
var assist := false
var round_winner := -1
var frame_press := {}
var tut_steps: Array = []
var world: Node2D
var hud: Node2D
var enemy_mult := 1.0
var show_moves := ""
var combo_hud := {"n": 0, "name": "", "t": 0.0, "dmg": 0.0}
var last_combo := {"n": 0, "dmg": 0.0, "name": ""}
var stale_hint_t := 0.0
var dummy := "stand"
var dummy_t := 0.0
var new_combos: Array = []

func _ready() -> void:
	mode = params.get("mode", "story")
	enemy_id = params.get("enemy", "punk_dex")
	assist = params.get("assist", false)
	dummy = params.get("dummy", "stand")
	var pid: String = params.get("player", "kego")
	var free_mode: bool = mode in ["demo", "watch", "versus", "survival", "training"]
	var pdef: Dictionary = Game.player_def(pid) if not free_mode or (pid == "kego" and Game.in_game) else Data.fighter(pid).duplicate(true)
	if free_mode and pid == "kego" and not Game.in_game:
		pdef = Game.player_def("kego")
	edef = Data.fighter(enemy_id).duplicate(true)
	if edef.is_empty():
		push_error("Unknown fighter " + enemy_id)
		edef = Data.fighter("punk_dex").duplicate(true)
	if params.has("scale"):
		var s: float = params["scale"]
		edef["hp"] = float(edef.get("hp", 100)) * s
		edef["power"] = float(edef.get("power", 1.0)) * (0.5 + 0.5 * s)
	if mode in ["versus", "watch", "survival", "training"]:
		edef["hp"] = minf(float(edef.get("hp", 100)), 220.0)
	if assist:
		edef["hp"] = float(edef.get("hp", 100)) * 0.7
		edef["power"] = float(edef.get("power", 1.0)) * 0.75
	enemy_mult = Game.enemy_damage_mult() if mode in ["story", "spar"] else 1.0
	p1 = Fighter.new()
	p1.setup(pid, pdef, not mode in ["demo", "test", "watch"], 110.0, 1)
	p2 = Fighter.new()
	p2.setup(enemy_id, edef, false, 210.0, -1)
	if pid == enemy_id:
		p2.L["shorts"] = Color("303030")
		p2.L["gloves"] = Color("3060c0")
		p2.display_name += " (MIRROR)"
	var skill := Game.enemy_skill_mult() if mode in ["story", "spar"] else 1.0
	if params.has("bot_level"):
		skill = BOT_SKILL[clampi(int(params["bot_level"]) - 1, 0, 4)]
	if mode == "test":
		skill = 1.0
	ai2 = AI.new()
	ai2.setup(p2, p1, edef.get("ai", {}), skill)
	if mode in ["demo", "test", "watch"]:
		ai1 = AI.new()
		var l1: float = BOT_SKILL[clampi(int(params.get("bot_level_1", params.get("bot_level", 3))) - 1, 0, 4)] if mode == "watch" else 1.0
		ai1.setup(p1, p2, pdef.get("ai", {"aggression": 0.6, "guard": 0.5, "combo": 0.5}), l1)
	if mode == "training":
		p1.endless = true
		p2.endless = true
	if mode == "survival" and params.has("p1_hp"):
		p1.hp = clampf(float(params["p1_hp"]), 20.0, p1.max_hp)
	var rounds: int = int(params.get("rounds", edef.get("rounds", 1)))
	rounds_to_win = int((rounds + 1) / 2)
	round_time = float(params.get("time", edef.get("time", 60)))
	if mode == "training":
		round_time = 9999.0
	bg = params.get("bg", edef.get("bg", "gym"))
	if params.get("tutorial", false):
		tut_steps = [["move", "A / D : MOVE", false], ["jab", "J : JAB (FAST)", false], ["cross", "K : CROSS (STRONG)", false],
			["hook", "L : HOOK (HEAVY)", false], ["combo", "J > K : ONE TWO COMBO", false], ["guard", "HOLD BACK : GUARD", false],
			["dash", "SPACE : SLIP DASH", false], ["duck", "HOLD DOWN : DUCK", false]]
	world = Proxy.new()
	world.cb = _draw_world
	add_child(world)
	hud = Proxy.new()
	hud.cb = _draw_hud
	hud.z_index = 10
	add_child(hud)
	if mode != "test":
		Sfx.music(params.get("music", edef.get("music", "fight")))
	start_round()

func touch_mode() -> String:
	return "fight" if mode != "watch" and mode != "demo" and phase != "results" else "none"

func start_round() -> void:
	var keep_hp: float = p1.hp
	p1.reset_round(110.0, 1)
	p2.reset_round(210.0, -1)
	if mode == "survival" and round_num == 1 and params.has("p1_hp"):
		p1.hp = clampf(keep_hp, 20.0, p1.max_hp)
		p1.hp_trail = p1.hp
	projectiles.clear()
	markers.clear()
	timer = round_time
	round_clock = 0.0
	focus_t = 0.0
	p1.tscale = 1.0
	p2.tscale = 1.0
	phase = "intro"
	phase_t = 0.0
	var final: bool = wins[0] == rounds_to_win - 1 and wins[1] == rounds_to_win - 1 and rounds_to_win > 1
	var sub: String = p2.display_name.to_upper() if round_num == 1 else ""
	if mode == "survival" and round_num == 1:
		sub = "SURVIVAL FIGHT %d" % (int(params.get("survival", {}).get("wins", 0)) + 1)
	if mode == "training":
		_banner("TRAINING ROOM", "PAUSE FOR COMBO LIST", Art.C_GOLD, 1.4)
	else:
		_banner("FINAL ROUND" if final else ("ROUND %d" % round_num), sub, Art.C_WHITE, 1.2)

func _banner(txt: String, sub: String = "", col: Color = Color.WHITE, dur: float = 1.2) -> void:
	banner = txt
	banner_sub = sub
	banner_col = col
	banner_t = dur

# ------------------------------------------------------------ loop
func tick(delta: float) -> void:
	world.queue_redraw()
	hud.queue_redraw()
	var sk: float = shake if Game.settings.get("shake", true) else 0.0
	var off := Vector2(round(randf_range(-sk, sk)), round(randf_range(-sk, sk))) if sk > 0.3 else Vector2.ZERO
	zoom_t = maxf(0.0, zoom_t - delta)
	var z := 1.0 + 0.22 * clampf(zoom_t * 2.0, 0.0, 1.0)
	world.scale = Vector2(z, z)
	world.position = off + zoom_at * (1.0 - z)
	shake = maxf(0.0, shake - delta * 18.0)
	banner_t -= delta
	stale_hint_t -= delta
	combo_hud["t"] = float(combo_hud["t"]) - delta
	_update_fx(delta)
	if mode == "test":
		return
	if phase == "paused":
		_pause_update()
		return
	if phase == "results":
		_results_update()
		return
	if pressed("pause") and phase in ["fight", "intro"] and mode != "demo":
		phase_before = phase
		phase = "paused"
		_build_pause()
		Sfx.sfx("select")
		return
	if mode == "watch" and pressed("back"):
		Game.goto("versus")
		return
	for a in ["p_jab", "p_cross", "p_hook", "p_dash", "p_special", "p_focus"]:
		if Input.is_action_just_pressed(a):
			frame_press[a] = true
	acc += delta
	var n := 0
	while acc >= STEP and n < 5:
		acc -= STEP
		n += 1
		step(STEP)

func _build_pause() -> void:
	var items := [{"id": "resume", "label": "RESUME"}, {"id": "moves", "label": "MOVE LIST"}, {"id": "combos", "label": "COMBO LIST"}]
	if mode == "training":
		items.append({"id": "dummy", "label": "DUMMY", "right": dummy.to_upper()})
		items.append({"id": "reset", "label": "RESET POSITIONS"})
	items.append({"id": "retry", "label": "RESTART FIGHT"})
	items.append({"id": "quit", "label": "QUIT FIGHT"})
	var keep: int = menu.index if menu != null else 0
	menu = Menu.new(items)
	menu.index = clampi(keep, 0, items.size() - 1)

func step(dt: float) -> void:
	phase_t += dt
	match phase:
		"intro":
			_sim(dt, false)
			if phase_t >= 1.3 and banner != "FIGHT!":
				_banner("FIGHT!", "", Art.C_GOLD, 0.7)
				Sfx.sfx("bell", 1.0, 0.7)
			if phase_t >= 1.8:
				phase = "fight"
				phase_t = 0.0
		"fight":
			_sim(dt, true)
		"ko":
			_sim(dt, false)
			if phase_t >= 2.4:
				_end_round()
		"round_end":
			_sim(dt, false)
			if phase_t >= 2.2:
				if wins[0] >= rounds_to_win or wins[1] >= rounds_to_win:
					_finish(wins[0] >= rounds_to_win)
				else:
					round_num += 1
					start_round()
		"story_end":
			_sim(dt, false)
			if phase_t >= 2.0:
				_finish(false, true)

func _blank() -> Dictionary:
	return {"move": 0.0, "up": false, "down": false, "jab": false, "cross": false, "hook": false,
		"special": false, "focus": false, "dash": false, "attack": "", "power": ""}

func _player_input() -> Dictionary:
	var inp := _blank()
	inp["move"] = (1.0 if Input.is_action_pressed("p_right") else 0.0) - (1.0 if Input.is_action_pressed("p_left") else 0.0)
	inp["up"] = Input.is_action_pressed("p_up")
	inp["down"] = Input.is_action_pressed("p_down")
	inp["jab"] = frame_press.get("p_jab", false)
	inp["cross"] = frame_press.get("p_cross", false)
	inp["hook"] = frame_press.get("p_hook", false)
	inp["dash"] = frame_press.get("p_dash", false)
	inp["special"] = frame_press.get("p_special", false)
	inp["focus"] = frame_press.get("p_focus", false)
	frame_press.clear()
	return inp

## Training dummy behaviour.
func _dummy_input(dt: float) -> Dictionary:
	var inp := _blank()
	var toward := 1.0 if p1.x >= p2.x else -1.0
	match dummy:
		"guard":
			inp["move"] = -toward
			inp["down"] = p1.crouching or (p1.state == "attack" and p1.atk.get("h", "high") == "low")
		"jab":
			dummy_t -= dt
			if dummy_t <= 0.0 and p2.is_free():
				dummy_t = 1.4
				inp["attack"] = "jab"
		"counter":
			if p1.state == "attack" and p1.atk_t > float(p1.atk["st"]) - 0.1:
				inp["move"] = -toward
			elif p2.counter_t > 0.0 and absf(p1.x - p2.x) < 40.0:
				inp["attack"] = "cross"
	return inp

func _sim(dt: float, live: bool) -> void:
	if hitstop > 0.0:
		hitstop -= dt
		return
	if super_t > 0.0:
		super_t -= dt
		return
	var wdt := dt
	if slowmo > 0.0:
		slowmo -= dt
		wdt *= 0.3
	time += wdt
	if focus_t > 0.0:
		focus_t -= wdt
		var victim = p2 if focus_owner == p1 else p1
		victim.tscale = 0.45 if focus_t > 0.0 else 1.0
	var i1 := _blank()
	var i2 := _blank()
	if live:
		if ai1 != null:
			i1 = ai1.get_input(wdt, self)
		else:
			i1 = _player_input()
			_track_tutorial(i1)
		if mode == "training" and dummy != "cpu":
			i2 = _dummy_input(wdt)
		else:
			i2 = ai2.get_input(wdt, self)
	if phase == "intro":
		p1.pose = "idle" if fmod(time * 2.5, 2.0) < 1.0 else "idle2"
		p2.pose = "idle" if fmod(time * 2.5, 2.0) < 1.0 else "idle2"
	p1.update(wdt, i1, p2, self)
	p2.update(wdt, i2, p1, self)
	_separate()
	p1.x = clampf(p1.x, LEFT, RIGHT)
	p2.x = clampf(p2.x, LEFT, RIGHT)
	_update_projectiles(wdt)
	_update_markers(wdt)
	if p2.state != "hit" and int(combo_hud["n"]) > 0 and combo_hud.get("side", 0) == 0:
		_close_combo()
	if live:
		timer -= wdt
		round_clock += wdt
		if params.get("scripted_loss", false):
			if p1.hp <= p1.max_hp * 0.22 or round_clock >= float(params.get("loss_time", 40.0)):
				_story_loss()
				return
		if timer <= 0.0:
			timer = 0.0
			_banner("TIME!", "", Art.C_GOLD, 1.5)
			Sfx.sfx("bell")
			phase = "ko"
			phase_t = 0.6
			projectiles.clear()
			markers.clear()

func _close_combo() -> void:
	if int(combo_hud["n"]) >= 2:
		last_combo = {"n": combo_hud["n"], "dmg": combo_hud["dmg"], "name": combo_hud["name"]}
	combo_hud["n"] = 0
	combo_hud["dmg"] = 0.0
	combo_hud["name"] = ""

func _separate() -> void:
	if p1.airborne() or p2.airborne() or p1.is_down() or p2.is_down():
		return
	if (p1.state == "dash" and p1.invuln_t > 0.0) or (p2.state == "dash" and p2.invuln_t > 0.0):
		return
	if p1.alpha < 0.5 or p2.alpha < 0.5:
		return
	var d: float = p2.x - p1.x
	var minimum := 18.0
	if absf(d) < minimum:
		var s := 1.0 if d >= 0.0 else -1.0
		var mid: float = (p1.x + p2.x) / 2.0
		p1.x = mid - s * minimum / 2.0
		p2.x = mid + s * minimum / 2.0
		if p1.x < LEFT:
			p2.x += LEFT - p1.x
			p1.x = LEFT
		if p2.x > RIGHT:
			p1.x -= p2.x - RIGHT
			p2.x = RIGHT

# ------------------------------------------------------------ hits
func try_hit(att, def, atk: Dictionary) -> void:
	if def.is_down():
		return
	var dx: float = def.x - att.x
	var reach := float(atk["reach"]) + 14.0
	if absf(dx) > reach:
		return
	if absf(dx) > 4.0 and int(signf(dx)) != att.facing:
		return
	att.atk_hit = true
	var info := {"dmg": float(atk["dmg"]) * att.power_mult, "stun": atk["stun"], "push": float(atk["push"]) * att.facing,
		"h": atk["h"], "launch": atk.get("launch", false), "meter": atk.get("meter", 0.0), "drain": atk.get("drain", 0.0),
		"big": atk.get("big", false) or float(atk["dmg"]) >= 10.0, "kind": "punch", "anti_duck": atk.get("anti_duck", false),
		"move": att.atk_name, "crumple": atk.get("crumple", false), "special": atk.get("special", false)}
	var res := resolve_hit(att, def, info, def.x - att.facing * 5.0, -32.0 if atk["h"] == "high" else -18.0)
	att.atk_result = res
	if res == "whiff":
		att.atk_hit = false
		att.atk_whiffed = false

func _find_route(att) -> Dictionary:
	for r in Fighter.ROUTES:
		var seq: Array = r["seq"]
		var cm: Array = att.combo_moves
		if cm.size() < seq.size():
			continue
		var ok := true
		for i in seq.size():
			if cm[cm.size() - seq.size() + i] != seq[i]:
				ok = false
				break
		if ok:
			return r
	return {}

func resolve_hit(att, def, info: Dictionary, hx: float, hy: float) -> String:
	if def.invuln_t > 0.0:
		if def.state == "dash":
			if def.time - def.dash_start < 0.1 and info["kind"] == "punch":
				def.counter_t = maxf(def.counter_t, 0.8)
				def.stats["slips"] += 1
				def.meter = minf(100.0, def.meter + 8.0)
				add_text(def.x, -62, "PERFECT SLIP!", Art.C_GOLD)
				slowmo = maxf(slowmo, 0.35)
				Sfx.sfx("counter", 1.3, 0.6)
			elif def.is_player:
				add_text(def.x, -60, "SLIP!", Art.C_BLUE)
			_tut("dash")
		def.meter = minf(100.0, def.meter + 4.0)
		return "whiff"
	if def.airborne() and def.juggles >= 3:
		return "whiff"
	if info["h"] == "high" and def.crouching and not info.get("anti_duck", false) and def.state in ["idle", "walk", "crouch", "guardstun"]:
		if def.is_player:
			add_text(def.x, -46, "DUCK!", Art.C_BLUE)
			_tut("duck")
		def.meter = minf(100.0, def.meter + 3.0)
		return "whiff"
	var dmg: float = info["dmg"]
	if att != null and not att.is_player and mode in ["story", "spar"]:
		dmg *= enemy_mult
	if att != null and att.is_player and assist:
		dmg *= 1.15
	var blockable: bool = not info.get("unblockable", false)
	var guarded: bool = def.guarding and def.state in ["idle", "walk", "crouch", "guardstun"] and (info["h"] == "high" or def.crouching) and blockable
	if guarded:
		if att != null and info["kind"] == "punch" and def.has_tech("counter") and def.time - def.guard_start < 0.16:
			def.counter_t = 0.9
			def.meter = minf(100.0, def.meter + 10.0)
			def.stats["parries"] += 1
			if att.state == "attack":
				att.enter_hit(0.5, -att.facing * 60.0, false, false)
			add_text(def.x, -62, "PARRY!", Art.C_GOLD)
			Sfx.sfx("counter")
			add_sparks(hx, hy, Color.WHITE, 10)
			_impact(hx, hy, Color.WHITE, true)
			hitstop = 0.1
			return "parry"
		var chip: float = dmg * 0.15 / def.def_mult
		def.hp = maxf(1.0, def.hp - chip)
		def.stamina -= dmg * 1.5 / def.def_mult
		def.meter = minf(100.0, def.meter + dmg * 0.3)
		if att != null and info["kind"] == "punch":
			att.push_v = -att.facing * 40.0
		if def.is_player:
			_tut("guard")
		if def.stamina <= 0.0:
			def.stamina = 0.0
			def.enter_hit(0.9, float(info["push"]) * 0.5, false, false)
			add_text(def.x, -62, "GUARD BREAK!", Art.C_RED)
			Sfx.sfx("hit_big")
			shake = 4.0
			return "break"
		def.enter_guardstun(float(info["stun"]) * 0.6, float(info["push"]) * 0.8)
		Sfx.sfx("block")
		add_sparks(hx, hy, Color("b0b0c0"), 4)
		hitstop = 0.03
		return "block"
	# clean hit
	var stun: float = info["stun"]
	var push: float = info["push"]
	var launch: bool = info.get("launch", false)
	var counter := false
	if att != null and att.counter_t > 0.0 and info["kind"] == "punch":
		dmg *= 1.8
		att.counter_t = 0.0
		counter = true
		add_text(att.x, -66, "COUNTER!", Art.C_GOLD)
		Sfx.sfx("counter", 0.8)
	elif def.state == "attack" and def.atk_t < float(def.atk["st"]):
		dmg *= 1.2
		add_text(def.x, -58, "PUNISH", Color("ffa040"))
	if def.state != "hit":
		def.combo_taken = 0
	def.combo_taken += 1
	if def.combo_taken > 1:
		dmg *= maxf(0.45, 1.0 - 0.1 * (def.combo_taken - 1))
		stun *= maxf(0.5, 1.0 - 0.07 * (def.combo_taken - 1))
		push *= 1.0 + 0.15 * (def.combo_taken - 1)
	if def.combo_taken >= 8 and info["kind"] == "punch" and not info.get("special", false):
		launch = true
		push *= 1.6
		add_text(def.x, -70, "BREAK AWAY", Color("c8c0d8"))
	# spam check: the same punch again and again loses power
	var route := {}
	if att != null and info["kind"] == "punch":
		var mv: String = info.get("move", "")
		if not info.get("special", false):
			var sm: float = att.stale_mult(mv)
			if sm < 1.0:
				dmg *= sm
				stun *= lerpf(1.0, sm, 0.6)
				def.meter = minf(100.0, def.meter + (1.0 - sm) * 10.0)
				if sm <= 0.66 and att.is_player and stale_hint_t <= 0.0:
					stale_hint_t = 2.0
					add_text(att.x, -76, "STALE! MIX IT UP", Color("a0a0b0"))
		if def.combo_taken == 1:
			att.combo_moves.clear()
		att.combo_moves.append(mv)
		route = _find_route(att)
		if not route.is_empty():
			dmg *= float(route["bonus"])
			att.meter = minf(100.0, att.meter + 8.0)
	var armored: bool = def.armor_t > 0.0
	if armored:
		dmg *= 0.5
	dmg /= def.def_mult
	def.hp -= dmg
	if att != null:
		att.stats["hits"] += 1
		att.stats["dmg"] += dmg
		att.stats["max_combo"] = maxi(att.stats["max_combo"], def.combo_taken)
		att.meter = minf(100.0, att.meter + float(info.get("meter", 2.0)))
		if not route.is_empty():
			_on_route(att, route)
		if att == p1 or (mode == "watch" and att == p1):
			if def.combo_taken == 1:
				combo_hud["dmg"] = 0.0
				combo_hud["name"] = ""
			combo_hud["n"] = def.combo_taken
			combo_hud["dmg"] = float(combo_hud["dmg"]) + dmg
			combo_hud["t"] = 1.5
			combo_hud["side"] = 0
			if not route.is_empty():
				combo_hud["name"] = route["name"]
	def.meter = minf(100.0, def.meter + dmg * 0.5)
	def.stamina = maxf(0.0, def.stamina - float(info.get("drain", 0.0)))
	if info.get("slow", 0.0) > 0.0:
		def.slow_t = maxf(def.slow_t, float(info["slow"]))
		add_text(def.x, -56, "FROZEN", Color("a0e0ff"))
	if info.get("hex", 0.0) > 0.0:
		def.hex_t = maxf(def.hex_t, float(info["hex"]))
		add_text(def.x, -56, "HEXED", Color("c070ff"))
	if params.get("scripted_loss", false) and def == p1:
		def.hp = maxf(def.hp, 1.0)
	var big: bool = info.get("big", false) or counter or not route.is_empty()
	var col: Color = info.get("color", Color("fff0a0"))
	add_sparks(hx, hy, col, 12 if big else 6)
	_impact(hx, hy, col if not counter else Art.C_GOLD, big)
	Sfx.sfx("hit_big" if big else "hit")
	if def.hp <= 0.0:
		def.hp = 0.0
		_ko(def, att)
		return "ko"
	if armored:
		add_sparks(hx, hy, Color("c8c0b0"), 4)
	else:
		def.enter_hit(stun * (1.3 if counter else 1.0), push, launch, info["h"] == "low")
		if info.get("crumple", false) and def.stamina <= 0.0 and not def.airborne():
			def.state_t = 1.1
			def.pose = "kneel"
			add_text(def.x, -60, "CRUMPLE!", Color("ff9050"))
	hitstop = 0.11 if big else 0.05
	shake = maxf(shake, 4.0 if big else 2.0)
	if def.combo_taken >= 3 and att != null and att != p1:
		add_text(att.x, -74, "%d HITS" % def.combo_taken, Color("ffb050"))
	if def.combo_taken >= 2 and att == p1:
		_tut("combo")
	return "hit"

func _on_route(att, route: Dictionary) -> void:
	var nm: String = route["name"]
	add_text(att.x, -84, nm + "!", Art.C_GOLD)
	Sfx.sfx("select", 1.5, 0.6)
	var n: int = route["seq"].size()
	if n > int(att.stats["best_route_len"]):
		att.stats["best_route_len"] = n
		att.stats["best_route"] = nm
	if att.is_player and att.id == "kego" and mode != "watch":
		if Game.learn_combo(nm):
			new_combos.append(nm)
			add_text(att.x, -94, "NEW COMBO", Art.C_GREEN)

func _ko(def, att) -> void:
	def.knock_down()
	if att != null:
		def.push_v = att.facing * 160.0
		att.state = "idle"
		att.rush_queue.clear()
	phase = "ko"
	phase_t = 0.0
	slowmo = 0.9
	hitstop = 0.18
	shake = 7.0
	zoom_t = 1.4
	zoom_at = Vector2(clampf(def.x, 60.0, 260.0), FLOOR - 30.0)
	projectiles.clear()
	markers.clear()
	focus_t = 0.0
	p1.tscale = 1.0
	p2.tscale = 1.0
	Sfx.sfx("bell")
	Sfx.sfx("crowd", 1.0, 0.7)
	_banner("K.O.", "", Art.C_RED, 2.0)
	_close_combo()

func _story_loss() -> void:
	phase = "story_end"
	phase_t = 0.0
	p1.state = "hit"
	p1.state_t = 9.0
	p1.pose = "kneel"
	p2.state = "victory"
	projectiles.clear()
	markers.clear()
	slowmo = 1.0
	shake = 5.0
	zoom_t = 1.2
	zoom_at = Vector2(clampf(p1.x, 60.0, 260.0), FLOOR - 30.0)
	Sfx.sfx("hit_big")
	_banner("...", "", Art.C_GREY, 2.0)

func _end_round() -> void:
	var r1: float = p1.hp / p1.max_hp
	var r2: float = p2.hp / p2.max_hp
	if p1.is_down() and not p2.is_down():
		round_winner = 1
	elif p2.is_down() and not p1.is_down():
		round_winner = 0
	else:
		round_winner = 0 if r1 >= r2 else 1
	wins[round_winner] += 1
	var w = p1 if round_winner == 0 else p2
	var l = p2 if round_winner == 0 else p1
	w.state = "victory"
	if not l.is_down():
		l.state = "hit"
		l.state_t = 9.0
		l.pose = "sad"
	phase = "round_end"
	phase_t = 0.0
	_banner(w.display_name.to_upper() + " WINS", "ROUND %d" % round_num if rounds_to_win > 1 else "", Art.C_GOLD, 2.0)

func _finish(won: bool, story_loss: bool = false) -> void:
	phase = "results"
	result = "story" if story_loss else ("win" if won else "lose")
	if mode == "demo":
		round_num = 1
		wins = [0, 0]
		start_round()
		return
	reward = 0
	var items := []
	match mode:
		"story", "spar":
			if won:
				var first: bool = not enemy_id in Game.save["defeated"]
				reward = int(edef.get("reward", 100))
				if mode == "spar" or not first:
					reward = int(reward * 0.5)
				if assist:
					reward = int(reward * 0.7)
				Game.add_gp(reward)
				Game.mark_defeated(enemy_id)
				Game.save["fights_won"] = int(Game.save["fights_won"]) + 1
				if mode == "spar":
					Game.save["spar_wins"][enemy_id] = int(Game.save["spar_wins"].get(enemy_id, 0)) + 1
			elif story_loss:
				reward = int(edef.get("reward", 50))
				Game.add_gp(reward)
			else:
				Game.save["fights_lost"] = int(Game.save["fights_lost"]) + 1
				Game.save["losses"][enemy_id] = int(Game.save["losses"].get(enemy_id, 0)) + 1
			Game.save_game()
			Sfx.music("hope" if won else "sad")
			if won or story_loss:
				items.append({"id": "continue", "label": "CONTINUE"})
			else:
				if params.get("loss_ok", false):
					items.append({"id": "continue", "label": "CONTINUE THE STORY"})
				items.append({"id": "retry", "label": "TRY AGAIN"})
				if not assist:
					items.append({"id": "assist", "label": "TRY AGAIN (ASSIST)"})
				items.append({"id": "giveup", "label": "BACK TO GYM"})
		"survival":
			var sv: Dictionary = params.get("survival", {"wins": 0, "level": 1})
			if won:
				Sfx.music("hope")
				items.append({"id": "next", "label": "NEXT FIGHT"})
				items.append({"id": "giveup", "label": "STOP HERE"})
			else:
				Sfx.music("sad")
				var total := int(sv.get("wins", 0))
				if total > int(Game.settings.get("survival_best", 0)):
					Game.settings["survival_best"] = total
					Game.save_settings()
				items.append({"id": "retry_sv", "label": "START AGAIN"})
				items.append({"id": "giveup", "label": "BACK"})
		_:
			Sfx.music("hope" if won or mode == "watch" else "sad")
			items.append({"id": "retry", "label": "REMATCH"})
			items.append({"id": "giveup", "label": "BACK"})
	if not new_combos.is_empty() and Game.in_game:
		Game.save_game()
	menu = Menu.new(items)

func _return_params() -> Array:
	var ret: Dictionary = params.get("return", {})
	var scr: String = ret.get("screen", "hub" if mode in ["story", "spar"] else "versus")
	var rp: Dictionary = ret.get("params", {}).duplicate()
	rp["fight_result"] = result
	rp["fight_enemy"] = enemy_id
	return [scr, rp]

func _results_update() -> void:
	if menu == null:
		return
	var c: String = menu.update(self)
	match c:
		"continue":
			var r := _return_params()
			Game.goto(r[0], r[1])
		"retry":
			Game.goto("fight", params)
		"assist":
			var p := params.duplicate()
			p["assist"] = true
			Game.goto("fight", p)
		"next":
			Game.goto("fight", survival_next(params, p1.hp))
		"retry_sv":
			var p2p := params.duplicate(true)
			p2p["survival"] = {"wins": 0, "level": 1}
			p2p.erase("p1_hp")
			p2p["bot_level"] = 1
			Game.goto("fight", p2p)
		"giveup":
			if mode in ["story", "spar"]:
				Game.goto("hub")
			else:
				Game.goto("versus")

## Builds the params for the next survival fight.
static func survival_next(prev: Dictionary, hp_left: float) -> Dictionary:
	var sv: Dictionary = prev.get("survival", {"wins": 0, "level": 1}).duplicate()
	sv["wins"] = int(sv.get("wins", 0)) + 1
	sv["level"] = clampi(1 + int(sv["wins"]) / 2, 1, 5)
	var pool := []
	for id in Data.fighters:
		if Data.fighters[id].get("versus", true) and id != prev.get("player", "kego"):
			pool.append(id)
	var e: String = pool[randi() % pool.size()]
	var bgs := ["gym", "street_night", "pit", "arena_small", "arena_league", "rooftop", "stadium", "lab", "old_arena", "dawn_road"]
	var p := prev.duplicate(true)
	p["enemy"] = e
	p["survival"] = sv
	p["bot_level"] = sv["level"]
	p["p1_hp"] = hp_left + 30.0
	p["bg"] = bgs[randi() % bgs.size()]
	p["rounds"] = 1
	return p

func _pause_update() -> void:
	if show_moves != "":
		if pressed("confirm") or pressed("back") or pressed("pause") or menu_tap():
			show_moves = ""
		return
	if pressed("pause"):
		phase = phase_before
		return
	var c: String = menu.update(self)
	match c:
		"resume", "__back":
			phase = phase_before
		"moves":
			show_moves = "moves"
		"combos":
			show_moves = "combos"
		"dummy":
			dummy = DUMMIES[(DUMMIES.find(dummy) + 1) % DUMMIES.size()]
			params["dummy"] = dummy
			_build_pause()
		"reset":
			p1.reset_round(110.0, 1)
			p2.reset_round(210.0, -1)
			phase = phase_before
		"retry":
			Game.goto("fight", params)
		"quit":
			if mode in ["versus", "watch", "survival", "training"]:
				Game.goto("versus")
			elif mode == "story" and params.get("tutorial", false):
				Game.goto("title")
			else:
				Game.goto("hub")

func menu_tap() -> bool:
	return Input.is_action_just_pressed("tap")

# ------------------------------------------------------------ powers / fx api (called by fighters)
func focus_active() -> bool:
	return focus_t > 0.0

func start_focus(f) -> void:
	focus_t = 3.5
	focus_owner = f
	add_text(f.x, -70, "IRON FOCUS", Color("a0c8ff"))
	Sfx.sfx("power", 0.6)

func super_flash(f, sname: String) -> void:
	super_t = 0.45
	super_owner = f
	super_name = sname
	Sfx.sfx("power", 1.2)
	shake = 3.0

func on_power(f, p: Dictionary) -> void:
	add_text(f.x, -66, p.get("name", "POWER"), Color(p.get("color", "#ffd25a")))
	match p.get("elem", p.get("kind", "")):
		"fire": Sfx.sfx("fire")
		"ice", "frost": Sfx.sfx("ice")
		"bolt", "lightning": Sfx.sfx("zap")
		"gravity", "pull", "crush": Sfx.sfx("gravity")
		_: Sfx.sfx("power", 0.9)

func on_surge(f, p: Dictionary) -> void:
	f.L["aura"] = Color(p.get("aura", "#ff3030"))
	f.power_mult *= float(p.get("mult", 1.25))
	f.speed_mult *= float(p.get("speed_mult", 1.15))
	_banner(p.get("name", "SURGE!"), p.get("line", ""), Color(p.get("aura", "#ff3030")), 1.6)
	Sfx.sfx("power", 0.5)
	Sfx.sfx("slam", 1.2, 0.6)
	shake = 6.0
	hitstop = 0.15
	add_sparks(f.x, -30, Color(p.get("aura", "#ff3030")), 20)

func on_rope(f) -> void:
	add_text(f.x, -50, "ROPES!", Color("ffb050"))
	Sfx.sfx("block", 0.6)
	shake = maxf(shake, 3.0)

func spawn_projectile(owner, p: Dictionary) -> void:
	var kind: String = p.get("kind", "projectile")
	var h: String = p.get("h", "high")
	var pr := {"owner": owner, "x": owner.x + owner.facing * 14.0, "y": -30.0 if h == "high" else -9.0,
		"vx": owner.facing * float(p.get("speed", 150.0)), "dmg": float(p.get("dmg", 8.0)) * owner.power_mult, "h": h,
		"elem": p.get("elem", "fire"), "color": Color(p.get("color", "#ff8030")), "life": float(p.get("life", 3.0)),
		"slow": float(p.get("slow", 0.0)), "hex": float(p.get("hex", 0.0)), "delay": float(p.get("delay", 0.0)),
		"w": float(p.get("w", 6.0)), "t": 0.0, "missed": false, "kind": kind}
	if kind == "clones":
		pr["x"] = owner.x - owner.facing * 10.0
		pr["elem"] = "shade"
		pr["vx"] = owner.facing * 200.0
		pr["w"] = 8.0
	if kind == "breath":
		pr["elem"] = "frost"
		pr["w"] = 14.0
	projectiles.append(pr)

func slam(owner, p: Dictionary) -> void:
	for dir in [-1, 1]:
		projectiles.append({"owner": owner, "x": owner.x + dir * 10.0, "y": -4.0, "vx": dir * float(p.get("speed", 170.0)),
			"dmg": float(p.get("dmg", 10.0)) * owner.power_mult, "h": "low", "elem": "shock", "color": Color(p.get("color", "#c8a070")),
			"life": 1.6, "slow": 0.0, "hex": 0.0, "delay": 0.0, "w": 8.0, "t": 0.0, "missed": false, "kind": "shock"})
	Sfx.sfx("slam")
	shake = 6.0
	add_sparks(owner.x, -2, Color(p.get("color", "#c8a070")), 16)
	add_dust(owner.x, 10)

func add_marker(owner, mx: float, p: Dictionary, delay: float) -> void:
	markers.append({"owner": owner, "x": clampf(mx, LEFT, RIGHT), "delay": delay, "t": 0.0, "done": false,
		"dmg": float(p.get("dmg", 10.0)) * owner.power_mult, "kind": p.get("kind", "lightning"),
		"color": Color(p.get("color", "#ffe060")), "r": float(p.get("radius", 16.0)), "slow": float(p.get("slow", 0.0))})

func add_sparks(x: float, y: float, col: Color, n: int) -> void:
	for i in n:
		var a := randf() * TAU
		var s := randf_range(40.0, 130.0)
		sparks.append({"x": x, "y": FLOOR + y, "vx": cos(a) * s, "vy": sin(a) * s - 30.0, "life": randf_range(0.15, 0.4), "col": col, "g": 300.0})

func add_dust(x: float, n: int) -> void:
	for i in n:
		sparks.append({"x": x + randf_range(-6, 6), "y": FLOOR - 1, "vx": randf_range(-40, 40), "vy": randf_range(-25, -5),
			"life": randf_range(0.25, 0.5), "col": Color(0.75, 0.7, 0.65, 0.7), "g": 40.0})

func _impact(x: float, y: float, col: Color, big: bool) -> void:
	impacts.append({"x": x, "y": FLOOR + y, "t": 0.0, "big": big, "col": col})

func add_text(x: float, y: float, txt: String, col: Color) -> void:
	texts.append({"x": clampf(x, 40.0, 280.0), "y": FLOOR + y, "txt": txt, "col": col, "life": 0.9})

func _update_projectiles(dt: float) -> void:
	for pr in projectiles.duplicate():
		if pr["delay"] > 0.0:
			pr["delay"] -= dt
			continue
		pr["t"] += dt
		pr["x"] += pr["vx"] * dt
		pr["life"] -= dt
		var target = p2 if pr["owner"] == p1 else p1
		if not pr["missed"] and not target.is_down() and absf(target.x - pr["x"]) < 7.0 + pr["w"]:
			var info := {"dmg": pr["dmg"], "stun": 0.4, "push": signf(pr["vx"]) * 90.0, "h": pr["h"], "launch": pr["elem"] == "shock",
				"meter": 2.0, "kind": "power", "slow": pr["slow"], "hex": pr["hex"], "color": pr["color"], "big": pr["dmg"] >= 10.0}
			var res := resolve_hit(pr["owner"], target, info, pr["x"], pr["y"])
			if res == "whiff":
				pr["missed"] = true
			else:
				add_sparks(pr["x"], pr["y"], pr["color"], 8)
				projectiles.erase(pr)
				continue
		if pr["life"] <= 0.0 or pr["x"] < -20.0 or pr["x"] > 340.0:
			projectiles.erase(pr)

func _update_markers(dt: float) -> void:
	for m in markers.duplicate():
		m["t"] += dt
		if not m["done"] and m["t"] >= m["delay"]:
			m["done"] = true
			var target = p2 if m["owner"] == p1 else p1
			Sfx.sfx("zap" if m["kind"] == "lightning" else "gravity")
			shake = maxf(shake, 4.0)
			add_sparks(m["x"], -6, m["color"], 10)
			if absf(target.x - m["x"]) < m["r"] + 6.0 and not target.is_down():
				resolve_hit(m["owner"], target, {"dmg": m["dmg"], "stun": 0.55, "push": 0.0, "h": "air", "launch": m["kind"] == "crush",
					"meter": 2.0, "kind": "power", "unblockable": true, "slow": m["slow"], "color": m["color"], "big": true}, m["x"], -30.0)
		if m["t"] > m["delay"] + 0.3:
			markers.erase(m)

func _update_fx(delta: float) -> void:
	for s in sparks.duplicate():
		s["life"] -= delta
		s["x"] += s["vx"] * delta
		s["y"] += s["vy"] * delta
		s["vy"] += float(s.get("g", 300.0)) * delta
		if s["life"] <= 0.0:
			sparks.erase(s)
	for tx in texts.duplicate():
		tx["life"] -= delta
		tx["y"] -= 18.0 * delta
		if tx["life"] <= 0.0:
			texts.erase(tx)
	for im in impacts.duplicate():
		im["t"] += delta
		if im["t"] > 0.16:
			impacts.erase(im)

# ------------------------------------------------------------ tutorial
func _track_tutorial(inp: Dictionary) -> void:
	if tut_steps.is_empty():
		return
	if inp["move"] != 0.0: _tut("move")
	if inp["jab"]: _tut("jab")
	if inp["cross"]: _tut("cross")
	if inp["hook"]: _tut("hook")
	if inp["dash"]: _tut("dash")
	if inp["down"]: _tut("duck")
	if p1.guarding: _tut("guard")

func _tut(key: String) -> void:
	for s in tut_steps:
		if s[0] == key and not s[2]:
			s[2] = true
			Sfx.sfx("blip", 1.5, 0.6)

# ------------------------------------------------------------ drawing
func _fighter_flash(f) -> Color:
	if f.flash_t > 0.0:
		return Color(1, 1, 1, 0.85)
	if f.armor_t > 0.0:
		return Color(0.72, 0.7, 0.66, 0.55)
	if f.slow_t > 0.0:
		return Color(0.55, 0.85, 1.0, 0.4)
	if f.hex_t > 0.0:
		return Color(0.7, 0.3, 1.0, 0.35)
	if f.counter_t > 0.0 and fmod(t * 10.0, 2.0) < 1.0:
		return Color(1.0, 0.85, 0.3, 0.35)
	if f.state == "power" and f.power_data.get("kind", "") in ["dash_strike", "heal"] and f.power_stage == 0:
		return Color(Color(f.power_data.get("color", "#ffffff")), 0.3 + 0.3 * sin(t * 30.0))
	return Color(0, 0, 0, 0)

func _draw_f(ci: CanvasItem, f, reflect: bool = false) -> void:
	if reflect:
		Art.draw_fighter(ci, f.L, f.pose, f.x, FLOOR - f.yoff + 1, f.facing, f.time, Color(0, 0, 0, 0), 0.16 * f.alpha, 1.0, false, true)
		return
	var sw := 12.0 - clampf(-f.yoff * 0.1, 0.0, 6.0)
	ci.draw_rect(Rect2(round(f.x - sw), FLOOR - 1, sw * 2.0, 2), Color(0, 0, 0, 0.35))
	ci.draw_rect(Rect2(round(f.x - sw + 3), FLOOR, sw * 2.0 - 6, 1), Color(0, 0, 0, 0.25))
	Art.draw_fighter(ci, f.L, f.pose, f.x, FLOOR + f.yoff, f.facing, f.time, _fighter_flash(f), f.alpha)
	# sweat when tired, breath puff when hit hard
	if f.stamina < 20.0 and not f.is_down():
		var k := int(f.time * 3.0)
		var sy := fposmod(f.time * 40.0, 12.0)
		ci.draw_rect(Rect2(round(f.x + f.facing * (k % 2 * 4 - 2)), FLOOR + f.yoff - 46 + sy, 1, 2), Color(0.7, 0.85, 1.0, 0.8))

func _draw_world(ci: CanvasItem) -> void:
	Art.draw_bg(ci, bg, t)
	if Art.is_ring(bg):
		_draw_f(ci, p1, true)
		_draw_f(ci, p2, true)
	for m in markers:
		var blink := fmod(t * 12.0, 2.0) < 1.0
		var c: Color = m["color"]
		if not m["done"]:
			var r: float = m["r"]
			ci.draw_rect(Rect2(m["x"] - r, FLOOR - 1, r * 2.0, 2), Color(c.r, c.g, c.b, 0.9 if blink else 0.4))
			ci.draw_rect(Rect2(m["x"] - 1, FLOOR - 4, 2, 2), c)
			if m["kind"] == "crush":
				ci.draw_rect(Rect2(m["x"] - r, FLOOR - 60, r * 2.0, 60), Color(c.r, c.g, c.b, 0.08))
		elif m["t"] < m["delay"] + 0.25:
			if m["kind"] == "lightning":
				var xx: float = m["x"]
				for yy in range(0, int(FLOOR), 6):
					xx += randf_range(-3, 3)
					ci.draw_rect(Rect2(xx - 1, yy, 3, 6), Color(1, 1, 0.8))
				ci.draw_rect(Rect2(m["x"] - 6, 0, 12, FLOOR), Color(c.r, c.g, c.b, 0.25))
			else:
				ci.draw_rect(Rect2(m["x"] - m["r"], FLOOR - 70, m["r"] * 2.0, 70), Color(c.r, c.g, c.b, 0.35))
	var first = p2
	var second = p1
	if p2.state == "attack" or p2.state == "power" or p1.is_down():
		first = p1
		second = p2
	_draw_f(ci, first)
	_draw_f(ci, second)
	for pr in projectiles:
		if pr["delay"] > 0.0:
			continue
		_draw_projectile(ci, pr)
	for s in sparks:
		var c: Color = s["col"]
		ci.draw_rect(Rect2(round(s["x"]), round(s["y"]), 2, 2), Color(c.r, c.g, c.b, clampf(s["life"] * 4.0, 0.0, 1.0) * c.a))
	for im in impacts:
		_draw_impact(ci, im)
	if focus_t > 0.0:
		ci.draw_rect(Rect2(-8, -8, 336, 196), Color(0.15, 0.25, 0.6, 0.2))
		for i in 8:
			ci.draw_rect(Rect2(0, fposmod(t * 90.0 + i * 25.0, 180.0), 320, 1), Color(0.6, 0.8, 1, 0.12))
	if super_t > 0.0 and super_owner != null:
		ci.draw_rect(Rect2(-8, -8, 336, 196), Color(0, 0, 0, 0.55))
		for i in 14:
			var a := i * TAU / 14.0 + t * 3.0
			ci.draw_rect(Rect2(super_owner.x + cos(a) * 30.0, FLOOR - 30 + sin(a) * 30.0, 2, 2), Art.C_GOLD)
		for i in 10:
			var ly := 30 + i * 12
			ci.draw_rect(Rect2(fposmod(t * 600.0 + i * 97.0, 360.0) - 40, ly, 40, 1), Color(1, 0.9, 0.5, 0.35))
		_draw_f(ci, super_owner)
		Art.draw_text_c(ci, super_name, 160, 40, Art.C_GOLD, 2)
	for tx in texts:
		var c2: Color = tx["col"]
		c2.a = clampf(tx["life"] * 3.0, 0.0, 1.0)
		Art.draw_text_c(ci, tx["txt"], tx["x"], tx["y"], c2)

func _draw_impact(ci: CanvasItem, im: Dictionary) -> void:
	var k: float = im["t"] / 0.16
	var r: float = (6.0 if not im["big"] else 11.0) * (0.4 + k)
	var c: Color = im["col"]
	var a := 1.0 - k
	var x: float = round(im["x"])
	var y: float = round(im["y"])
	ci.draw_rect(Rect2(x - r, y, r * 2.0, 1), Color(1, 1, 1, a))
	ci.draw_rect(Rect2(x, y - r, 1, r * 2.0), Color(1, 1, 1, a))
	var d := r * 0.7
	for i in int(d):
		ci.draw_rect(Rect2(x - d + i, y - d + i, 1, 1), Color(c.r, c.g, c.b, a))
		ci.draw_rect(Rect2(x + d - i, y - d + i, 1, 1), Color(c.r, c.g, c.b, a))
	if im["big"] and k < 0.35:
		ci.draw_rect(Rect2(x - 3, y - 3, 7, 7), Color(1, 1, 1, 0.9))

func _draw_projectile(ci: CanvasItem, pr: Dictionary) -> void:
	var x: float = round(pr["x"])
	var y: float = FLOOR + pr["y"]
	var c: Color = pr["color"]
	var dir := signf(pr["vx"])
	match pr["elem"]:
		"fire":
			ci.draw_rect(Rect2(x - 6, y - 6, 13, 13), Color(c.r, c.g, c.b, 0.12))
			for i in 4:
				ci.draw_rect(Rect2(x - dir * i * 4 - 2, y - 2 + sin(t * 30 + i) * 1.5, 5 - i, 5 - i), Color(c.r, c.g, c.b, 1.0 - i * 0.2))
			ci.draw_rect(Rect2(x - 1, y - 1, 3, 3), Color(1, 0.95, 0.6))
		"ice":
			ci.draw_rect(Rect2(x - 4, y - 1, 9, 3), c)
			ci.draw_rect(Rect2(x - 1, y - 3, 3, 7), c)
			ci.draw_rect(Rect2(x, y, 1, 1), Color.WHITE)
		"bolt":
			for i in 5:
				ci.draw_rect(Rect2(x - dir * i * 3, y + (2 if i % 2 == 0 else -2), 3, 2), c)
		"hex", "dark", "gravity":
			var r := 4.0 + sin(t * 20.0)
			ci.draw_rect(Rect2(x - r, y - r, r * 2, r * 2), Color(c.r, c.g, c.b, 0.5))
			ci.draw_rect(Rect2(x - 2, y - 2, 4, 4), c)
		"frost":
			for i in 10:
				ci.draw_rect(Rect2(x + randf_range(-12, 12), y + randf_range(-6, 6), 2, 2), Color(c.r, c.g, c.b, 0.8))
		"shock":
			var hgt := 6.0 + 4.0 * absf(sin(t * 25.0))
			ci.draw_rect(Rect2(x - 3, FLOOR - hgt, 6, hgt), c)
			ci.draw_rect(Rect2(x - 6, FLOOR - 3, 12, 3), c.darkened(0.3))
		"shade":
			var owner = pr["owner"]
			Art.draw_fighter(ci, owner.L, "dash", x, FLOOR, int(dir), t, Color(c.r, c.g, c.b, 0.8), 0.7)
		_:
			ci.draw_rect(Rect2(x - 3, y - 3, 6, 6), c)

func _draw_hud(ci: CanvasItem) -> void:
	if mode == "test":
		return
	# portraits + names
	ci.draw_rect(Rect2(4, 2, 16, 16), Color(0, 0, 0, 0.6))
	ci.draw_rect(Rect2(300, 2, 16, 16), Color(0, 0, 0, 0.6))
	Art.draw_portrait(ci, p1.L, 11, 7, 1.0, "hurt" if p1.state == "hit" else "normal", t)
	Art.draw_portrait(ci, p2.L, 309, 7, 1.0, "hurt" if p2.state == "hit" else "normal", t, true)
	Art.draw_text(ci, p1.display_name, 23, 2, Art.C_WHITE)
	Art.draw_text_r(ci, p2.display_name, 297, 2, Art.C_WHITE)
	_hp_bar(ci, Rect2(23, 9, 112, 6), p1, false)
	_hp_bar(ci, Rect2(185, 9, 112, 6), p2, true)
	Art.bar(ci, Rect2(23, 16, 70, 2), p1.stamina / p1.max_stamina, Color("6ee06e") if p1.stamina > 20 else Color("e0a040"))
	Art.bar(ci, Rect2(227, 16, 70, 2), p2.stamina / p2.max_stamina, Color("6ee06e"), Color(0, 0, 0, 0.7), true)
	# timer + rounds
	if mode == "training":
		Art.draw_text_c(ci, "--", 160, 3, Art.C_WHITE, 2)
	else:
		var tc: Color = Art.C_WHITE if timer > 10.0 else Art.C_RED
		Art.draw_text_c(ci, str(int(ceil(timer))), 160, 3, tc, 2)
	for i in rounds_to_win:
		var c1: Color = Art.C_GOLD if wins[0] > i else Color("3a3448")
		var c2: Color = Art.C_GOLD if wins[1] > i else Color("3a3448")
		ci.draw_rect(Rect2(152 - i * 5, 16, 3, 3), c1)
		ci.draw_rect(Rect2(165 + i * 5, 16, 3, 3), c2)
	# meter
	if p1.has_tech("lantern_rush") or p1.has_tech("iron_focus") or p1.powers.size() > 0:
		var full: bool = p1.meter >= 100.0
		var mc: Color = Art.C_GOLD if not full or fmod(t * 6.0, 2.0) < 1.0 else Color.WHITE
		ci.draw_rect(Rect2(5, 171, 82, 6), Color(0, 0, 0, 0.8))
		Art.bar(ci, Rect2(6, 172, 80, 4), p1.meter / 100.0, mc)
		ci.draw_rect(Rect2(46, 171, 1, 6), Color(1, 1, 1, 0.6))
		Art.draw_text(ci, "LANTERN" if p1.id == "kego" else "POWER", 90, 171, mc)
	var st := ""
	if p1.counter_t > 0.0: st = "COUNTER READY"
	elif p1.slow_t > 0.0: st = "FROZEN"
	elif p1.hex_t > 0.0: st = "HEXED"
	elif p1.stamina < 10.0: st = "TIRED"
	if st != "":
		Art.draw_text(ci, st, 23, 21, Art.C_GOLD if st == "COUNTER READY" else Color("a0c8ff"))
	if p2.armor_t > 0.0:
		Art.draw_text_r(ci, "STONE SKIN", 297, 21, Color("c8c0b0"))
	if p2.surged:
		Art.draw_text_r(ci, "SURGE", 297, 21 if p2.armor_t <= 0.0 else 28, Color("ff5050"))
	if assist:
		Art.draw_text_r(ci, "ASSIST", 314, 172, Color("8a8494"))
	match mode:
		"versus", "survival", "watch", "training":
			var tag: String = {"versus": "BOT LV %d" % int(params.get("bot_level", 3)), "survival": "SURVIVAL  WINS %d" % int(params.get("survival", {}).get("wins", 0)),
				"watch": "BOT VS BOT", "training": "DUMMY: " + dummy.to_upper()}[mode]
			Art.draw_text_r(ci, tag, 314, 172, Color("a8a0c0"))
	# combo counter
	if int(combo_hud["n"]) >= 2 and float(combo_hud["t"]) > 0.0:
		var a := clampf(float(combo_hud["t"]) * 2.0, 0.0, 1.0)
		var pop := 1 if float(combo_hud["t"]) > 1.35 else 0
		Art.draw_text(ci, str(combo_hud["n"]), 6, 40 - pop, Color(1, 0.75, 0.3, a), 3)
		Art.draw_text(ci, "HITS", 8 + Art.text_width(str(combo_hud["n"]), 3), 47, Color(1, 1, 1, a))
		if combo_hud["name"] != "":
			Art.draw_text(ci, combo_hud["name"], 6, 58, Color(1, 0.85, 0.35, a))
		Art.draw_text(ci, "%d DMG" % int(combo_hud["dmg"]), 6, 66, Color(0.8, 0.8, 0.9, a * 0.8))
	if mode == "training":
		Art.panel(ci, Rect2(214, 26, 102, 26))
		Art.draw_text(ci, "LAST COMBO", 218, 29, Art.C_GOLD)
		Art.draw_text(ci, "%d HITS  %d DMG" % [int(last_combo["n"]), int(last_combo["dmg"])], 218, 37, Art.C_WHITE)
		Art.draw_text(ci, str(last_combo["name"]) if last_combo["name"] != "" else "-", 218, 45, Color("c8c0d8"))
	# hints for new players
	if Game.in_game and int(Game.save["chapter"]) <= 2 and round_clock < 10.0 and phase == "fight" and tut_steps.is_empty() and mode == "story":
		Art.draw_text_c(ci, "J JAB  K CROSS  L HOOK  HOLD BACK GUARD  SPACE SLIP", 160, 162, Color(1, 1, 1, 0.7))
	# tutorial
	if not tut_steps.is_empty() and phase in ["fight", "intro"]:
		Art.panel(ci, Rect2(214, 28, 102, 8 + tut_steps.size() * 8))
		Art.draw_text(ci, "TRAINING", 218, 31, Art.C_GOLD)
		for i in tut_steps.size():
			var s: Array = tut_steps[i]
			Art.draw_text(ci, ("* " if s[2] else "- ") + s[1], 218, 40 + i * 8 - 2, Art.C_GREEN if s[2] else Art.C_WHITE)
	# banner
	if banner_t > 0.0 and banner != "":
		var a2 := clampf(banner_t * 3.0, 0.0, 1.0)
		var bc := banner_col
		bc.a = a2
		ci.draw_rect(Rect2(0, 58, 320, 30 if banner_sub != "" else 22), Color(0, 0, 0, 0.45 * a2))
		ci.draw_rect(Rect2(0, 58, 320, 1), Color(bc.r, bc.g, bc.b, 0.5 * a2))
		Art.draw_text_c(ci, banner, 160, 62, bc, 3)
		if banner_sub != "":
			Art.draw_text_c(ci, banner_sub, 160, 80, Color(1, 1, 1, a2))
	# results
	if phase == "results" and menu != null:
		var title := "VICTORY" if result == "win" else ("DEFEAT" if result == "lose" else "THE FIGHT IS OVER")
		if mode == "watch":
			title = (p1.display_name if result == "win" else p2.display_name).to_upper() + " WINS"
		Art.panel(ci, Rect2(64, 34, 192, 112))
		Art.draw_text_c(ci, title, 160, 40, Art.C_GOLD if result != "lose" else Art.C_RED, 2)
		var y := 56
		if reward > 0:
			Art.draw_text_c(ci, "+%d GP" % reward, 160, y, Art.C_GREEN)
			y += 9
		Art.draw_text_c(ci, "HITS %d   MAX COMBO %d   PARRIES %d" % [p1.stats["hits"], p1.stats["max_combo"], p1.stats["parries"]], 160, y, Color("c8c0d8"))
		y += 9
		if p1.stats["best_route"] != "":
			Art.draw_text_c(ci, "BEST COMBO: " + p1.stats["best_route"], 160, y, Art.C_GOLD)
			y += 9
		if not new_combos.is_empty():
			Art.draw_text_c(ci, "NEW COMBOS LEARNED: %d" % new_combos.size(), 160, y, Art.C_GREEN)
			y += 9
		if mode == "survival":
			var w := int(params.get("survival", {}).get("wins", 0)) + (1 if result == "win" else 0)
			Art.draw_text_c(ci, "SURVIVED %d   BEST %d" % [w, maxi(w, int(Game.settings.get("survival_best", 0)))], 160, y, Art.C_WHITE)
			y += 9
		if result == "lose" and mode in ["story", "spar"]:
			Art.draw_text_c(ci, _loss_tip(), 160, y, Color("a0c8ff"))
		menu.draw(ci, 160, 108, 0, true, t)
	if phase == "paused" and menu != null:
		ci.draw_rect(Rect2(0, 0, 320, 180), Color(0, 0, 0, 0.55))
		if show_moves == "moves":
			draw_move_list(ci, p1)
		elif show_moves == "combos":
			draw_combo_list(ci, p1)
		else:
			var h: int = menu.items.size() * 10 + 30
			Art.panel(ci, Rect2(92, 90 - h / 2, 136, h))
			Art.draw_text_c(ci, "PAUSED", 160, 96 - h / 2, Art.C_GOLD, 2)
			menu.draw(ci, 98, 114 - h / 2, 124, false, t)

static func move_lines(f) -> Array:
	var lines := [["A / D", "MOVE"], ["HOLD BACK", "GUARD HIGH"], ["DOWN + BACK", "GUARD LOW"], ["J", "JAB"], ["K", "CROSS"], ["L", "HOOK"]]
	if f.has_tech("duck"): lines.append(["HOLD DOWN", "DUCK HIGH ATTACKS"])
	if f.has_tech("dash"): lines.append(["SPACE", "SLIP DASH (PERFECT = COUNTER)"])
	lines.append(["DOWN + J", "LOW JAB"])
	if f.has_tech("body_blow"): lines.append(["DOWN + K", "BODY BLOW"])
	if f.has_tech("liver_shot"): lines.append(["DOWN + L", "LIVER SHOT (CRUMPLES)"])
	if f.has_tech("uppercut"): lines.append(["UP + L", "UPPERCUT (LAUNCH)"])
	if f.has_tech("overhand"): lines.append(["UP + K", "OVERHAND (BEATS DUCK)"])
	if f.has_tech("counter"): lines.append(["GUARD JUST IN TIME", "PARRY > COUNTER x1.8"])
	if f.has_tech("lantern_rush"): lines.append(["I (50 POWER)", "LANTERN RUSH"])
	if f.has_tech("iron_focus"): lines.append(["O (35 POWER)", "IRON FOCUS"])
	if f.has_tech("fathers_cross"): lines.append(["I (100 POWER)", "FATHER'S CROSS"])
	var i := 0
	for p in f.powers:
		if p.get("kind", "") != "surge" and i < 2:
			lines.append(["I" if i == 0 else "O", p.get("name", "POWER")])
			i += 1
	return lines

func draw_move_list(ci: CanvasItem, f) -> void:
	var lines := move_lines(f)
	Art.panel(ci, Rect2(30, 10, 260, 22 + lines.size() * 8))
	Art.draw_text_c(ci, "MOVE LIST", 160, 15, Art.C_GOLD)
	for i in lines.size():
		Art.draw_text(ci, lines[i][0], 38, 27 + i * 8, Art.C_GOLD)
		Art.draw_text(ci, lines[i][1], 140, 27 + i * 8, Art.C_WHITE)

## Combo routes with the buttons to press. Routes you can't do yet are greyed out.
static func combo_lines(f) -> Array:
	var keys := {"jab": "J", "cross": "K", "hook": "L", "low_jab": "DN+J", "body": "DN+K", "liver": "DN+L", "upper": "UP+L", "overhand": "UP+K"}
	var out := []
	for r in Fighter.ROUTES:
		var ok := true
		var parts := []
		for m in r["seq"]:
			if not f.can_use(m):
				ok = false
			parts.append(keys.get(m, m))
		var learned: bool = Game.knows_combo(r["name"])
		out.append([r["name"], " > ".join(parts), ok, learned, r["bonus"]])
	return out

func draw_combo_list(ci: CanvasItem, f) -> void:
	var lines := combo_lines(f)
	Art.panel(ci, Rect2(14, 8, 292, 28 + lines.size() * 9))
	Art.draw_text_c(ci, "COMBO LIST  (CHAIN PUNCHES ON HIT)", 160, 13, Art.C_GOLD)
	for i in lines.size():
		var l: Array = lines[i]
		var col: Color = Art.C_WHITE if l[2] else Color("5a5466")
		Art.draw_text(ci, ("* " if l[3] else "  ") + l[0], 20, 25 + i * 9, Art.C_GOLD if l[2] else col)
		Art.draw_text(ci, l[1], 124, 25 + i * 9, col)
		Art.draw_text_r(ci, "x%.2f" % l[4], 300, 25 + i * 9, Color("8a8494"))
	Art.draw_text_c(ci, "* = LEARNED.  SAME PUNCH AGAIN AND AGAIN = WEAKER", 160, 27 + lines.size() * 9, Color("a0c8ff"))

func _loss_tip() -> String:
	var tips := ["TIP: HOLD BACK TO GUARD. DOWN+BACK GUARDS LOW.", "TIP: SPACE SLIPS THROUGH POWERS.",
		"TIP: UPGRADE YOUR STATS AT THE GYM.", "TIP: WATCH THE GLOW - POWERS FLASH FIRST.", "TIP: DON'T PUNCH WHEN TIRED.",
		"TIP: DUCK UNDER HIGH FIREBALLS.", "TIP: SPAMMING ONE PUNCH MAKES IT WEAK.", "TIP: CHAIN PUNCHES ON HIT FOR COMBOS."]
	return tips[(round_num + int(Game.save.get("fights_lost", 0))) % tips.size()]

func _hp_bar(ci: CanvasItem, r: Rect2, f, right: bool) -> void:
	ci.draw_rect(r.grow(1), Color(0, 0, 0, 0.85))
	ci.draw_rect(Rect2(r.position.x - 1, r.position.y - 1, r.size.x + 2, 1), Color(1, 1, 1, 0.25))
	Art.bar(ci, r, f.hp_trail / f.max_hp, Color("f0f0f0"), Color("2a1a22"), right)
	var frac: float = f.hp / f.max_hp
	var col := Color("ffd25a").lerp(Color("e04848"), 1.0 - clampf(frac * 1.6, 0.0, 1.0))
	Art.bar(ci, r, frac, col, Color(0, 0, 0, 0), right)
	Art.bar(ci, Rect2(r.position.x, r.position.y, r.size.x, 2), frac, col.lightened(0.35), Color(0, 0, 0, 0), right)
	if f.endless:
		return
