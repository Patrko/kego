extends Node2D

var alpha := 1.0

func _draw() -> void:
	if alpha > 0.0:
		draw_rect(Rect2(0, 0, 320, 180), Color(0.03, 0.02, 0.05, alpha))
