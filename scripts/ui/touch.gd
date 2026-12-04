extends Node2D
## On-screen touch controls for phones, tablets and touch browsers.
## Left: a stick for moving, guarding, ducking. Right: punch and power buttons.
## Buttons press the same input actions as the keyboard, so the fight code needs no changes.

const STICK := Vector2(42, 136)
const STICK_R := 34.0
const BTNS := [
	{"id": "p_jab", "label": "J", "pos": Vector2(246, 156), "r": 13.0, "col": Color("f2ecdc")},
	{"id": "p_cross", "label": "K", "pos": Vector2(274, 146), "r": 13.0, "col": Color("ffd25a")},
	{"id": "p_hook", "label": "L", "pos": Vector2(300, 128), "r": 13.0, "col": Color("e04848")},
	{"id": "p_dash", "label": "DASH", "pos": Vector2(218, 160), "r": 11.0, "col": Color("5ab4ff")},
	{"id": "p_special", "label": "SP", "pos": Vector2(272, 112), "r": 11.0, "col": Color("c060ff")},
	{"id": "p_focus", "label": "FO", "pos": Vector2(300, 98), "r": 10.0, "col": Color("a0c8ff")},
	{"id": "pause", "label": "II", "pos": Vector2(160, 40), "r": 8.0, "col": Color("8a8494")},
]

var touches := {}   # index -> "stick" or action id
var stick_vec := Vector2.ZERO
var held := {}
var active := false
# Releases wait one frame, so a quick tap still shows up as a press.
var release_later: Array = []
var release_now: Array = []

func _ready() -> void:
	z_index = 900
	process_mode = Node.PROCESS_MODE_ALWAYS

func _want() -> bool:
	if not Game.touch_on() or Game.main == null or Game.main.current == null:
		return false
	var cur = Game.main.current
	return cur.has_method("touch_mode") and cur.touch_mode() == "fight"

func _process(_delta: float) -> void:
	var w := _want()
	if w != active:
		active = w
		if not active:
			_release_all()
	for a in release_now:
		if not held.has(a):
			Input.action_release(a)
	release_now = release_later
	release_later = []
	visible = active
	if active:
		queue_redraw()

func _release_all() -> void:
	for a in held.keys():
		Input.action_release(a)
	held.clear()
	release_later.clear()
	release_now.clear()
	touches.clear()
	stick_vec = Vector2.ZERO

func _press(action: String, on: bool) -> void:
	if on and not held.has(action):
		held[action] = true
		Input.action_press(action)
	elif not on and held.has(action):
		held.erase(action)
		release_later.append(action)

func _apply_stick() -> void:
	var v := stick_vec
	_press("p_left", v.x < -8.0)
	_press("p_right", v.x > 8.0)
	_press("p_up", v.y < -14.0)
	_press("p_down", v.y > 12.0)

func _input(event: InputEvent) -> void:
	if not active:
		return
	if event is InputEventScreenTouch:
		var le := make_input_local(event) as InputEventScreenTouch
		var p: Vector2 = le.position
		if le.pressed:
			if p.distance_to(STICK) < STICK_R + 22.0 and p.x < 120:
				touches[le.index] = "stick"
				stick_vec = (p - STICK).limit_length(STICK_R)
				_apply_stick()
			else:
				var b := _button_at(p)
				if b != "":
					touches[le.index] = b
					_press(b, true)
		else:
			var what: String = touches.get(le.index, "")
			touches.erase(le.index)
			if what == "stick":
				stick_vec = Vector2.ZERO
				_apply_stick()
			elif what != "":
				_press(what, false)
	elif event is InputEventScreenDrag:
		var ld := make_input_local(event) as InputEventScreenDrag
		var what2: String = touches.get(ld.index, "")
		if what2 == "stick":
			stick_vec = (ld.position - STICK).limit_length(STICK_R)
			_apply_stick()
		elif what2 != "":
			# slide from one button to another (e.g. J to K for a quick one-two)
			var b2 := _button_at(ld.position)
			if b2 != "" and b2 != what2 and b2 != "pause":
				_press(what2, false)
				touches[ld.index] = b2
				_press(b2, true)

func _button_at(p: Vector2) -> String:
	var best := ""
	var bd := 9999.0
	for b in BTNS:
		var d: float = p.distance_to(b["pos"])
		if d < float(b["r"]) + 6.0 and d < bd:
			bd = d
			best = b["id"]
	return best

func _draw() -> void:
	if not active:
		return
	# stick
	draw_circle(STICK, STICK_R, Color(0, 0, 0, 0.22))
	draw_arc(STICK, STICK_R, 0, TAU, 32, Color(1, 1, 1, 0.25), 1.0)
	var knob := STICK + stick_vec
	draw_circle(knob, 12, Color(1, 1, 1, 0.28 if stick_vec != Vector2.ZERO else 0.16))
	draw_arc(knob, 12, 0, TAU, 24, Color(1, 1, 1, 0.45), 1.0)
	for b in BTNS:
		var on := held.has(b["id"])
		var c: Color = b["col"]
		draw_circle(b["pos"], b["r"], Color(c.r, c.g, c.b, 0.45 if on else 0.18))
		draw_arc(b["pos"], b["r"], 0, TAU, 24, Color(c.r, c.g, c.b, 0.7), 1.0)
		var lbl: String = b["label"]
		Art.draw_text_c(self, lbl, b["pos"].x, b["pos"].y - 3, Color(1, 1, 1, 0.85), 1, false)
