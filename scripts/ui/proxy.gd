extends Node2D
## Draw proxy: lets a screen draw into several layers (world with shake, HUD on top).

var cb: Callable

func _draw() -> void:
	if cb.is_valid():
		cb.call(self)
