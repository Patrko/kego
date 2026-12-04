extends "res://scripts/screens/screen.gd"
## Jukebox: play any song in the game. Kego, Patrko and Alien dance to it.

const Menu = preload("res://scripts/ui/menu.gd")
const LIST := [
	["title", "TITLE THEME"], ["calm", "IRON LANTERN"], ["montage", "TRAINING MONTAGE"], ["street", "STREET FIGHT"],
	["tension", "TENSION"], ["fight", "RING FIGHT"], ["boss", "BOSS FIGHT"], ["final", "FINAL BELL"],
	["sad", "BROKEN LANTERN"], ["ashes", "ASHES"], ["hope", "OPEN DOOR"], ["sunset", "SUNSET GYM"],
	["arcade", "BOT FIGHT"], ["survival", "SURVIVAL"], ["party", "PATRKO'S PARTY"], ["space", "ALIEN SKIES"],
]
const DANCE := ["cheer", "cheer2", "idle", "jab", "cheer", "cheer2", "upper", "idle2"]

var menu
var playing := "title"

func _ready() -> void:
	var items := []
	for s in LIST:
		items.append({"id": s[0], "label": s[1]})
	items.append({"id": "back", "label": "BACK"})
	menu = Menu.new(items)
	menu.spacing = 9
	Sfx.music(playing)

func tick(_delta: float) -> void:
	var c: String = menu.update(self)
	if c == "back" or c == "__back":
		Sfx.music("title")
		Game.goto("title")
	elif c != "":
		playing = c
		Sfx.music(c)

func _bpm() -> float:
	return float(Sfx.SONGS.get(playing, {}).get("bpm", 120))

func _draw() -> void:
	Art.draw_bg(self, "space" if playing == "space" else ("beach" if playing == "party" else "stadium"), t)
	draw_rect(Rect2(0, 0, 320, 180), Color(0, 0, 0, 0.45))
	Art.draw_text_c(self, "JUKEBOX", 160, 4, Art.C_GOLD, 2)
	Art.panel(self, Rect2(6, 20, 132, menu.items.size() * 9 + 6))
	menu.draw(self, 10, 24, 124, false, t)
	# equalizer
	var beat: float = t * _bpm() / 60.0
	for i in 16:
		var hgt: float = 4.0 + absf(sin(beat * PI + i * 0.9)) * 14.0 + absf(sin(t * 3.1 + i * 2.3)) * 6.0
		draw_rect(Rect2(150 + i * 10, 52 - hgt, 7, hgt), Color("ff7a6a").lerp(Color("ffd25a"), float(i) / 15.0))
	var name := ""
	for s in LIST:
		if s[0] == playing:
			name = s[1]
	Art.draw_text_c(self, "NOW PLAYING", 229, 58, Color("a0c8ff"))
	Art.draw_text_c(self, name, 229, 68, Art.C_WHITE)
	# dancers
	var step := int(beat) % DANCE.size()
	var ids := ["kego", "patrko", "alien"]
	for i in ids.size():
		var pose: String = DANCE[(step + i * 3) % DANCE.size()]
		var hop: float = 2.0 if fmod(beat + i * 0.33, 1.0) < 0.25 else 0.0
		Art.draw_fighter(self, Data.look(ids[i]), pose, 176 + i * 50, 150 - hop, 1 if i < 2 else -1, t)
