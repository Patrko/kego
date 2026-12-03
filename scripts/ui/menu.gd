extends RefCounted
## Simple vertical pixel menu. Items: {id, label, disabled, right}

var items: Array = []
var index := 0
var spacing := 10
var owner_screen = null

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

## Returns the chosen id, "__back" on cancel, or "" if nothing happened.
func update(screen) -> String:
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
	for i in items.size():
		var it: Dictionary = items[i]
		var sel := i == index
		var col := Art.C_GOLD if sel else Art.C_WHITE
		if it.get("disabled", false):
			col = Color("5a5466")
		var yy := y + i * spacing
		var label: String = it["label"]
		if centered:
			Art.draw_text_c(ci, label, x, yy, col)
			if sel:
				var tw := Art.text_width(label)
				var bob := int(sin(t * 8.0) * 1.5)
				Art.draw_text(ci, ">", x - tw / 2.0 - 8 - bob, yy, Art.C_GOLD)
				Art.draw_text(ci, "<", x + tw / 2.0 + 5 + bob, yy, Art.C_GOLD)
		else:
			if sel:
				ci.draw_rect(Rect2(x - 3, yy - 2, w if w > 0 else Art.text_width(label) + 14, 9), Color(1, 0.82, 0.35, 0.15))
				Art.draw_text(ci, ">", x, yy, Art.C_GOLD)
			Art.draw_text(ci, label, x + 7, yy, col)
			if it.has("right") and w > 0:
				Art.draw_text_r(ci, str(it["right"]), x + w - 6, yy, col)
