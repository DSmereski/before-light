extends "res://scripts/module_base.gd"
## Mosaic — screen-space tiles flipping color in waves radiating from moving centers.

const COLS := 72
const DARK := Color(0.05, 0.06, 0.09)
const HUES: Array[float] = [0.02, 0.35, 0.62]
const FREQ: Array[float] = [0.55, 0.42, 0.68]
const SPEED: Array[float] = [1.7, 2.3, 1.3]
const FX: Array[float] = [0.071, 0.043, 0.059]
const FY: Array[float] = [0.047, 0.083, 0.037]
const PHX: Array[float] = [0.3, 2.4, 4.1]
const PHY: Array[float] = [1.2, 5.0, 2.8]

func _tile_hue(i: int, j: int) -> float:
	return fmod(sin(float(i) * 12.9898 + float(j) * 78.233) * 43758.5453, 1.0)

func _frame(now: float, _delta: float, size: Vector2) -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.02, 0.02, 0.03), true)
	var rows := maxi(1, int(round(float(COLS) * size.y / maxf(size.x, 1.0))))
	var cell := size.x / float(COLS)
	var gap := cell * 0.14
	var cs: Array[Vector2] = []
	for k in 3:
		cs.append(Vector2(
				(0.5 + 0.42 * sin(TAU * FX[k] * now + PHX[k])) * size.x,
				(0.5 + 0.42 * cos(TAU * FY[k] * now + PHY[k])) * size.y))
	for j in rows:
		var py := (float(j) + 0.5) * cell
		for i in COLS:
			var px := (float(i) + 0.5) * cell
			var p := Vector2(px, py)
			var best_d := 1e20
			var best_k := 0
			var v := -2.0
			for k in 3:
				var d := p.distance_to(cs[k]) / cell
				var w := sin(d * FREQ[k] - now * SPEED[k])
				if w > v:
					v = w
					best_k = k
				if d < best_d:
					best_d = d
			var lit := smoothstep(0.0, 0.35, v)
			var base := Color.from_hsv(HUES[best_k], 0.85, 0.95)
			var col := DARK.lerp(base, lit)
			if best_k != 0:
				col = col.lerp(Color.from_hsv(_tile_hue(i, j), 0.6, 0.5), 0.15)
			draw_rect(Rect2(Vector2(float(i) * cell, float(j) * cell) + Vector2(gap, gap) * 0.5,
					Vector2(cell, cell) - Vector2(gap, gap)), col)
