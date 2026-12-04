extends Node2D
## Base class for every screen. Screens draw themselves in _draw() at 320x180.

var params := {}
var t := 0.0

func pressed(action: String) -> bool:
	if Game.main and Game.main.is_fading():
		return false
	if action == "tap":
		return Game.tap_now
	return Input.is_action_just_pressed(action)

## Last mouse or finger position, in screen pixels (320x180).
func pointer() -> Vector2:
	return Game.pointer

func held(action: String) -> bool:
	return Input.is_action_pressed(action)

func _process(delta: float) -> void:
	t += delta
	tick(delta)
	queue_redraw()

func tick(_delta: float) -> void:
	pass
