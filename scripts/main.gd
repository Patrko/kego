extends Node2D
## Root node: owns the current screen and the fade transition between screens.

var current: Node = null
var fade := 1.0
var fade_dir := -1.0
var pending = null
var overlay: Node2D

func _ready() -> void:
	Game.main = self
	overlay = load("res://scripts/ui/overlay.gd").new()
	overlay.z_index = 1000
	add_child(overlay)
	add_child(load("res://scripts/ui/touch.gd").new())
	var args := OS.get_cmdline_user_args()
	if "--selftest" in args:
		add_child(load("res://scripts/selftest.gd").new())
		return
	if "--shots" in args:
		add_child(load("res://scripts/shots.gd").new())
		return
	goto("title")

func is_fading() -> bool:
	return pending != null or fade > 0.35

func goto(screen: String, params: Dictionary = {}) -> void:
	pending = [screen, params]
	fade_dir = 1.0

func goto_now(screen: String, params: Dictionary = {}) -> void:
	pending = [screen, params]
	_switch()
	fade = 0.0
	fade_dir = 0.0

func _switch() -> void:
	if current:
		current.queue_free()
		current = null
	var s = load("res://scripts/screens/%s.gd" % pending[0]).new()
	s.params = pending[1]
	pending = null
	add_child(s)
	current = s

func _process(delta: float) -> void:
	if fade_dir > 0:
		fade = minf(1.0, fade + delta * 5.0)
		if fade >= 1.0 and pending != null:
			_switch()
			fade_dir = -1.0
	elif fade_dir < 0:
		fade = maxf(0.0, fade - delta * 4.0)
	overlay.alpha = fade
	overlay.queue_redraw()
