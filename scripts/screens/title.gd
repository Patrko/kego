extends "res://scripts/screens/screen.gd"

const Menu = preload("res://scripts/ui/menu.gd")

var menu
var confirm_new := false
var confirm_menu = null
var kego_pose := "idle"
var pose_t := 0.0
var combo_i := 0
const SHADOW := ["jab", "idle", "jab", "cross", "idle", "hook", "idle", "idle", "upper", "idle", "idle2", "idle"]

func _ready() -> void:
	Game.in_game = false
	Sfx.music("title")
	var items := []
	if Game.has_save():
		items.append({"id": "continue", "label": "CONTINUE"})
	items.append({"id": "new", "label": "NEW GAME"})
	items.append({"id": "versus", "label": "BOT FIGHT"})
	items.append({"id": "jukebox", "label": "JUKEBOX"})
	items.append({"id": "settings", "label": "SETTINGS"})
	items.append({"id": "credits", "label": "CREDITS"})
	if not OS.has_feature("web"):
		items.append({"id": "quit", "label": "QUIT"})
	menu = Menu.new(items)

func tick(delta: float) -> void:
	pose_t -= delta
	if pose_t <= 0.0:
		combo_i = (combo_i + 1) % SHADOW.size()
		kego_pose = SHADOW[combo_i]
		pose_t = 0.18 if kego_pose != "idle" else 0.35
		if kego_pose in ["jab", "cross", "hook", "upper"]:
			pose_t = 0.16
	if confirm_new:
		var c2: String = confirm_menu.update(self)
		if c2 == "yes":
			_new_game()
		elif c2 != "":
			confirm_new = false
		return
	var c: String = menu.update(self)
	match c:
		"continue":
			if Game.load_game():
				if not Game.save.get("story", {}).is_empty():
					Game.goto("story", {"resume": true})
				elif int(Game.save["chapter"]) == 0:
					Game.goto("story")
				else:
					Game.goto("hub")
		"new":
			if Game.has_save():
				confirm_new = true
				confirm_menu = Menu.new([{"id": "no", "label": "NO, KEEP MY SAVE"}, {"id": "yes", "label": "YES, START OVER"}])
			else:
				_new_game()
		"versus":
			if Game.has_save():
				Game.load_game()
				Game.in_game = false
			Game.goto("versus")
		"settings":
			Game.goto("settings")
		"jukebox":
			Game.goto("jukebox")
		"credits":
			Game.goto("ending", {"credits_only": true})
		"quit":
			get_tree().quit()

func _new_game() -> void:
	Game.start_new_game()
	Game.goto("story")

func _draw() -> void:
	Art.draw_bg(self, "street_night", t)
	draw_rect(Rect2(0, 0, 320, 180), Color(0.05, 0.02, 0.1, 0.35))
	draw_rect(Rect2(0, 148, 320, 3), Color(1.0, 0.85, 0.5, 0.15))
	Art.draw_fighter(self, Data.look("kego"), kego_pose, 230, 150, -1, t)
	# logo
	var bob := sin(t * 2.0) * 1.5
	Art.draw_text(self, "KEGO", 22, 18 + bob + 2, Color("5a1010"), 7, false)
	Art.draw_text(self, "KEGO", 20, 18 + bob, Art.C_RED, 7, false)
	draw_rect(Rect2(20, 57 + bob, 118, 2), Art.C_GOLD)
	Art.draw_text(self, "NO SPARK. JUST FISTS.", 22, 62 + bob, Art.C_GOLD)
	Art.draw_text(self, "A GAME BY PATRKO", 22, 71 + bob, Color("ff7a6a"))
	Art.panel(self, Rect2(16, 84, 140, menu.items.size() * 10 + 8))
	menu.draw(self, 20, 89, 132, false, t)
	Art.vignette(self, 1.2)
	Art.draw_text(self, "V" + Game.VERSION, 4, 172, Color(1, 1, 1, 0.4))
	if Game.latest_version != "":
		var repo: String = Data.config.get("github_repo", "")
		Art.draw_text_r(self, "UPDATE V%s AVAILABLE: GITHUB.COM/%s" % [Game.latest_version, repo.to_upper()], 316, 172, Art.C_GREEN)
	elif not OS.has_feature("mobile") and not Game.touch_on():
		Art.draw_text_r(self, "F11 / ALT+ENTER: FULLSCREEN", 316, 172, Color(1, 1, 1, 0.4))
	if confirm_new:
		draw_rect(Rect2(0, 0, 320, 180), Color(0, 0, 0, 0.6))
		Art.panel(self, Rect2(70, 60, 180, 56), Art.C_RED)
		Art.draw_text_c(self, "START A NEW GAME?", 160, 66, Art.C_GOLD)
		Art.draw_text_c(self, "YOUR OLD SAVE WILL BE LOST.", 160, 76, Art.C_WHITE)
		confirm_menu.draw(self, 160, 92, 0, true, t)
