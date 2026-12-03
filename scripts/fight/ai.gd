extends RefCounted
## CPU opponent brain. Produces the same input dictionary a player would.
## Personality comes from the fighter's "ai" block in data/fighters.json.
## It reads spam: if you throw the same punch again and again, it learns to block,
## duck or parry it, and it spaces out its own powers instead of spamming them.

const FighterScript = preload("res://scripts/fight/fighter.gd")

var me
var opp
var aggression := 0.5
var reaction := 0.35
var guard := 0.4
var dodge := 0.15
var combo := 0.3
var power_rate := 0.35
var pref_range := 34.0
var weights := {"jab": 4.0, "cross": 3.0, "hook": 2.0, "body": 1.0, "upper": 1.0, "low_jab": 0.5, "overhand": 0.6, "liver": 0.6}
var passive := false
var skill := 1.0

var think_t := 0.3
var hold_move := 0.0
var hold_down := false
var hold_t := 0.0
var combo_left := 0
var power_gap := 1.5
var last_moves: Array = []
var seen: Array = []
var seen_atk := ""
var rng := RandomNumberGenerator.new()

func setup(m, o, ai: Dictionary, skill_mult: float) -> void:
	me = m
	opp = o
	skill = skill_mult
	rng.randomize()
	aggression = clampf(float(ai.get("aggression", 0.5)) * lerpf(0.8, 1.0, minf(skill, 1.0)), 0.05, 1.0)
	reaction = maxf(0.1, float(ai.get("reaction", 0.35)) / maxf(skill, 0.3))
	guard = clampf(float(ai.get("guard", 0.4)) * skill, 0.0, 0.95)
	dodge = clampf(float(ai.get("dodge", 0.15)) * skill, 0.0, 0.8)
	combo = clampf(float(ai.get("combo", 0.3)) * skill, 0.0, 0.95)
	power_rate = float(ai.get("power_rate", 0.35))
	pref_range = float(ai.get("range", 34.0))
	passive = ai.get("passive", false)
	if ai.has("moves"):
		weights = ai["moves"].duplicate()
		if not weights.has("overhand"): weights["overhand"] = 0.5
		if not weights.has("liver"): weights["liver"] = 0.5

func _blank() -> Dictionary:
	return {"move": 0.0, "up": false, "down": false, "jab": false, "cross": false, "hook": false,
		"special": false, "focus": false, "dash": false, "attack": "", "power": ""}

## Watches the opponent's punches so it can punish spam.
func _watch(fight) -> void:
	if opp.state == "attack" and opp.atk_t < 0.05 and seen_atk != str(opp.atk_name) + str(int(opp.time * 10.0)):
		seen_atk = str(opp.atk_name) + str(int(opp.time * 10.0))
		seen.append([opp.atk_name, opp.time])
		while seen.size() > 8:
			seen.pop_front()

func _spam_level(nm: String) -> int:
	var n := 0
	for s in seen:
		if s[0] == nm and opp.time - float(s[1]) < 2.5:
			n += 1
	return n

func get_input(dt: float, fight) -> Dictionary:
	var inp := _blank()
	hold_t -= dt
	think_t -= dt
	power_gap -= dt
	_watch(fight)
	if hold_t > 0.0:
		inp["move"] = hold_move
		inp["down"] = hold_down
	else:
		hold_move = 0.0
		hold_down = false
	if me.is_down() or opp.is_down():
		return inp
	var toward := 1.0 if opp.x >= me.x else -1.0
	var d: float = absf(opp.x - me.x)
	# combo follow-ups, using the same combo grammar the player has
	if me.state == "attack" and me.atk_hit and combo_left > 0:
		var nxt := _pick_follow(me.atk_name)
		if nxt != "":
			combo_left -= 1
			inp["attack"] = nxt
		else:
			combo_left = 0
		return inp
	if not me.is_free():
		return inp
	# urgent reactions are checked every frame
	var threat := _threat(d, fight)
	if threat != "" and hold_t <= 0.0:
		var r := rng.randf()
		if threat == "proj_high" or threat == "proj_low" or threat == "marker":
			if r < dodge * 1.5 and me.stamina > 15.0:
				inp["dash"] = true
				inp["move"] = -toward if threat != "marker" else (toward if rng.randf() < 0.5 else -toward)
				return inp
			if threat == "proj_high" and me.has_tech("duck") and r < guard * 0.5:
				_hold(0.0, true, 0.4)
				inp["down"] = true
				return inp
			if r < guard + 0.15 and threat != "marker":
				_hold(-toward, threat == "proj_low" or (threat == "proj_high" and rng.randf() < 0.4), 0.45)
				inp["move"] = hold_move
				inp["down"] = hold_down
				return inp
		elif threat == "punch_high" or threat == "punch_low":
			var spam := _spam_level(opp.atk_name)
			var read := clampf((spam - 1) * 0.22, 0.0, 0.7) * minf(skill, 1.2)
			# against a spammed high punch: duck under it and punish
			if threat == "punch_high" and spam >= 3 and me.has_tech("duck") and not opp.atk.get("anti_duck", false) and r < read + 0.15:
				_hold(0.0, true, 0.35)
				inp["down"] = true
				return inp
			# parry timing: guard at the last moment
			if me.has_tech("counter") and spam >= 2 and r < read + 0.1:
				var st: float = opp.atk["st"]
				if opp.atk_t >= st - 0.1:
					_hold(-toward, threat == "punch_low", 0.3)
					inp["move"] = hold_move
					inp["down"] = hold_down
				return inp
			if r < dodge and me.stamina > 15.0:
				inp["dash"] = true
				inp["move"] = -toward
				return inp
			if r < guard + read:
				_hold(-toward, threat == "punch_low", rng.randf_range(0.25, 0.5))
				inp["move"] = hold_move
				inp["down"] = hold_down
				return inp
	# punish: the opponent whiffed or just ducked a high punch
	if opp.state == "attack" and opp.atk_whiffed and d < 40.0 and rng.randf() < 0.5 * skill:
		inp["attack"] = "upper" if me.can_use("upper") and opp.crouching else "cross"
		return inp
	if opp.crouching and d < 30.0 and me.can_use("upper") and rng.randf() < 0.08 * skill:
		inp["attack"] = "upper"
		return inp
	if think_t > 0.0:
		return inp
	think_t = reaction * rng.randf_range(0.6, 1.3)
	if passive:
		if d > 60.0:
			_hold(toward, false, 0.3)
		elif rng.randf() < 0.25:
			inp["attack"] = "jab"
		else:
			_hold(-toward, false, 0.5)
		inp["move"] = hold_move
		return inp
	# powers, spaced out so the CPU never spams them
	if power_gap <= 0.0:
		for p in me.powers:
			var kind: String = p.get("kind", "")
			if kind == "surge" or not me.power_ready(p["id"]):
				continue
			if rng.randf() > power_rate:
				continue
			var ok := false
			match kind:
				"projectile", "lightning", "crush", "clones", "slam":
					ok = d > 50.0 or rng.randf() < 0.3
				"breath":
					ok = d < 80.0
				"dash_strike", "pull":
					ok = d > 60.0
				"teleport", "blink_combo":
					ok = d > 45.0 or rng.randf() < 0.4
				"armor":
					ok = me.armor_t <= 0.0
				"heal":
					ok = me.hp < me.max_hp * 0.6 and d > 70.0
			if ok:
				inp["power"] = p["id"]
				power_gap = rng.randf_range(1.6, 3.2) + (1.0 - power_rate) * 1.5
				return inp
	# footsies
	if d > pref_range + 14.0:
		if d > 110.0 and rng.randf() < aggression * 0.35 and me.stamina > 30.0:
			inp["dash"] = true
			inp["move"] = toward
		else:
			_hold(toward, false, rng.randf_range(0.15, 0.45))
	elif d < pref_range - 12.0 and rng.randf() < 0.35:
		_hold(-toward, rng.randf() < 0.2, rng.randf_range(0.2, 0.4))
	else:
		var r := rng.randf()
		if r < aggression and me.stamina > 6.0:
			var first := _pick_attack(d)
			inp["attack"] = first
			last_moves.append(first)
			while last_moves.size() > 3:
				last_moves.pop_front()
			combo_left = 0
			var c := combo
			while rng.randf() < c and combo_left < 3:
				combo_left += 1
				c *= 0.6
		elif r < aggression + (1.0 - aggression) * guard:
			_hold(-toward, opp.crouching, rng.randf_range(0.3, 0.7))
		else:
			_hold(toward if rng.randf() < 0.5 else -toward, false, rng.randf_range(0.15, 0.3))
	inp["move"] = hold_move
	inp["down"] = hold_down
	return inp

func _hold(mv: float, down: bool, dur: float) -> void:
	hold_move = mv
	hold_down = down
	hold_t = dur

func _threat(d: float, fight) -> String:
	if opp.state == "attack" and d < 62.0 and opp.atk_t < float(opp.atk["st"]) + 0.02:
		return "punch_low" if opp.atk.get("h", "high") == "low" else "punch_high"
	if opp.state == "power" and opp.power_data.get("kind", "") in ["dash_strike", "teleport", "blink_combo"] and d < 120.0:
		return "punch_high"
	for pr in fight.projectiles:
		if pr["owner"] != me and pr.get("delay", 0.0) <= 0.0:
			var dist: float = (me.x - pr["x"]) * signf(pr["vx"])
			if dist > 0.0 and dist < 70.0:
				return "proj_low" if pr["h"] == "low" else "proj_high"
	for mk in fight.markers:
		if mk["owner"] != me and absf(mk["x"] - me.x) < 24.0:
			return "marker"
	return ""

func _pick_follow(cur: String) -> String:
	var opts: Array = FighterScript.LINKS.get(cur, [])
	var pool := []
	var total := 0.0
	for k in opts:
		if not me.can_link(k):
			continue
		var w := float(weights.get(k, 0.5)) + 0.4
		if k == cur:
			w *= 0.3
		pool.append([k, w])
		total += w
	if pool.is_empty():
		return ""
	var r := rng.randf() * total
	for p in pool:
		r -= p[1]
		if r <= 0.0:
			return p[0]
	return pool[0][0]

func _pick_attack(d: float) -> String:
	var total := 0.0
	var opts := {}
	for k in weights:
		var w := float(weights[k])
		if not FighterScript.MOVES.has(k):
			continue
		var reach: float = float(FighterScript.MOVES[k]["reach"]) + 14.0
		if d > reach + 4.0:
			w *= 0.15
		if opp.crouching and k in ["upper", "body", "low_jab", "overhand", "liver"]:
			w *= 3.0
		if not me.can_use(k):
			w = 0.0
		# the CPU doesn't throw the same punch three times in a row either
		var same := 0
		for m in last_moves:
			if m == k: same += 1
		w *= pow(0.45, same)
		if w > 0.0:
			opts[k] = w
			total += w
	if total <= 0.0:
		return "jab"
	var r := rng.randf() * total
	for k in opts:
		r -= opts[k]
		if r <= 0.0:
			return k
	return "jab"
