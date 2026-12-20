extends "res://scripts/module_base.gd"
## Dominoes — rows of cards topple left-to-right in chained waves; new boards appear.

const CYCLE := 8.0
const DUR := 0.5
const BG := Color(0.05, 0.05, 0.07)

var _cycle := -1
var _rows: Array[Dictionary] = []
var _rng := RandomNumberGenerator.new()

func _build(cyc: int) -> void:
	_rng.seed = 0xD00 + cyc * 7919
	_rows.clear()
	var rows_n: int = _rng.randi_range(3, 5)
	for r in rows_n:
		var yy: float = 0.22 + 0.62 * (float(r) + _rng.randf() * 0.6) / float(rows_n)
		var x0: float = _rng.randf_range(0.02, 0.18)
		var x1: float = _rng.randf_range(maxf(x0 + 0.4, 0.5), 0.98)
		var span: float = x1 - x0
		var n: int = clampi(int(span * 22.0), 8, 26)
		_rows.append({"y": yy, "x0": x0, "x1": x1, "n": n,
			"t0": float(r) * 0.9, "step": minf(0.12, 3.0 / float(n)),
			"hue": _rng.randf()})

func _frame(now: float, delta: float, size: Vector2) -> void:
	if size.y <= 0.0:
		return
	draw_rect(Rect2(Vector2.ZERO, size), BG, true)
	var cyc: int = int(now / CYCLE)
	if cyc != _cycle:
		_cycle = cyc
		_build(cyc)
	var local: float = fmod(now, CYCLE)
	var fade: float = 1.0
	if local > CYCLE - 0.6:
		fade = clampf((CYCLE - local) / 0.6, 0.0, 1.0)
	var sy := size.y
	for r in _rows.size():
		var row: Dictionary = _rows[r]
		var y0: float = float(row["y"])
		var x0: float = float(row["x0"])
		var x1: float = float(row["x1"])
		var n: int = int(row["n"])
		var start0: float = float(row["t0"])
		var step: float = float(row["step"])
		var hue0: float = float(row["hue"])
		var denom: int = maxi(n - 1, 1)
		for i in n:
			var fx: float = lerpf(x0, x1, float(i) / float(denom))
			var t_start: float = start0 + float(i) * step
			var q: float = clampf((local - t_start) / DUR, 0.0, 1.0)
			var e: float = q * q * (3.0 - 2.0 * q)
			var ang: float = PI * 0.5 * e
			var base := Vector2(fx * size.x, y0 * sy)
			var hh: float = sy * 0.028
			var hwid: float = sy * 0.006
			var tip: Vector2 = Vector2(0.0, -hh).rotated(ang)
			var side: Vector2 = Vector2(hwid, 0.0).rotated(ang)
			var pts := PackedVector2Array([base - side, base + side,
				base + side + tip, base - side + tip])
			var col: Color = Color.from_hsv(fmod(hue0 + 0.35 * float(i) / float(denom), 1.0),
				0.6, 0.95, fade)
			if q > 0.0:
				draw_circle(base, hwid * 2.2, Color(0, 0, 0, 0.35 * e * fade))
			draw_colored_polygon(pts, col)
