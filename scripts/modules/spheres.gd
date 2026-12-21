extends Node2D
## Spheres — a grid of shaded spheres undulating in travelling waves.

var _t := 0.0
var _sz := Vector2.ZERO

func _process(delta: float) -> void:
	_t += clampf(delta, 0.0, 0.1)
	var s := get_viewport_rect().size
	if s.x < 2.0 or s.y < 2.0:
		return
	_sz = s
	queue_redraw()

func _sphere(c: Vector2, rad: float, base: Color) -> void:
	if rad <= 0.4:
		return
	var ld := Vector2(-0.5, -0.62).normalized()
	var steps := [1.0, 0.72, 0.46, 0.2]
	var cols := [base.darkened(0.5), base.darkened(0.18), base.lightened(0.12),
		Color(1.0, 1.0, 1.0, 0.85)]
	for k in range(steps.size()):
		var rf: float = steps[k]
		var rk := rad * rf
		if rk <= 0.4:
			continue
		draw_circle(c + ld * (rad - rk) * 0.8, rk, cols[k])

func _draw() -> void:
	if _sz.x < 2.0 or _sz.y < 2.0:
		return
	draw_rect(Rect2(Vector2.ZERO, _sz), Color(0.02, 0.024, 0.043), true)
	var cell := clampf(minf(_sz.x / 18.0, _sz.y / 11.0), 26.0, 90.0)
	while float(cell) * 48.0 < _sz.x and float(cell) < 200.0:
		cell *= 1.25
	var nx := mini(int(_sz.x / cell), 48)
	var ny := mini(int(_sz.y / cell), 32)
	nx = maxi(nx, 2)
	ny = maxi(ny, 2)
	var r_base := cell * 0.36
	for iy in range(ny):
		var row_off := float(iy % 2) * cell * 0.5
		for ix in range(nx):
			var x := (float(ix) - 0.5) * cell + row_off
			var y := (float(iy) - 0.5) * cell
			if x < -cell or x > _sz.x + cell:
				continue
			var h := sin(float(ix) * 0.55 + _t * 1.1) \
				+ sin(float(iy) * 0.45 - _t * 0.8) \
				+ sin(float(ix + iy) * 0.3 + _t * 0.5)
			var hn := clampf(h / 3.0, -1.0, 1.0)
			var e := (hn + 1.0) * 0.5
			var rad := r_base * (0.55 + 0.45 * e)
			var cy := y + hn * r_base * 0.5
			var hue := fmod(float(ix) * 0.021 + float(iy) * 0.013 + _t * 0.012, 1.0)
			var base := Color.from_hsv(hue, 0.55, 0.35 + 0.6 * e)
			_sphere(Vector2(x, cy), rad, base)
