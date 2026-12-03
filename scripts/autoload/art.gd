extends Node
## Pixel art toolkit. Everything in Kego is drawn from code at 320x180:
## bitmap font, fighters (pose rig), portraits and backgrounds.
## To add a new background: add a branch in draw_bg() and list it in BACKGROUNDS.

const W := 320
const H := 180
const FLOOR := 150

const BACKGROUNDS := ["black", "street_day", "street_night", "rain_street", "clinic", "gym", "gym_night",
	"burning_gym", "pit", "arena_small", "arena_league", "stadium", "rooftop", "lab", "office",
	"dream", "cemetery", "sunset_gym", "old_arena", "ruins"]

const C_WHITE := Color("f2ecdc")
const C_GOLD := Color("ffd25a")
const C_RED := Color("e04848")
const C_DARK := Color("120e18")
const C_GREY := Color("8a8494")
const C_BLUE := Color("5ab4ff")
const C_GREEN := Color("6ee06e")
const C_PANEL := Color(0.06, 0.05, 0.1, 0.88)

# ---------------------------------------------------------------- font
const GLYPHS := {
	"A": [".#.", "#.#", "###", "#.#", "#.#"], "B": ["##.", "#.#", "##.", "#.#", "##."],
	"C": [".##", "#..", "#..", "#..", ".##"], "D": ["##.", "#.#", "#.#", "#.#", "##."],
	"E": ["###", "#..", "##.", "#..", "###"], "F": ["###", "#..", "##.", "#..", "#.."],
	"G": [".##", "#..", "#.#", "#.#", ".##"], "H": ["#.#", "#.#", "###", "#.#", "#.#"],
	"I": ["###", ".#.", ".#.", ".#.", "###"], "J": ["..#", "..#", "..#", "#.#", ".#."],
	"K": ["#.#", "#.#", "##.", "#.#", "#.#"], "L": ["#..", "#..", "#..", "#..", "###"],
	"M": ["#...#", "##.##", "#.#.#", "#...#", "#...#"], "N": ["#..#", "##.#", "#.##", "#..#", "#..#"],
	"O": [".#.", "#.#", "#.#", "#.#", ".#."], "P": ["##.", "#.#", "##.", "#..", "#.."],
	"Q": [".#.", "#.#", "#.#", "##.", ".##"], "R": ["##.", "#.#", "##.", "#.#", "#.#"],
	"S": [".##", "#..", ".#.", "..#", "##."], "T": ["###", ".#.", ".#.", ".#.", ".#."],
	"U": ["#.#", "#.#", "#.#", "#.#", "###"], "V": ["#.#", "#.#", "#.#", "#.#", ".#."],
	"W": ["#...#", "#...#", "#.#.#", "##.##", "#...#"], "X": ["#.#", "#.#", ".#.", "#.#", "#.#"],
	"Y": ["#.#", "#.#", ".#.", ".#.", ".#."], "Z": ["###", "..#", ".#.", "#..", "###"],
	"0": ["###", "#.#", "#.#", "#.#", "###"], "1": [".#.", "##.", ".#.", ".#.", "###"],
	"2": ["##.", "..#", ".#.", "#..", "###"], "3": ["##.", "..#", ".#.", "..#", "##."],
	"4": ["#.#", "#.#", "###", "..#", "..#"], "5": ["###", "#..", "##.", "..#", "##."],
	"6": [".##", "#..", "###", "#.#", "###"], "7": ["###", "..#", ".#.", ".#.", ".#."],
	"8": ["###", "#.#", "###", "#.#", "###"], "9": ["###", "#.#", "###", "..#", "##."],
	".": [".", ".", ".", ".", "#"], ",": [".", ".", ".", "#", "#"], "!": ["#", "#", "#", ".", "#"],
	"?": ["##.", "..#", ".#.", "...", ".#."], "'": ["#", "#", ".", ".", "."],
	"\"": ["#.#", "#.#", "...", "...", "..."], ":": [".", "#", ".", "#", "."], ";": [".", "#", ".", "#", "#"],
	"-": ["...", "...", "###", "...", "..."], "+": ["...", ".#.", "###", ".#.", "..."],
	"/": ["..#", "..#", ".#.", "#..", "#.."], "(": [".#", "#.", "#.", "#.", ".#"], ")": ["#.", ".#", ".#", ".#", "#."],
	"%": ["#.#", "..#", ".#.", "#..", "#.#"], "*": ["...", "#.#", ".#.", "#.#", "..."],
	"=": ["...", "###", "...", "###", "..."], "<": ["..#", ".#.", "#..", ".#.", "..#"], ">": ["#..", ".#.", "..#", ".#.", "#.."],
	"_": ["...", "...", "...", "...", "###"], "#": ["#.#", "###", "#.#", "###", "#.#"],
	"&": [".#.", "#.#", ".#.", "#.#", ".##"], "[": ["##", "#.", "#.", "#.", "##"], "]": ["##", ".#", ".#", ".#", "##"],
	"^": [".#.", "#.#", "...", "...", "..."], "~": ["...", ".#.", "#.#", "...", "..."],
	"$": [".##", "##.", ".#.", ".##", "##."], "@": [".#.", "#.#", "###", "#..", ".##"],
}
var _font := {}

func _ready() -> void:
	for k in GLYPHS:
		var rows: Array = GLYPHS[k]
		var w := 0
		var px := []
		for y in rows.size():
			var r: String = rows[y]
			w = maxi(w, r.length())
			for x in r.length():
				if r[x] == "#":
					px.append(Vector2i(x, y))
		_font[k] = {"w": w, "px": px}

func has_glyph(ch: String) -> bool:
	return ch == " " or _font.has(ch.to_upper())

func text_width(t: String, s: int = 1) -> int:
	var w := 0
	for ch in t.to_upper():
		var g = _font.get(ch, null)
		w += ((g["w"] if g != null else 2) + 1) * s
	return maxi(0, w - s)

func draw_text(ci: CanvasItem, t: String, x: float, y: float, col: Color, s: int = 1, shadow: bool = true) -> int:
	var up := t.to_upper()
	if shadow:
		_text_pass(ci, up, x + s, y + s, Color(0, 0, 0, col.a * 0.85), s)
	return _text_pass(ci, up, x, y, col, s)

func _text_pass(ci: CanvasItem, up: String, x: float, y: float, col: Color, s: int) -> int:
	var cx := int(x)
	var iy := int(y)
	for ch in up:
		var g = _font.get(ch, null)
		if g == null:
			cx += 3 * s
			continue
		for p in g["px"]:
			ci.draw_rect(Rect2(cx + p.x * s, iy + p.y * s, s, s), col)
		cx += (g["w"] + 1) * s
	return cx - int(x)

func draw_text_c(ci: CanvasItem, t: String, cx: float, y: float, col: Color, s: int = 1, shadow: bool = true) -> void:
	draw_text(ci, t, round(cx - text_width(t, s) / 2.0), y, col, s, shadow)

func draw_text_r(ci: CanvasItem, t: String, rx: float, y: float, col: Color, s: int = 1, shadow: bool = true) -> void:
	draw_text(ci, t, rx - text_width(t, s), y, col, s, shadow)

func wrap(t: String, maxw: int, s: int = 1) -> Array:
	var lines := []
	for para in t.split("\n"):
		var cur := ""
		for word in para.split(" ", false):
			var trial: String = word if cur == "" else cur + " " + word
			if text_width(trial, s) > maxw and cur != "":
				lines.append(cur)
				cur = word
			else:
				cur = trial
		lines.append(cur)
	return lines

func panel(ci: CanvasItem, r: Rect2, border: Color = Color("5a4a78"), fill: Color = C_PANEL) -> void:
	ci.draw_rect(r, fill)
	ci.draw_rect(Rect2(r.position.x, r.position.y, r.size.x, 1), border)
	ci.draw_rect(Rect2(r.position.x, r.end.y - 1, r.size.x, 1), border)
	ci.draw_rect(Rect2(r.position.x, r.position.y, 1, r.size.y), border)
	ci.draw_rect(Rect2(r.end.x - 1, r.position.y, 1, r.size.y), border)

func bar(ci: CanvasItem, r: Rect2, frac: float, col: Color, back: Color = Color(0, 0, 0, 0.7), from_right: bool = false) -> void:
	ci.draw_rect(r, back)
	var w := floorf(r.size.x * clampf(frac, 0.0, 1.0))
	if from_right:
		ci.draw_rect(Rect2(r.end.x - w, r.position.y, w, r.size.y), col)
	else:
		ci.draw_rect(Rect2(r.position.x, r.position.y, w, r.size.y), col)

# ---------------------------------------------------------------- fighters
const BUILDS := {
	"slim":   {"tw": 8, "leg": 20, "torso": 14},
	"normal": {"tw": 10, "leg": 20, "torso": 14},
	"big":    {"tw": 13, "leg": 21, "torso": 15},
	"huge":   {"tw": 16, "leg": 23, "torso": 17},
	"kid":    {"tw": 8, "leg": 13, "torso": 10},
}

const POSES := {
	"idle":       {"lean": 1, "crouch": 0, "fh": Vector2(7, -5), "rh": Vector2(6, -7), "ff": 6, "rf": -6},
	"idle2":      {"lean": 1, "crouch": 1, "fh": Vector2(7, -4), "rh": Vector2(6, -6), "ff": 6, "rf": -6},
	"walk1":      {"lean": 2, "crouch": 1, "fh": Vector2(7, -5), "rh": Vector2(6, -7), "ff": 9, "rf": -3},
	"walk2":      {"lean": 2, "crouch": 0, "fh": Vector2(7, -5), "rh": Vector2(6, -7), "ff": 3, "rf": -8},
	"stand":      {"lean": 0, "crouch": 0, "fh": Vector2(1, 9), "rh": Vector2(-1, 9), "ff": 3, "rf": -3},
	"stand2":     {"lean": 0, "crouch": 1, "fh": Vector2(1, 9), "rh": Vector2(-1, 8), "ff": 3, "rf": -3},
	"talk":       {"lean": 1, "crouch": 0, "fh": Vector2(8, -1), "rh": Vector2(-1, 9), "ff": 3, "rf": -3},
	"arms_crossed": {"lean": 0, "crouch": 0, "fh": Vector2(-3, 3), "rh": Vector2(5, 3), "ff": 3, "rf": -3},
	"jab_wind":   {"lean": 1, "crouch": 0, "fh": Vector2(4, -4), "rh": Vector2(6, -7), "ff": 7, "rf": -6},
	"jab":        {"lean": 3, "crouch": 0, "fh": Vector2(18, -4), "rh": Vector2(6, -7), "ff": 8, "rf": -6},
	"cross_wind": {"lean": -1, "crouch": 0, "fh": Vector2(6, -6), "rh": Vector2(2, -5), "ff": 6, "rf": -7},
	"cross":      {"lean": 5, "crouch": 0, "fh": Vector2(4, -7), "rh": Vector2(22, -5), "ff": 9, "rf": -5},
	"hook_wind":  {"lean": -2, "crouch": 1, "fh": Vector2(-3, -3), "rh": Vector2(6, -7), "ff": 6, "rf": -6},
	"hook":       {"lean": 5, "crouch": 0, "fh": Vector2(15, -7), "rh": Vector2(5, -7), "ff": 9, "rf": -5},
	"upper_wind": {"lean": 0, "crouch": 5, "fh": Vector2(6, -6), "rh": Vector2(5, 5), "ff": 7, "rf": -7},
	"upper":      {"lean": 3, "crouch": -1, "fh": Vector2(5, -6), "rh": Vector2(10, -16), "ff": 7, "rf": -6},
	"body_wind":  {"lean": 0, "crouch": 5, "fh": Vector2(6, -4), "rh": Vector2(1, 2), "ff": 8, "rf": -7},
	"body":       {"lean": 6, "crouch": 6, "fh": Vector2(5, -6), "rh": Vector2(18, 6), "ff": 11, "rf": -6},
	"low_wind":   {"lean": 2, "crouch": 6, "fh": Vector2(4, 1), "rh": Vector2(5, -5), "ff": 9, "rf": -7},
	"low_jab":    {"lean": 4, "crouch": 6, "fh": Vector2(17, 4), "rh": Vector2(5, -5), "ff": 10, "rf": -7},
	"block":      {"lean": -1, "crouch": 1, "fh": Vector2(5, -10), "rh": Vector2(6, -9), "ff": 5, "rf": -7},
	"block_low":  {"lean": 2, "crouch": 8, "fh": Vector2(6, -4), "rh": Vector2(7, -1), "ff": 7, "rf": -7},
	"duck":       {"lean": 4, "crouch": 9, "fh": Vector2(6, -5), "rh": Vector2(6, -7), "ff": 7, "rf": -7},
	"hit":        {"lean": -5, "crouch": 1, "fh": Vector2(2, 0), "rh": Vector2(1, 1), "ff": 6, "rf": -8, "hurt": true},
	"hit_body":   {"lean": 4, "crouch": 4, "fh": Vector2(3, 3), "rh": Vector2(2, 4), "ff": 5, "rf": -7, "hurt": true},
	"launched":   {"lean": -7, "crouch": -2, "fh": Vector2(-2, -8), "rh": Vector2(-4, -6), "ff": 9, "rf": -2, "hurt": true},
	"dash":       {"lean": 6, "crouch": 3, "fh": Vector2(8, -4), "rh": Vector2(6, -6), "ff": 11, "rf": -9},
	"dashback":   {"lean": -4, "crouch": 2, "fh": Vector2(5, -7), "rh": Vector2(5, -8), "ff": 3, "rf": -11},
	"kneel":      {"lean": 4, "crouch": 10, "fh": Vector2(5, 8), "rh": Vector2(3, 9), "ff": 8, "rf": -7, "hurt": true},
	"victory":    {"lean": 0, "crouch": 0, "fh": Vector2(5, -5), "rh": Vector2(2, -24), "ff": 4, "rf": -4},
	"victory2":   {"lean": 0, "crouch": -1, "fh": Vector2(5, -5), "rh": Vector2(2, -25), "ff": 4, "rf": -4},
	"cast":       {"lean": 3, "crouch": 1, "fh": Vector2(16, -8), "rh": Vector2(14, -6), "ff": 8, "rf": -7},
	"cast_up":    {"lean": -1, "crouch": 0, "fh": Vector2(3, -22), "rh": Vector2(1, -21), "ff": 5, "rf": -5},
	"charge":     {"lean": -2, "crouch": 3, "fh": Vector2(-4, 2), "rh": Vector2(-6, 1), "ff": 7, "rf": -8},
	"sad":        {"lean": 3, "crouch": 1, "fh": Vector2(2, 10), "rh": Vector2(0, 10), "ff": 3, "rf": -3},
	"point":      {"lean": 1, "crouch": 0, "fh": Vector2(18, -6), "rh": Vector2(-1, 9), "ff": 4, "rf": -4},
}

## Converts a look dictionary (hex strings) into ready-to-draw colors. Cache the result.
func prepare_look(look: Dictionary) -> Dictionary:
	var L := look.duplicate(true)
	for k in ["skin", "hair", "top", "shorts", "gloves", "shoes", "band", "aura", "extra_col", "eyes"]:
		if L.has(k) and L[k] is String and L[k] != "":
			L[k] = Color(L[k])
		elif L.has(k) and L[k] is String:
			L.erase(k)
	if not L.has("skin"): L["skin"] = Color("c68642")
	if not L.has("hair"): L["hair"] = Color("1a1410")
	if not L.has("shorts"): L["shorts"] = Color("3050a0")
	if not L.has("gloves"): L["gloves"] = Color("c03030")
	if not L.has("shoes"): L["shoes"] = Color("2a2a2a")
	if not L.has("eyes"): L["eyes"] = Color("120e18")
	if not L.has("build"): L["build"] = "normal"
	if not L.has("hair_style"): L["hair_style"] = "short"
	L["_ready"] = true
	return L

func _col(c: Color, flash: Color) -> Color:
	if flash.a > 0.0:
		return c.lerp(Color(flash.r, flash.g, flash.b, c.a), flash.a)
	return c

func _px_line(ci: CanvasItem, a: Vector2, b: Vector2, w: int, col: Color) -> void:
	var d := b - a
	var n := int(maxf(absf(d.x), absf(d.y)))
	var half := w / 2.0
	if n == 0:
		ci.draw_rect(Rect2(round(a.x - half), round(a.y - half), w, w), col)
		return
	for i in n + 1:
		var p := a + d * (float(i) / n)
		ci.draw_rect(Rect2(round(p.x - half), round(p.y - half), w, w), col)

func _ik(root: Vector2, tip: Vector2, l1: float, l2: float, bend_dir: Vector2) -> Vector2:
	var d := tip - root
	var dist := d.length()
	if dist >= l1 + l2 - 0.01 or dist < 0.01:
		return root + d * (l1 / maxf(l1 + l2, 0.01))
	var a := (l1 * l1 - l2 * l2 + dist * dist) / (2.0 * dist)
	var h := sqrt(maxf(l1 * l1 - a * a, 0.0))
	var mid := root + d.normalized() * a
	var perp := Vector2(-d.y, d.x).normalized()
	if perp.dot(bend_dir) < 0:
		perp = -perp
	return mid + perp * h

## Draws a full fighter. x,y = feet position on screen. facing 1 = right, -1 = left.
func draw_fighter(ci: CanvasItem, L: Dictionary, pose_name: String, x: float, y: float, facing: int, t: float = 0.0, flash: Color = Color(0, 0, 0, 0), alpha: float = 1.0, sc: float = 1.0) -> void:
	if alpha <= 0.01:
		return
	ci.draw_set_transform(Vector2(round(x), round(y)), 0.0, Vector2(facing * sc, sc))
	if pose_name == "down":
		_draw_down(ci, L, flash, alpha)
		ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		return
	var p: Dictionary = POSES.get(pose_name, POSES["idle"])
	var B: Dictionary = BUILDS.get(L["build"], BUILDS["normal"])
	var crouch: float = p["crouch"]
	var lean: float = p["lean"]
	var tw: int = B["tw"]
	var hip_y: float = -B["leg"] + crouch
	var sh_y: float = hip_y - B["torso"]
	var sh_x: float = lean
	var a := alpha
	var skin: Color = _col(L["skin"], flash); skin.a = a
	var skin_d := skin.darkened(0.25)
	var gl: Color = _col(L["gloves"], flash); gl.a = a
	var gl_d := gl.darkened(0.3)
	var sho: Color = _col(L["shorts"], flash); sho.a = a
	var shoe: Color = _col(L["shoes"], flash); shoe.a = a
	var has_top: bool = L.has("top")
	var top: Color = _col(L["top"], flash) if has_top else skin
	top.a = a
	var leg_len: float = B["leg"] / 2.0 + 0.6
	var arm_len: float = 9.0 if L["build"] != "kid" else 6.5
	if L["build"] == "huge": arm_len = 11.0
	if L["build"] == "big": arm_len = 10.0
	var front_sh := Vector2(sh_x + tw / 2.0 - 2, sh_y + 2)
	var rear_sh := Vector2(sh_x - tw / 2.0 + 2, sh_y + 2)
	var fh: Vector2 = front_sh + p["fh"] * (arm_len / 9.0)
	var rh: Vector2 = rear_sh + p["rh"] * (arm_len / 9.0)
	var hip_f := Vector2(2, hip_y)
	var hip_r := Vector2(-2, hip_y)
	var ff := Vector2(p["ff"], -1)
	var rf := Vector2(p["rf"], -1)
	var lw := 3 if L["build"] in ["normal", "slim", "kid"] else 4
	# rear arm
	var re := _ik(rear_sh, rh, arm_len, arm_len, Vector2(-0.3, 1))
	_px_line(ci, rear_sh, re, lw, skin_d)
	_px_line(ci, re, rh, lw, skin_d)
	if L.has("sleeves") and has_top:
		_px_line(ci, rear_sh, re, lw, top.darkened(0.25))
	# legs
	var rk := _ik(hip_r, rf, leg_len, leg_len, Vector2(1, 0))
	_px_line(ci, hip_r, rk, lw + 1, skin_d)
	_px_line(ci, rk, rf, lw, skin_d)
	ci.draw_rect(Rect2(round(rf.x) - 3, -2, 6, 2), shoe.darkened(0.2))
	var fk := _ik(hip_f, ff, leg_len, leg_len, Vector2(1, 0))
	_px_line(ci, hip_f, fk, lw + 1, skin)
	_px_line(ci, fk, ff, lw, skin)
	ci.draw_rect(Rect2(round(ff.x) - 3, -2, 7, 2), shoe)
	if L.has("pants"):
		var pc: Color = _col(Color(L["pants"]), flash); pc.a = a
		_px_line(ci, hip_r, rk, lw + 1, pc.darkened(0.2)); _px_line(ci, rk, rf + Vector2(0, -2), lw, pc.darkened(0.2))
		_px_line(ci, hip_f, fk, lw + 1, pc); _px_line(ci, fk, ff + Vector2(0, -2), lw, pc)
	# torso
	var rows := int(hip_y - sh_y)
	for i in rows:
		var yy := sh_y + i
		var f := float(i) / maxf(rows, 1)
		var cx := lerpf(sh_x, 0.0, f)
		var w := lerpf(tw + 2.0, tw, f)
		ci.draw_rect(Rect2(round(cx - w / 2.0), yy, round(w), 1), skin)
		if has_top:
			var tw2: float = w if L.has("sleeves") else w - 3
			ci.draw_rect(Rect2(round(cx - tw2 / 2.0), yy, round(tw2), 1), top)
	if not has_top:
		ci.draw_rect(Rect2(round(sh_x + 1), sh_y + 4, 2, 1), skin_d)
		ci.draw_rect(Rect2(round(sh_x * 0.5), sh_y + 8, 1, 4), skin_d)
	# shorts
	ci.draw_rect(Rect2(-tw / 2 - 1, hip_y - 3, tw + 2, 7), sho)
	ci.draw_rect(Rect2(-tw / 2 - 1, hip_y - 3, tw + 2, 1), sho.lightened(0.35))
	ci.draw_rect(Rect2(tw / 2 - 1, hip_y - 2, 1, 6), sho.lightened(0.2))
	if L.has("belt"):
		ci.draw_rect(Rect2(-tw / 2 - 1, hip_y - 3, tw + 2, 2), Color(L["belt"]))
	# head
	var hurt: bool = p.get("hurt", false)
	var hx := sh_x + (2 if lean > 3 else 1) + (-1 if hurt else 0)
	var top_y := sh_y - 11
	ci.draw_rect(Rect2(round(hx) - 1, sh_y - 2, 3, 3), skin_d)
	_draw_head(ci, L, round(hx), top_y, "hurt" if hurt else "normal", flash, a, t)
	# front arm
	var fe := _ik(front_sh, fh, arm_len, arm_len, Vector2(-0.2, 1))
	_px_line(ci, front_sh, fe, lw, skin)
	_px_line(ci, fe, fh, lw, skin)
	if L.has("sleeves") and has_top:
		_px_line(ci, front_sh, fe, lw, top)
	# gloves
	var gs := 5 if L["build"] != "kid" else 4
	if L["build"] == "huge": gs = 6
	ci.draw_rect(Rect2(round(rh.x) - gs / 2, round(rh.y) - gs / 2, gs, gs), gl_d)
	ci.draw_rect(Rect2(round(fh.x) - gs / 2, round(fh.y) - gs / 2, gs, gs), gl)
	ci.draw_rect(Rect2(round(fh.x) - gs / 2 + 1, round(fh.y) - gs / 2, 2, 1), gl.lightened(0.4))
	# aura
	if L.has("aura") and flash.a < 0.5:
		var ac: Color = L["aura"]
		for i in 10:
			var s := sin(t * 7.0 + i * 2.3)
			var px := round(sin(i * 12.9898 + floor(t * 10.0)) * (tw + 4))
			var py := round(hip_y - 30 + fposmod(i * 7.3 + t * 40.0, 50.0))
			ci.draw_rect(Rect2(px, py, 1 + int(s > 0.5), 1 + int(s > 0.5)), Color(ac.r, ac.g, ac.b, 0.75 * a))
	ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

func _draw_head(ci: CanvasItem, L: Dictionary, hx: float, top: float, expr: String, flash: Color, a: float, t: float) -> void:
	var skin: Color = _col(L["skin"], flash); skin.a = a
	var skin_d := skin.darkened(0.22)
	var hair: Color = _col(L["hair"], flash); hair.a = a
	var eye: Color = _col(L["eyes"], flash); eye.a = a
	var style: String = L["hair_style"]
	var x0 := hx - 4
	# back hair layers
	match style:
		"long":
			ci.draw_rect(Rect2(x0 - 1, top, 4, 11), hair.darkened(0.1))
		"afro":
			ci.draw_rect(Rect2(x0 - 2, top - 4, 11, 8), hair)
			ci.draw_rect(Rect2(x0 - 3, top - 2, 4, 8), hair)
		"hood":
			var hc: Color = _col(L.get("top", hair), flash); hc.a = a
			ci.draw_rect(Rect2(x0 - 2, top - 2, 11, 12), hc.darkened(0.15))
	# face
	ci.draw_rect(Rect2(x0, top, 8, 9), skin)
	ci.draw_rect(Rect2(x0, top + 7, 3, 2), skin_d)
	ci.draw_rect(Rect2(x0 + 1, top + 4, 1, 2), skin_d)
	# eye + brow
	var ey := top + 4
	if expr == "hurt":
		ci.draw_rect(Rect2(x0 + 5, ey, 2, 1), eye)
	elif expr == "closed" or expr == "sad":
		ci.draw_rect(Rect2(x0 + 5, ey + 1, 2, 1), eye)
	else:
		ci.draw_rect(Rect2(x0 + 6, ey, 1, 2), eye)
	match expr:
		"angry":
			ci.draw_rect(Rect2(x0 + 4, ey - 2, 1, 1), hair)
			ci.draw_rect(Rect2(x0 + 5, ey - 1, 2, 1), hair)
		"sad":
			ci.draw_rect(Rect2(x0 + 5, ey - 2, 2, 1), hair)
			ci.draw_rect(Rect2(x0 + 4, ey - 1, 1, 1), hair)
		"happy":
			ci.draw_rect(Rect2(x0 + 5, ey - 2, 2, 1), hair)
		_:
			ci.draw_rect(Rect2(x0 + 5, ey - 1, 2, 1), hair)
	# mouth
	match expr:
		"hurt", "shout":
			ci.draw_rect(Rect2(x0 + 5, top + 7, 2, 1), Color(0.2, 0.05, 0.05, a))
		"happy":
			ci.draw_rect(Rect2(x0 + 5, top + 7, 2, 1), skin_d.darkened(0.3))
			ci.draw_rect(Rect2(x0 + 4, top + 6, 1, 1), skin_d.darkened(0.3))
		"sad":
			ci.draw_rect(Rect2(x0 + 5, top + 7, 2, 1), skin_d.darkened(0.3))
			ci.draw_rect(Rect2(x0 + 4, top + 8, 1, 1), skin_d.darkened(0.3))
		_:
			ci.draw_rect(Rect2(x0 + 5, top + 7, 2, 1), skin_d.darkened(0.2))
	ci.draw_rect(Rect2(x0 + 7, top + 5, 1, 1), skin_d)
	# hair top
	match style:
		"short":
			ci.draw_rect(Rect2(x0, top - 1, 8, 3), hair)
			ci.draw_rect(Rect2(x0, top + 2, 3, 3), hair)
		"spiky":
			ci.draw_rect(Rect2(x0, top - 1, 8, 3), hair)
			ci.draw_rect(Rect2(x0, top + 2, 3, 3), hair)
			ci.draw_rect(Rect2(x0 - 1, top - 3, 2, 3), hair)
			ci.draw_rect(Rect2(x0 + 2, top - 3, 2, 2), hair)
			ci.draw_rect(Rect2(x0 + 5, top - 3, 2, 2), hair)
			ci.draw_rect(Rect2(x0 + 7, top - 2, 2, 2), hair)
			ci.draw_rect(Rect2(x0 - 2, top, 2, 2), hair)
			ci.draw_rect(Rect2(x0 + 7, top + 1, 2, 1), hair)
		"long":
			ci.draw_rect(Rect2(x0, top - 1, 8, 3), hair)
			ci.draw_rect(Rect2(x0, top + 2, 3, 4), hair)
			ci.draw_rect(Rect2(x0 + 7, top + 1, 1, 3), hair)
		"ponytail":
			ci.draw_rect(Rect2(x0, top - 1, 8, 3), hair)
			ci.draw_rect(Rect2(x0, top + 2, 2, 3), hair)
			ci.draw_rect(Rect2(x0 - 3, top, 3, 2), hair)
			ci.draw_rect(Rect2(x0 - 4, top + 2, 2, 5), hair)
		"bun":
			ci.draw_rect(Rect2(x0, top - 1, 8, 3), hair)
			ci.draw_rect(Rect2(x0, top + 2, 2, 3), hair)
			ci.draw_rect(Rect2(x0 - 2, top - 3, 4, 4), hair)
		"mohawk":
			ci.draw_rect(Rect2(x0 + 1, top - 4, 5, 4), hair)
			ci.draw_rect(Rect2(x0, top - 1, 8, 1), hair.darkened(0.3))
		"slick":
			ci.draw_rect(Rect2(x0, top - 1, 8, 2), hair)
			ci.draw_rect(Rect2(x0 - 1, top, 3, 5), hair)
			ci.draw_rect(Rect2(x0 + 2, top + 1, 4, 1), hair.lightened(0.2))
		"buzz":
			ci.draw_rect(Rect2(x0, top, 8, 1), hair)
			ci.draw_rect(Rect2(x0, top + 1, 3, 2), hair)
		"afro":
			ci.draw_rect(Rect2(x0 + 1, top - 1, 7, 2), hair)
		"bald":
			ci.draw_rect(Rect2(x0 + 4, top + 1, 2, 1), skin.lightened(0.3))
		"cap":
			var cc: Color = _col(L.get("extra_col", Color("303030")), flash); cc.a = a
			ci.draw_rect(Rect2(x0, top - 2, 8, 4), cc)
			ci.draw_rect(Rect2(x0 + 6, top + 1, 4, 1), cc.darkened(0.3))
			ci.draw_rect(Rect2(x0, top + 2, 2, 2), hair)
		"hood":
			pass
		"crown":
			ci.draw_rect(Rect2(x0, top - 1, 8, 3), hair)
			ci.draw_rect(Rect2(x0 - 1, top + 1, 3, 8), hair)
			var ic := Color(0.75, 0.95, 1.0, a)
			ci.draw_rect(Rect2(x0 + 1, top - 3, 1, 2), ic)
			ci.draw_rect(Rect2(x0 + 3, top - 4, 1, 3), ic)
			ci.draw_rect(Rect2(x0 + 5, top - 3, 1, 2), ic)
	# extras
	if L.has("band"):
		var bc: Color = _col(L["band"], flash); bc.a = a
		ci.draw_rect(Rect2(x0, top + 1, 8, 2), bc)
		var wave := int(sin(t * 8.0) * 1.5)
		ci.draw_rect(Rect2(x0 - 3, top + 1 + wave, 3, 1), bc)
		ci.draw_rect(Rect2(x0 - 5, top + 2 + wave, 2, 1), bc)
	if L.has("beard"):
		var bd: Color = _col(Color(L["beard"]), flash); bd.a = a
		ci.draw_rect(Rect2(x0 + 2, top + 6, 6, 3), bd)
		ci.draw_rect(Rect2(x0 + 4, top + 9, 4, 1), bd)
		ci.draw_rect(Rect2(x0 + 5, top + 7, 2, 1), skin_d.darkened(0.3))
	if L.has("mask"):
		var mc: Color = _col(Color(L["mask"]), flash); mc.a = a
		ci.draw_rect(Rect2(x0 + 3, top + 5, 5, 4), mc)
	if L.has("visor"):
		var vc: Color = _col(Color(L["visor"]), flash); vc.a = a
		ci.draw_rect(Rect2(x0 + 3, top + 3, 5, 2), vc)
	if L.has("scar"):
		ci.draw_rect(Rect2(x0 + 5, top + 2, 1, 4), Color(0.6, 0.3, 0.3, a))
	if L.has("glasses"):
		ci.draw_rect(Rect2(x0 + 4, top + 4, 4, 1), Color(0.1, 0.1, 0.1, a))
		ci.draw_rect(Rect2(x0 + 5, top + 3, 2, 2), Color(0.6, 0.85, 1.0, a * 0.8))

func _draw_down(ci: CanvasItem, L: Dictionary, flash: Color, a: float) -> void:
	var skin: Color = _col(L["skin"], flash); skin.a = a
	var gl: Color = _col(L["gloves"], flash); gl.a = a
	var sho: Color = _col(L["shorts"], flash); sho.a = a
	var top: Color = _col(L["top"], flash) if L.has("top") else skin
	top.a = a
	var hair: Color = _col(L["hair"], flash); hair.a = a
	var big := 4 if L["build"] in ["big", "huge"] else 0
	ci.draw_rect(Rect2(4, -4, 12 + big, 3), skin.darkened(0.2))
	ci.draw_rect(Rect2(4, -3, 12 + big, 3), skin)
	ci.draw_rect(Rect2(16 + big, -5, 3, 5), _col(L["shoes"], flash))
	ci.draw_rect(Rect2(-2, -6, 7, 6), sho)
	ci.draw_rect(Rect2(-16 - big, -6, 15 + big, 6), top)
	ci.draw_rect(Rect2(-26 - big, -9, 9, 9), skin)
	ci.draw_rect(Rect2(-26 - big, -9, 3, 9), hair)
	ci.draw_rect(Rect2(-20 - big, -6, 2, 1), Color(0.1, 0.05, 0.05, a))
	ci.draw_rect(Rect2(-12, -9, 8, 2), skin.darkened(0.15))
	ci.draw_rect(Rect2(-5, -11, 5, 5), gl)
	ci.draw_rect(Rect2(-18, -2, 5, 5), gl.darkened(0.3))

## Big head portrait for dialogue boxes.
func draw_portrait(ci: CanvasItem, L: Dictionary, x: float, y: float, s: float, expr: String = "normal", t: float = 0.0, flip: bool = false) -> void:
	ci.draw_set_transform(Vector2(x, y), 0.0, Vector2(-s if flip else s, s))
	var top: Color = L["top"] if L.has("top") else L["skin"]
	ci.draw_rect(Rect2(-6, 10, 14, 6), top.darkened(0.05))
	ci.draw_rect(Rect2(-1, 8, 4, 3), L["skin"].darkened(0.2))
	if not L.has("top"):
		ci.draw_rect(Rect2(-6, 10, 14, 6), L["skin"])
		ci.draw_rect(Rect2(1, 13, 3, 1), L["skin"].darkened(0.25))
	_draw_head(ci, L, 1, -1, expr, Color(0, 0, 0, 0), 1.0, t)
	ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

# ---------------------------------------------------------------- backgrounds
func _rng(seed_v: int) -> RandomNumberGenerator:
	var r := RandomNumberGenerator.new()
	r.seed = seed_v
	return r

func _sky(ci: CanvasItem, c1: Color, c2: Color, h: int = FLOOR, bands: int = 10) -> void:
	var bh := ceili(float(h) / bands)
	for i in bands:
		ci.draw_rect(Rect2(0, i * bh, W, bh), c1.lerp(c2, float(i) / (bands - 1)))

func _stars(ci: CanvasItem, seed_v: int, n: int, t: float, maxy: int = 90) -> void:
	var r := _rng(seed_v)
	for i in n:
		var sx := r.randi_range(0, W)
		var sy := r.randi_range(0, maxy)
		var tw := 0.5 + 0.5 * sin(t * 2.0 + i)
		ci.draw_rect(Rect2(sx, sy, 1, 1), Color(1, 1, 0.9, 0.3 + 0.6 * tw))

func _skyline(ci: CanvasItem, seed_v: int, base_y: int, col: Color, win: Color, minh: int, maxh: int, lit: float) -> void:
	var r := _rng(seed_v)
	var x := -4
	while x < W:
		var bw := r.randi_range(14, 34)
		var bh := r.randi_range(minh, maxh)
		ci.draw_rect(Rect2(x, base_y - bh, bw, bh), col)
		if r.randf() < 0.3:
			ci.draw_rect(Rect2(x + bw / 2 - 1, base_y - bh - 6, 1, 6), col)
		var wy := base_y - bh + 4
		while wy < base_y - 4:
			var wx := x + 3
			while wx < x + bw - 3:
				if r.randf() < lit:
					ci.draw_rect(Rect2(wx, wy, 2, 2), win)
				wx += 5
			wy += 6
		x += bw + r.randi_range(0, 3)

func _floor(ci: CanvasItem, col: Color, line: Color, y: int = FLOOR) -> void:
	ci.draw_rect(Rect2(0, y, W, H - y), col)
	ci.draw_rect(Rect2(0, y, W, 1), line)

func _crowd(ci: CanvasItem, y: int, rows: int, t: float, seed_v: int, dark: float = 0.5, excited: float = 1.0) -> void:
	var r := _rng(seed_v)
	var cols := [Color("a04848"), Color("485890"), Color("a08850"), Color("487848"), Color("784890"), Color("905838"), Color("8a8a90"), Color("303038")]
	dark = clampf(dark + 0.18, 0.0, 0.85)
	for row in rows:
		var ry := y + row * 7
		var x := -2 + (row % 2) * 3
		var row_dark := clampf(dark - row * 0.03, 0.2, 0.9)
		while x < W:
			var c: Color = cols[r.randi_range(0, cols.size() - 1)].darkened(row_dark)
			var bob := int(round(sin(t * (5.0 + r.randf() * 3.0) * excited + x * 0.7) * excited))
			ci.draw_rect(Rect2(x, ry + 3 + bob, 5, 6), c)
			ci.draw_rect(Rect2(x + 1, ry + bob, 3, 3), Color("b08a6a").darkened(clampf(row_dark + 0.1 + r.randf() * 0.2, 0.0, 0.95)))
			if excited > 1.2 and r.randf() < 0.15:
				ci.draw_rect(Rect2(x + 4, ry - 3 + bob, 1, 4), c)
			x += 6

func _ring(ci: CanvasItem, mat: Color, ropes: Array) -> void:
	ci.draw_rect(Rect2(0, FLOOR, W, 6), mat)
	ci.draw_rect(Rect2(0, FLOOR + 6, W, H - FLOOR - 6), mat.darkened(0.45))
	ci.draw_rect(Rect2(0, FLOOR, W, 1), mat.lightened(0.3))
	ci.draw_rect(Rect2(6, FLOOR - 46, 4, 52), Color("d0d0d0"))
	ci.draw_rect(Rect2(W - 10, FLOOR - 46, 4, 52), Color("d0d0d0"))
	for i in ropes.size():
		ci.draw_rect(Rect2(8, FLOOR - 42 + i * 10, W - 16, 2), ropes[i])

func _bulb(ci: CanvasItem, x: int, y: int, t: float, col: Color = Color("ffe08a")) -> void:
	ci.draw_rect(Rect2(x, 0, 1, y), Color("202020"))
	ci.draw_rect(Rect2(x - 2, y, 5, 3), col)
	var f := 0.08 + 0.03 * sin(t * 3.0 + x)
	for i in 4:
		var w := 14 + i * 14
		ci.draw_rect(Rect2(x - w / 2, y + 3 + i * 12, w, 12), Color(col.r, col.g, col.b, f * (1.0 - i * 0.2)))

func _rain(ci: CanvasItem, t: float) -> void:
	var r := _rng(77)
	for i in 70:
		var rx := fposmod(r.randf() * W + t * 60.0, W)
		var ry := fposmod(r.randf() * H + t * (220.0 + r.randf() * 60.0), H)
		ci.draw_rect(Rect2(rx, ry, 1, 4), Color(0.6, 0.7, 0.9, 0.45))

func _fire(ci: CanvasItem, t: float, y: int, intensity: float = 1.0) -> void:
	var r := _rng(5)
	for i in int(40 * intensity):
		var fx := r.randf() * W
		var ph := r.randf() * 6.0
		var fh := 10.0 + 25.0 * absf(sin(t * (3.0 + r.randf() * 3.0) + ph))
		var c := Color("ff9a2a").lerp(Color("ff3a1a"), r.randf())
		ci.draw_rect(Rect2(fx, y - fh, 4, fh), Color(c.r, c.g, c.b, 0.75))
		ci.draw_rect(Rect2(fx + 1, y - fh * 0.6, 2, fh * 0.6), Color(1, 0.9, 0.4, 0.8))

func _bricks(ci: CanvasItem, col: Color, y0: int, y1: int) -> void:
	ci.draw_rect(Rect2(0, y0, W, y1 - y0), col)
	var mortar := col.darkened(0.3)
	var row := 0
	var y := y0
	while y < y1:
		ci.draw_rect(Rect2(0, y, W, 1), mortar)
		var x := -8 if row % 2 == 0 else 0
		while x < W:
			ci.draw_rect(Rect2(x, y, 1, 5), mortar)
			x += 16
		y += 5
		row += 1

func _bag(ci: CanvasItem, x: int, t: float, col: Color = Color("8a3a2a"), sway: float = 1.0) -> void:
	var s := int(round(sin(t * 1.7 + x) * sway))
	ci.draw_rect(Rect2(x, 0, 1, 70), Color("3a3a3a"))
	ci.draw_rect(Rect2(x - 6 + s, 70, 13, 34), col)
	ci.draw_rect(Rect2(x - 6 + s, 72, 13, 2), col.lightened(0.25))
	ci.draw_rect(Rect2(x - 6 + s, 98, 13, 2), col.lightened(0.25))
	ci.draw_rect(Rect2(x + 4 + s, 74, 2, 22), col.darkened(0.25))

func _lantern(ci: CanvasItem, x: int, y: int, t: float, lit: bool = true) -> void:
	ci.draw_rect(Rect2(x, y, 9, 2), Color("3a3a3a"))
	ci.draw_rect(Rect2(x + 1, y + 2, 7, 10), Color("2a2a2a"))
	var c := Color("ffcc55") if lit else Color("4a4440")
	if lit:
		c = c.lightened(0.1 * sin(t * 6.0))
		ci.draw_rect(Rect2(x - 6, y - 4, 21, 20), Color(1, 0.8, 0.3, 0.08))
	ci.draw_rect(Rect2(x + 2, y + 3, 5, 8), c)
	ci.draw_rect(Rect2(x + 1, y + 12, 7, 2), Color("3a3a3a"))

func draw_bg(ci: CanvasItem, bg_name: String, t: float) -> void:
	match bg_name:
		"black":
			ci.draw_rect(Rect2(0, 0, W, H), Color("08060c"))
		"street_day":
			_sky(ci, Color("6ab0e8"), Color("c8e4f4"))
			ci.draw_rect(Rect2(40 + int(t) % 400 - 60, 20, 30, 6), Color(1, 1, 1, 0.7))
			ci.draw_rect(Rect2(200 - int(t * 0.5) % 400 + 120, 34, 22, 5), Color(1, 1, 1, 0.6))
			_skyline(ci, 11, 132, Color("8a9ab8"), Color("b8c8e0"), 40, 90, 0.4)
			_skyline(ci, 12, 140, Color("5a6680"), Color("e8d890"), 20, 60, 0.2)
			ci.draw_rect(Rect2(0, 140, W, 10), Color("7a7a82"))
			_floor(ci, Color("4a4a52"), Color("9a9aa2"))
			for i in 8:
				ci.draw_rect(Rect2(i * 44 + 6, 164, 20, 2), Color("d8c860"))
			ci.draw_rect(Rect2(232, 96, 52, 12), Color("c03030"))
			draw_text(ci, "SPARK MART", 236, 99, C_WHITE)
		"street_night", "rain_street":
			_sky(ci, Color("0c0a20"), Color("2a1a40"))
			_stars(ci, 3, 40, t)
			ci.draw_rect(Rect2(260, 16, 10, 10), Color("e8e4c8"))
			ci.draw_rect(Rect2(263, 16, 7, 10), Color("0c0a20").lerp(Color("e8e4c8"), 0.15))
			_skyline(ci, 21, 132, Color("1a1830"), Color("50487a"), 50, 100, 0.25)
			_skyline(ci, 22, 142, Color("100e1c"), Color("ffcc55"), 25, 70, 0.3)
			ci.draw_rect(Rect2(0, 140, W, 10), Color("2a2838"))
			_floor(ci, Color("1c1a26"), Color("3a3850"))
			var neon := 0.6 + 0.4 * float(int(t * 2.0) % 7 != 0)
			ci.draw_rect(Rect2(28, 96, 64, 12), Color(0.1, 0.05, 0.15))
			draw_text(ci, "NO BLANKS", 34, 99, Color(1.0, 0.3, 0.6, neon), 1, false)
			for lx in [120, 230]:
				ci.draw_rect(Rect2(lx, 92, 2, 58), Color("3a3a48"))
				ci.draw_rect(Rect2(lx - 2, 90, 8, 3), Color("ffdd88"))
				ci.draw_rect(Rect2(lx - 18, 150, 40, 3), Color(1, 0.85, 0.5, 0.12))
			if bg_name == "rain_street":
				_rain(ci, t)
				ci.draw_rect(Rect2(0, 0, W, H), Color(0.1, 0.12, 0.25, 0.25))
		"clinic":
			ci.draw_rect(Rect2(0, 0, W, FLOOR), Color("a8c8b8"))
			ci.draw_rect(Rect2(0, 100, W, 2), Color("88a898"))
			ci.draw_rect(Rect2(20, 30, 60, 40), Color("3a4a5a"))
			ci.draw_rect(Rect2(22, 32, 56, 36), Color("8ab8d8"))
			_skyline(ci, 5, 68, Color("5a7a9a"), Color("ffffff"), 8, 20, 0.2)
			ci.draw_rect(Rect2(20, 49, 60, 1), Color("3a4a5a"))
			ci.draw_rect(Rect2(49, 30, 1, 40), Color("3a4a5a"))
			ci.draw_rect(Rect2(230, 40, 12, 36), Color("e8e8e8"))
			ci.draw_rect(Rect2(224, 52, 24, 12), Color("e8e8e8"))
			ci.draw_rect(Rect2(232, 42, 8, 32), Color("d84848"))
			ci.draw_rect(Rect2(226, 54, 20, 8), Color("d84848"))
			ci.draw_rect(Rect2(140, 112, 70, 8), Color("e8e8f0"))
			ci.draw_rect(Rect2(142, 120, 3, 30), Color("7a7a8a"))
			ci.draw_rect(Rect2(205, 120, 3, 30), Color("7a7a8a"))
			ci.draw_rect(Rect2(270, 90, 36, 60), Color("8a6a4a"))
			for i in 3:
				ci.draw_rect(Rect2(272, 94 + i * 18, 32, 14), Color("a8885a"))
			_floor(ci, Color("d8d8c8"), Color("b8b8a8"))
		"gym", "gym_night", "sunset_gym", "burning_gym":
			var dark := bg_name == "gym_night" or bg_name == "burning_gym"
			_bricks(ci, Color("6a3a2e") if not dark else Color("3a2420"), 0, FLOOR)
			ci.draw_rect(Rect2(0, 0, W, 12), Color("2a2026"))
			ci.draw_rect(Rect2(100, 22, 120, 26), Color("1a1418"))
			ci.draw_rect(Rect2(102, 24, 116, 22), Color("2a2026"))
			draw_text_c(ci, "IRON LANTERN", 160, 27, C_GOLD if bg_name != "burning_gym" else Color("ff8040"), 1)
			draw_text_c(ci, "BOXING GYM - EST. 2001", 160, 37, Color("c8b8a0"), 1)
			_lantern(ci, 228, 26, t, bg_name != "burning_gym")
			ci.draw_rect(Rect2(20, 56, 40, 30), Color("d8c8a8"))
			draw_text_c(ci, "DARO", 40, 60, Color("3a2a2a"), 1, false)
			draw_text_c(ci, "THE", 40, 68, Color("3a2a2a"), 1, false)
			draw_text_c(ci, "LANTERN", 40, 76, Color("a83030"), 1, false)
			_bag(ci, 84, t)
			_bag(ci, 262, t, Color("2a4a6a"))
			_bag(ci, 296, t, Color("5a5a2a"), 0.5)
			ci.draw_rect(Rect2(0, 120, W, 30), Color(0, 0, 0, 0.15))
			_floor(ci, Color("8a5a32") if not dark else Color("4a3020"), Color("aa7a4a"))
			for i in 9:
				ci.draw_rect(Rect2(i * 36, FLOOR + 1, 1, 30), Color(0, 0, 0, 0.2))
			if bg_name == "gym_night":
				ci.draw_rect(Rect2(0, 0, W, H), Color(0.05, 0.05, 0.2, 0.35))
				_bulb(ci, 160, 52, t)
			elif bg_name == "sunset_gym":
				ci.draw_rect(Rect2(0, 0, W, H), Color(1.0, 0.55, 0.2, 0.18))
				for i in 6:
					ci.draw_rect(Rect2(130 + i * 30, 0, 10, H), Color(1, 0.85, 0.5, 0.05))
			elif bg_name == "burning_gym":
				ci.draw_rect(Rect2(0, 0, W, H), Color(0.6, 0.1, 0.0, 0.25))
				_fire(ci, t, FLOOR, 1.0)
				_fire(ci, t * 1.3, 60, 0.4)
				for i in 12:
					var sy := fposmod(-t * 15.0 + i * 13.0, 120.0)
					ci.draw_rect(Rect2(fposmod(i * 37.0 + sin(t + i) * 10.0, W), sy, 18, 8), Color(0.1, 0.1, 0.1, 0.35))
		"pit":
			ci.draw_rect(Rect2(0, 0, W, FLOOR), Color("1c1a1e"))
			_crowd(ci, 62, 4, t, 31, 0.55, 1.4)
			for i in range(-10, 40):
				ci.draw_rect(Rect2(i * 8 + int(t * 0) % 8, 50, 1, 100), Color("5a5a5a"))
			for yy in range(50, 150, 8):
				ci.draw_rect(Rect2(0, yy, W, 1), Color("4a4a4a"))
			ci.draw_rect(Rect2(0, 46, W, 4), Color("6a6a6a"))
			_bulb(ci, 70, 24, t, Color("ff9050"))
			_bulb(ci, 250, 20, t, Color("ff9050"))
			_floor(ci, Color("3a3430"), Color("5a5048"))
			ci.draw_rect(Rect2(100, 160, 120, 6), Color(0.4, 0.05, 0.05, 0.4))
			draw_text_c(ci, "THE PIT", 160, 30, Color("c84040"), 2)
		"arena_small":
			_sky(ci, Color("1a1a2a"), Color("2a2a40"), FLOOR, 6)
			_crowd(ci, 70, 6, t, 41, 0.45, 1.1)
			ci.draw_rect(Rect2(0, 104, W, 46), Color(0, 0, 0, 0.25))
			ci.draw_rect(Rect2(60, 28, 200, 24), Color("1a1830"))
			draw_text_c(ci, "ARC LEAGUE OPEN TRIALS", 160, 32, C_GOLD)
			draw_text_c(ci, "ALL SPARKS WELCOME", 160, 42, Color("a8a0c8"))
			_ring(ci, Color("3a5aa0"), [Color("e04848"), Color("f0f0f0"), Color("4878e0")])
		"arena_league", "stadium":
			var big := bg_name == "stadium"
			_sky(ci, Color("06060e"), Color("1a1430"), FLOOR, 6)
			if big:
				_stars(ci, 9, 30, t, 30)
			_crowd(ci, 56 if big else 64, 11 if big else 9, t, 51, 0.45, 1.6 if big else 1.2)
			ci.draw_rect(Rect2(0, 100, W, 50), Color(0, 0, 0, 0.3))
			for i in 4:
				var sx := 40 + i * 80 + sin(t * 0.8 + i) * 30.0
				for k in 6:
					ci.draw_rect(Rect2(sx - k * 3, k * 20, 6 + k * 6, 20), Color(1, 1, 0.85, 0.035))
			ci.draw_rect(Rect2(116, 26, 88, 24), Color("101018"))
			ci.draw_rect(Rect2(118, 28, 84, 20), Color("2a1a4a"))
			draw_text_c(ci, "ARC LEAGUE" if not big else "GRAND FINAL", 160, 31, C_GOLD)
			draw_text_c(ci, "LIVE" if int(t * 2) % 2 == 0 else "", 160, 40, C_RED)
			_ring(ci, Color("7a2a2a") if big else Color("2a3a6a"), [C_GOLD, Color("f0f0f0"), C_GOLD] if big else [Color("e04848"), Color("f0f0f0"), Color("4878e0")])
		"rooftop":
			_sky(ci, Color("3a2a6a"), Color("ff9a5a"), FLOOR, 12)
			ci.draw_rect(Rect2(200, 100, 26, 26), Color("ffd88a"))
			_skyline(ci, 61, 140, Color("4a2a4a"), Color("ffcc77"), 30, 80, 0.15)
			_skyline(ci, 62, 146, Color("2a1a2a"), Color("ffcc77"), 10, 40, 0.1)
			ci.draw_rect(Rect2(250, 70, 40, 40), Color("3a2a2a"))
			ci.draw_rect(Rect2(254, 110, 3, 40), Color("2a1a1a"))
			ci.draw_rect(Rect2(283, 110, 3, 40), Color("2a1a1a"))
			_floor(ci, Color("5a4a4a"), Color("8a6a5a"))
			ci.draw_rect(Rect2(0, 142, W, 8), Color("4a3a3a"))
		"lab":
			ci.draw_rect(Rect2(0, 0, W, FLOOR), Color("c8dcdc"))
			ci.draw_rect(Rect2(0, 0, W, 14), Color("8aa8a8"))
			for i in 5:
				var tx := 24 + i * 60
				ci.draw_rect(Rect2(tx, 40, 22, 80), Color("7a8a8a"))
				ci.draw_rect(Rect2(tx + 2, 44, 18, 72), Color("1a2a2a"))
				var lv := 30.0 + 20.0 * sin(t * 1.5 + i)
				ci.draw_rect(Rect2(tx + 3, 116 - lv, 16, lv), Color(0.3, 1.0, 0.5, 0.75))
				for b in 3:
					var by := 116 - fposmod(t * 20.0 + b * 17 + i * 5, lv)
					ci.draw_rect(Rect2(tx + 6 + b * 4, by, 2, 2), Color(0.8, 1, 0.85, 0.9))
				draw_text_c(ci, "B-%d" % (i + 1), tx + 11, 122, Color("2a3a3a"), 1, false)
			_floor(ci, Color("8a9a9a"), Color("aabaaa"))
			for i in 12:
				ci.draw_rect(Rect2(i * 28, FLOOR, 1, 30), Color("7a8a8a"))
			ci.draw_rect(Rect2(0, 0, W, H), Color(0.1, 0.3, 0.2, 0.08 + 0.04 * sin(t * 4.0)))
		"office":
			ci.draw_rect(Rect2(0, 0, W, FLOOR), Color("2a2430"))
			ci.draw_rect(Rect2(30, 14, 260, 100), Color("0c0a1a"))
			_stars(ci, 13, 30, t, 50)
			_skyline(ci, 71, 114, Color("1a1830"), Color("ffcc55"), 30, 80, 0.35)
			for i in 5:
				ci.draw_rect(Rect2(30 + i * 65, 14, 2, 100), Color("3a3440"))
			ci.draw_rect(Rect2(100, 112, 120, 10), Color("4a2a1a"))
			ci.draw_rect(Rect2(104, 122, 6, 28), Color("3a1a10"))
			ci.draw_rect(Rect2(210, 122, 6, 28), Color("3a1a10"))
			ci.draw_rect(Rect2(150, 104, 18, 8), Color(C_GOLD.r, C_GOLD.g, C_GOLD.b, 0.9))
			_floor(ci, Color("3a1a20"), Color("5a2a30"))
		"dream":
			_sky(ci, Color("05030a"), Color("2a0a3a"), H, 12)
			for i in 40:
				var dx := fposmod(i * 47.0 + t * (5 + i % 7), W)
				var dy := fposmod(i * 29.0 - t * (8 + i % 5), H)
				ci.draw_rect(Rect2(dx, dy, 1 + i % 2, 1 + i % 2), Color(0.8, 0.5, 1.0, 0.5))
			ci.draw_rect(Rect2(0, FLOOR, W, 2), Color(0.7, 0.4, 1.0, 0.6))
			for i in 10:
				ci.draw_rect(Rect2(i * 34 + 8, FLOOR + 2, 1, 12 + i % 3 * 4), Color(0.7, 0.4, 1.0, 0.35))
		"cemetery":
			_sky(ci, Color("6a7080"), Color("a8acb4"))
			for i in 60:
				ci.draw_rect(Rect2(fposmod(i * 53.0 + t * 8.0, W), fposmod(i * 31.0 + t * 30.0, H), 1, 2), Color(0.9, 0.9, 1, 0.3))
			ci.draw_rect(Rect2(250, 50, 8, 100), Color("3a3028"))
			ci.draw_rect(Rect2(226, 40, 56, 30), Color("3a4a38"))
			for g in [[40, 118], [90, 122], [140, 116], [190, 124]]:
				ci.draw_rect(Rect2(g[0], g[1], 14, 32), Color("8a8a90"))
				ci.draw_rect(Rect2(g[0] + 2, g[1] - 3, 10, 3), Color("8a8a90"))
				ci.draw_rect(Rect2(g[0] + 6, g[1] + 6, 2, 8), Color("6a6a70"))
			_floor(ci, Color("4a6a3a"), Color("6a8a4a"))
		"old_arena":
			_sky(ci, Color("2a2018"), Color("4a3a28"), FLOOR, 6)
			_crowd(ci, 62, 9, t, 81, 0.5, 1.3)
			ci.draw_rect(Rect2(0, 100, W, 50), Color(0, 0, 0, 0.25))
			_ring(ci, Color("6a5a3a"), [Color("c8a878"), Color("e8d8b8"), Color("c8a878")])
			ci.draw_rect(Rect2(0, 0, W, H), Color(0.45, 0.32, 0.15, 0.25))
		"ruins":
			_sky(ci, Color("2a1a1a"), Color("6a3a2a"))
			_skyline(ci, 91, 140, Color("1a1010"), Color("ff6a3a"), 20, 70, 0.08)
			_floor(ci, Color("3a2a26"), Color("5a3a30"))
		_:
			ci.draw_rect(Rect2(0, 0, W, H), Color("08060c"))
