extends "res://scripts/module_base.gd"
## Snowfall -- layered parallax flakes drift down with a swaying wind.
## Flakes live in normalized space and wrap vertically, so every viewport
## aspect gets the same snow field.

const FLAKES := 450
var _fr: PackedVector2Array = PackedVector2Array()
var _lay: PackedInt32Array = PackedInt32Array()
var _ph: PackedFloat32Array = PackedFloat32Array()
var _sp: PackedFloat32Array = PackedFloat32Array()
var _rng := RandomNumberGenerator.new()

func _ready() -> void:
	_rng.seed = 0x5F02
	_fr.resize(FLAKES)
	_lay.resize(FLAKES)
	_ph.resize(FLAKES)
	_sp.resize(FLAKES)
	for i in FLAKES:
		_fr[i] = Vector2(_rng.randf(), _rng.randf())
		_lay[i] = i % 3
		_ph[i] = _rng.randf_range(0.0, TAU)
		_sp[i] = _rng.randf_range(0.7, 1.3)

func _frame(now: float, delta: float, size: Vector2) -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.01, 0.015, 0.03), true)
	var m: float = minf(size.x, size.y)
	var wind: float = sin(now * 0.13) * 0.6 + 0.35 * sin(now * 0.47 + 1.3)
	for lay in 3:
		var sp: float = m * (0.03 + 0.05 * float(lay))
		var wsw: float = m * 0.05 * (0.4 + 0.3 * float(lay))
		var rad: float = m * (0.0022 + 0.0026 * float(lay))
		var alp: float = 0.35 + 0.3 * float(lay)
		for i in FLAKES:
			if _lay[i] != lay:
				continue
			var f0: Vector2 = _fr[i]
			var ny: float = fmod(f0.y + sp * float(_sp[i]) * delta / size.y + 1.0, 1.0)
			var nx: float = fmod(f0.x + wind * 0.02 * delta * (0.5 + 0.25 * float(lay)) \
				+ sin(now * 0.9 + float(_ph[i])) * 0.0006 * float(lay + 1) + 1.0, 1.0)
			_fr[i] = Vector2(nx, ny)
			var p := Vector2(nx * size.x, ny * size.y)
			draw_circle(p, rad, Color(0.92, 0.95, 1.0, alp))
			if lay == 2:
				draw_circle(p, rad * 2.2, Color(0.8, 0.9, 1.0, alp * 0.15))
