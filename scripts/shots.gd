extends Node
## Run (not headless): godot --path . -- --shots <out_dir>
## Captures screenshots of key screens, for checking the art.

var out := "user://shots"
var plan := [
	["title", {}, 1.5],
	["fight", {"enemy": "pit_blaze", "mode": "demo", "bg": "pit"}, 5.0],
	["fight", {"enemy": "valen_final", "mode": "demo", "bg": "stadium"}, 6.0],
	["fight", {"enemy": "semi_ilse", "mode": "demo", "bg": "arena_league", "player": "daro"}, 6.5],
	["story", {"_test_file": true}, 3.0],
	["hub", {}, 1.5],
	["training", {"type": "bag"}, 6.0],
	["versus", {}, 1.0],
]
var i := 0
var timer := 0.0

func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	var k := args.find("--shots")
	if k >= 0 and k + 1 < args.size():
		out = args[k + 1]
	DirAccess.make_dir_recursive_absolute(out)
	Game.start_new_game()
	Game.save["chapter"] = 3
	Game.save["gp"] = 900
	Game.save["defeated"] = ["punk_dex", "punk_lugo", "gym_tess"]
	Game.save["techniques"] = Game.TECH_INFO.keys()
	_next()

func _next() -> void:
	if i >= plan.size():
		Game.delete_save()
		get_tree().quit()
		return
	var p: Array = plan[i]
	var prm: Dictionary = p[1]
	if p[0] == "story":
		Game.save["story"] = {"file": "ch02_iron_lantern.txt", "chapter": 2, "idx": 3, "bg": "gym", "music": "calm",
			"actors": [{"id": "kego", "x": 95.0, "tx": 95.0, "pose": "stand", "face": 1, "alpha": 1.0}, {"id": "bram", "x": 225.0, "tx": 225.0, "pose": "arms_crossed", "face": -1, "alpha": 1.0}]}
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
