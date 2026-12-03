extends RefCounted
## CPU opponent brain. Produces the same input dictionary a player would.
## Personality comes from the fighter's "ai" block in data/fighters.json.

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
var weights := {"jab": 4.0, "cross": 3.0, "hook": 2.0, "body": 1.0, "upper": 1.0, "low_jab": 0.5}
var passive := false

var think_t := 0.3
var hold_move := 0.0
var hold_down := false
var hold_t := 0.0
var combo_left := 0
var rng := RandomNumberGenerator.new()

func setup(m, o, ai: Dictionary, skill: float) -> void:
	me = m
	opp = o
	rng.randomize()
	aggression = clampf(float(ai.get("aggression", 0.5)) * lerpf(0.8, 1.0, skill), 0.05, 1.0)
	reaction = maxf(0.12, float(ai.get("reaction", 0.35)) / maxf(skill, 0.3))
	guard = clampf(float(ai.get("guard", 0.4)) * skill, 0.0, 0.95)
	dodge = clampf(float(ai.get("dodge", 0.15)) * skill, 0.0, 0.8)
	combo = clampf(float(ai.get("combo", 0.3)) * skill, 0.0, 0.95)
	power_rate = float(ai.get("power_rate", 0.35))
	pref_range = float(ai.get("range", 34.0))
	passive = ai.get("passive", false)
	if ai.has("moves"):
		weights = ai["moves"]

func _blank() -> Dictionary:
	return {"move": 0.0, "up": false, "down": false, "jab": false, "cross": false, "hook": false,
		"special": false, "focus": false, "dash": false, "attack": "", "power": ""}

func get_input(dt: float, fight) -> Dictionary:
	var inp := _blank()
	hold_t -= dt
	think_t -= dt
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
	# combo follow-ups
	if me.state == "attack" and me.atk_hit and combo_left > 0:
		combo_left -= 1
		inp["attack"] = _pick_attack(d, true)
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
			if r < guard + 0.15 and threat != "marker":
				_hold(-toward, threat == "proj_low" or (threat == "proj_high" and rng.randf() < 0.4), 0.45)
				inp["move"] = hold_move
				inp["down"] = hold_down
				return inp
		elif threat == "punch_high" or threat == "punch_low":
			if r < dodge and me.stamina > 15.0:
				inp["dash"] = true
				inp["move"] = -toward
				return inp
			if r < guard:
				_hold(-toward, threat == "punch_low", rng.randf_range(0.25, 0.5))
				inp["move"] = hold_move
				inp["down"] = hold_down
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
	# powers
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
		if r < aggression:
			inp["attack"] = _pick_attack(d, false)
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

func _pick_attack(d: float, follow: bool) -> String:
	var total := 0.0
	var opts := {}
	for k in weights:
		var w := float(weights[k])
		var reach: float = float(FighterScript.MOVES[k]["reach"]) + 14.0 if FighterScript.MOVES.has(k) else 30.0
		if d > reach + 4.0 and not follow:
			w *= 0.15
		if opp.crouching and k in ["upper", "body", "low_jab"]:
			w *= 3.0
		if not me.has_tech({"upper": "uppercut", "body": "body_blow"}.get(k, k)):
			w = 0.0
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
