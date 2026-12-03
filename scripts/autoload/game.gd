extends Node
## Global game state: input map, settings, save/load (with version migration),
## player progression, and the online update check.

const VERSION := "1.0.0"
const SAVE_VERSION := 1
const SAVE_PATH := "user://kego_save.json"
const SETTINGS_PATH := "user://kego_settings.json"

const STAT_KEYS := ["power", "speed", "guard", "stamina", "chin"]
const STAT_NAMES := {"power": "POWER", "speed": "SPEED", "guard": "GUARD", "stamina": "STAMINA", "chin": "CHIN (HP)"}
const STAT_INFO := {"power": "+6% punch damage", "speed": "faster feet and hands", "guard": "less chip damage, cheaper blocks",
	"stamina": "+10 stamina, faster recovery", "chin": "+12 max health"}
const STAT_MAX := 10
const TECH_INFO := {
	"guard": ["GUARD", "Hold BACK to block high. Hold BACK+DOWN to block low."],
	"dash": ["SLIP", "SPACE: quick dash. Invincible at the start. Dodges powers."],
	"duck": ["DUCK", "Hold DOWN: high punches and high powers pass over you."],
	"uppercut": ["UPPERCUT", "UP + L. Slow but launches the enemy."],
	"body_blow": ["BODY BLOW", "DOWN + K. Hits low and drains stamina."],
	"counter": ["PARRY & COUNTER", "Block right before a hit lands: PARRY. Your next punch does x1.8."],
	"lantern_rush": ["LANTERN RUSH", "I with half POWER bar: 5-hit rush."],
	"iron_focus": ["IRON FOCUS", "O with 35 POWER: the world slows down for your enemy."],
	"fathers_cross": ["FATHER'S CROSS", "I with full POWER bar: one perfect cross."],
}

var main = null
var save := {}
var settings := {"music": 0.7, "sfx": 0.8, "difficulty": 1, "text_speed": 1, "fullscreen": false}
var latest_version := ""
var in_game := false
var _http: HTTPRequest

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_setup_input()
	load_settings()
	save = new_save_data()
	call_deferred("check_update")

func _process(delta: float) -> void:
	if in_game:
		save["playtime"] = float(save.get("playtime", 0.0)) + delta

# ------------------------------------------------------------ input
func _add_action(action: String, keys: Array, buttons: Array = [], axes: Array = []) -> void:
	if InputMap.has_action(action):
		InputMap.erase_action(action)
	InputMap.add_action(action, 0.4)
	for k in keys:
		var e := InputEventKey.new()
		e.physical_keycode = k
		InputMap.action_add_event(action, e)
	for b in buttons:
		var j := InputEventJoypadButton.new()
		j.button_index = b
		InputMap.action_add_event(action, j)
	for a in axes:
		var m := InputEventJoypadMotion.new()
		m.axis = a[0]
		m.axis_value = a[1]
		InputMap.action_add_event(action, m)

func _setup_input() -> void:
	_add_action("p_left", [KEY_A, KEY_LEFT], [JOY_BUTTON_DPAD_LEFT], [[JOY_AXIS_LEFT_X, -1.0]])
	_add_action("p_right", [KEY_D, KEY_RIGHT], [JOY_BUTTON_DPAD_RIGHT], [[JOY_AXIS_LEFT_X, 1.0]])
	_add_action("p_up", [KEY_W, KEY_UP], [JOY_BUTTON_DPAD_UP], [[JOY_AXIS_LEFT_Y, -1.0]])
	_add_action("p_down", [KEY_S, KEY_DOWN], [JOY_BUTTON_DPAD_DOWN], [[JOY_AXIS_LEFT_Y, 1.0]])
	_add_action("p_jab", [KEY_J, KEY_Z], [JOY_BUTTON_X])
	_add_action("p_cross", [KEY_K, KEY_X], [JOY_BUTTON_Y])
	_add_action("p_hook", [KEY_L, KEY_C], [JOY_BUTTON_B])
	_add_action("p_dash", [KEY_SPACE, KEY_SHIFT], [JOY_BUTTON_A])
	_add_action("p_special", [KEY_I, KEY_V], [JOY_BUTTON_RIGHT_SHOULDER])
	_add_action("p_focus", [KEY_O, KEY_B], [JOY_BUTTON_LEFT_SHOULDER])
	_add_action("pause", [KEY_ESCAPE, KEY_P], [JOY_BUTTON_START])
	_add_action("confirm", [KEY_ENTER, KEY_KP_ENTER, KEY_SPACE, KEY_J, KEY_Z], [JOY_BUTTON_A])
	_add_action("back", [KEY_ESCAPE, KEY_BACKSPACE, KEY_K, KEY_X], [JOY_BUTTON_B])
	_add_action("m_up", [KEY_W, KEY_UP], [JOY_BUTTON_DPAD_UP], [[JOY_AXIS_LEFT_Y, -1.0]])
	_add_action("m_down", [KEY_S, KEY_DOWN], [JOY_BUTTON_DPAD_DOWN], [[JOY_AXIS_LEFT_Y, 1.0]])
	_add_action("m_left", [KEY_A, KEY_LEFT], [JOY_BUTTON_DPAD_LEFT], [[JOY_AXIS_LEFT_X, -1.0]])
	_add_action("m_right", [KEY_D, KEY_RIGHT], [JOY_BUTTON_DPAD_RIGHT], [[JOY_AXIS_LEFT_X, 1.0]])
	_add_action("skip", [KEY_TAB, KEY_CTRL], [JOY_BUTTON_RIGHT_SHOULDER])
	_add_action("fullscreen", [KEY_F11])

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("fullscreen"):
		settings["fullscreen"] = not settings["fullscreen"]
		apply_settings()
		save_settings()

# ------------------------------------------------------------ settings
func load_settings() -> void:
	if FileAccess.file_exists(SETTINGS_PATH):
		var d = JSON.parse_string(FileAccess.open(SETTINGS_PATH, FileAccess.READ).get_as_text())
		if d is Dictionary:
			for k in d:
				settings[k] = d[k]
	apply_settings()

func save_settings() -> void:
	var f := FileAccess.open(SETTINGS_PATH, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(settings, "  "))

func apply_settings() -> void:
	if DisplayServer.get_name() == "headless":
		return
	if settings.get("fullscreen", false):
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
	elif DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
	if is_instance_valid(Sfx):
		Sfx.refresh_volume()

func difficulty_name() -> String:
	return ["EASY", "NORMAL", "HARD"][clampi(int(settings.get("difficulty", 1)), 0, 2)]

func enemy_damage_mult() -> float:
	return [0.65, 1.0, 1.3][clampi(int(settings.get("difficulty", 1)), 0, 2)]

func enemy_skill_mult() -> float:
	return [0.6, 1.0, 1.25][clampi(int(settings.get("difficulty", 1)), 0, 2)]

# ------------------------------------------------------------ save data
func new_save_data() -> Dictionary:
	return {
		"save_version": SAVE_VERSION, "game_version": VERSION,
		"chapter": 0, "story": {}, "gp": 0,
		"stats": {"power": 0, "speed": 0, "guard": 0, "stamina": 0, "chin": 0},
		"techniques": ["guard", "dash", "duck"],
		"flags": {}, "defeated": [], "spar_wins": {}, "versus": ["kego"],
		"losses": {}, "training_best": {}, "fights_won": 0, "fights_lost": 0,
		"playtime": 0.0, "completed": false,
	}

func has_save() -> bool:
	return FileAccess.file_exists(SAVE_PATH)

func start_new_game() -> void:
	save = new_save_data()
	in_game = true
	save_game()

func load_game() -> bool:
	if not has_save():
		return false
	var d = JSON.parse_string(FileAccess.open(SAVE_PATH, FileAccess.READ).get_as_text())
	if not d is Dictionary:
		return false
	save = migrate(d)
	in_game = true
	return true

## Upgrades old save files so updates never break player progress.
func migrate(d: Dictionary) -> Dictionary:
	var fresh := new_save_data()
	for k in fresh:
		if not d.has(k):
			d[k] = fresh[k]
	for k in fresh["stats"]:
		if not d["stats"].has(k):
			d["stats"][k] = 0
	# future: if int(d.save_version) < 2: ... convert fields here
	d["save_version"] = SAVE_VERSION
	d["game_version"] = VERSION
	return d

func save_game() -> void:
	var f := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(save, "  "))

func delete_save() -> void:
	if has_save():
		DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE_PATH))

# ------------------------------------------------------------ progression
func flag(f: String) -> bool:
	return bool(save["flags"].get(f, false))

func set_flag(f: String, v: bool = true) -> void:
	save["flags"][f] = v

func has_tech(t: String) -> bool:
	return t in ["jab", "cross", "hook"] or t in save["techniques"]

func unlock_tech(t: String) -> bool:
	if t in save["techniques"]:
		return false
	save["techniques"].append(t)
	return true

func add_gp(n: int) -> void:
	save["gp"] = int(save["gp"]) + n

func stat(k: String) -> int:
	return int(save["stats"].get(k, 0))

func stat_cost(k: String) -> int:
	return 60 + 45 * stat(k)

func can_upgrade(k: String) -> bool:
	return stat(k) < STAT_MAX and int(save["gp"]) >= stat_cost(k)

func upgrade(k: String) -> bool:
	if not can_upgrade(k):
		return false
	save["gp"] = int(save["gp"]) - stat_cost(k)
	save["stats"][k] = stat(k) + 1
	return true

func current_chapter() -> Dictionary:
	var i := int(save["chapter"])
	if i < Data.chapters.size():
		return Data.chapters[i]
	return {}

func mark_defeated(id: String) -> void:
	if not id in save["defeated"]:
		save["defeated"].append(id)
	var f := Data.fighter(id)
	if f.get("versus", true) and not id in save["versus"]:
		save["versus"].append(id)

## Fighter definition for a player-controlled fighter, with Kego's upgrades applied.
func player_def(id: String = "kego") -> Dictionary:
	var d: Dictionary = Data.fighter(id).duplicate(true)
	if id == "kego" and in_game:
		d["hp"] = float(d.get("hp", 100)) + 12.0 * stat("chin")
		d["power"] = float(d.get("power", 1.0)) * (1.0 + 0.06 * stat("power"))
		d["speed"] = float(d.get("speed", 1.0)) * (1.0 + 0.025 * stat("speed"))
		d["defense"] = float(d.get("defense", 1.0)) * (1.0 + 0.04 * stat("guard"))
		d["stamina"] = float(d.get("stamina", 100)) + 10.0 * stat("stamina")
		d["techniques"] = save["techniques"].duplicate()
	elif id == "kego":
		d["techniques"] = TECH_INFO.keys()
	return d

func playtime_text(sec: float = -1.0) -> String:
	var s := int(save.get("playtime", 0.0) if sec < 0 else sec)
	return "%d:%02d:%02d" % [s / 3600, (s / 60) % 60, s % 60]

# ------------------------------------------------------------ navigation
func goto(screen: String, params: Dictionary = {}) -> void:
	if main:
		main.goto(screen, params)

# ------------------------------------------------------------ updates
func check_update() -> void:
	var repo: String = Data.config.get("github_repo", "")
	if repo == "" or DisplayServer.get_name() == "headless":
		return
	_http = HTTPRequest.new()
	add_child(_http)
	_http.request_completed.connect(_on_update_response)
	var err := _http.request("https://api.github.com/repos/%s/releases/latest" % repo, ["User-Agent: kego-game", "Accept: application/vnd.github+json"])
	if err != OK:
		_http.queue_free()

func _on_update_response(result: int, code: int, _headers: PackedStringArray, body: PackedByteArray) -> void:
	_http.queue_free()
	if result != HTTPRequest.RESULT_SUCCESS or code != 200:
		return
	var d = JSON.parse_string(body.get_string_from_utf8())
	if d is Dictionary and d.has("tag_name"):
		var tag := String(d["tag_name"]).trim_prefix("v")
		if _version_newer(tag, VERSION):
			latest_version = tag

func _version_newer(a: String, b: String) -> bool:
	var pa := a.split(".")
	var pb := b.split(".")
	for i in 3:
		var x := int(pa[i]) if i < pa.size() else 0
		var y := int(pb[i]) if i < pb.size() else 0
		if x != y:
			return x > y
	return false
