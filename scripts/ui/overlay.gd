extends Node2D

var alpha := 1.0

func _draw() -> void:
	if alpha > 0.0:
		draw_rect(Rect2(0, 0, 320, 180), Color(0.03, 0.02, 0.05, alpha))
	# phones held upright: the game is landscape, ask to turn the phone
	var ws: Vector2i = get_window().size
	if Game.touch_on() and ws.y > ws.x:
		var blink := fmod(Time.get_ticks_msec() / 600.0, 2.0) < 1.0
		draw_rect(Rect2(0, 0, 320, 16), Color(0, 0, 0, 0.75))
		draw_rect(Rect2(110, 3, 6, 10), Color("ffd25a") if blink else Color("8a8494"))
		draw_rect(Rect2(118, 5, 10, 6), Color("8a8494") if blink else Color("ffd25a"))
		Art.draw_text(self, "TURN YOUR PHONE", 134, 5, Art.C_WHITE)
