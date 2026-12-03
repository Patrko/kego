extends "res://scripts/screens/screen.gd"

const Menu = preload("res://scripts/ui/menu.gd")

var menu
var confirm_delete := false

func _ready() -> void:
	_build()

func _build() -> void:
	var s := Game.settings
	var keep: int = menu.index if menu != null else 0
	menu = Menu.new([
		{"id": "difficulty", "label": "DIFFICULTY", "right": "< %s >" % Game.difficulty_name()},
		{"id": "music", "label": "MUSIC VOLUME", "right": "< %d%% >" % int(round(float(s["music"]) * 100))},
		{"id": "sfx", "label": "SOUND VOLUME", "right": "< %d%% >" % int(round(float(s["sfx"]) * 100))},
		{"id": "text_speed", "label": "TEXT SPEED", "right": "< %s >" % ["SLOW", "NORMAL", "FAST"][int(s["text_speed"])]},
		{"id": "fullscreen", "label": "FULLSCREEN (F11)", "right": "ON" if s["fullscreen"] else "OFF"},
		{"id": "delete", "label": "DELETE SAVE DATA", "disabled": not Game.has_save()},
		{"id": "back", "label": "BACK"},
	])
	menu.index = keep

func _change(id: String, d: int) -> void:
	var s := Game.settings
	match id:
		"difficulty":
			s["difficulty"] = clampi(int(s["difficulty"]) + d, 0, 2)
		"music":
			s["music"] = clampf(float(s["music"]) + d * 0.1, 0.0, 1.0)
		"sfx":
			s["sfx"] = clampf(float(s["sfx"]) + d * 0.1, 0.0, 1.0)
		"text_speed":
			s["text_speed"] = clampi(int(s["text_speed"]) + d, 0, 2)
		"fullscreen":
			s["fullscreen"] = not s["fullscreen"]
		_:
			return
	Game.apply_settings()
	Game.save_settings()
	Sfx.sfx("blip")
	_build()

func tick(_delta: float) -> void:
	if confirm_delete:
		if pressed("confirm"):
			Game.delete_save()
			confirm_delete = false
			_build()
		elif pressed("back"):
			confirm_delete = false
		return
	if pressed("m_left"):
		_change(menu.current_id(), -1)
		return
	if pressed("m_right"):
		_change(menu.current_id(), 1)
		return
	var c: String = menu.update(self)
	match c:
		"back", "__back":
			Game.goto("title")
		"fullscreen", "difficulty", "text_speed":
			_change(c, 1)
		"delete":
			confirm_delete = true

func _draw() -> void:
	Art.draw_bg(self, "gym_night", t)
	draw_rect(Rect2(0, 0, 320, 180), Color(0, 0, 0, 0.5))
	Art.draw_text_c(self, "SETTINGS", 160, 10, Art.C_GOLD, 2)
	Art.panel(self, Rect2(50, 30, 220, 80))
	menu.draw(self, 56, 36, 208, false, t)
	Art.panel(self, Rect2(20, 116, 280, 58))
	Art.draw_text_c(self, "CONTROLS (KEYBOARD / GAMEPAD)", 160, 120, Art.C_GOLD)
	var lines := ["A D: MOVE   W/S: UP/DOWN   HOLD BACK: GUARD", "J: JAB   K: CROSS   L: HOOK   SPACE: SLIP DASH",
		"I: SPECIAL   O: FOCUS   ESC: PAUSE   TAB: SKIP TEXT", "GAMEPAD: X Y B = PUNCHES, A = DASH, RB/LB = SPECIALS"]
	for i in lines.size():
		Art.draw_text_c(self, lines[i], 160, 131 + i * 9, Art.C_WHITE)
	if confirm_delete:
		draw_rect(Rect2(0, 0, 320, 180), Color(0, 0, 0, 0.7))
		Art.panel(self, Rect2(60, 70, 200, 36), Art.C_RED)
		Art.draw_text_c(self, "DELETE YOUR SAVE FOREVER?", 160, 76, Art.C_RED)
		Art.draw_text_c(self, "ENTER = YES    ESC = NO", 160, 90, Art.C_WHITE)
