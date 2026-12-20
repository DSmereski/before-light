extends "res://scripts/module_base.gd"
## Mondrian — recursive black-lined rectangle subdivision that recolors itself.

const PALETTE: Array[Color] = [
	Color(0.93, 0.92, 0.88), Color(0.93, 0.92, 0.88), Color(0.93, 0.92, 0.88),
	Color(0.85, 0.12, 0.1), Color(0.09, 0.18, 0.55), Color(0.95, 0.78, 0.09),
	Color(0.55, 0.55, 0.55),
]
const RATE := 0.12
const HOLD := 2.4

var _cells: Array[Dictionary] = []
var _p := 0.0
var _hold := 0.0
var _rng := RandomNumberGenerator.new()

func _ready() -> void:
	_rng.randomize()
	_build()

func _subdivide(r: Rect2, depth: int) -> void:
	if depth <= 0 or r.size.x < 0.05 or r.size.y < 0.05 \
			or (depth < 4 and _rng.randf() < 0.3):
		var c: int = _rng.randi_range(0, PALETTE.size() - 1)
		_cells.append({"rect": r, "col": PALETTE[c]})
		return
	if _rng.randf() < 0.5:
		var fw: float = _rng.randf_range(0.3, 0.7)
		var w: float = r.size.x * fw
		_subdivide(Rect2(r.position, Vector2(w, r.size.y)), depth - 1)
		_subdivide(Rect2(r.position + Vector2(w, 0.0), Vector2(r.size.x - w, r.size.y)), depth - 1)
	else:
		var fh: float = _rng.randf_range(0.3, 0.7)
		var h: float = r.size.y * fh
		_subdivide(Rect2(r.position, Vector2(r.size.x, h)), depth - 1)
		_subdivide(Rect2(r.position + Vector2(0.0, h), Vector2(r.size.x, r.size.y - h)), depth - 1)

func _build() -> void:
	_cells.clear()
	_subdivide(Rect2(0.05, 0.05, 0.9, 0.9), 5)
	_p = 0.0
	_hold = 0.0

func _frame(_now: float, delta: float, size: Vector2) -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.09, 0.09, 0.1), true)
	var total := float(_cells.size())
	if _p >= total:
		_hold += delta
		if _hold >= HOLD:
			_build()
	else:
		_p += delta / RATE
	var u := minf(size.x, size.y)
	var lw := maxf(u * 0.006, 2.0)
	var n := int(_p)
	for i in _cells.size():
		var s: Dictionary = _cells[i]
		var r := Rect2(s["rect"].position * size, s["rect"].size * size)
		var amt := 1.0 if i < n else (_p - float(n) if i == n else 0.0)
		if amt > 0.0:
			var col: Color = s["col"]
			draw_rect(r.grow(-lw * 0.5), Color(col.r, col.g, col.b, amt * 0.96), true)
		draw_rect(r, Color(0.02, 0.02, 0.02), false, lw)
	draw_rect(Rect2(Vector2.ZERO, size).grow(-u * 0.045), Color(0.02, 0.02, 0.02), false, lw * 1.6)
