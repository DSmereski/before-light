extends Node2D
## Before Light module contract.
## Subclasses implement _frame(now, delta, size). Never read window size directly —
## `size` is always the live viewport size (works at 5440x1440 and 16:9 alike).

var elapsed: float = 0.0

func _process(delta: float) -> void:
	elapsed += delta
	_frame(elapsed, delta, get_viewport_rect().size)
	queue_redraw()

func _frame(_now: float, _delta: float, _size: Vector2) -> void:
	pass
