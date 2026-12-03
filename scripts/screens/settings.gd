extends "res://scripts/screens/screen.gd"

const Menu = preload("res://scripts/ui/menu.gd")

var menu
var confirm_delete := false

func _ready() -> void:
	_build()

func _build() -> void:
	var s := Game.settings
	var keep: int = menu.index if menu != null else 0
	var items := [
		{"id": "lang", "label": "LANGUAGE", "right": "العربية" if s.get("lang", "en") == "ar" else "ENGLISH"},
		{"id": "difficulty", "label": "DIFFICULTY", "right": Game.difficulty_name()},
		{"id": "music", "label": "MUSIC VOLUME", "right": "%d%%" % int(round(float(s["music"]) * 100))},
		{"id": "sfx", "label": "SOUND VOLUME", "right": "%d%%" % int(round(float(s["sfx"]) * 100))},
		{"id": "text_speed", "label": "TEXT SPEED", "right": ["SLOW", "NORMAL", "FAST"][int(s["text_speed"])]},
		{"id": "shake", "label": "SCREEN SHAKE", "right": "ON" if s.get("shake", true) else "OFF"},
		{"id": "touch", "label": "TOUCH BUTTONS", "right": {"auto": "AUTO", "on": "ON", "off": "OFF"}[s.get("touch", "auto")]},
	]
	if not OS.has_feature("mobile"):
		items.append({"id": "fullscreen", "label": "FULLSCREEN (F11)", "right": "ON" if s["fullscreen"] else "OFF"})
		items.append({"id": "pixel_perfect", "label": "PIXEL PERFECT", "right": "ON" if s.get("pixel_perfect", false) else "OFF"})
	items.append({"id": "delete", "label": "DELETE SAVE DATA", "disabled": not Game.has_save()})
	items.append({"id": "back", "label": "BACK"})
	menu = Menu.new(items)
	menu.sides = true
	menu.index = keep

func _change(id: String, d: int) -> void:
	var s := Game.settings
	match id:
		"lang":
			s["lang"] = "ar" if s.get("lang", "en") == "en" else "en"
		"difficulty":
			s["difficulty"] = posmod(int(s["difficulty"]) + d, 3)
		"music":
			s["music"] = clampf(float(s["music"]) + d * 0.1, 0.0, 1.0)
		"sfx":
			s["sfx"] = clampf(float(s["sfx"]) + d * 0.1, 0.0, 1.0)
		"text_speed":
			s["text_speed"] = posmod(int(s["text_speed"]) + d, 3)
		"fullscreen":
			s["fullscreen"] = not s["fullscreen"]
		"pixel_perfect":
			s["pixel_perfect"] = not s.get("pixel_perfect", false)
		"shake":
			s["shake"] = not s.get("shake", true)
		"touch":
			var order := ["auto", "on", "off"]
			s["touch"] = order[posmod(order.find(s.get("touch", "auto")) + d, 3)]
		_:
			return
	Game.apply_settings()
	Game.save_settings()
	Sfx.sfx("blip")
	_build()

func tick(_delta: float) -> void:
	if confirm_delete:
		if pressed("confirm") or (pressed("tap") and get_local_mouse_position().x < 160):
			Game.delete_save()
			confirm_delete = false
			_build()
		elif pressed("back") or pressed("tap"):
			confirm_delete = false
		return
	if pressed("m_left"):
		_change(menu.current_id(), -1)
		return
	if pressed("m_right"):
		_change(menu.current_id(), 1)
		return
	var c: String = menu.update(self)
	if c.ends_with(":right"):
		_change(c.trim_suffix(":right"), 1)
		return
	match c:
		"back", "__back":
			Game.goto("title")
		"delete":
			confirm_delete = true
		"":
			pass
		_:
			_change(c, 1)

func _draw() -> void:
	Art.draw_bg(self, "gym_night", t)
	draw_rect(Rect2(0, 0, 320, 180), Color(0, 0, 0, 0.5))
	Art.draw_text_c(self, "SETTINGS", 160, 6, Art.C_GOLD, 2)
	var h: int = menu.items.size() * 10 + 8
	Art.panel(self, Rect2(44, 22, 232, h))
	menu.draw(self, 50, 27, 220, false, t)
	var y0 := 22 + h + 4
	Art.panel(self, Rect2(14, y0, 292, 176 - y0))
	if Game.touch_on():
		Art.draw_text_c(self, "TOUCH: D-PAD LEFT, PUNCHES RIGHT", 160, y0 + 4, Art.C_GOLD)
		Art.draw_text_c(self, "TAP MENUS. HOLD TOP RIGHT TO SKIP TEXT.", 160, y0 + 14, Art.C_WHITE)
	else:
		Art.draw_text_c(self, "CONTROLS (KEYBOARD / GAMEPAD / MOUSE)", 160, y0 + 3, Art.C_GOLD)
		var lines := ["A D: MOVE  W/S: UP/DOWN  HOLD BACK: GUARD", "J K L: JAB CROSS HOOK   SPACE: SLIP DASH",
			"I: SPECIAL  O: FOCUS  ESC: PAUSE  TAB: SKIP", "F11 OR ALT+ENTER: FULLSCREEN"]
		for i in lines.size():
			if y0 + 12 + i * 8 > 168:
				break
			Art.draw_text_c(self, lines[i], 160, y0 + 12 + i * 8, Art.C_WHITE)
	if confirm_delete:
		draw_rect(Rect2(0, 0, 320, 180), Color(0, 0, 0, 0.7))
		Art.panel(self, Rect2(60, 70, 200, 36), Art.C_RED)
		Art.draw_text_c(self, "DELETE YOUR SAVE FOREVER?", 160, 76, Art.C_RED)
		Art.draw_text_c(self, "ENTER = YES    ESC = NO", 160, 90, Art.C_WHITE)
