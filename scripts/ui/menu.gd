extends RefCounted
## Simple vertical pixel menu. Items: {id, label, disabled, right}
## Works with keys, gamepad, mouse and touch (tap an item to pick it).

var items: Array = []
var index := 0
var spacing := 10
var owner_screen = null
var rects: Array = []
var _last_mouse := Vector2(-999, -999)
## Items that have left/right values (settings) report "<id>:left" / "<id>:right" when tapped on their arrows.
var sides := false

func _init(list: Array = []) -> void:
	set_items(list)

func set_items(list: Array) -> void:
	items = list
	index = clampi(index, 0, maxi(0, items.size() - 1))
	if items.size() > 0 and items[index].get("disabled", false):
		_move(1)

func _move(d: int) -> void:
	if items.is_empty():
		return
	for i in items.size():
		index = posmod(index + d, items.size())
		if not items[index].get("disabled", false):
			return

func current_id() -> String:
	return items[index]["id"] if items.size() > 0 else ""

func _hit(p: Vector2) -> int:
	for i in mini(rects.size(), items.size()):
		var r: Rect2 = rects[i]
		if r.grow(1).has_point(p) and not items[i].get("disabled", false):
			return i
	return -1

## Returns the chosen id, "__back" on cancel, or "" if nothing happened.
func update(screen) -> String:
	var mp: Vector2 = screen.get_local_mouse_position()
	if mp.distance_to(_last_mouse) > 0.5:
		_last_mouse = mp
		var h := _hit(mp)
		if h >= 0 and h != index:
			index = h
			Sfx.sfx("blip", 1.0, 0.5)
	if screen.pressed("tap"):
		var h := _hit(mp)
		if h >= 0:
			index = h
			if sides and items[h].has("right"):
				var r: Rect2 = rects[h]
				if mp.x > r.position.x + r.size.x * 0.62:
					Sfx.sfx("blip")
					return items[h]["id"] + ":right"
			Sfx.sfx("select")
			return items[h]["id"]
	if screen.pressed("m_down"):
		_move(1)
		Sfx.sfx("blip")
	elif screen.pressed("m_up"):
		_move(-1)
		Sfx.sfx("blip")
	elif screen.pressed("confirm"):
		if items.size() > 0 and not items[index].get("disabled", false):
			Sfx.sfx("select")
			return items[index]["id"]
	elif screen.pressed("back"):
		Sfx.sfx("blip", 0.8)
		return "__back"
	return ""

func draw(ci: CanvasItem, x: float, y: float, w: float = 0.0, centered: bool = false, t: float = 0.0) -> void:
	rects.resize(items.size())
	for i in items.size():
		var it: Dictionary = items[i]
		var sel := i == index
		var col := Art.C_GOLD if sel else Art.C_WHITE
		if it.get("disabled", false):
			col = Color("5a5466")
		var yy := y + i * spacing
		var label: String = it["label"]
		if centered:
			var tw := Art.text_width(label)
			rects[i] = Rect2(x - tw / 2.0 - 10, yy - 2, tw + 20, spacing)
			Art.draw_text_c(ci, label, x, yy, col)
			if sel:
				var bob := int(sin(t * 8.0) * 1.5)
				Art.draw_text(ci, ">", x - tw / 2.0 - 8 - bob, yy, Art.C_GOLD)
				Art.draw_text(ci, "<", x + tw / 2.0 + 5 + bob, yy, Art.C_GOLD)
		else:
			var rw: float = w if w > 0 else Art.text_width(label) + 14
			rects[i] = Rect2(x - 3, yy - 2, rw, spacing)
			var rtl := Art.lang == "ar" and w > 0 and Art.is_arabic(Art.tx(label))
			if sel:
				ci.draw_rect(Rect2(x - 3, yy - 2, rw, 9), Color(1, 0.82, 0.35, 0.15))
				if rtl:
					Art.draw_text_r(ci, "<", x + w - 4, yy, Art.C_GOLD)
				else:
					Art.draw_text(ci, ">", x, yy, Art.C_GOLD)
			if rtl:
				Art.draw_text_r(ci, label, x + w - 11, yy, col)
			else:
				Art.draw_text(ci, label, x + 7, yy, col)
			if it.has("right") and w > 0:
				var rt := str(it["right"])
				if sides and sel:
					rt = "< " + Art.tx(rt) + " >"
				if rtl:
					Art.draw_text(ci, rt, x + 4, yy, col)
				else:
					Art.draw_text_r(ci, rt, x + w - 6, yy, col)
