extends RefCounted
## One fighter in a match. Driven by an input dictionary each step, so the
## player and the AI use exactly the same rules.
## Input keys: move (-1..1), up, down (held), jab, cross, hook, special, focus, dash (pressed),
## attack (AI: explicit move name), power (AI: power id).

const MOVES := {
	"jab":      {"dmg": 4.0, "st": 0.08, "ac": 0.06, "rc": 0.14, "reach": 24.0, "h": "high", "stun": 0.24, "push": 45.0, "stam": 4.0, "meter": 3.0, "wind": "jab_wind", "pose": "jab", "lunge": 30.0},
	"cross":    {"dmg": 7.0, "st": 0.12, "ac": 0.07, "rc": 0.2, "reach": 27.0, "h": "high", "stun": 0.32, "push": 70.0, "stam": 8.0, "meter": 4.0, "wind": "cross_wind", "pose": "cross", "lunge": 40.0},
	"hook":     {"dmg": 10.0, "st": 0.16, "ac": 0.08, "rc": 0.26, "reach": 21.0, "h": "high", "stun": 0.42, "push": 110.0, "stam": 11.0, "meter": 5.0, "wind": "hook_wind", "pose": "hook", "lunge": 30.0},
	"upper":    {"dmg": 12.0, "st": 0.17, "ac": 0.08, "rc": 0.32, "reach": 18.0, "h": "high", "stun": 0.6, "push": 60.0, "stam": 13.0, "meter": 6.0, "wind": "upper_wind", "pose": "upper", "launch": true, "anti_duck": true, "lunge": 20.0},
	"body":     {"dmg": 8.0, "st": 0.14, "ac": 0.07, "rc": 0.24, "reach": 22.0, "h": "low", "stun": 0.36, "push": 50.0, "stam": 9.0, "meter": 4.0, "wind": "body_wind", "pose": "body", "drain": 16.0, "lunge": 35.0},
	"low_jab":  {"dmg": 3.0, "st": 0.08, "ac": 0.06, "rc": 0.15, "reach": 23.0, "h": "low", "stun": 0.2, "push": 30.0, "stam": 4.0, "meter": 2.0, "wind": "low_wind", "pose": "low_jab", "lunge": 25.0},
	"overhand": {"dmg": 13.0, "st": 0.21, "ac": 0.08, "rc": 0.34, "reach": 25.0, "h": "high", "stun": 0.55, "push": 95.0, "stam": 14.0, "meter": 6.0, "wind": "over_wind", "pose": "overhand", "anti_duck": true, "lunge": 45.0},
	"liver":    {"dmg": 9.0, "st": 0.15, "ac": 0.07, "rc": 0.28, "reach": 20.0, "h": "low", "stun": 0.5, "push": 45.0, "stam": 10.0, "meter": 5.0, "wind": "liver_wind", "pose": "liver", "drain": 26.0, "crumple": true, "lunge": 30.0},
	"rush_hit": {"dmg": 4.5, "st": 0.04, "ac": 0.05, "rc": 0.04, "reach": 26.0, "h": "high", "stun": 0.35, "push": 20.0, "stam": 0.0, "meter": 0.0, "wind": "jab_wind", "pose": "jab", "lunge": 90.0, "special": true},
	"rush_end": {"dmg": 9.0, "st": 0.07, "ac": 0.08, "rc": 0.35, "reach": 24.0, "h": "high", "stun": 0.8, "push": 160.0, "stam": 0.0, "meter": 0.0, "wind": "upper_wind", "pose": "upper", "launch": true, "lunge": 60.0, "special": true},
	"fcross":   {"dmg": 26.0, "st": 0.32, "ac": 0.09, "rc": 0.5, "reach": 32.0, "h": "high", "stun": 1.0, "push": 260.0, "stam": 0.0, "meter": 0.0, "wind": "cross_wind", "pose": "cross", "launch": true, "lunge": 70.0, "special": true, "big": true},
	"power_hook": {"dmg": 10.0, "st": 0.05, "ac": 0.09, "rc": 0.3, "reach": 24.0, "h": "high", "stun": 0.5, "push": 150.0, "stam": 0.0, "meter": 2.0, "wind": "hook_wind", "pose": "hook", "lunge": 40.0},
	"power_cross": {"dmg": 9.0, "st": 0.12, "ac": 0.08, "rc": 0.28, "reach": 26.0, "h": "high", "stun": 0.45, "push": 120.0, "stam": 0.0, "meter": 2.0, "wind": "cross_wind", "pose": "cross", "lunge": 30.0},
}

## Which punch can follow which on hit (or on block). This is the combo grammar.
const LINKS := {
	"jab": ["jab", "cross", "hook", "body", "low_jab", "upper", "overhand", "liver"],
	"low_jab": ["jab", "cross", "body", "hook", "upper", "liver"],
	"cross": ["hook", "body", "upper", "liver", "overhand"],
	"body": ["hook", "upper", "overhand", "cross", "liver"],
	"liver": ["hook", "upper", "overhand"],
	"hook": ["upper", "body", "overhand"],
	"upper": [],
	"overhand": [],
}
const MAX_CHAIN := 5

## Named combos. Land the whole sequence for bonus damage and power.
## Longer routes first so the best match wins.
const ROUTES := [
	{"seq": ["jab", "jab", "cross", "hook", "upper"], "name": "FIVE ALARM", "bonus": 1.4},
	{"seq": ["jab", "body", "hook", "upper"], "name": "DARO SPECIAL", "bonus": 1.35},
	{"seq": ["low_jab", "body", "hook", "overhand"], "name": "STAIRCASE", "bonus": 1.35},
	{"seq": ["body", "liver", "upper"], "name": "FURNACE", "bonus": 1.3},
	{"seq": ["cross", "hook", "upper"], "name": "LANTERN LADDER", "bonus": 1.3},
	{"seq": ["jab", "cross", "overhand"], "name": "HAMMER DOWN", "bonus": 1.3},
	{"seq": ["jab", "cross", "upper"], "name": "LIFT OFF", "bonus": 1.25},
	{"seq": ["low_jab", "body", "hook"], "name": "DIG AND CLIMB", "bonus": 1.25},
	{"seq": ["jab", "cross", "hook"], "name": "ONE TWO THREE", "bonus": 1.2},
	{"seq": ["liver", "hook"], "name": "BREADBASKET", "bonus": 1.2},
	{"seq": ["body", "hook"], "name": "BODY HEAD", "bonus": 1.15},
	{"seq": ["jab", "jab", "cross"], "name": "DOUBLE ONE TWO", "bonus": 1.15},
	{"seq": ["jab", "cross"], "name": "ONE TWO", "bonus": 1.1},
]
const TECH_OF := {"upper": "uppercut", "body": "body_blow", "overhand": "overhand", "liver": "liver_shot"}
const STALE_WINDOW := 2.5

var id := ""
var def := {}
var L := {}
var display_name := ""
var is_player := false
var x := 0.0
var yoff := 0.0
var vy := 0.0
var vx := 0.0
var push_v := 0.0
var facing := 1
var hp := 100.0
var max_hp := 100.0
var hp_trail := 100.0
var stamina := 100.0
var max_stamina := 100.0
var meter := 0.0
var power_mult := 1.0
var speed_mult := 1.0
var def_mult := 1.0
var techniques: Array = []
var powers: Array = []
var pcd := {}
var state := "idle"
var state_t := 0.0
var pose := "idle"
var atk := {}
var atk_name := ""
var atk_t := 0.0
var atk_hit := false
var atk_result := ""
var atk_weak := false
var atk_whiffed := false
var rush_queue: Array = []
var chain: Array = []
var combo_moves: Array = []
var recent: Array = []
var crouching := false
var guarding := false
var guard_start := -10.0
var dash_start := -10.0
var invuln_t := 0.0
var armor_t := 0.0
var slow_t := 0.0
var hex_t := 0.0
var flash_t := 0.0
var counter_t := 0.0
var dash_cd := 0.0
var combo_taken := 0
var juggles := 0
var bounced := false
var tscale := 1.0
var power_id := ""
var power_t := 0.0
var power_data := {}
var power_stage := 0
var alpha := 1.0
var surged := false
var walk_speed := 72.0
var buffer := ""
var buffer_t := 0.0
var time := 0.0
var endless := false
var stats := {"hits": 0, "dmg": 0.0, "parries": 0, "max_combo": 0, "best_route": "", "best_route_len": 0, "slips": 0}

func setup(fid: String, d: Dictionary, player: bool, start_x: float, face: int) -> void:
	id = fid
	def = d
	is_player = player
	display_name = d.get("name", fid)
	L = Data.look(fid).duplicate()
	x = start_x
	facing = face
	max_hp = float(d.get("hp", 100))
	hp = max_hp
	hp_trail = hp
	max_stamina = float(d.get("stamina", 100))
	stamina = max_stamina
	power_mult = float(d.get("power", 1.0))
	speed_mult = float(d.get("speed", 1.0))
	def_mult = float(d.get("defense", 1.0))
	techniques = d.get("techniques", ["guard", "dash", "duck", "uppercut", "body_blow", "overhand", "liver_shot"])
	powers = d.get("powers", [])
	walk_speed = 72.0 * float(d.get("walk", 1.0))

func reset_round(start_x: float, face: int) -> void:
	x = start_x
	facing = face
	hp = max_hp
	hp_trail = hp
	stamina = max_stamina
	state = "idle"
	pose = "idle"
	vx = 0.0; push_v = 0.0; yoff = 0.0; vy = 0.0
	invuln_t = 0.0; armor_t = 0.0; slow_t = 0.0; hex_t = 0.0; counter_t = 0.0
	rush_queue.clear()
	chain.clear()
	combo_moves.clear()
	recent.clear()
	alpha = 1.0
	pcd.clear()
	for p in powers:
		pcd[p["id"]] = randf_range(1.0, 2.5)

func has_tech(t: String) -> bool:
	return t in ["jab", "cross", "hook"] or t in techniques

func can_use(move: String) -> bool:
	return has_tech(TECH_OF.get(move, move)) or not TECH_OF.has(move)

func is_free() -> bool:
	return state in ["idle", "walk", "crouch"]

func is_down() -> bool:
	return state == "down"

func airborne() -> bool:
	return yoff < -0.5

func power_ready(pid: String) -> bool:
	return float(pcd.get(pid, 0.0)) <= 0.0

func find_power(pid: String) -> Dictionary:
	for p in powers:
		if p["id"] == pid:
			return p
	return {}

## How many times this move was thrown in the last few seconds (spam check).
func stale_count(nm: String) -> int:
	var n := 0
	for r in recent:
		if r[0] == nm and time - float(r[1]) < STALE_WINDOW:
			n += 1
	return maxi(0, n - 1)

## Damage factor for repeating the same punch. 1.0 = fresh.
func stale_mult(nm: String) -> float:
	return maxf(0.4, 1.0 - 0.17 * stale_count(nm))

# ------------------------------------------------------------ main update
func update(dt: float, inp: Dictionary, opp, fight) -> void:
	dt *= tscale
	if slow_t > 0.0:
		dt *= 0.72
	time += dt
	invuln_t = maxf(0.0, invuln_t - dt)
	armor_t = maxf(0.0, armor_t - dt)
	slow_t = maxf(0.0, slow_t - dt)
	hex_t = maxf(0.0, hex_t - dt)
	flash_t = maxf(0.0, flash_t - dt)
	counter_t = maxf(0.0, counter_t - dt)
	dash_cd = maxf(0.0, dash_cd - dt)
	buffer_t = maxf(0.0, buffer_t - dt)
	for k in pcd.keys():
		pcd[k] = float(pcd[k]) - dt
	if state != "attack" and state != "down":
		var regen := 20.0 if not guarding else 9.0
		if hex_t > 0.0: regen *= 0.4
		stamina = minf(max_stamina, stamina + regen * dt * (max_stamina / 100.0))
	hp_trail = move_toward(hp_trail, hp, 30.0 * dt) if hp_trail > hp else hp
	if endless and hp < max_hp * 0.2 and state != "hit":
		hp = max_hp
	_check_passives(fight)
	var want := ""
	if inp.get("jab", false): want = "jab"
	elif inp.get("cross", false): want = "cross"
	elif inp.get("hook", false): want = "hook"
	if inp.get("attack", "") != "":
		want = inp["attack"]
	if want != "":
		buffer = want
		buffer_t = 0.18
	match state:
		"idle", "walk", "crouch":
			_free(dt, inp, opp, fight)
		"attack":
			_attack(dt, inp, opp, fight)
		"hit":
			state_t -= dt
			if airborne():
				pose = "launched"
			if state_t <= 0.0 and not airborne():
				state = "idle"
				if combo_taken >= 3 or juggles > 0:
					invuln_t = maxf(invuln_t, 0.18)
				combo_taken = 0
				juggles = 0
				bounced = false
		"guardstun":
			state_t -= dt
			if state_t <= 0.0:
				state = "idle"
		"dash":
			state_t -= dt
			if state_t <= 0.0:
				state = "idle"
				vx = 0.0
		"power":
			_power(dt, opp, fight)
		"down", "victory", "intro":
			vx = 0.0
			if state == "victory":
				pose = "victory" if fmod(time * 2.0, 2.0) < 1.0 else "victory2"
	# physics
	x += (vx + push_v) * dt
	push_v = move_toward(push_v, 0.0, 520.0 * dt)
	if state == "hit" and airborne() and not bounced and absf(push_v) > 70.0:
		if (x <= fight.LEFT + 1.0 and push_v < 0.0) or (x >= fight.RIGHT - 1.0 and push_v > 0.0):
			bounced = true
			push_v = -push_v * 0.65
			vy = minf(vy, -60.0)
			fight.on_rope(self)
	if airborne() or vy < 0.0:
		vy += 620.0 * dt
		yoff += vy * dt
		if yoff >= 0.0:
			yoff = 0.0
			vy = 0.0
			if state == "hit":
				fight.add_dust(x, 6)
			if state == "power" and power_data.get("kind", "") == "slam":
				power_stage = 9

func _check_passives(fight) -> void:
	if surged or is_down() or state == "power":
		return
	for p in powers:
		if p.get("kind", "") == "surge" and hp <= max_hp * float(p.get("at", 0.5)) and hp > 0.0:
			surged = true
			state = "power"
			power_id = p["id"]
			power_data = p
			power_t = 0.0
			power_stage = 0
			vx = 0.0
			invuln_t = 1.2
			fight.on_surge(self, p)
			return

func _free(dt: float, inp: Dictionary, opp, fight) -> void:
	var dir := 1 if opp.x >= x else -1
	if absf(opp.x - x) > 2.0:
		facing = dir
	var mv: float = inp.get("move", 0.0)
	crouching = inp.get("down", false) and has_tech("duck")
	var back := mv != 0.0 and signf(mv) != facing
	var was := guarding
	guarding = back and has_tech("guard")
	if guarding and not was:
		guard_start = time
	if inp.get("power", "") != "":
		if start_power(inp["power"], opp, fight):
			return
	if inp.get("special", false) and try_special(opp, fight):
		return
	if inp.get("focus", false) and try_focus(opp, fight):
		return
	if buffer_t > 0.0 and buffer != "":
		var nm := resolve(buffer, inp)
		buffer = ""
		chain = [nm]
		start_attack(nm, fight)
		return
	if inp.get("dash", false) and dash_cd <= 0.0 and stamina >= 8.0 and has_tech("dash"):
		start_dash(signf(mv) if mv != 0.0 else -facing)
		return
	var spd := walk_speed * speed_mult * (0.55 if guarding else 1.0) * (0.6 if slow_t > 0.0 else 1.0)
	if crouching:
		vx = 0.0
		state = "crouch"
		pose = "block_low" if guarding else "duck"
	else:
		vx = mv * spd
		state = "walk" if mv != 0.0 else "idle"
		if guarding:
			pose = "block"
		elif mv != 0.0:
			pose = "walk1" if fmod(time * 6.0, 2.0) < 1.0 else "walk2"
		else:
			pose = "idle" if fmod(time * 2.5, 2.0) < 1.0 else "idle2"

## Turns a button + direction into the real move name.
func resolve(want: String, inp: Dictionary) -> String:
	if not want in ["jab", "cross", "hook"]:
		return want
	if inp.get("down", false):
		if want == "jab":
			return "low_jab"
		if want == "cross" and has_tech("body_blow"):
			return "body"
		if want == "hook" and has_tech("liver_shot"):
			return "liver"
	if inp.get("up", false):
		if want == "hook" and has_tech("uppercut"):
			return "upper"
		if want == "cross" and has_tech("overhand"):
			return "overhand"
	return want

## Can the current punch be followed by nm right now?
func can_link(nm: String) -> bool:
	if not can_use(nm):
		return false
	if not nm in LINKS.get(atk_name, []):
		return false
	if chain.size() >= MAX_CHAIN:
		return false
	if nm == "jab" and chain.size() >= 2 and chain[-1] == "jab" and chain[-2] == "jab":
		return false
	if atk_result == "block" and nm == atk_name:
		return false
	return true

func start_attack(nm: String, _fight = null, dmg_override: float = -1.0) -> void:
	if not MOVES.has(nm):
		nm = "jab"
	var m: Dictionary = MOVES[nm].duplicate()
	var cost: float = m["stam"]
	atk_weak = false
	if cost > 0.0:
		if stamina < cost:
			atk_weak = true
			stamina = 0.0
		else:
			stamina -= cost
	var sp := speed_mult * (0.75 if atk_weak else 1.0) * (0.75 if slow_t > 0.0 else 1.0)
	m["st"] = float(m["st"]) / sp
	m["rc"] = float(m["rc"]) / sp
	if dmg_override > 0.0:
		m["dmg"] = dmg_override
	if atk_weak:
		m["dmg"] = float(m["dmg"]) * 0.5
	if not m.get("special", false) and not nm.begins_with("power_"):
		recent.append([nm, time])
		while recent.size() > 10:
			recent.pop_front()
	atk = m
	atk_name = nm
	atk_t = 0.0
	atk_hit = false
	atk_result = ""
	atk_whiffed = false
	state = "attack"
	crouching = false
	guarding = false
	pose = m["wind"]
	vx = 0.0

func _attack(dt: float, inp: Dictionary, opp, fight) -> void:
	atk_t += dt
	var st: float = atk["st"]
	var ac: float = atk["ac"]
	var rc: float = atk["rc"]
	if atk_t < st:
		pose = atk["wind"]
		vx = facing * float(atk.get("lunge", 0.0)) * (1.0 if absf(opp.x - x) > 22.0 else 0.0)
	elif atk_t < st + ac:
		if pose != atk["pose"]:
			Sfx.sfx("whoosh", 1.2 if atk_name == "jab" else 0.9, 0.6)
		pose = atk["pose"]
		vx = 0.0
		if not atk_hit:
			fight.try_hit(self, opp, atk)
	elif atk_t < st + ac + rc:
		vx = 0.0
		if not atk_hit and not atk_whiffed:
			# a whiffed punch leaves you open longer, and mashing buttons does nothing
			atk_whiffed = true
			atk["rc"] = rc * 1.35
			rc = atk["rc"]
			buffer = ""
			buffer_t = 0.0
			stamina = maxf(0.0, stamina - float(atk.get("stam", 0.0)) * 0.5)
		pose = atk["pose"] if atk_t < st + ac + rc * 0.35 else "idle"
		if atk_hit and not atk.get("special", false):
			if inp.get("special", false) and try_special(opp, fight):
				return
			if inp.get("focus", false) and try_focus(opp, fight):
				return
		if atk_hit and rush_queue.is_empty() and buffer_t > 0.0 and buffer != "" and not atk.get("special", false):
			var nm := resolve(buffer, inp)
			buffer = ""
			if can_link(nm):
				chain.append(nm)
				start_attack(nm, fight)
				return
	else:
		if not rush_queue.is_empty():
			var nxt: String = rush_queue.pop_front()
			start_attack(nxt, fight)
			return
		state = "idle"
		pose = "idle"
		chain.clear()

func try_special(opp, fight) -> bool:
	if has_tech("fathers_cross") and meter >= 100.0:
		meter -= 100.0
		fight.super_flash(self, "FATHER'S CROSS")
		start_attack("fcross", fight)
		armor_t = 0.45
		return true
	if has_tech("lantern_rush") and meter >= 50.0:
		meter -= 50.0
		fight.super_flash(self, "LANTERN RUSH")
		rush_queue = ["rush_hit", "rush_hit", "rush_hit", "rush_end"]
		armor_t = 1.1
		start_attack("rush_hit", fight)
		return true
	var active := _active_powers()
	if active.size() > 0:
		return start_power(active[0]["id"], opp, fight)
	return false

func try_focus(opp, fight) -> bool:
	if has_tech("iron_focus") and meter >= 35.0 and not fight.focus_active():
		meter -= 35.0
		fight.start_focus(self)
		return true
	var active := _active_powers()
	if active.size() > 1:
		return start_power(active[1]["id"], opp, fight)
	return false

func _active_powers() -> Array:
	var out := []
	for p in powers:
		if p.get("kind", "") != "surge":
			out.append(p)
	return out

func start_dash(dir: float) -> void:
	state = "dash"
	state_t = 0.2
	vx = dir * 235.0 * speed_mult
	invuln_t = 0.16
	dash_start = time
	stamina -= 10.0
	dash_cd = 0.4
	pose = "dash" if int(signf(dir)) == facing else "dashback"
	crouching = false
	guarding = false
	chain.clear()
	Sfx.sfx("whoosh", 0.7, 0.8)

func enter_hit(stun: float, push: float, launch: bool, low: bool) -> void:
	var was_air := airborne()
	state = "hit"
	state_t = stun
	push_v = push
	pose = "hit_body" if low else "hit"
	rush_queue.clear()
	chain.clear()
	crouching = false
	guarding = false
	alpha = 1.0
	flash_t = 0.09
	vx = 0.0
	if was_air:
		juggles += 1
		vy = minf(vy, -90.0)
	elif launch:
		vy = -170.0
		yoff = -1.0

func enter_guardstun(stun: float, push: float) -> void:
	state = "guardstun"
	state_t = stun
	push_v = push
	vx = 0.0
	pose = "block_low" if crouching else "block"

func knock_down() -> void:
	state = "down"
	pose = "down"
	vx = 0.0
	push_v = -facing * 120.0
	rush_queue.clear()
	chain.clear()
	alpha = 1.0

# ------------------------------------------------------------ powers
func start_power(pid: String, opp, fight) -> bool:
	var p := find_power(pid)
	if p.is_empty() or not power_ready(pid) or p.get("kind", "") == "surge":
		return false
	pcd[pid] = float(p.get("cd", 4.0))
	state = "power"
	power_id = pid
	power_data = p
	power_t = 0.0
	power_stage = 0
	vx = 0.0
	crouching = false
	guarding = false
	chain.clear()
	fight.on_power(self, p)
	return true

func _end_power() -> void:
	state = "idle"
	pose = "idle"
	alpha = 1.0
	vx = 0.0

func _power(dt: float, opp, fight) -> void:
	power_t += dt
	var p := power_data
	var kind: String = p.get("kind", "")
	var dmg := float(p.get("dmg", 8.0))
	match kind:
		"surge":
			pose = "cast_up"
			if power_t > 1.0:
				_end_power()
		"projectile":
			pose = "cast" if p.get("h", "high") == "high" else "low_jab"
			if power_stage == 0 and power_t >= 0.32:
				power_stage = 1
				fight.spawn_projectile(self, p)
			elif power_t >= 0.6:
				_end_power()
		"breath":
			pose = "cast"
			if power_stage == 0 and power_t >= 0.28:
				power_stage = 1
				var q := p.duplicate()
				q["life"] = 0.45
				q["speed"] = 150.0
				fight.spawn_projectile(self, q)
			elif power_t >= 0.65:
				_end_power()
		"dash_strike":
			if power_stage == 0:
				pose = "charge"
				if power_t >= 0.42:
					power_stage = 1
					Sfx.sfx("whoosh", 0.5)
			else:
				pose = "dash"
				vx = facing * 340.0 * speed_mult
				if int(power_t * 30.0) % 3 == 0:
					fight.add_dust(x, 1)
				if absf(opp.x - x) < 34.0 or power_t > 1.1 or x <= fight.LEFT + 2.0 or x >= fight.RIGHT - 2.0:
					vx = 0.0
					start_attack("power_hook", fight, dmg)
		"teleport", "blink_combo":
			var hops := 2 if kind == "blink_combo" else 1
			if power_stage % 2 == 0:
				alpha = maxf(0.0, 1.0 - power_t / 0.18)
				invuln_t = 0.2
				pose = "cast"
				if power_t >= 0.18:
					var target_x: float = opp.x - opp.facing * 26.0
					if target_x < fight.LEFT + 8.0 or target_x > fight.RIGHT - 8.0:
						target_x = opp.x + opp.facing * 26.0
					x = clampf(target_x, fight.LEFT + 8.0, fight.RIGHT - 8.0)
					facing = 1 if opp.x >= x else -1
					power_stage += 1
					power_t = 0.0
					Sfx.sfx("teleport")
					fight.add_sparks(x, -30, Color(p.get("color", "#b080ff")), 8)
			else:
				alpha = minf(1.0, power_t / 0.12)
				if power_t >= 0.14:
					alpha = 1.0
					if power_stage + 1 < hops * 2:
						power_stage += 1
						power_t = 0.0
					else:
						start_attack("power_cross", fight, dmg)
		"slam":
			if power_stage == 0:
				pose = "cast_up"
				vy = -300.0
				yoff = -1.0
				power_stage = 1
			elif power_stage == 1:
				pose = "cast_up" if vy < 0.0 else "body"
				if power_t > 1.5:
					power_stage = 9
			elif power_stage == 9:
				power_stage = 10
				power_t = 0.0
				fight.slam(self, p)
			elif power_stage == 10:
				pose = "kneel"
				if power_t > 0.35:
					_end_power()
		"armor":
			pose = "block"
			if power_stage == 0 and power_t >= 0.4:
				power_stage = 1
				armor_t = float(p.get("dur", 4.0))
				fight.add_text(x, -64, "STONE SKIN", Color("c8c0b0"))
			elif power_t >= 0.6:
				_end_power()
		"lightning", "crush":
			pose = "cast_up"
			if power_stage == 0 and power_t >= 0.38:
				power_stage = 1
				var n := int(p.get("count", 1))
				for i in n:
					var mx: float = opp.x + (i - (n - 1) / 2.0) * 36.0
					fight.add_marker(self, mx, p, 0.6 + i * 0.12)
			elif power_t >= 0.7:
				_end_power()
		"pull":
			pose = "cast"
			if power_t < 1.0:
				if not opp.is_down() and opp.invuln_t <= 0.0 and opp.state != "dash":
					opp.push_v = signf(x - opp.x) * 105.0
				if absf(opp.x - x) < 30.0 and power_t > 0.25:
					start_attack("power_hook", fight, dmg)
			else:
				start_attack("power_hook", fight, dmg)
		"clones":
			pose = "cast"
			if power_stage == 0 and power_t >= 0.35:
				power_stage = 1
				for i in int(p.get("count", 2)):
					var q := p.duplicate()
					q["delay"] = i * 0.35
					fight.spawn_projectile(self, q)
			elif power_t >= 0.7:
				_end_power()
		"heal":
			pose = "charge"
			hp = minf(max_hp, hp + float(p.get("amount", 20.0)) / 1.5 * dt)
			if power_t >= 1.5:
				_end_power()
		_:
			_end_power()
