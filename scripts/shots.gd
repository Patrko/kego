extends Node
## Run (not headless): godot --path . -- --shots <out_dir>
## Captures screenshots of key screens, for checking the art.

var out := "user://shots"
var plan := [
	["title", {}, 1.5, {}],
	["fight", {"enemy": "pit_blaze", "mode": "demo", "bg": "pit"}, 5.0, {}],
	["fight", {"enemy": "valen_final", "mode": "demo", "bg": "stadium"}, 6.0, {}],
	["fight", {"enemy": "cinder_soot", "mode": "demo", "bg": "river", "player": "daro"}, 6.5, {}],
	["story", {}, 1.6, {"file": "ch02_iron_lantern.txt", "find": "lift", "bg": "gym", "letterbox": true}],
	["story", {}, 1.6, {"file": "ch08b_ashes.txt", "find": "run", "bg": "stairs", "letterbox": true, "scroll": 40.0}],
	["story", {}, 2.0, {"file": "ch08b_ashes.txt", "find": "carry", "bg": "river", "letterbox": true}],
	["hub", {}, 1.5, {}],
	["training", {"type": "bag"}, 6.0, {}],
	["versus", {}, 1.0, {}],
	["fight", {"enemy": "league_oda", "mode": "versus", "bg": "dawn_road", "bot_level": 3}, 3.0, {"touch": "on"}],
	["settings", {}, 1.0, {"lang": "ar"}],
	["title", {}, 1.5, {"lang": "ar"}],
	["story", {}, 3.5, {"file": "ch02_iron_lantern.txt", "find": "mitts", "bg": "gym", "lang": "ar"}],
	["hub", {}, 1.5, {"lang": "ar"}],
	["fight", {"enemy": "alien", "player": "patrko", "mode": "demo", "bg": "beach"}, 5.0, {}],
	["fight", {"enemy": "patrko", "player": "alien", "mode": "demo", "bg": "space"}, 6.0, {}],
	["jukebox", {}, 2.0, {}],
	["hub", {"sub": "gear"}, 1.5, {}],
	["ending", {"credits_only": true}, 9.0, {}],
]
var i := 0
var timer := 0.0
var keep := {}

func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	var k := args.find("--shots")
	if k >= 0 and k + 1 < args.size():
		out = args[k + 1]
	DirAccess.make_dir_recursive_absolute(out)
	keep = Game.settings.duplicate(true)
	Game.start_new_game()
	Game.save["chapter"] = 5
	Game.save["gp"] = 900
	Game.save["defeated"] = ["punk_dex", "punk_lugo", "gym_tess"]
	Game.save["techniques"] = Game.TECH_INFO.keys()
	Game.save["combos"] = ["ONE TWO", "LIFT OFF", "BODY HEAD"]
	_next()

func _next() -> void:
	if i >= plan.size():
		Game.delete_save()
		Game.settings = keep
		Game.save_settings()
		get_tree().quit()
		return
	var p: Array = plan[i]
	var prm: Dictionary = p[1]
	var ex: Dictionary = p[3]
	Game.settings["lang"] = ex.get("lang", "en")
	Game.settings["touch"] = ex.get("touch", "off")
	Game.apply_settings()
	if p[0] == "story":
		var cmds := Data.story(ex["file"])
		var at := 0
		for j in cmds.size():
			var c: Dictionary = cmds[j]
			if c["type"] == "cmd" and c["cmd"] == "anim" and c["args"].size() > 1 and c["args"][1] == ex["find"]:
				at = j
				break
		Game.save["story"] = {"file": ex["file"], "chapter": 2, "idx": at, "bg": ex.get("bg", "gym"), "music": "montage",
			"letterbox": ex.get("letterbox", false), "scroll": ex.get("scroll", 0.0), "actors": [], "side": false}
		# show the actors the anim needs
		var acts := []
		for j in range(at, mini(at + 3, cmds.size())):
			var c: Dictionary = cmds[j]
			if c["type"] == "cmd" and c["cmd"] == "anim":
				var id: String = c["args"][0]
				acts.append({"id": id, "x": 120.0 + acts.size() * 70.0, "tx": 120.0 + acts.size() * 70.0, "pose": "stand", "face": 1, "alpha": 1.0})
		Game.save["story"]["actors"] = acts
		prm = {"resume": true}
	Game.main.goto_now(p[0], prm)
	timer = p[2]

func _process(delta: float) -> void:
	timer -= delta
	if timer <= 0.0 and i < plan.size():
		var img := get_viewport().get_texture().get_image()
		img.save_png("%s/%02d_%s.png" % [out, i, plan[i][0]])
		i += 1
		_next()
