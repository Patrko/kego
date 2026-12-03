extends Node2D
## Base class for every screen. Screens draw themselves in _draw() at 320x180.

var params := {}
var t := 0.0

func pressed(action: String) -> bool:
	if Game.main and Game.main.is_fading():
		return false
	return Input.is_action_just_pressed(action)

func held(action: String) -> bool:
	return Input.is_action_pressed(action)

func _process(delta: float) -> void:
	t += delta
	tick(delta)
	queue_redraw()

func tick(_delta: float) -> void:
	pass
