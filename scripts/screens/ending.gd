extends "res://scripts/screens/screen.gd"
## Ending credits roll (also used for the Credits menu entry).

var lines: Array = []
var scroll := 0.0
var done := false

func _ready() -> void:
	Sfx.music("hope")
	var only: bool = params.get("credits_only", false)
	if not only:
		lines += ["", "", "KEGO NEVER FOUGHT AGAIN.", "", "BUT EVERY MORNING AT SIX,", "THE LIGHTS OF THE IRON LANTERN COME ON.", "",
			"AND SOMEWHERE INSIDE,", "A KID WITH NO SPARK", "LEARNS TO KEEP HER HANDS UP.", "", "", ""]
	lines += ["- KEGO -", "", "A STORY ABOUT A BOXER WITHOUT A POWER", "", "", "GAME BY", "PATRKO", "",
		"DEVELOPER", "PATRKO", "", "DIRECTOR", "PATRKO", "",
		"BUILT WITH", "GODOT " + Engine.get_version_info().get("string", "4"), "CLAUDE (AI CODING HELP)", "NOTO SANS ARABIC (OFL)", "", "", "CAST", "",
		"KEGO - THE LAST BOXER", "DARO - THE LANTERN", "BRAM - THE CUTMAN", "MINA - THE MEDIC", "ROOK - THE WALL",
		"TOMO - THE BACKBONE", "TESS - THE OLD CHAMP", "SOOT - THE CINDER CREW",
		"VALEN CROWE - THE GRAVITY KING", "AUGUSTIN HADLEY - THE CHAIRMAN", "NORI - THE NEXT ONE", "", "",
		"SPECIAL THANKS", "EVERYONE WHO PLAYS THIS GAME", "", ""]
	if not only and Game.in_game:
		lines += ["YOUR RECORD", "", "PLAY TIME  " + Game.playtime_text(), "FIGHTS WON  %d" % int(Game.save["fights_won"]),
			"FIGHTS LOST  %d" % int(Game.save["fights_lost"]), "DIFFICULTY  " + Game.difficulty_name(), "", ""]
	lines += ["THANK YOU FOR PLAYING", "", "- PATRKO", "", "", "THE GYM IS STILL OPEN.", "(BOT FIGHT HAS EVERY FIGHTER)"]

func tick(delta: float) -> void:
	scroll += delta * (16.0 if not held("confirm") else 60.0)
	if scroll > lines.size() * 12 + 200 and not done:
		done = true
		_leave()
	if pressed("back") or pressed("tap"):
		_leave()

func _leave() -> void:
	done = true
	if params.get("credits_only", false) or not Game.in_game:
		Game.goto("title")
	else:
		Game.save["completed"] = true
		Game.save_game()
		Game.goto("hub")

func _draw() -> void:
	Art.draw_bg(self, "sunset_gym", t)
	draw_rect(Rect2(0, 0, 320, 180), Color(0, 0, 0, 0.55))
	Art.draw_fighter(self, Data.look("kego_older"), "arms_crossed", 270, 150, -1, t)
	Art.draw_fighter(self, Data.look("nori"), "jab" if fmod(t, 1.2) < 0.2 else "idle", 230, 150, 1, t)
	for i in lines.size():
		var y := 180.0 + i * 12 - scroll
		if y < -10 or y > 182:
			continue
		var l: String = lines[i]
		var col: Color = Art.C_GOLD if l.begins_with("-") or l in ["CAST", "BUILT WITH", "YOUR RECORD", "GAME BY", "DEVELOPER", "DIRECTOR", "SPECIAL THANKS"] else Art.C_WHITE
		if l == "PATRKO":
			col = Color("ff7a6a")
		Art.draw_text_c(self, l, 120, y, col, 2 if l in ["- KEGO -", "PATRKO"] else 1)
