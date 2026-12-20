extends "res://scripts/module_base.gd"
## Star Nest — golden phyllotaxis spiral rotating around a burning core.

const N := 1400
const GOLDEN := 2.39996323
@export var spin := 0.25
var _tw: Array[float] = []

func _ready() -> void:
	for i in N:
		_tw.append(randf() * TAU)

func _frame(now: float, delta: float, size: Vector2) -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.01, 0.01, 0.02), true)
	var center := Vector2(size.x * 0.5, size.y * 0.5)
	var rmax := minf(size.x, size.y) * 0.46
	draw_circle(center, 6.0, Color(1.0, 0.9, 0.6))
	for i in N:
		var t := float(i) / float(N)
		var ang := i * GOLDEN + now * spin * (1.2 - 0.8 * t)
		var r := rmax * sqrt(t)
		var tw := 0.55 + 0.45 * sin(now * 3.0 + _tw[i])
		var c := Color(1.0, 0.72 + 0.25 * t, 0.25 + 0.5 * t, tw * (0.25 + 0.75 * t))
		draw_circle(center + Vector2(cos(ang), sin(ang)) * r, 0.6 + 2.2 * t, c)
