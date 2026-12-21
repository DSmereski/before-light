extends Node2D
## Before Light module contract.
## Subclasses implement _frame(now, delta, size). Never read window size directly —
## `size` is always the live viewport size (works at 5440x1440 and 16:9 alike).

var elapsed: float = 0.0
var _last_delta: float = 0.0
## Global playback speed; set by main.gd/app.gd from user settings.
@export var speed_scale: float = 1.0

func _process(delta: float) -> void:
	elapsed += delta * speed_scale
	_last_delta = delta * speed_scale
	queue_redraw()

func _draw() -> void:
	_frame(elapsed, _last_delta, get_viewport_rect().size)

func _frame(_now: float, _delta: float, _size: Vector2) -> void:
	pass
